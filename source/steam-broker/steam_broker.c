/*
steam_broker.c - gives the game (Xash3D FWGS, cl_ticket_generator "steam") real Steam login tickets
for Steam-protected CS 1.6 servers. Runs next to the game, talks to it on 127.0.0.1:27420 (the
engine's cl_steam.c protocol), and uses the Steam client through Valve's libsteam_api.dylib from
the player's own Steam Half-Life folder (loaded at run time, not shipped). The Steam account must
own Counter-Strike (app 10) and Steam must be running.

Steam is only started when the game asks for it (sb_gamedir: the player turned Steam login on),
so with it off Steam doesn't show the game as running. Exits when the game does.
*/
#include <dlfcn.h>
#include <stdarg.h>
#include <errno.h>
#include <fcntl.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <arpa/inet.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/select.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#define PORT 27420

typedef int ( *pfnInit )( void );
typedef void ( *pfnVoid )( void );
typedef void *( *pfnUser )( void );
typedef uint64_t ( *pfnSteamID )( void *user );
typedef int ( *pfnLoggedOn )( void *user );
typedef int ( *pfnInitiate )( void *user, void *blob, int cbMax, uint64_t serverID, uint32_t ip, uint16_t port, int secure );
typedef void ( *pfnTerminate )( void *user, uint32_t ip, uint16_t port );

static void *lib, *user;
static pfnInit SInit;
static pfnVoid SShutdown, SRunCallbacks;
static pfnSteamID SGetSteamID;
static pfnLoggedOn SLoggedOn;
static pfnInitiate SInitiate;
static pfnTerminate STerminate;
static int steamUp;
typedef void *( *pfnIface )( void );
typedef int ( *pfnReqInfo )( void *f, uint64_t id, int nameOnly );
typedef int ( *pfnAvatar )( void *f, uint64_t id );
typedef int ( *pfnImgSize )( void *u, int img, uint32_t *w, uint32_t *h );
typedef int ( *pfnImgRGBA )( void *u, int img, uint8_t *dst, int size );
static void *friends, *utils;
typedef int ( *pfnHasFriend )( void *f, uint64_t id, int flags );
static pfnHasFriend SHasFriend;
static pfnReqInfo SReqInfo; static pfnAvatar SAvatar; static pfnImgSize SImgSize; static pfnImgRGBA SImgRGBA;
/* the Friends tab: which Counter-Strike servers the player's Steam friends are on */
typedef struct { uint64_t gameID; uint32_t ip; uint16_t port, queryPort; uint64_t lobby; } FriendGameInfo;
typedef int ( *pfnFriendCount )( void *f, int flags );
typedef uint64_t ( *pfnFriendByIndex )( void *f, int i, int flags );
typedef int ( *pfnFriendGame )( void *f, uint64_t id, FriendGameInfo *gi );
typedef const char *( *pfnFriendName )( void *f, uint64_t id );
typedef int ( *pfnFriendState )( void *f, uint64_t id );
static pfnFriendCount SFriendCount; static pfnFriendByIndex SFriendByIndex; static pfnFriendGame SFriendGame;
static pfnFriendName SFriendName; static pfnFriendState SFriendState;
typedef const char *( *pfnMyName )( void *f );
static pfnMyName SMyName;
static pfnUser getUser; static pfnIface getFriends, getUtils;
#define MAX_AV 64
static struct { uint64_t id; double until; } av[MAX_AV];

static void logf_( const char *fmt, ... ) __attribute__(( format( printf, 1, 2 )));
static void logf_( const char *fmt, ... )
{
	char t[16]; time_t now = time( NULL ); strftime( t, sizeof t, "%H:%M:%S", localtime( &now ));
	va_list ap; va_start( ap, fmt );
	fprintf( stderr, "%s steam_broker: ", t ); vfprintf( stderr, fmt, ap ); fputc( '\n', stderr );
	va_end( ap );
}

static int SteamStart( void )
{
	if( steamUp ) return 1;
	if( !lib )
	{
		const char *home = getenv( "HOME" );
		char path[1024];
		snprintf( path, sizeof path, "%s/Library/Application Support/Steam/steamapps/common/Half-Life/libsteam_api.dylib", home ? home : "" );
		lib = dlopen( path, RTLD_NOW | RTLD_LOCAL );
		if( !lib ) { logf_( "can't load %s: %s (install Half-Life or Counter-Strike in Steam)", path, dlerror( )); return 0; }
		SInit = (pfnInit)dlsym( lib, "SteamAPI_Init" );
		SShutdown = (pfnVoid)dlsym( lib, "SteamAPI_Shutdown" );
		SRunCallbacks = (pfnVoid)dlsym( lib, "SteamAPI_RunCallbacks" );
		getUser = (pfnUser)dlsym( lib, "SteamAPI_SteamUser_v021" );
		SGetSteamID = (pfnSteamID)dlsym( lib, "SteamAPI_ISteamUser_GetSteamID" );
		SLoggedOn = (pfnLoggedOn)dlsym( lib, "SteamAPI_ISteamUser_BLoggedOn" );
		SInitiate = (pfnInitiate)dlsym( lib, "SteamAPI_ISteamUser_InitiateGameConnection_DEPRECATED" );
		STerminate = (pfnTerminate)dlsym( lib, "SteamAPI_ISteamUser_TerminateGameConnection_DEPRECATED" );
		if( !SInit || !SShutdown || !SRunCallbacks || !getUser || !SGetSteamID || !SLoggedOn || !SInitiate || !STerminate )
		{ logf_( "libsteam_api.dylib is missing functions" ); dlclose( lib ); lib = NULL; return 0; }
		setenv( "SteamAppId", "10", 1 ); // Counter-Strike
		setenv( "SteamGameId", "10", 1 );
		if( !SInit( )) { logf_( "Steam isn't running, or this Steam account doesn't own Counter-Strike" ); return 0; }
		user = getUser( );
		pfnIface gf = (pfnIface)dlsym( lib, "SteamAPI_SteamFriends_v017" ), gu = (pfnIface)dlsym( lib, "SteamAPI_SteamUtils_v010" );
		getFriends = gf; getUtils = gu;
		SFriendCount = (pfnFriendCount)dlsym( lib, "SteamAPI_ISteamFriends_GetFriendCount" );
		SFriendByIndex = (pfnFriendByIndex)dlsym( lib, "SteamAPI_ISteamFriends_GetFriendByIndex" );
		SFriendGame = (pfnFriendGame)dlsym( lib, "SteamAPI_ISteamFriends_GetFriendGamePlayed" );
		SFriendName = (pfnFriendName)dlsym( lib, "SteamAPI_ISteamFriends_GetFriendPersonaName" );
		SFriendState = (pfnFriendState)dlsym( lib, "SteamAPI_ISteamFriends_GetFriendPersonaState" );
		SMyName = (pfnMyName)dlsym( lib, "SteamAPI_ISteamFriends_GetPersonaName" );
		SReqInfo = (pfnReqInfo)dlsym( lib, "SteamAPI_ISteamFriends_RequestUserInformation" );
		SHasFriend = (pfnHasFriend)dlsym( lib, "SteamAPI_ISteamFriends_HasFriend" );
		SAvatar = (pfnAvatar)dlsym( lib, "SteamAPI_ISteamFriends_GetMediumFriendAvatar" );
		SImgSize = (pfnImgSize)dlsym( lib, "SteamAPI_ISteamUtils_GetImageSize" );
		SImgRGBA = (pfnImgRGBA)dlsym( lib, "SteamAPI_ISteamUtils_GetImageRGBA" );
		if( gf && gu && SReqInfo && SAvatar && SImgSize && SImgRGBA ) { friends = gf( ); utils = gu( ); }
	}
	else if( !SInit( )) return 0;
	else
	{
		/* started again: the interfaces may be new ones */
		user = getUser( );
		if( friends && getFriends && getUtils ) { friends = getFriends( ); utils = getUtils( ); }
	}
	steamUp = user != NULL;
	if( steamUp ) logf_( "Steam ready, logged on: %s", SLoggedOn( user ) ? "yes" : "NO" );
	return steamUp;
}

static void SteamStop( void )
{
	if( !steamUp ) return;
	SShutdown( );
	steamUp = 0;
	logf_( "Steam closed" );
}

/* frames: "SBRK" + uint16 little-endian length + payload */
static int SendFrame( int s, const void *p, size_t n )
{
	uint8_t buf[4096 + 6];
	if( n > 4096 ) return 0;
	memcpy( buf, "SBRK", 4 ); buf[4] = n & 0xff; buf[5] = ( n >> 8 ) & 0xff;
	memcpy( buf + 6, p, n );
	size_t off = 0;
	while( off < n + 6 )
	{
		ssize_t w = send( s, buf + off, n + 6 - off, 0 );
		if( w < 0 ) { if( errno == EINTR || errno == EAGAIN ) { usleep( 1000 ); continue; } return 0; }
		off += w;
	}
	return 1;
}

static int ParseAdr( const char *s, uint32_t *ip, uint16_t *port )
{
	char host[64]; const char *c = strrchr( s, ':' );
	if( !c || c - s >= (int)sizeof host ) return 0;
	memcpy( host, s, c - s ); host[c - s] = 0;
	struct in_addr a; if( inet_pton( AF_INET, host, &a ) != 1 ) return 0;
	*ip = ntohl( a.s_addr ); *port = (uint16_t)atoi( c + 1 );
	return 1;
}

static double Now( void ) { struct timespec t; clock_gettime( CLOCK_MONOTONIC, &t ); return t.tv_sec + t.tv_nsec / 1e9; }

/* the avatar as cstrike/avatars/<steamid>.tga (64x64 RGBA) for the scoreboard; .none if there is none */
static int AvatarTry( uint64_t id )
{
	const char *base = getenv( "XASH3D_BASEDIR" );
	char dir[1024], path[1100], tmp[1110];
	int img = SAvatar( friends, id );
	if( img == -1 ) return 0; /* still loading */
	snprintf( dir, sizeof dir, "%s/cstrike/avatars", base ? base : "." );
	mkdir( dir, 0755 );
	/* <id>.friend: a Steam friend (k_EFriendFlagImmediate), marked in the scoreboard */
	snprintf( path, sizeof path, "%s/%llu.friend", dir, (unsigned long long)id );
	if( SHasFriend && SHasFriend( friends, id, 4 )) { FILE *ff = fopen( path, "wb" ); if( ff ) fclose( ff ); }
	else unlink( path );
	uint32_t w = 0, h = 0;
	if( img <= 0 || !SImgSize( utils, img, &w, &h ) || !w || !h || w > 256 || h > 256 )
	{
		snprintf( path, sizeof path, "%s/%llu.none", dir, (unsigned long long)id );
		FILE *f = fopen( path, "wb" ); if( f ) fclose( f );
		return 1;
	}
	static uint8_t px[256 * 256 * 4];
	if( !SImgRGBA( utils, img, px, w * h * 4 )) return 1;
	snprintf( path, sizeof path, "%s/%llu.tga", dir, (unsigned long long)id );
	snprintf( tmp, sizeof tmp, "%s.tmp", path );
	FILE *f = fopen( tmp, "wb" ); if( !f ) return 1;
	uint8_t hd[18] = { 0, 0, 2 }; hd[12] = w & 0xff; hd[13] = w >> 8; hd[14] = h & 0xff; hd[15] = h >> 8; hd[16] = 32; hd[17] = 0x28;
	fwrite( hd, 1, 18, f );
	for( uint32_t i = 0; i < w * h; i++ ) { uint8_t b[4] = { px[i*4+2], px[i*4+1], px[i*4], px[i*4+3] }; fwrite( b, 1, 4, f ); }
	fclose( f ); rename( tmp, path );
	/* an older "no avatar" mark would hide it in the scoreboard */
	snprintf( path, sizeof path, "%s/%llu.none", dir, (unsigned long long)id );
	unlink( path );
	return 1;
}

static void AvatarsFrame( void )
{
	if( !steamUp || !friends ) return;
	double t = Now( );
	for( int i = 0; i < MAX_AV; i++ )
		if( av[i].id && ( AvatarTry( av[i].id ) || t > av[i].until )) av[i].id = 0;
}

/* cstrike/friends_servers.txt for the server browser's Friends tab:
   "# <unix time> <status> <friends online> <in Counter-Strike>" then "address<TAB>name" lines */
static int s_loginMode; /* the game turned Steam login on (sb_gamedir): Steam stays up */
static void FriendsWrite( void )
{
	const char *base = getenv( "XASH3D_BASEDIR" );
	char path[1024], tmp[1100];
	snprintf( path, sizeof path, "%s/cstrike/friends_servers.txt", base ? base : "." );
	snprintf( tmp, sizeof tmp, "%s.tmp", path );
	FILE *f = fopen( tmp, "wb" );
	if( !f ) return;
	int started = 0;
	if( !steamUp ) { if( SteamStart( )) started = 1; }
	if( !steamUp || !friends || !SFriendCount || !SFriendByIndex || !SFriendGame || !SFriendName || !SFriendState )
	{
		fprintf( f, "# %lld nosteam 0 0\n", (long long)time( NULL ));
		fclose( f ); rename( tmp, path );
		return;
	}
	if( started ) for( int i = 0; i < 5; i++ ) { SRunCallbacks( ); usleep( 20000 ); }
	char lines[64][160]; int n = 0, online = 0, incs = 0;
	int count = SFriendCount( friends, 4 ); /* k_EFriendFlagImmediate: real friends */
	for( int i = 0; i < count && n < 64; i++ )
	{
		uint64_t id = SFriendByIndex( friends, i, 4 );
		if( SFriendState( friends, id ) > 0 ) online++;
		FriendGameInfo gi; memset( &gi, 0, sizeof gi );
		if( !SFriendGame( friends, id, &gi ) || ( gi.gameID & 0xffffff ) != 10 ) continue;
		incs++;
		if( !gi.ip || !gi.port ) continue; /* in the game's menu */
		const char *name = SFriendName( friends, id );
		char clean[64]; int k = 0;
		for( const char *c = name ? name : ""; *c && k < 63; c++ ) if( *c != '\t' && *c != '\n' && *c != '\r' ) clean[k++] = *c;
		clean[k] = 0;
		snprintf( lines[n++], sizeof lines[0], "%u.%u.%u.%u:%u\t%s", gi.ip >> 24, ( gi.ip >> 16 ) & 255, ( gi.ip >> 8 ) & 255, gi.ip & 255, gi.port, clean );
	}
	fprintf( f, "# %lld ok %d %d\n", (long long)time( NULL ), online, incs );
	for( int i = 0; i < n; i++ ) fprintf( f, "%s\n", lines[i] );
	fclose( f ); rename( tmp, path );
	logf_( "friends: %d online, %d in Counter-Strike, %d on a server", online, incs, n );
	if( started && !s_loginMode ) SteamStop( ); /* only asked for the list: not "playing" in Steam */
}

/* cstrike/steam_status.txt for the server browser's status line, every few seconds while Steam
   login is on: "<unix time> ok <Steam name>" or "<unix time> fail" */
static void StatusWrite( void )
{
	const char *base = getenv( "XASH3D_BASEDIR" );
	char path[1024], tmp[1100];
	snprintf( path, sizeof path, "%s/cstrike/steam_status.txt", base ? base : "." );
	if( !s_loginMode ) { unlink( path ); return; }
	snprintf( tmp, sizeof tmp, "%s.tmp", path );
	FILE *f = fopen( tmp, "wb" );
	if( !f ) return;
	int ok = steamUp && SLoggedOn && SLoggedOn( user );
	const char *name = ok && friends && SMyName ? SMyName( friends ) : NULL;
	fprintf( f, "%lld %s %s\n", (long long)time( NULL ), ok ? "ok" : "fail", name ? name : "" );
	fclose( f ); rename( tmp, path );
}

/* no ticket: tell the game at once, so it joins with its own non-Steam login instead of waiting */
static void SendRefused( int s, int challenge )
{
	uint8_t out[11 + 4];
	memcpy( out, "sb_refused\n", 11 );
	memcpy( out + 11, &challenge, 4 );
	SendFrame( s, out, sizeof out );
}

static void Handle( int s, char *cmd )
{
	if( !strncmp( cmd, "sb_gamedir ", 11 ))
	{
		logf_( "game started (%s)", cmd + 11 );
		s_loginMode = 1;
		SteamStart( );
		StatusWrite( );
	}
	else if( !strncmp( cmd, "sb_connect ", 11 ))
	{
		char adr[64]; unsigned long long sid = 0; int secure = 0, challenge = 0;
		uint32_t ip; uint16_t port;
		if( sscanf( cmd + 11, "%63s %llu %d %d", adr, &sid, &secure, &challenge ) != 4 || !ParseAdr( adr, &ip, &port ))
		{ logf_( "bad request: %s", cmd ); return; }
		if( !SteamStart( )) { SendRefused( s, challenge ); return; }
		if( !SLoggedOn( user )) { logf_( "Steam isn't logged in: no ticket for %s", adr ); SendRefused( s, challenge ); return; }
		uint8_t ticket[2048];
		int n = SInitiate( user, ticket, sizeof ticket, sid, ip, port, secure );
		if( n <= 0 ) { logf_( "Steam gave no ticket for %s", adr ); SendRefused( s, challenge ); return; }
		uint64_t me = SGetSteamID( user );
		uint8_t out[11 + 4 + 8 + 4 + 2048];
		size_t o = 0;
		memcpy( out, "sb_connect\n", 11 ); o = 11;
		memcpy( out + o, &challenge, 4 ); o += 4;
		memcpy( out + o, &me, 8 ); o += 8;
		uint32_t tn = (uint32_t)n; memcpy( out + o, &tn, 4 ); o += 4;
		memcpy( out + o, ticket, n ); o += n;
		SendFrame( s, out, o );
		logf_( "ticket for %s (%d bytes, VAC server: %s)", adr, n, secure ? "yes" : "no" );
	}
	else if( !strncmp( cmd, "sb_disconnect ", 14 ))
	{
		char adr[64]; uint32_t ip; uint16_t port;
		if( steamUp && sscanf( cmd + 14, "%63s", adr ) == 1 && ParseAdr( adr, &ip, &port ))
			STerminate( user, ip, port );
	}
	else if( !strncmp( cmd, "sb_avatar ", 10 ))
	{
		uint64_t id = strtoull( cmd + 10, NULL, 10 );
		if( !id ) return;
		if( !steamUp || !friends )
		{
			/* no Steam login: the public profile picture (steamcommunity.com), once per player */
			const char *base = getenv( "XASH3D_BASEDIR" );
			char sh[2048];
			snprintf( sh, sizeof sh,
				/* kept a week (a new picture then shows), "none" a day; a failed download (no internet,
				   Steam's site down) leaves nothing, so the next join asks again */
				"D=\"%s/cstrike/avatars\"; I=%llu; mkdir -p \"$D\"; find \"$D\" -name \"$I.tga\" -mtime +7 -delete; find \"$D\" -name \"$I.none\" -mtime +1 -delete;"
				" find \"$D\" -name \"$I.web\" -mmin +2 -delete; [ -e \"$D/$I.tga\" ] || [ -e \"$D/$I.none\" ] || [ -e \"$D/$I.web\" ] || {"
				" : > \"$D/$I.web\"; if X=$(curl -fsS --max-time 8 \"https://steamcommunity.com/profiles/$I/?xml=1\"); then"
				" U=$(printf '%%s' \"$X\" | grep -o '<avatarMedium><!\\[CDATA\\[[^]]*' | sed 's/.*CDATA.//');"
				" if [ -z \"$U\" ]; then case \"$X\" in *\"<profile>\"*|*\"<response>\"*) : > \"$D/$I.none\";; esac;"
				" elif curl -fsS --max-time 8 -o \"$D/$I.jpg\" \"$U\" && sips -s format tga -z 64 64 \"$D/$I.jpg\" --out \"$D/$I.t.tga\" >/dev/null 2>&1;"
				" then mv -f \"$D/$I.t.tga\" \"$D/$I.tga\"; fi; fi; rm -f \"$D/$I.jpg\" \"$D/$I.web\"; } &",
				base ? base : ".", (unsigned long long)id );
			system( sh );
			return;
		}
		for( int i = 0; i < MAX_AV; i++ ) if( av[i].id == id ) return;
		for( int i = 0; i < MAX_AV; i++ ) if( !av[i].id ) { av[i].id = id; av[i].until = Now( ) + 15; SReqInfo( friends, id, 0 ); break; }
	}
	else if( !strcmp( cmd, "sb_friends" ))
		FriendsWrite( );
	else if( !strcmp( cmd, "sb_terminate" ))
	{
		s_loginMode = 0;
		SteamStop( );
		StatusWrite( );
	}
}

int main( int argc, char **argv )
{

	pid_t game = argc > 1 ? (pid_t)atoi( argv[1] ) : 0; // quit with the game
	signal( SIGPIPE, SIG_IGN );

	int ls = socket( AF_INET, SOCK_STREAM, 0 ), one = 1;
	setsockopt( ls, SOL_SOCKET, SO_REUSEADDR, &one, sizeof one );
	struct sockaddr_in a = { .sin_family = AF_INET, .sin_port = htons( PORT ) };
	a.sin_addr.s_addr = htonl( INADDR_LOOPBACK ); // this Mac only
	if( bind( ls, (struct sockaddr *)&a, sizeof a ) < 0 || listen( ls, 2 ) < 0 )
	{ logf_( "port %d busy: another broker running?", PORT ); return 1; }

	int cs = -1;
	uint8_t rx[8192]; size_t rn = 0;
	for( ;; )
	{
		if( game && kill( game, 0 ) < 0 && errno == ESRCH ) break;
		fd_set r; FD_ZERO( &r ); FD_SET( ls, &r ); if( cs >= 0 ) FD_SET( cs, &r );
		struct timeval tv = { 0, 100000 };
		int m = ( cs > ls ? cs : ls ) + 1;
		if( select( m, &r, NULL, NULL, &tv ) < 0 && errno != EINTR ) break;
		if( steamUp ) { SRunCallbacks( ); AvatarsFrame( ); }
		{
			static double nextStatus, nextRetry;
			if( s_loginMode && Now( ) > nextStatus )
			{
				nextStatus = Now( ) + 5;
				if( !steamUp && Now( ) > nextRetry ) { nextRetry = Now( ) + 30; SteamStart( ); } /* Steam started later */
				StatusWrite( );
			}
		}

		if( FD_ISSET( ls, &r ))
		{
			int ns = accept( ls, NULL, NULL );
			if( ns >= 0 ) { if( cs >= 0 ) close( cs ); cs = ns; rn = 0; setsockopt( cs, IPPROTO_TCP, TCP_NODELAY, &one, sizeof one ); }
		}
		if( cs >= 0 && FD_ISSET( cs, &r ))
		{
			ssize_t n = recv( cs, rx + rn, sizeof rx - rn, 0 );
			if( n <= 0 ) { close( cs ); cs = -1; rn = 0; s_loginMode = 0; SteamStop( ); StatusWrite( ); continue; }
			rn += n;
			while( rn >= 6 )
			{
				if( memcmp( rx, "SBRK", 4 )) { rn = 0; break; }
				size_t len = rx[4] | ( rx[5] << 8 );
				if( rn < 6 + len ) break;
				char cmd[4097]; memcpy( cmd, rx + 6, len ); cmd[len] = 0;
				Handle( cs, cmd );
				memmove( rx, rx + 6 + len, rn - 6 - len ); rn -= 6 + len;
			}
			if( rn == sizeof rx ) rn = 0;
		}
	}
	SteamStop( );
	return 0;
}
