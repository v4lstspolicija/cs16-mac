/*
server_list.c - Valve's Counter-Strike 1.6 server list without the fake servers, made on this Mac
with the player's own Steam Web API key. The native version of steam-list.py (same rules), so it
needs nothing installed: no Python, no Xcode. Only macOS's own curl for the HTTPS requests.

usage: server_list KEYFILE OUTFILE        (writes "ip:port" lines; exit 0 = new list written)
       server_list --master HOST:PORT OUTFILE   (a classic master server's list instead, e.g.
         ms.tsarvar.com:27010, the one NextClient offers: asked with Valve's master protocol, then
         every server asked like below and the ones with fake signs dropped)

Steam Web API IGameServersService/GetServerList returns at most 10 000 rows per call and the fakes
alone are >100 000 listings, so (like fakeservers.link) the query is split into smaller buckets
until none is capped. Then these are dropped:
  - farms: 3+ listings with the same name + map + max players, except the original (a listing on
    an IP with fewer than 10 listings, at most 2 of the group like that, and it must answer)
  - 40+ listings on one IP, 200+ in one /24; smaller crowds (10+ on an IP, 50+ in a /24) are kept
    only if they answer our own query and pass the checks below
  - more than 32 slots or more players than slots, empty name / map, private / reserved addresses
Then every remaining server is asked for its info and player list (like the game does) and these
are dropped too (a server that doesn't answer is kept):
  - fake players: 3+ undeclared players with the very same connection time, or 4+ (and 90%) with
    whole-second times
  - name switching: a second answer 2 s later carries another server's name (proxies copying
    other servers); 2+ such ports on one IP drop every server on that IP
  - more than 32 players (or more than its slots) in its own answer
  - one operator's fake farm: "[CC] <map> <mode> | <stock slogans> #N" names that hide the player list
  - 10+ players, player list hidden, in a country with 20 or fewer servers (cstrike/ip_country.dat)
Before that, name-variant clone farms go too: the same specific name (tags and digits stripped, 10+
letters) on 8+ listings across 6+ /16 networks.
Servers from the previous list that Steam left out this time are checked again and kept if they
answer and pass the checks (Steam's answer differs from call to call).
*/
#include <arpa/inet.h>
#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <netinet/in.h>
#include <regex.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/select.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <time.h>
#include <unistd.h>
#include <netdb.h>

#define CAP ( 10000 - 20 )
#define ENDPOINT "https://api.steampowered.com/IGameServersService/GetServerList/v1/"

static double Now( void ) { struct timeval t; gettimeofday( &t, NULL ); return t.tv_sec + t.tv_usec / 1e6; }
static void Sleep( double s ) { if( s > 0 ) usleep( (useconds_t)( s * 1e6 )); }
static void *Grow( void *p, size_t n ) { void *q = realloc( p, n ); if( !q ) { fprintf( stderr, "out of memory\n" ); exit( 3 ); } return q; }

/* ---- a uint64 -> int map (open addressing) */
typedef struct { uint64_t *k; int *v; size_t cap, n; } map_t;
static uint64_t Mix( uint64_t x ) { x ^= x >> 33; x *= 0xff51afd7ed558ccdULL; x ^= x >> 33; x *= 0xc4ceb9fe1a85ec53ULL; return x ^ ( x >> 33 ); }
static int *MapSlot( map_t *m, uint64_t key, int add )
{
	if( add && ( m->n + 1 ) * 2 > m->cap )
	{
		map_t o = *m;
		m->cap = o.cap ? o.cap * 2 : 1024;
		m->k = calloc( m->cap, sizeof( uint64_t )); m->v = calloc( m->cap, sizeof( int )); m->n = 0;
		if( !m->k || !m->v ) { fprintf( stderr, "out of memory\n" ); exit( 3 ); }
		for( size_t i = 0; i < o.cap; i++ ) if( o.k[i] ) *MapSlot( m, o.k[i], 1 ) = o.v[i];
		free( o.k ); free( o.v );
	}
	if( !m->cap ) return NULL;
	key |= 1ULL << 63; /* 0 = empty slot */
	for( size_t i = Mix( key ) & ( m->cap - 1 );; i = ( i + 1 ) & ( m->cap - 1 ))
	{
		if( m->k[i] == key ) return &m->v[i];
		if( !m->k[i] )
		{
			if( !add ) return NULL;
			m->k[i] = key; m->v[i] = 0; m->n++;
			return &m->v[i];
		}
	}
}
static int MapGet( map_t *m, uint64_t key ) { int *p = MapSlot( m, key, 0 ); return p ? *p : 0; }
static void MapAdd( map_t *m, uint64_t key, int d ) { *MapSlot( m, key, 1 ) += d; }
static uint64_t Fnv( const char *s, uint64_t h ) { if( !h ) h = 1469598103934665603ULL; while( *s ) { h ^= (unsigned char)*s++; h *= 1099511628211ULL; } return h; }

/* ---- servers from the Web API */
typedef struct
{
	uint32_t ip; uint16_t port;
	char name[96], map[48], gamedir[24];
	int players, maxPlayers;
} row_t;
static row_t *rows; static int nRows, capRows;
static map_t seen; /* addr key -> row index + 1 */
static uint64_t AddrKey( uint32_t ip, uint16_t port ) { return ( (uint64_t)ip << 16 ) | port; }
static int ParseAddr( const char *s, uint32_t *ip, uint16_t *port )
{
	unsigned a, b, c, d, p;
	char tail;
	if( sscanf( s, "%u.%u.%u.%u:%u%c", &a, &b, &c, &d, &p, &tail ) != 5 || a > 255 || b > 255 || c > 255 || d > 255 || p > 65535 || !p ) return 0;
	*ip = ( a << 24 ) | ( b << 16 ) | ( c << 8 ) | d; *port = (uint16_t)p;
	return 1;
}
static void AddrStr( uint32_t ip, uint16_t port, char *out ) { sprintf( out, "%u.%u.%u.%u:%u", ip >> 24, ( ip >> 16 ) & 255, ( ip >> 8 ) & 255, ip & 255, port ); }

/* ---- HTTPS through macOS's curl; the key goes in a private config file, not the command line */
static char g_key[128];
static void UrlEnc( const char *s, char *out, size_t max )
{
	size_t o = 0;
	for( ; *s && o + 4 < max; s++ )
	{
		unsigned char c = (unsigned char)*s;
		if(( c >= 'a' && c <= 'z' ) || ( c >= 'A' && c <= 'Z' ) || ( c >= '0' && c <= '9' ) || c == '-' || c == '_' || c == '.' || c == '~' ) out[o++] = c;
		else o += sprintf( out + o, "%%%02X", c );
	}
	out[o] = 0;
}
static char *HttpGet( const char *filter, size_t *len )
{
	/* testing: SERVER_LIST_TEST_JSON=file answers every call with that file */
	const char *test = getenv( "SERVER_LIST_TEST_JSON" );
	if( test )
	{
		FILE *t = fopen( test, "rb" );
		if( !t ) return NULL;
		fseek( t, 0, SEEK_END ); long n = ftell( t ); fseek( t, 0, SEEK_SET );
		char *b = malloc( n + 1 );
		*len = fread( b, 1, n, t ); b[*len] = 0; fclose( t );
		return b;
	}
	char enc[4096], cfg[] = "/tmp/cs16-list-XXXXXX";
	UrlEnc( filter, enc, sizeof enc );
	int fd = mkstemp( cfg ); /* 0600 */
	if( fd < 0 ) return NULL;
	FILE *f = fdopen( fd, "w" );
	fprintf( f, "url = \"%s?key=%s&limit=10000&filter=%s\"\n", ENDPOINT, g_key, enc );
	fclose( f );
	char cmd[256];
	snprintf( cmd, sizeof cmd, "/usr/bin/curl -fsS --compressed --max-time 120 -K '%s'", cfg );
	FILE *p = popen( cmd, "r" );
	char *buf = NULL; size_t n = 0, cap = 0;
	if( p )
	{
		for( ;; )
		{
			if( n + 65536 + 1 > cap ) { cap = cap ? cap * 2 : 1 << 20; buf = Grow( buf, cap ); }
			size_t r = fread( buf + n, 1, 65536, p );
			if( !r ) break;
			n += r;
		}
	}
	int rc = p ? pclose( p ) : -1;
	unlink( cfg );
	if( rc != 0 || !buf ) { free( buf ); return NULL; }
	buf[n] = 0; *len = n;
	return buf;
}

/* ---- the little JSON the API returns: {"response":{"servers":[{...},{...}]}} */
static const char *Ws( const char *p ) { while( *p == ' ' || *p == '\n' || *p == '\r' || *p == '\t' ) p++; return p; }
static void PutUtf8( char *out, size_t *o, size_t max, unsigned cp )
{
	char b[4]; int n;
	if( cp < 0x80 ) { b[0] = cp; n = 1; }
	else if( cp < 0x800 ) { b[0] = 0xC0 | ( cp >> 6 ); b[1] = 0x80 | ( cp & 63 ); n = 2; }
	else if( cp < 0x10000 ) { b[0] = 0xE0 | ( cp >> 12 ); b[1] = 0x80 | (( cp >> 6 ) & 63 ); b[2] = 0x80 | ( cp & 63 ); n = 3; }
	else { b[0] = 0xF0 | ( cp >> 18 ); b[1] = 0x80 | (( cp >> 12 ) & 63 ); b[2] = 0x80 | (( cp >> 6 ) & 63 ); b[3] = 0x80 | ( cp & 63 ); n = 4; }
	if( *o + n < max ) { memcpy( out + *o, b, n ); *o += n; }
}
static const char *Str( const char *p, char *out, size_t max ) /* p at '"' */
{
	size_t o = 0;
	p++;
	while( *p && *p != '"' )
	{
		if( *p == '\\' && p[1] )
		{
			p++;
			unsigned cp = 0;
			switch( *p )
			{
			case 'n': cp = '\n'; break; case 't': cp = '\t'; break; case 'r': cp = '\r'; break;
			case 'b': cp = 8; break; case 'f': cp = 12; break;
			case 'u':
				if( sscanf( p + 1, "%4x", &cp ) == 1 ) p += 4;
				if( cp >= 0xD800 && cp < 0xDC00 && p[1] == '\\' && p[2] == 'u' )
				{
					unsigned lo = 0;
					if( sscanf( p + 3, "%4x", &lo ) == 1 && lo >= 0xDC00 && lo < 0xE000 ) { cp = 0x10000 + (( cp - 0xD800 ) << 10 ) + ( lo - 0xDC00 ); p += 6; }
				}
				break;
			default: cp = (unsigned char)*p;
			}
			if( out ) PutUtf8( out, &o, max, cp );
			p++;
		}
		else { if( out && o + 1 < max ) out[o++] = *p; p++; }
	}
	if( out ) out[o] = 0;
	return *p ? p + 1 : p;
}
static const char *Skip( const char *p )
{
	p = Ws( p );
	if( *p == '"' ) return Str( p, NULL, 0 );
	if( *p == '{' || *p == '[' )
	{
		char open = *p, close = open == '{' ? '}' : ']';
		p = Ws( p + 1 );
		while( *p && *p != close )
		{
			if( open == '{' ) { p = Ws( Str( Ws( p ), NULL, 0 )); if( *p == ':' ) p++; }
			p = Ws( Skip( p ));
			if( *p == ',' ) p = Ws( p + 1 );
			else if( *p != close ) return p + strlen( p ); /* broken */
		}
		return *p ? p + 1 : p;
	}
	while( *p && *p != ',' && *p != '}' && *p != ']' ) p++;
	return p;
}

typedef struct { char (*maps)[48]; int n; } page_t;
static int g_calls, g_truncated;

/* one API call; new addresses go into rows (the first answer is kept, like setdefault) */
static int Page( const char *filter, page_t *pg )
{
	char *data = NULL; size_t len = 0;
	for( int attempt = 0; attempt < 3; attempt++ )
	{
		data = HttpGet( filter, &len );
		if( data ) break;
		if( attempt == 2 ) { fprintf( stderr, "the Steam Web API didn't answer (wrong key? Steam down?)\n" ); exit( 2 ); }
		Sleep( 2 );
	}
	g_calls++;
	int count = 0;
	if( pg ) pg->n = 0;
	const char *p = strstr( data, "\"servers\"" );
	if( p ) p = strchr( p, '[' );
	if( !p ) { if( !strstr( data, "\"response\"" )) { fprintf( stderr, "unexpected answer from the Steam Web API\n" ); exit( 2 ); } free( data ); return 0; }
	p = Ws( p + 1 );
	while( *p == '{' )
	{
		row_t r; memset( &r, 0, sizeof r );
		strcpy( r.gamedir, "cstrike" );
		char addr[64] = "";
		p = Ws( p + 1 );
		while( *p == '"' )
		{
			char key[32];
			p = Ws( Str( p, key, sizeof key ));
			if( *p == ':' ) p = Ws( p + 1 );
			if( !strcmp( key, "addr" ) && *p == '"' ) p = Str( p, addr, sizeof addr );
			else if( !strcmp( key, "name" ) && *p == '"' ) p = Str( p, r.name, sizeof r.name );
			else if( !strcmp( key, "map" ) && *p == '"' ) p = Str( p, r.map, sizeof r.map );
			else if( !strcmp( key, "gamedir" ) && *p == '"' ) p = Str( p, r.gamedir, sizeof r.gamedir );
			else if( !strcmp( key, "players" )) { r.players = atoi( p ); p = Skip( p ); }
			else if( !strcmp( key, "max_players" )) { r.maxPlayers = atoi( p ); p = Skip( p ); }
			else p = Skip( p );
			p = Ws( p );
			if( *p == ',' ) p = Ws( p + 1 );
		}
		if( *p == '}' ) p++;
		p = Ws( p );
		if( *p == ',' ) p = Ws( p + 1 );
		count++;
		if( pg && r.map[0] )
		{
			pg->maps = Grow( pg->maps, ( pg->n + 1 ) * sizeof *pg->maps );
			strcpy( pg->maps[pg->n++], r.map );
		}
		if( !addr[0] || !ParseAddr( addr, &r.ip, &r.port )) continue;
		int *slot = MapSlot( &seen, AddrKey( r.ip, r.port ), 1 );
		if( *slot ) continue;
		if( nRows == capRows ) { capRows = capRows ? capRows * 2 : 65536; rows = Grow( rows, capRows * sizeof *rows ); }
		rows[nRows++] = r;
		*slot = nRows;
	}
	free( data );
	return count;
}

static int CmpCount( const void *a, const void *b ) { const int *x = a, *y = b; return y[1] - x[1]; }
static void ByMaps( const char *flt, page_t *sample, int depth )
{
	/* the 25 most common maps of the sample */
	char top[25][48]; int nTop = 0;
	{
		int (*cnt)[2] = calloc( sample->n + 1, sizeof *cnt ); int nc = 0;
		map_t idx = { 0 };
		for( int i = 0; i < sample->n; i++ )
		{
			int *s = MapSlot( &idx, Fnv( sample->maps[i], 0 ), 1 );
			if( !*s ) { cnt[nc][0] = i; cnt[nc][1] = 0; *s = ++nc; }
			cnt[*s - 1][1]++;
		}
		qsort( cnt, nc, sizeof *cnt, CmpCount );
		for( int i = 0; i < nc && nTop < 25; i++ ) strcpy( top[nTop++], sample->maps[cnt[i][0]] );
		free( cnt ); free( idx.k ); free( idx.v );
	}
	if( !nTop || depth >= 8 ) { g_truncated = 1; return; }
	char f[4096];
	for( int i = 0; i < nTop; i++ )
	{
		snprintf( f, sizeof f, "%s\\map\\%s", flt, top[i] );
		if( Page( f, NULL ) >= CAP ) g_truncated = 1;
	}
	int o = snprintf( f, sizeof f, "%s\\nor\\%d", flt, nTop );
	for( int i = 0; i < nTop && o < (int)sizeof f; i++ ) o += snprintf( f + o, sizeof f - o, "\\map\\%s", top[i] );
	page_t pg = { 0 };
	if( Page( f, &pg ) >= CAP ) ByMaps( f, &pg, depth + 1 );
	free( pg.maps );
}

static void Bucket( const char *flt, int depth )
{
	page_t pg = { 0 };
	int n = Page( flt, &pg );
	if( n < CAP ) { free( pg.maps ); return; }
	char a[4096], b[4096];
	static const char *pairs[][2] = {
		{ "\\secure\\1", "\\nor\\1\\secure\\1" },
		{ "\\noplayers\\1", "\\nor\\1\\noplayers\\1" },
		{ "\\linux\\1", "\\nor\\1\\linux\\1" },
		{ "\\dedicated\\1", "\\nor\\1\\dedicated\\1" },
		{ "\\password\\0", "\\nor\\1\\password\\0" },
	};
	if( depth == 0 )
	{
		static const int regions[] = { 0, 1, 2, 3, 4, 5, 6, 7, 255 };
		for( int i = 0; i < 9; i++ ) { snprintf( a, sizeof a, "%s\\region\\%d", flt, regions[i] ); Bucket( a, 1 ); }
	}
	else if( depth <= 5 )
	{
		snprintf( a, sizeof a, "%s%s", flt, pairs[depth - 1][0] ); Bucket( a, depth + 1 );
		snprintf( b, sizeof b, "%s%s", flt, pairs[depth - 1][1] ); Bucket( b, depth + 1 );
	}
	else ByMaps( flt, &pg, 0 );
	free( pg.maps );
}

/* ---- probing: A2S_INFO twice and A2S_PLAYER, all servers in parallel over one UDP socket */
typedef struct
{
	uint32_t ip; uint16_t port;
	int info1, info2, gotPlayers; /* 0 none, 1 'm' (old format), 2 'I' */
	char name1[96], name2[96];
	int players, maxPlayers, bots, bots2;
	int nDur; float dur[64];
	/* split replies being put together */
	uint32_t splitId; int splitTotal, splitHave; int splitLen[16]; unsigned char *split[16];
} target_t;
static target_t *tg; static int nTg;
static map_t tgIndex;
enum { Q_INFO1, Q_INFO2, Q_PLAYERS };

static int CStr( const unsigned char *d, int n, int c, char *out, size_t max )
{
	int e = c;
	while( e < n && d[e] ) e++;
	if( e >= n ) return -1;
	if( out ) { size_t l = (size_t)( e - c ) < max - 1 ? (size_t)( e - c ) : max - 1; memcpy( out, d + c, l ); out[l] = 0; }
	return e + 1;
}

static void Handle( int sock, const unsigned char *d, int n, target_t *t, int kind )
{
	unsigned char *joined = NULL;
	if( n >= 9 && !memcmp( d, "\xfe\xff\xff\xff", 4 ))
	{
		uint32_t id; memcpy( &id, d + 4, 4 );
		int idx = d[8] >> 4, total = d[8] & 15;
		if( !total || idx >= total ) return;
		if( t->splitId != id || t->splitTotal != total )
		{
			for( int i = 0; i < 16; i++ ) { free( t->split[i] ); t->split[i] = NULL; }
			t->splitId = id; t->splitTotal = total; t->splitHave = 0;
		}
		if( t->split[idx] ) return;
		t->split[idx] = malloc( n - 9 ); memcpy( t->split[idx], d + 9, n - 9 ); t->splitLen[idx] = n - 9; t->splitHave++;
		if( t->splitHave != total ) return;
		int len = 0;
		for( int i = 0; i < total; i++ ) len += t->splitLen[i];
		joined = malloc( len ); len = 0;
		for( int i = 0; i < total; i++ ) { memcpy( joined + len, t->split[i], t->splitLen[i] ); len += t->splitLen[i]; free( t->split[i] ); t->split[i] = NULL; }
		t->splitTotal = 0;
		d = joined; n = len;
	}
	if( n < 6 || memcmp( d, "\xff\xff\xff\xff", 4 )) { free( joined ); return; }
	unsigned char type = d[4];
	struct sockaddr_in a = { .sin_family = AF_INET, .sin_port = htons( t->port ), .sin_addr.s_addr = htonl( t->ip ) };
	if( type == 'A' && n >= 9 )
	{
		unsigned char q[64]; int ql;
		if( kind == Q_PLAYERS ) { memcpy( q, "\xff\xff\xff\xffU", 5 ); ql = 5; }
		else { memcpy( q, "\xff\xff\xff\xffTSource Engine Query", 25 ); ql = 25; }
		memcpy( q + ql, d + 5, 4 ); ql += 4;
		sendto( sock, q, ql, 0, (struct sockaddr *)&a, sizeof a );
	}
	else if(( kind == Q_INFO1 || kind == Q_INFO2 ) && ( type == 'I' || type == 'm' ))
	{
		int *got = kind == Q_INFO1 ? &t->info1 : &t->info2;
		if( *got == 2 || ( *got == 1 && type == 'm' )) { free( joined ); return; }
		char name[96]; int players = 0, maxPlayers = 0, bots = 0, c;
		if( type == 'I' )
		{
			c = CStr( d, n, 6, name, sizeof name );
			for( int i = 0; i < 3 && c >= 0; i++ ) c = CStr( d, n, c, NULL, 0 );
			if( c < 0 || c + 4 >= n ) { free( joined ); return; }
			players = d[c + 2]; maxPlayers = d[c + 3]; bots = d[c + 4];
		}
		else
		{
			c = CStr( d, n, 5, NULL, 0 );
			if( c >= 0 ) c = CStr( d, n, c, name, sizeof name );
			for( int i = 0; i < 3 && c >= 0; i++ ) c = CStr( d, n, c, NULL, 0 );
			if( c < 0 || c >= n ) { free( joined ); return; }
			players = d[c];
			maxPlayers = c + 1 < n ? d[c + 1] : 0;
			c += 6;
			if( c >= n ) { free( joined ); return; }
			int mod = d[c++];
			if( mod ) { c = CStr( d, n, c, NULL, 0 ); if( c >= 0 ) c = CStr( d, n, c, NULL, 0 ); if( c >= 0 ) c += 11; }
			bots = c >= 0 && c + 1 < n ? d[c + 1] : 0;
		}
		*got = type == 'I' ? 2 : 1;
		if( kind == Q_INFO1 ) { strcpy( t->name1, name ); t->players = players; t->maxPlayers = maxPlayers; t->bots = bots; }
		else { strcpy( t->name2, name ); t->bots2 = bots; }
	}
	else if( kind == Q_PLAYERS && type == 'D' && d[5] > 0 )
	{
		int count = d[5], c = 6;
		t->nDur = 0;
		for( int i = 0; i < count && c < n; i++ )
		{
			c += 1;
			c = CStr( d, n, c, NULL, 0 );
			if( c < 0 || c + 8 > n ) break;
			float f; memcpy( &f, d + c + 4, 4 );
			c += 8;
			if( t->nDur < 64 ) t->dur[t->nDur++] = f;
		}
		t->gotPlayers = 1;
	}
	free( joined );
}

static int Got( target_t *t, int kind ) { return kind == Q_INFO1 ? t->info1 : kind == Q_INFO2 ? t->info2 : t->gotPlayers; }

static void Drain( int sock, double until, int kind )
{
	unsigned char buf[4096];
	while( Now( ) < until )
	{
		fd_set r; FD_ZERO( &r ); FD_SET( sock, &r );
		struct timeval tv = { 0, 20000 };
		if( select( sock + 1, &r, NULL, NULL, &tv ) <= 0 ) continue;
		for( ;; )
		{
			struct sockaddr_in a; socklen_t al = sizeof a;
			ssize_t n = recvfrom( sock, buf, sizeof buf, 0, (struct sockaddr *)&a, &al );
			if( n < 0 ) break;
			int i = MapGet( &tgIndex, AddrKey( ntohl( a.sin_addr.s_addr ), ntohs( a.sin_port )));
			if( i ) Handle( sock, buf, (int)n, &tg[i - 1], kind );
		}
	}
}

static void Round( int sock, int *list, int n, int kind, int attempts )
{
	const double rate = 250, wait = 4.0;
	for( int attempt = 0; attempt < attempts; attempt++ )
	{
		if( attempt ) Sleep( 1.5 ); /* servers drop queries that come too fast from one address */
		double start = Now( ); int sent = 0;
		for( int k = 0; k < n; k++ )
		{
			target_t *t = &tg[list[k]];
			if( Got( t, kind )) continue;
			struct sockaddr_in a = { .sin_family = AF_INET, .sin_port = htons( t->port ), .sin_addr.s_addr = htonl( t->ip ) };
			if( kind == Q_PLAYERS ) sendto( sock, "\xff\xff\xff\xffU\xff\xff\xff\xff", 9, 0, (struct sockaddr *)&a, sizeof a );
			else sendto( sock, "\xff\xff\xff\xffTSource Engine Query", 25, 0, (struct sockaddr *)&a, sizeof a );
			sent++;
			Drain( sock, start + sent / rate, kind );
		}
		Drain( sock, Now( ) + wait, kind );
	}
}

/* letters of a name (no ^1 colours, ASCII lowercased, other characters as they are) */
static int Letters( const char *s, unsigned *out, int max )
{
	int n = 0;
	const unsigned char *p = (const unsigned char *)s;
	while( *p && n < max )
	{
		if( *p == '^' && p[1] >= '0' && p[1] <= '9' ) { p += 2; continue; }
		unsigned cp; int l;
		if( *p < 0x80 ) { cp = *p; l = 1; }
		else if(( *p & 0xE0 ) == 0xC0 && p[1] ) { cp = (( *p & 31 ) << 6 ) | ( p[1] & 63 ); l = 2; }
		else if(( *p & 0xF0 ) == 0xE0 && p[1] && p[2] ) { cp = (( *p & 15 ) << 12 ) | (( p[1] & 63 ) << 6 ) | ( p[2] & 63 ); l = 3; }
		else if(( *p & 0xF8 ) == 0xF0 && p[1] && p[2] && p[3] ) { cp = (( *p & 7 ) << 18 ) | (( p[1] & 63 ) << 12 ) | (( p[2] & 63 ) << 6 ) | ( p[3] & 63 ); l = 4; }
		else { cp = *p; l = 1; }
		p += l;
		if( cp >= 'A' && cp <= 'Z' ) cp += 32;
		if(( cp >= 'a' && cp <= 'z' ) || cp >= 0x80 ) out[n++] = cp;
	}
	return n;
}

/* country of an IP from the game's cstrike/ip_country.dat (the menu's Country column: "IPCC1\n", text up
   to a 0 byte, int32 count, then sorted rows of 4-byte big-endian range start + 2 letters; "ZZ" = none) */
static unsigned char *g_cc; static const unsigned char *g_ccRows; static int g_ccN;
static void LoadCountries( const char *keyfile )
{
	char path[2048];
	snprintf( path, sizeof path, "%s", keyfile );
	char *slash = strrchr( path, '/' );
	snprintf( slash ? slash + 1 : path, sizeof path - ( slash ? slash + 1 - path : 0 ), "ip_country.dat" );
	FILE *f = fopen( path, "rb" );
	if( !f ) return;
	fseek( f, 0, SEEK_END ); long len = ftell( f ); fseek( f, 0, SEEK_SET );
	g_cc = malloc( len > 0 ? len : 1 );
	if( len < 12 || fread( g_cc, 1, len, f ) != (size_t)len || memcmp( g_cc, "IPCC1\n", 6 )) { fclose( f ); return; }
	fclose( f );
	const unsigned char *z = memchr( g_cc, 0, len );
	int count;
	if( !z || z + 5 > g_cc + len ) return;
	memcpy( &count, z + 1, 4 );
	if( count <= 0 || z + 5 + (long)count * 6 > g_cc + len ) return;
	g_ccRows = z + 5; g_ccN = count;
}
static int CountryOf( uint32_t ip ) /* 2 letters packed in an int, 0 = unknown */
{
	int lo = 0, hi = g_ccN - 1, found = -1;
	while( lo <= hi )
	{
		int mid = ( lo + hi ) / 2;
		const unsigned char *r = g_ccRows + mid * 6;
		uint32_t start = ( (uint32_t)r[0] << 24 ) | ( r[1] << 16 ) | ( r[2] << 8 ) | r[3];
		if( start <= ip ) { found = mid; lo = mid + 1; } else hi = mid - 1;
	}
	if( found < 0 ) return 0;
	const unsigned char *r = g_ccRows + found * 6;
	return ( r[4] == 'Z' && r[5] == 'Z' ) ? 0 : ( r[4] << 8 ) | r[5];
}

/* one operator's fake farm (Dec 2026): "[TR] de_dust2 Mix | Low Ping #8", "[KR] DUST2 Classic | Since 2009",
   "[AT] Dust2 Respawn | Anti-Cheat | Low Ping #9": a country tag, a map + mode, then only stock slogans,
   18-30 players claimed and the player list refused, placed in countries that have few real servers */
static int FarmTemplate( const char *name )
{
	static regex_t re; static int ready;
	if( !ready )
	{
		ready = regcomp( &re, "^\\[[A-Z]{2}\\] [A-Za-z0-9_ ]{3,40}( \\| (anti-?cheat|low ping|since 20[0-9][0-9]|no lag|"
			"128 tick|top [0-9]+|new players|fast dl|rank|stats|24/7|1000 fps|steam & non-?steam|skins|free vip))+"
			"( #[0-9]{1,2})?$", REG_EXTENDED | REG_ICASE | REG_NOSUB ) == 0 ? 1 : -1;
	}
	if( ready < 0 ) return 0;
	char s[96];
	while( *name == ' ' ) name++;
	snprintf( s, sizeof s, "%s", name );
	for( size_t l = strlen( s ); l && s[l - 1] == ' '; ) s[--l] = 0;
	return regexec( &re, s, 0, NULL, 0 ) == 0;
}

/* name clone key: colour codes and [tags] / (tags) gone, letters a-z only (digits and the rest dropped) */
static uint64_t CloneKey( const char *name, int *letters )
{
	char out[96]; int o = 0, depth = 0;
	for( const unsigned char *p = (const unsigned char *)name; *p && o < 95; p++ )
	{
		if( *p == '^' && p[1] >= '0' && p[1] <= '9' ) { p++; continue; }
		if( *p == '[' || *p == '(' || *p == '{' || *p == '<' ) { depth++; continue; }
		if( depth && ( *p == ']' || *p == ')' || *p == '}' || *p == '>' )) { depth--; continue; }
		if( depth ) continue;
		unsigned char c = ( *p >= 'A' && *p <= 'Z' ) ? *p + 32 : *p;
		if( c >= 'a' && c <= 'z' ) out[o++] = c;
	}
	out[o] = 0;
	*letters = o;
	return Fnv( out, 0 );
}

/* bad[i]: 1 = fake signs, 3 = impossible player count, 4 = fake farm name template, 5 = busy but hides
   players in a country with few servers; answered[i]: answered our info query */
static void Probe( uint32_t *ips, uint16_t *ports, int n, char *bad, char *answered )
{
	tg = calloc( n, sizeof *tg ); nTg = n;
	memset( &tgIndex, 0, sizeof tgIndex );
	for( int i = 0; i < n; i++ ) { tg[i].ip = ips[i]; tg[i].port = ports[i]; *MapSlot( &tgIndex, AddrKey( ips[i], ports[i] ), 1 ) = i + 1; }
	int sock = socket( AF_INET, SOCK_DGRAM, 0 );
	int big = 8 << 20; setsockopt( sock, SOL_SOCKET, SO_RCVBUF, &big, sizeof big );
	fcntl( sock, F_SETFL, O_NONBLOCK );
	int *all = malloc( n * sizeof *all ), *asked = malloc( n * sizeof *asked ), *ans = malloc( n * sizeof *ans );
	for( int i = 0; i < n; i++ ) all[i] = i;
	Round( sock, all, n, Q_INFO1, 2 );
	int nAsked = 0, nAns = 0;
	for( int i = 0; i < n; i++ ) if( tg[i].info1 ) { ans[nAns++] = i; if( tg[i].players - tg[i].bots >= 3 ) asked[nAsked++] = i; }
	Round( sock, asked, nAsked, Q_PLAYERS, 4 );
	Sleep( 2 );
	Round( sock, ans, nAns, Q_INFO2, 2 );
	close( sock );

	map_t switching = { 0 }, perCC = { 0 };
	int nPlayers = 0;
	/* how many answering servers each country has: lots of players on a server that hides its
	   player list in a country with almost no servers (Austria, Korea...) is a fake */
	if( g_ccN ) for( int k = 0; k < nAns; k++ ) MapAdd( &perCC, CountryOf( tg[ans[k]].ip ), 1 );
	for( int k = 0; k < nAns; k++ )
	{
		target_t *t = &tg[ans[k]];
		int i = ans[k];
		answered[i] = 1;
		if( t->gotPlayers ) nPlayers++;
		int hides = t->players - t->bots >= 3 && !t->gotPlayers;
		if( t->players > 32 || ( t->maxPlayers && t->players > t->maxPlayers )) { bad[i] = 3; continue; }
		if( !t->gotPlayers && FarmTemplate( t->name1 )) { bad[i] = 4; continue; }
		if( hides && t->players - t->bots >= 10 && g_ccN && MapGet( &perCC, CountryOf( t->ip )) <= 20 ) { bad[i] = 5; continue; }
		int same = 0, timed = 0, whole = 0;
		for( int x = 0; x < t->nDur; x++ )
		{
			float d = t->dur[x];
			if( d > 600 )
			{
				int c = 0;
				for( int y = 0; y < t->nDur; y++ ) if( t->dur[y] > 600 && fabsf( d - t->dur[y] ) < 0.05f ) c++;
				if( c > same ) same = c;
			}
			if( d > 60 && d < 100000 ) { timed++; if( fabs( d - round( d )) < 0.001 ) whole++; }
		}
		if( same - t->bots >= 3 ) bad[i] = 1;
		else if( whole - t->bots >= 4 && whole * 10 >= timed * 9 ) bad[i] = 1;
		else if( t->info2 )
		{
			unsigned x[96], y[96];
			int lx = Letters( t->name1, x, 96 ), ly = Letters( t->name2, y, 96 ), common = 0;
			while( common < lx && common < ly && x[common] == y[common] ) common++;
			if( lx >= 6 && ly >= 6 && common < 6 ) { bad[i] = 2; MapAdd( &switching, t->ip, 1 ); }
		}
	}
	/* proxy farms: 2+ name-switching ports on one IP -> every server on that IP */
	for( int i = 0; i < n; i++ ) if( !bad[i] && MapGet( &switching, ips[i] ) >= 2 ) bad[i] = 1;
	printf( "probed %d servers: %d answered, %d of %d player lists\n", n, nAns, nPlayers, nAsked );
	free( all ); free( asked ); free( ans );
}

/* ---- the rules on the Web API rows */
static void Norm( const char *s, char *out, size_t max )
{
	size_t o = 0; int space = 0;
	for( const unsigned char *p = (const unsigned char *)s; *p && o + 1 < max; p++ )
	{
		if( *p < 0x20 || *p == 0x7f ) continue;
		if( *p == ' ' || *p == '\t' ) { space = 1; continue; }
		if( space && o ) out[o++] = ' ';
		space = 0;
		if( o + 1 < max ) out[o++] = ( *p >= 'A' && *p <= 'Z' ) ? *p + 32 : *p;
	}
	out[o] = 0;
}
static uint64_t Sig( const row_t *r )
{
	char n[96], m[48], buf[32];
	Norm( r->name, n, sizeof n );
	size_t i; for( i = 0; r->map[i] && i < sizeof m - 1; i++ ) m[i] = ( r->map[i] >= 'A' && r->map[i] <= 'Z' ) ? r->map[i] + 32 : r->map[i];
	m[i] = 0;
	snprintf( buf, sizeof buf, "\x01%d", r->maxPlayers );
	return Fnv( buf, Fnv( m, Fnv( "\x01", Fnv( n, 0 ))));
}
static int Unroutable( uint32_t ip )
{
	unsigned a = ip >> 24, b = ( ip >> 16 ) & 255, c = ( ip >> 8 ) & 255;
	return a == 0 || a == 10 || a == 127 || a >= 224 || ( a == 169 && b == 254 ) || ( a == 172 && b >= 16 && b < 32 ) ||
		( a == 192 && b == 168 ) || ( a == 100 && b >= 64 && b < 128 ) || ( a == 192 && b == 0 && ( c == 0 || c == 2 )) ||
		( a == 198 && ( b == 18 || b == 19 )) || ( a == 198 && b == 51 && c == 100 ) || ( a == 203 && b == 0 && c == 113 );
}
static int CmpStr( const void *a, const void *b ) { return strcmp( *(char *const *)a, *(char *const *)b ); }

/* a classic master server (Valve's master protocol over UDP): '1', region, the last address got
   ("0.0.0.0:0" at first), the filter; each answer is FF FF FF FF 66 0A and 6 byte addresses, the
   last one 0.0.0.0:0 when the list is complete */
static int MasterList( const char *hostport, const char *out )
{
	char host[256]; int port = 27010;
	snprintf( host, sizeof host, "%s", hostport );
	char *colon = strrchr( host, ':' );
	if( colon ) { *colon = 0; port = atoi( colon + 1 ); }
	if( port < 1 || port > 65535 || !host[0] ) { fprintf( stderr, "bad master address %s\n", hostport ); return 1; }
	struct addrinfo hints = { 0 }, *res = NULL;
	hints.ai_family = AF_INET; hints.ai_socktype = SOCK_DGRAM;
	if( getaddrinfo( host, NULL, &hints, &res ) || !res ) { fprintf( stderr, "can't find %s\n", host ); return 1; }
	struct sockaddr_in ms = *(struct sockaddr_in *)res->ai_addr;
	freeaddrinfo( res );
	ms.sin_port = htons( port );
	int sock = socket( AF_INET, SOCK_DGRAM, 0 );
	if( sock < 0 ) return 1;
	double t0 = Now( );

	int cap = 4096, n = 0;
	uint32_t *ips = malloc( cap * sizeof *ips ); uint16_t *ports = malloc( cap * sizeof *ports );
	char seed[32] = "0.0.0.0:0";
	int done = 0, pages = 0;
	while( !done && pages < 2000 && n < 60000 )
	{
		unsigned char q[128];
		int ql = snprintf( (char *)q, sizeof q, "1%c%s%c\\gamedir\\cstrike%c", 0xFF, seed, 0, 0 );
		unsigned char buf[2048]; int got = -1;
		for( int attempt = 0; attempt < 3 && got < 6; attempt++ )
		{
			sendto( sock, q, ql, 0, (struct sockaddr *)&ms, sizeof ms );
			fd_set fs; FD_ZERO( &fs ); FD_SET( sock, &fs );
			struct timeval tv = { 3, 0 };
			if( select( sock + 1, &fs, NULL, NULL, &tv ) > 0 )
				got = recv( sock, buf, sizeof buf, 0 );
		}
		if( got < 6 || memcmp( buf, "\xFF\xFF\xFF\xFF\x66\x0A", 6 )) { if( !pages ) { fprintf( stderr, "the master server didn't answer\n" ); return 1; } break; }
		pages++;
		uint32_t lastIp = 0; uint16_t lastPort = 0; int any = 0;
		for( int o = 6; o + 6 <= got; o += 6 )
		{
			uint32_t ip = ( (uint32_t)buf[o] << 24 ) | ( buf[o + 1] << 16 ) | ( buf[o + 2] << 8 ) | buf[o + 3];
			uint16_t pt = ( buf[o + 4] << 8 ) | buf[o + 5];
			if( !ip && !pt ) { done = 1; break; }
			lastIp = ip; lastPort = pt; any = 1;
			if( Unroutable( ip ) || !pt || MapGet( &seen, AddrKey( ip, pt ))) continue;
			MapAdd( &seen, AddrKey( ip, pt ), 1 );
			if( n == cap ) { cap *= 2; ips = Grow( ips, cap * sizeof *ips ); ports = Grow( ports, cap * sizeof *ports ); }
			ips[n] = ip; ports[n] = pt; n++;
		}
		if( !any ) break;
		AddrStr( lastIp, lastPort, seed );
	}
	close( sock );
	printf( "master %s: %d servers in %d answers\n", hostport, n, pages );
	if( !n ) { fprintf( stderr, "no servers, keeping the old list\n" ); return 1; }

	LoadCountries( out );
	char *bad = calloc( n, 1 ), *answered = calloc( n, 1 );
	Probe( ips, ports, n, bad, answered );
	char **lines = malloc( n * sizeof *lines );
	int kept = 0, dropped = 0;
	for( int i = 0; i < n; i++ )
	{
		if( bad[i] ) { dropped++; continue; }
		lines[kept] = malloc( 24 ); AddrStr( ips[i], ports[i], lines[kept] ); kept++;
	}
	if( !kept ) { fprintf( stderr, "no servers left, keeping the old list\n" ); return 1; }
	qsort( lines, kept, sizeof *lines, CmpStr );
	char tmp[2048];
	snprintf( tmp, sizeof tmp, "%s.tmp", out );
	FILE *f = fopen( tmp, "w" );
	if( !f ) { fprintf( stderr, "can't write %s\n", tmp ); return 1; }
	for( int i = 0; i < kept; i++ ) fprintf( f, "%s\n", lines[i] );
	if( fclose( f ) != 0 || rename( tmp, out ) != 0 ) { fprintf( stderr, "can't write %s\n", out ); unlink( tmp ); return 1; }
	printf( "%d kept, %d hidden (fake signs), %.0f s\n", kept, dropped, Now( ) - t0 );
	return 0;
}

int main( int argc, char **argv )
{
	if( argc >= 4 && !strcmp( argv[1], "--master" ))
	{
		setvbuf( stdout, NULL, _IOLBF, 0 );
		return MasterList( argv[2], argv[3] );
	}
	if( argc < 3 ) { fprintf( stderr, "usage: %s KEYFILE OUTFILE\n", argv[0] ); return 1; }
	setvbuf( stdout, NULL, _IOLBF, 0 );
	{
		FILE *f = fopen( argv[1], "r" );
		if( !f ) { fprintf( stderr, "no key file\n" ); return 1; }
		int c, n = 0;
		while(( c = fgetc( f )) != EOF && n < (int)sizeof g_key - 1 )
			if(( c >= '0' && c <= '9' ) || ( c >= 'a' && c <= 'z' ) || ( c >= 'A' && c <= 'Z' )) g_key[n++] = c;
		fclose( f );
		if( !n ) { fprintf( stderr, "the key file is empty\n" ); return 1; }
	}
	const char *out = argv[2];
	double t0 = Now( );

	Bucket( "\\appid\\10", 0 );

	/* cstrike only */
	int ns = 0;
	for( int i = 0; i < nRows; i++ ) if( !strcmp( rows[i].gamedir, "cstrike" )) rows[ns++] = rows[i];
	nRows = ns;

	map_t perIp = { 0 }, perNet = { 0 }, perSig = { 0 }, lone = { 0 };
	uint64_t *sig = malloc(( nRows + 1 ) * sizeof *sig );
	for( int i = 0; i < nRows; i++ )
	{
		sig[i] = Sig( &rows[i] );
		MapAdd( &perIp, rows[i].ip, 1 ); MapAdd( &perNet, rows[i].ip >> 8, 1 ); MapAdd( &perSig, sig[i], 1 );
	}
	/* clone farms copy real servers' names: the original is the listing on an IP of its own */
	for( int i = 0; i < nRows; i++ ) if( MapGet( &perIp, rows[i].ip ) < 10 ) MapAdd( &lone, sig[i], 1 );

	/* name-variant clone farms: the same specific name (colour codes, [tags] and digits stripped, 10+
	   letters) on 8+ listings across 6+ unrelated /16 networks; a real operator stays in one or two */
	map_t clCount = { 0 }, clNets = { 0 }, clPair = { 0 };
	uint64_t *ck = malloc(( nRows + 1 ) * sizeof *ck );
	for( int i = 0; i < nRows; i++ )
	{
		int letters; ck[i] = CloneKey( rows[i].name, &letters );
		if( letters < 10 ) { ck[i] = 0; continue; }
		MapAdd( &clCount, ck[i], 1 );
		uint64_t pair = Mix( ck[i] ^ ( rows[i].ip >> 16 ));
		if( !MapGet( &clPair, pair )) { MapAdd( &clPair, pair, 1 ); MapAdd( &clNets, ck[i], 1 ); }
	}
	LoadCountries( argv[1] );
	printf( "country database: %d ranges\n", g_ccN );

	int cnt[11] = { 0 };
	static const char *whyText[11] = { "private/reserved address", "farm (same name+map+slots on 3+)", "40+ on one IP",
		"200+ in one /24", "impossible slots/players", "empty name/map", "fake signs or didn't answer (own query)",
		"name clones across 6+ networks", "impossible player count (own query)", "fake farm name template, hides players",
		"busy but hides players, country with few servers" };
	int nKeep = 0, cap = nRows + 1024;
	uint32_t *kIp = malloc( cap * sizeof *kIp ); uint16_t *kPort = malloc( cap * sizeof *kPort ); char *crowded = calloc( cap, 1 );
	for( int i = 0; i < nRows; i++ )
	{
		row_t *s = &rows[i];
		int pi = MapGet( &perIp, s->ip ), pn = MapGet( &perNet, s->ip >> 8 ), ps = MapGet( &perSig, sig[i] );
		int original = pi < 10 && MapGet( &lone, sig[i] ) <= 2;
		char nn[96]; Norm( s->name, nn, sizeof nn );
		if( Unroutable( s->ip )) cnt[0]++;
		else if( ps >= 3 && !original ) cnt[1]++;
		else if( ck[i] && MapGet( &clCount, ck[i] ) >= 8 && MapGet( &clNets, ck[i] ) >= 6 ) cnt[7]++;
		else if( pi >= 40 ) cnt[2]++;
		else if( pn >= 200 ) cnt[3]++;
		else if( s->maxPlayers > 32 || s->maxPlayers < 1 || s->players > s->maxPlayers ) cnt[4]++;
		else if( !nn[0] || !s->map[0] ) cnt[5]++;
		else
		{
			kIp[nKeep] = s->ip; kPort[nKeep] = s->port;
			crowded[nKeep] = pi >= 10 || pn >= 50 || ps >= 3; /* must answer to stay */
			nKeep++;
		}
	}
	if( !nKeep ) { fprintf( stderr, "no servers left, keeping the old list\n" ); return 1; }

	/* servers from the previous list that Steam left out this time */
	int carried = 0;
	{
		FILE *f = fopen( out, "r" );
		char line[128];
		while( f && fgets( line, sizeof line, f ))
		{
			line[strcspn( line, "\r\n" )] = 0;
			uint32_t ip; uint16_t port;
			if( !ParseAddr( line, &ip, &port ) || MapGet( &seen, AddrKey( ip, port ))) continue;
			if( nKeep == cap ) { cap *= 2; kIp = Grow( kIp, cap * sizeof *kIp ); kPort = Grow( kPort, cap * sizeof *kPort ); crowded = Grow( crowded, cap ); }
			MapAdd( &seen, AddrKey( ip, port ), 1 ); /* once */
			kIp[nKeep] = ip; kPort[nKeep] = port; crowded[nKeep] = 1; nKeep++; carried++;
		}
		if( f ) fclose( f );
	}
	printf( "%d servers from the previous list were not in Steam's answer: checking them again\n", carried );

	char *bad = calloc( nKeep, 1 ), *answered = calloc( nKeep, 1 );
	Probe( kIp, kPort, nKeep, bad, answered );

	/* carried-over servers skipped the rules above: their names (just asked) join the clone count,
	   and a carried server in a wide clone family goes too */
	int firstCarried = nKeep - carried;
	for( int i = firstCarried; i < nKeep; i++ )
	{
		int letters; uint64_t k = CloneKey( tg[i].name1, &letters );
		if( !tg[i].info1 || letters < 10 ) continue;
		MapAdd( &clCount, k, 1 );
		uint64_t pair = Mix( k ^ ( kIp[i] >> 16 ));
		if( !MapGet( &clPair, pair )) { MapAdd( &clPair, pair, 1 ); MapAdd( &clNets, k, 1 ); }
	}
	for( int i = firstCarried; i < nKeep; i++ )
	{
		int letters; uint64_t k = CloneKey( tg[i].name1, &letters );
		if( !bad[i] && tg[i].info1 && letters >= 10 && MapGet( &clCount, k ) >= 8 && MapGet( &clNets, k ) >= 6 ) bad[i] = 6;
	}

	int kept = 0;
	char **lines = malloc( nKeep * sizeof *lines );
	for( int i = 0; i < nKeep; i++ )
	{
		if( bad[i] >= 3 ) { cnt[bad[i] == 6 ? 7 : bad[i] + 5]++; continue; }
		if( bad[i] || ( crowded[i] && !answered[i] )) { cnt[6]++; continue; }
		lines[kept] = malloc( 24 ); AddrStr( kIp[i], kPort[i], lines[kept] ); kept++;
	}
	if( !kept ) { fprintf( stderr, "no servers left, keeping the old list\n" ); return 1; }
	qsort( lines, kept, sizeof *lines, CmpStr );
	char tmp[2048];
	snprintf( tmp, sizeof tmp, "%s.tmp", out );
	FILE *f = fopen( tmp, "w" );
	if( !f ) { fprintf( stderr, "can't write %s\n", tmp ); return 1; }
	for( int i = 0; i < kept; i++ ) fprintf( f, "%s\n", lines[i] );
	if( fclose( f ) != 0 || rename( tmp, out ) != 0 ) { fprintf( stderr, "can't write %s\n", out ); unlink( tmp ); return 1; }
	printf( "%d API calls%s, %d listings, %d kept, %.0f s\n", g_calls, g_truncated ? " (truncated)" : "", nRows, kept, Now( ) - t0 );
	for( int i = 0; i < 11; i++ ) if( cnt[i] ) printf( "  hidden %6d  %s\n", cnt[i], whyText[i] );
	return 0;
}
