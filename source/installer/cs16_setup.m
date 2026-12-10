/*
cs16_setup - first start of Counter-Strike for Mac: puts the game files in place.

Game files come from one of:
  - Steam on this Mac (~/Library/Application Support/Steam/steamapps/common/Half-Life): found by itself
  - files included with the installer (Contents/Resources/gamefiles), when the app has them
  - the game files package (a .zip made by make-installer.sh; Download opens setup/content_url.txt)
  - another folder the player picks (a Half-Life / CS 1.6 folder: valve + cstrike, e.g. from Windows)
Only game content is copied (no Windows / Linux / 32-bit libraries, no settings); then the files
this Mac version adds (Contents/Resources/overlay) go on top. The player's own settings are never
touched; a folder that is a link (cstrike_hd -> Steam) is left as it is.

Look: the CS 1.6 / old Steam style (olive panels, 1px bevels, yellow highlights) in the Mac's
normal font. The picture (Resources/setup/mac.png) sits on the left. Music: a random track from
Resources/music, then another one.

Exit code 0: play (the launcher starts the game), 1: quit. Data folder: $XASH3D_BASEDIR.
Testing: CS16_SETUP_TEST=1 presses Install after 4 s.
*/
#import <AppKit/AppKit.h>
#import <AVFoundation/AVFoundation.h>
#include <sys/stat.h>

#define W 780
#define H 500

static NSString *s_base, *s_res;

static NSColor *RGB( int c ) { return [NSColor colorWithSRGBRed:((c >> 16) & 255) / 255.0 green:((c >> 8) & 255) / 255.0 blue:(c & 255) / 255.0 alpha:1]; }
#define C_FACE   RGB( 0x4a5942 )
#define C_WELL   RGB( 0x3e4637 )
#define C_LIGHT  RGB( 0x8c9284 )
#define C_DARK   RGB( 0x292c21 )
#define C_TEXT   RGB( 0xdedfd6 )
#define C_DIM    RGB( 0xa0aa95 )
#define C_ACCENT RGB( 0xc4b550 )

// 1px bevel: raised (light top-left) or sunken
static void Bevel( NSRect r, BOOL sunken )
{
	NSColor *tl = sunken ? C_DARK : C_LIGHT, *br = sunken ? C_LIGHT : C_DARK;
	[tl set];
	NSRectFill( NSMakeRect( r.origin.x, NSMaxY( r ) - 1, r.size.width, 1 ));
	NSRectFill( NSMakeRect( r.origin.x, r.origin.y, 1, r.size.height ));
	[br set];
	NSRectFill( NSMakeRect( r.origin.x, r.origin.y, r.size.width, 1 ));
	NSRectFill( NSMakeRect( NSMaxX( r ) - 1, r.origin.y, 1, r.size.height ));
}

// --- views
@interface Face : NSView
@property BOOL sunken, raised;
@property (strong) NSColor *fill;
@end
@implementation Face
- (BOOL)isFlipped { return NO; }
- (void)drawRect:(NSRect)d
{
	[( self.fill ?: C_FACE ) set];
	NSRectFill( self.bounds );
	if( self.sunken || self.raised ) Bevel( self.bounds, self.sunken );
}
@end

@interface CSButton : NSButton
@end
@implementation CSButton
- (void)drawRect:(NSRect)d
{
	BOOL down = self.cell.isHighlighted;
	[C_FACE set];
	NSRectFill( self.bounds );
	Bevel( self.bounds, down );
	if( self.window.firstResponder == self && self.keyEquivalent.length )
	{
		[C_DARK set];
		NSFrameRect( NSInsetRect( self.bounds, 1, 1 ));
	}
	NSDictionary *a = @{ NSFontAttributeName: [NSFont systemFontOfSize:13],
		NSForegroundColorAttributeName: self.enabled ? [NSColor whiteColor] : C_DARK };
	NSSize s = [self.title sizeWithAttributes:a];
	NSPoint p = NSMakePoint( 10 + ( down ? 1 : 0 ), ( self.bounds.size.height - s.height ) / 2 - ( down ? 1 : 0 ));
	if( !self.enabled )
		[self.title drawAtPoint:NSMakePoint( p.x + 1, p.y - 1 ) withAttributes:@{ NSFontAttributeName: a[NSFontAttributeName], NSForegroundColorAttributeName: RGB( 0x75806f ) }];
	[self.title drawAtPoint:p withAttributes:a];
}
@end

// radio: a 12px sunken box, a yellow dot when picked; the label turns yellow
@interface CSRadio : NSButton
@end
@implementation CSRadio
- (void)drawRect:(NSRect)d
{
	BOOL on = self.state == NSControlStateValueOn;
	CGFloat cy = self.bounds.size.height / 2;
	NSRect box = NSMakeRect( 0, cy - 6, 12, 12 );
	[C_WELL set];
	NSRectFill( box );
	Bevel( box, YES );
	if( on ) { [C_ACCENT set]; NSRectFill( NSInsetRect( box, 3, 3 )); }
	NSColor *c = !self.enabled ? C_DARK : on ? C_ACCENT : C_TEXT;
	NSDictionary *a = @{ NSFontAttributeName: [NSFont boldSystemFontOfSize:14], NSForegroundColorAttributeName: c };
	NSSize s = [self.title sizeWithAttributes:a];
	[self.title drawAtPoint:NSMakePoint( 20, cy - s.height / 2 ) withAttributes:a];
}
@end

// progress: yellow blocks in a sunken well
@interface CSProgress : NSView
@property double value;
@end
@implementation CSProgress
- (void)drawRect:(NSRect)d
{
	[C_WELL set];
	NSRectFill( self.bounds );
	Bevel( self.bounds, YES );
	[C_ACCENT set];
	CGFloat inner = self.bounds.size.width - 6, end = 3 + inner * self.value;
	for( CGFloat x = 3; x + 8 <= end + 0.5; x += 12 )
		NSRectFill( NSMakeRect( x, 3, 8, self.bounds.size.height - 6 ));
}
@end

static NSTextField *Label( NSString *text, CGFloat size, BOOL bold, NSColor *color, NSRect r )
{
	NSTextField *t = [[NSTextField alloc] initWithFrame:r];
	t.stringValue = text;
	t.bezeled = NO; t.drawsBackground = NO; t.editable = NO; t.selectable = NO;
	t.font = bold ? [NSFont boldSystemFontOfSize:size] : [NSFont systemFontOfSize:size];
	t.textColor = color;
	t.lineBreakMode = NSLineBreakByWordWrapping;
	t.cell.wraps = YES;
	return t;
}

// a Half-Life / CS 1.6 folder: the one with valve and cstrike (or cstrike itself)
static NSString *GameRoot( NSString *dir );
// Steam's Half-Life folder: the usual place, else any of Steam's library folders (a second disk...),
// listed in steamapps/libraryfolders.vdf as "path" "<folder>"
static NSString *SteamHalfLife( void )
{
	NSString *steam = [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/Steam"];
	NSMutableArray *libs = [NSMutableArray arrayWithObject:steam];
	NSString *vdf = [NSString stringWithContentsOfFile:[steam stringByAppendingPathComponent:@"steamapps/libraryfolders.vdf"]
		encoding:NSUTF8StringEncoding error:nil];
	for( NSString *line in [vdf componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]] )
	{
		NSArray *q = [line componentsSeparatedByString:@"\""];
		if( q.count >= 5 && [q[1] caseInsensitiveCompare:@"path"] == NSOrderedSame )
			[libs addObject:[q[3] stringByReplacingOccurrencesOfString:@"\\\\" withString:@"\\"]];
	}
	for( NSString *lib in libs )
	{
		NSString *r = GameRoot( [lib stringByAppendingPathComponent:@"steamapps/common/Half-Life"] );
		if( r ) return r;
	}
	return nil;
}

static NSString *GameRoot( NSString *dir )
{
	NSFileManager *fm = [NSFileManager defaultManager];
	if( !dir ) return nil;
	if( [fm fileExistsAtPath:[dir stringByAppendingPathComponent:@"cstrike/liblist.gam"]] &&
		[fm fileExistsAtPath:[dir stringByAppendingPathComponent:@"valve"]] )
		return dir;
	if( [fm fileExistsAtPath:[dir stringByAppendingPathComponent:@"liblist.gam"]] &&
		[[dir lastPathComponent] caseInsensitiveCompare:@"cstrike"] == NSOrderedSame )
		return GameRoot( [dir stringByDeletingLastPathComponent] );
	// a package unpacked: the folder one level down
	for( NSString *sub in [fm contentsOfDirectoryAtPath:dir error:nil] )
	{
		NSString *p = [dir stringByAppendingPathComponent:sub];
		if( [fm fileExistsAtPath:[p stringByAppendingPathComponent:@"cstrike/liblist.gam"]] &&
			[fm fileExistsAtPath:[p stringByAppendingPathComponent:@"valve"]] )
			return p;
	}
	return nil;
}

// what is never copied from a game folder: other systems' libraries (the Mac ones come with this
// version), the old owner's settings, logs, demos, caches
static BOOL Skip( NSString *rel )
{
	NSString *name = [[rel lastPathComponent] lowercaseString];
	NSString *ext = [name pathExtension];
	if( [name hasPrefix:@"."] ) return YES;
	for( NSString *e in @[ @"dll", @"so", @"dylib", @"exe", @"log", @"dem", @"bak", @"hpk", @"tmp" ] )
		if( [ext isEqualToString:e] ) return YES;
	for( NSString *n in @[ @"config.cfg", @"video.cfg", @"opengl.cfg", @"vfs.cfg", @"autoexec.cfg",
		@"userconfig.cfg", @"tempdecal.wad", @"voice_ban.dt", @"steam_autocloud.vdf",
		@"console_history.txt", @"history_servers.lst", @"downloadurls.lst" ] )
		if( [name isEqualToString:n] ) return YES;
	for( NSString *p in [[rel lowercaseString] pathComponents] )
		if( [p isEqualToString:@"save"] || [p isEqualToString:@"scrshots"] || [p isEqualToString:@"logs"] ||
			[p isEqualToString:@"__macosx"] )
			return YES;
	return NO;
}

static BOOL IsLink( NSString *path )
{
	struct stat st;
	return lstat( path.fileSystemRepresentation, &st ) == 0 && S_ISLNK( st.st_mode );
}

enum { SRC_STEAM, SRC_BUNDLED, SRC_ZIP, SRC_FOLDER, SRC_COUNT };

@interface Setup : NSObject <NSApplicationDelegate, NSWindowDelegate, AVAudioPlayerDelegate>
@end

@implementation Setup
{
	NSWindow *win;
	CSRadio *radio[SRC_COUNT];
	NSTextField *note[SRC_COUNT];
	CSButton *pickZip, *download, *pickFolder, *pickSteam, *install, *quit, *music, *nextSong, *addSteam;
	NSTextField *heading, *status, *track, *steamNote;
	CSProgress *bar;
	NSString *root[SRC_COUNT], *zipPath, *contentURL, *tmpDir;
	AVAudioPlayer *player;
	NSArray<NSString *> *tracks;
	NSInteger lastTrack;
	BOOL useFolder; // the .zip row: a folder was picked last
	BOOL done, busy, muted;
}

- (CSButton *)button:(NSString *)t frame:(NSRect)r action:(SEL)a in:(NSView *)v
{
	CSButton *b = [[CSButton alloc] initWithFrame:r];
	b.title = t; b.bordered = NO; b.target = self; b.action = a;
	[v addSubview:b];
	return b;
}

- (void)applicationDidFinishLaunching:(NSNotification *)n
{
	win = [[NSWindow alloc] initWithContentRect:NSMakeRect( 0, 0, W, H )
		styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable
		backing:NSBackingStoreBuffered defer:NO];
	win.title = @"Counter-Strike Setup";
	win.delegate = self;
	win.releasedWhenClosed = NO;
	if( @available( macOS 10.14, * )) win.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
	[win center];
	Face *v = [[Face alloc] initWithFrame:NSMakeRect( 0, 0, W, H )];
	win.contentView = v;

	// left: the picture in a sunken frame
	Face *frame = [[Face alloc] initWithFrame:NSMakeRect( 16, 186, 268, 268 )];
	frame.sunken = YES; frame.fill = C_WELL;
	[v addSubview:frame];
	NSImage *art = [[NSImage alloc] initWithContentsOfFile:[s_res stringByAppendingPathComponent:@"setup/mac.png"]];
	if( art )
	{
		NSImageView *iv = [[NSImageView alloc] initWithFrame:NSMakeRect( 2, 2, 264, 264 )];
		iv.image = art; iv.imageScaling = NSImageScaleProportionallyUpOrDown;
		[frame addSubview:iv];
	}
	[v addSubview:Label( @"Counter-Strike for Mac", 18, YES, [NSColor whiteColor], NSMakeRect( 16, 146, 268, 26 ))];
	[v addSubview:Label( @"This puts the game files where the game needs them. It takes about a minute. Your settings are never changed.",
		12, NO, C_DIM, NSMakeRect( 16, 78, 268, 64 ))];

	// right: where the game files come from
	Face *panel = [[Face alloc] initWithFrame:NSMakeRect( 298, 60, W - 314, H - 76 )];
	panel.sunken = YES; panel.fill = RGB( 0x434f3b );
	[v addSubview:panel];
	heading = Label( @"Where are your game files?", 16, YES, [NSColor whiteColor], NSMakeRect( 16, H - 116, 420, 24 ));
	[panel addSubview:heading];

	NSString *titles[SRC_COUNT] = { @"Steam on this Mac", @"Included with this download", @"Game files (.zip or folder)", @"Another folder" };
	CGFloat y = H - 150;
	for( int i = 0; i < SRC_COUNT; i++ )
	{
		radio[i] = [[CSRadio alloc] initWithFrame:NSMakeRect( 16, y, 300, 22 )];
		radio[i].title = titles[i]; radio[i].bordered = NO; radio[i].target = self; radio[i].action = @selector(pick:);
		radio[i].tag = i;
		[panel addSubview:radio[i]];
		note[i] = Label( @"", 12, NO, C_DIM, NSMakeRect( 36, y - 34, 296, 34 ));
		[panel addSubview:note[i]];
		y -= 64;
	}
	pickZip = [self button:@"Choose .zip…" frame:NSMakeRect( 340, H - 150 - 128 - 1, 110, 24 ) action:@selector(chooseZip:) in:panel];
	// one row for both: the package (.zip) or a folder (Half-Life / CS 1.6, also one from Windows)
	pickFolder = [self button:@"Choose folder…" frame:NSMakeRect( 340, H - 150 - 128 - 29, 110, 24 ) action:@selector(chooseFolder:) in:panel];
	download = [self button:@"Download" frame:NSMakeRect( 340, H - 150 - 128 - 57, 110, 24 ) action:@selector(downloadPackage:) in:panel];
	pickSteam = [self button:@"Find Steam…" frame:NSMakeRect( 340, H - 150 - 1, 110, 24 ) action:@selector(chooseSteam:) in:panel];

	status = Label( @"", 12, NO, C_TEXT, NSMakeRect( 16, 40, 440, 18 ));
	[panel addSubview:status];
	bar = [[CSProgress alloc] initWithFrame:NSMakeRect( 16, 12, W - 314 - 32, 22 )];
	[panel addSubview:bar];

	// after the copy: Steam's own "Add a Non-Steam Game" window
	addSteam = [self button:@"Add to Steam…" frame:NSMakeRect( 16, H - 210, 130, 26 ) action:@selector(addToSteam:) in:panel];
	steamNote = Label( @"Optional: puts Counter-Strike in your Steam library, so it starts from Steam and shows you as playing. If Steam is open, it closes for a moment and opens again.",
		12, NO, C_DIM, NSMakeRect( 16, H - 290, 440, 70 ));
	[panel addSubview:steamNote];
	addSteam.hidden = steamNote.hidden = YES;

	// bottom row
	music = [self button:@"Music: on" frame:NSMakeRect( 16, 18, 96, 26 ) action:@selector(toggleMusic:) in:v];
	// the whole song name: up to the Quit button (it was cut at the picture's width)
	nextSong = [self button:@"Next ▸" frame:NSMakeRect( 118, 18, 70, 26 ) action:@selector(skipSong:) in:v];
	track = Label( @"", 11, NO, C_DIM, NSMakeRect( 196, 22, W - 16 - 96 - 8 - 110 - 12 - 196, 16 ));
	track.lineBreakMode = NSLineBreakByTruncatingTail; track.cell.wraps = NO;
	[v addSubview:track];
	quit = [self button:@"Quit" frame:NSMakeRect( W - 16 - 96 - 8 - 110, 18, 96, 26 ) action:@selector(quit:) in:v];
	install = [self button:@"Install" frame:NSMakeRect( W - 16 - 110, 18, 110, 26 ) action:@selector(install:) in:v];
	install.keyEquivalent = @"\r";

	// what is there
	NSFileManager *fm = [NSFileManager defaultManager];
	root[SRC_STEAM] = SteamHalfLife();
	note[SRC_STEAM].stringValue = root[SRC_STEAM] ? @"Found. Counter-Strike is installed in Steam. Steam login gets turned on in the game." :
		@"Not found. Install Counter-Strike in Steam, or click Find Steam… if your Steam games are somewhere else.";
	pickSteam.hidden = root[SRC_STEAM] != nil;
	root[SRC_BUNDLED] = GameRoot( [s_res stringByAppendingPathComponent:@"gamefiles"] );
	note[SRC_BUNDLED].stringValue = @"Everything is already inside. Nothing else needed.";
	if( !root[SRC_BUNDLED] )
	{
		radio[SRC_BUNDLED].hidden = note[SRC_BUNDLED].hidden = YES;
		for( NSView *b in @[ radio[SRC_ZIP], note[SRC_ZIP], pickZip, download, pickFolder ] )
			[b setFrameOrigin:NSMakePoint( b.frame.origin.x, b.frame.origin.y + 64 )];
	}
	contentURL = [[[NSString stringWithContentsOfFile:[s_res stringByAppendingPathComponent:@"setup/content_url.txt"]
		encoding:NSUTF8StringEncoding error:nil] componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]] firstObject];
	contentURL = [contentURL stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
	if( ![contentURL hasPrefix:@"http"] ) contentURL = nil;
	download.hidden = contentURL == nil;
	// the package already downloaded? (Downloads, or next to the installer)
	for( NSString *dir in @[ [NSHomeDirectory() stringByAppendingPathComponent:@"Downloads"], @"/Volumes/Counter-Strike" ] )
		for( NSString *f in [fm contentsOfDirectoryAtPath:dir error:nil] )
			if( !zipPath && [f.lowercaseString hasPrefix:@"counter-strike-game-files"] && [f.pathExtension.lowercaseString isEqualToString:@"zip"] )
				zipPath = [dir stringByAppendingPathComponent:f];
	[self showZip];
	radio[SRC_FOLDER].hidden = note[SRC_FOLDER].hidden = YES; // part of the .zip row

	int first = root[SRC_BUNDLED] ? SRC_BUNDLED : root[SRC_STEAM] ? SRC_STEAM : SRC_ZIP;
	radio[first].state = NSControlStateValueOn;
	[self pick:nil];

	[win makeKeyAndOrderFront:nil];
	[NSApp activateIgnoringOtherApps:YES];
	[self startMusic];
	// testing: CS16_SETUP_ZIP=<file> picks that package
	if( getenv( "CS16_SETUP_ZIP" ))
	{
		zipPath = [NSString stringWithUTF8String:getenv( "CS16_SETUP_ZIP" )];
		[self showZip];
		[self pick:radio[SRC_ZIP]];
	}
	if( getenv( "CS16_SETUP_TEST" ))
		dispatch_after( dispatch_time( DISPATCH_TIME_NOW, 4 * NSEC_PER_SEC ), dispatch_get_main_queue(), ^{ [self install:nil]; });
}

- (void)showZip
{
	note[SRC_ZIP].stringValue = useFolder && root[SRC_FOLDER] ? [NSString stringWithFormat:@"Ready: %@ (folder)", root[SRC_FOLDER].lastPathComponent] :
		!useFolder && zipPath ? [NSString stringWithFormat:@"Ready: %@", zipPath.lastPathComponent] :
		contentURL ? @"The game files package (Download), or a Half-Life / CS 1.6 folder, also one from Windows." :
		@"The game files package (.zip), or a Half-Life / CS 1.6 folder, also one from Windows.";
}

- (int)selected
{
	for( int i = 0; i < SRC_COUNT; i++ )
		if( radio[i].state == NSControlStateValueOn )
			return i == SRC_ZIP && useFolder ? SRC_FOLDER : i;
	return SRC_ZIP;
}

- (BOOL)ready
{
	int s = [self selected];
	return s == SRC_ZIP ? zipPath != nil : root[s] != nil;
}

- (void)pick:(id)sender
{
	if( busy || done ) return;
	if( sender )
		for( int i = 0; i < SRC_COUNT; i++ ) radio[i].state = ( i == [sender tag] ) ? NSControlStateValueOn : NSControlStateValueOff;
	for( int i = 0; i < SRC_COUNT; i++ ) radio[i].needsDisplay = YES;
	install.enabled = [self ready];
	install.needsDisplay = YES;
	status.stringValue = [self ready] ? @"Ready. Click Install." : @"Pick where your game files are.";
}

- (void)chooseZip:(id)sender
{
	NSOpenPanel *p = [NSOpenPanel openPanel];
	p.canChooseFiles = YES; p.canChooseDirectories = NO;
	p.allowedFileTypes = @[ @"zip" ];
	p.message = @"Pick the Counter-Strike game files package (.zip)";
	if( [p runModal] != NSModalResponseOK ) return;
	zipPath = p.URL.path;
	useFolder = NO;
	[self showZip];
	[self pick:radio[SRC_ZIP]];
}

- (void)downloadPackage:(id)sender
{
	if( contentURL ) [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:contentURL]];
	[self pick:radio[SRC_ZIP]];
}

- (void)chooseSteam:(id)sender
{
	NSOpenPanel *p = [NSOpenPanel openPanel];
	p.canChooseDirectories = YES; p.canChooseFiles = NO;
	p.message = @"Pick Steam's Half-Life folder (steamapps/common/Half-Life), or the Steam library folder it is in";
	if( [p runModal] != NSModalResponseOK ) return;
	NSString *r = GameRoot( p.URL.path );
	if( !r ) r = GameRoot( [p.URL.path stringByAppendingPathComponent:@"steamapps/common/Half-Life"] );
	if( !r ) r = GameRoot( [p.URL.path stringByAppendingPathComponent:@"common/Half-Life"] );
	root[SRC_STEAM] = r;
	note[SRC_STEAM].stringValue = r ? [NSString stringWithFormat:@"Ready: %@. Steam login gets turned on in the game.", r.lastPathComponent] :
		@"No Counter-Strike there. Pick the Half-Life folder (it has \"cstrike\" and \"valve\" in it).";
	[self pick:radio[SRC_STEAM]];
}

- (void)chooseFolder:(id)sender
{
	NSOpenPanel *p = [NSOpenPanel openPanel];
	p.canChooseDirectories = YES; p.canChooseFiles = NO;
	p.message = @"Pick the Half-Life (or Counter-Strike 1.6) folder: the one with \"cstrike\" and \"valve\" in it";
	if( [p runModal] != NSModalResponseOK ) return;
	root[SRC_FOLDER] = GameRoot( p.URL.path );
	useFolder = root[SRC_FOLDER] != nil;
	[self showZip];
	if( !root[SRC_FOLDER] ) note[SRC_ZIP].stringValue = @"That folder has no Counter-Strike in it (it needs \"cstrike\" and \"valve\").";
	[self pick:radio[SRC_ZIP]];
}

// --- Add to Steam: an entry in Steam's own list of non-Steam games (userdata/<account>/config/
// shortcuts.vdf, binary KeyValues). Steam rewrites that file from memory, so it is closed for the
// change and opened again. steam://AddNonSteamGame doesn't work in Steam for Mac.

// one binary KeyValues map: the highest numeric key, and whether an entry runs this app
static BOOL VdfScan( const uint8_t *p, size_t n, size_t *o, int depth, int *maxKey, BOOL *found, NSString *exe )
{
	while( *o < n )
	{
		uint8_t t = p[(*o)++];
		if( t == 0x08 ) return YES;
		const char *key = (const char *)p + *o;
		size_t kl = strnlen( key, n - *o );
		if( *o + kl >= n ) return NO;
		*o += kl + 1;
		if( depth == 1 && t == 0 ) { char *e; long k = strtol( key, &e, 10 ); if( !*e && k > *maxKey ) *maxKey = (int)k; }
		if( t == 0 ) { if( !VdfScan( p, n, o, depth + 1, maxKey, found, exe )) return NO; }
		else if( t == 1 )
		{
			const char *v = (const char *)p + *o;
			size_t vl = strnlen( v, n - *o );
			if( *o + vl >= n ) return NO;
			if( !strcasecmp( key, "exe" ) && strstr( v, exe.UTF8String )) *found = YES;
			*o += vl + 1;
		}
		else if( t == 2 ) *o += 4;
		else if( t == 7 ) *o += 8;
		else return NO;
	}
	return NO;
}

static void VdfStr( NSMutableData *d, const char *k, const char *v ) { uint8_t t = 1; [d appendBytes:&t length:1]; [d appendBytes:k length:strlen( k ) + 1]; [d appendBytes:v length:strlen( v ) + 1]; }
static void VdfInt( NSMutableData *d, const char *k, uint32_t v ) { uint8_t t = 2; [d appendBytes:&t length:1]; [d appendBytes:k length:strlen( k ) + 1]; [d appendBytes:&v length:4]; }

static uint32_t Crc32( const char *s )
{
	uint32_t c = 0xffffffff;
	for( ; *s; s++ ) { c ^= (uint8_t)*s; for( int k = 0; k < 8; k++ ) c = ( c >> 1 ) ^ ( 0xedb88320 & -( c & 1 )); }
	return ~c;
}

// adds the entry to every Steam account on this Mac; returns an error text or nil
static NSString *AddShortcut( NSString *appPath, int *added )
{
	NSFileManager *fm = [NSFileManager defaultManager];
	NSString *userdata = [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/Steam/userdata"];
	if( getenv( "CS16_STEAM_USERDATA" )) userdata = [NSString stringWithUTF8String:getenv( "CS16_STEAM_USERDATA" )]; // testing
	NSString *exe = [NSString stringWithFormat:@"\"%@\"", appPath];
	NSString *dir = [NSString stringWithFormat:@"\"%@/\"", [appPath stringByDeletingLastPathComponent]];
	*added = 0;
	int accounts = 0;
	for( NSString *acc in [fm contentsOfDirectoryAtPath:userdata error:nil] )
	{
		NSString *cfg = [[userdata stringByAppendingPathComponent:acc] stringByAppendingPathComponent:@"config"];
		BOOL isDir = NO;
		if( ![fm fileExistsAtPath:cfg isDirectory:&isDir] || !isDir ) continue;
		accounts++;
		NSString *file = [cfg stringByAppendingPathComponent:@"shortcuts.vdf"];
		NSData *old = [NSData dataWithContentsOfFile:file];
		static const uint8_t empty[] = { 0, 's','h','o','r','t','c','u','t','s', 0, 8, 8 };
		if( !old.length ) old = [NSData dataWithBytes:empty length:sizeof( empty )];
		const uint8_t *p = old.bytes;
		size_t o = 0;
		int maxKey = -1;
		BOOL found = NO;
		if( old.length < 13 || p[old.length - 1] != 8 || p[old.length - 2] != 8 || !VdfScan( p, old.length, &o, 0, &maxKey, &found, appPath ))
			return @"Steam's list of non-Steam games looks unusual here: add Counter-Strike in Steam by hand (Games > Add a Non-Steam Game).";
		if( found ) continue;
		[fm copyItemAtPath:file toPath:[file stringByAppendingString:@".before-cs16"] error:nil];
		NSMutableData *d = [NSMutableData dataWithBytes:p length:old.length - 2]; // the two map ends come back after
		char key[16]; snprintf( key, sizeof( key ), "%d", maxKey + 1 );
		uint8_t t = 0; [d appendBytes:&t length:1]; [d appendBytes:key length:strlen( key ) + 1];
		NSString *idsrc = [exe stringByAppendingString:@"Counter-Strike"];
		VdfInt( d, "appid", Crc32( idsrc.UTF8String ) | 0x80000000 );
		VdfStr( d, "AppName", "Counter-Strike" );
		VdfStr( d, "Exe", exe.UTF8String );
		VdfStr( d, "StartDir", dir.UTF8String );
		VdfStr( d, "icon", "" );
		VdfStr( d, "ShortcutPath", "" );
		VdfStr( d, "LaunchOptions", "" );
		VdfInt( d, "IsHidden", 0 ); VdfInt( d, "AllowDesktopConfig", 1 ); VdfInt( d, "AllowOverlay", 1 );
		VdfInt( d, "OpenVR", 0 ); VdfInt( d, "Devkit", 0 ); VdfStr( d, "DevkitGameID", "" );
		VdfInt( d, "DevkitOverrideAppID", 0 ); VdfInt( d, "LastPlayTime", 0 ); VdfStr( d, "FlatpakAppID", "" );
		t = 0; [d appendBytes:&t length:1]; [d appendBytes:"tags" length:5];
		uint8_t end[] = { 8, 8, 8, 8 }; // tags, this entry, shortcuts, the file
		[d appendBytes:end length:4];
		if( ![d writeToFile:file atomically:YES] ) return @"Couldn't write Steam's list of non-Steam games.";
		( *added )++;
	}
	if( !accounts ) return @"No Steam account on this Mac yet: log in to Steam once, then try again.";
	return nil;
}

- (void)addToSteam:(id)sender
{
	NSString *app = [[s_res stringByDeletingLastPathComponent] stringByDeletingLastPathComponent];
	NSArray *running = [NSRunningApplication runningApplicationsWithBundleIdentifier:@"com.valvesoftware.steam"];
	if( running.count )
	{
		NSAlert *a = [NSAlert new];
		a.messageText = @"Steam will close for a moment";
		a.informativeText = @"Steam only takes a new game in its list while it is closed. It opens again right after.";
		[a addButtonWithTitle:@"Add to Steam"];
		[a addButtonWithTitle:@"Cancel"];
		if( [a runModal] != NSAlertFirstButtonReturn ) return;
	}
	addSteam.enabled = NO; addSteam.needsDisplay = YES;
	steamNote.stringValue = running.count ? @"Closing Steam…" : @"Adding…";
	dispatch_async( dispatch_get_global_queue( QOS_CLASS_USER_INITIATED, 0 ), ^{
		NSString *err = nil;
		if( running.count )
		{
			for( NSRunningApplication *r in running ) [r terminate];
			for( int i = 0; i < 300 && [NSRunningApplication runningApplicationsWithBundleIdentifier:@"com.valvesoftware.steam"].count; i++ )
				usleep( 100000 );
			if( [NSRunningApplication runningApplicationsWithBundleIdentifier:@"com.valvesoftware.steam"].count )
				err = @"Steam didn't close. Quit Steam yourself (Steam > Quit Steam), then click Add to Steam again.";
			else usleep( 1500000 ); // Steam writes its files while it closes
		}
		int added = 0;
		if( !err ) err = AddShortcut( app, &added );
		if( running.count && ![err hasPrefix:@"Steam didn't"] )
			// by bundle id: the Mac Steam only, never a CrossOver (Windows) "Steam" app of the same name
			[[NSWorkspace sharedWorkspace] launchAppWithBundleIdentifier:@"com.valvesoftware.steam" options:NSWorkspaceLaunchDefault
				additionalEventParamDescriptor:nil launchIdentifier:NULL];
		dispatch_async( dispatch_get_main_queue(), ^{
			self->addSteam.enabled = err != nil; self->addSteam.needsDisplay = YES;
			self->steamNote.stringValue = err ? err : added ? @"Added! Counter-Strike is in your Steam library now (under Non-Steam)." :
				@"Counter-Strike is already in your Steam library.";
		});
	});
}

- (void)setControlsEnabled:(BOOL)on
{
	for( int i = 0; i < SRC_COUNT; i++ ) radio[i].enabled = on;
	for( NSButton *b in @[ pickZip, download, pickFolder, install ] ) b.enabled = on;
	for( NSView *b in @[ pickZip, download, pickFolder, install, radio[0], radio[1], radio[2], radio[3] ] ) b.needsDisplay = YES;
}

- (void)install:(id)sender
{
	if( done ) { [self finish:0]; return; }
	if( busy || ![self ready] ) return;
	busy = YES;
	[self setControlsEnabled:NO];
	int s = [self selected];
	NSString *zip = s == SRC_ZIP ? zipPath : nil, *src = root[s];
	NSString *overlay = [s_res stringByAppendingPathComponent:@"overlay"];
	dispatch_async( dispatch_get_global_queue( QOS_CLASS_USER_INITIATED, 0 ), ^{
		NSString *from = src, *err = nil;
		if( zip )
		{
			[self setStatus:@"Unpacking the package…" progress:0];
			from = [self unzip:zip error:&err];
		}
		if( !err ) err = [self copyFrom:from overlay:overlay];
		if( self->tmpDir ) [[NSFileManager defaultManager] removeItemAtPath:self->tmpDir error:nil];
		dispatch_async( dispatch_get_main_queue(), ^{
			self->busy = NO;
			if( err )
			{
				self->status.stringValue = err;
				[self setControlsEnabled:YES];
				[self pick:nil];
				return;
			}
			self->done = YES;
			self->bar.value = 1; self->bar.needsDisplay = YES;
			self->heading.stringValue = @"Done! Counter-Strike is ready.";
			for( int i = 0; i < SRC_COUNT; i++ ) { self->radio[i].hidden = YES; self->note[i].hidden = YES; }
			for( NSView *b in @[ self->pickZip, self->download, self->pickFolder, self->pickSteam ] ) b.hidden = YES;
			// the game files came from Steam: the game logs in with Steam (Options > Custom "Steam
			// login"); the launcher passes it to the game's first start, once
			if( s == SRC_STEAM )
				[@"1\n" writeToFile:[s_base stringByAppendingPathComponent:@".steam_login_once"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
			self->addSteam.hidden = self->steamNote.hidden = NO;
			self->status.stringValue = @"Click Play to start. Next time just open Counter-Strike.";
			self->install.title = @"Play";
			self->install.enabled = YES; self->install.needsDisplay = YES;
			self->quit.title = @"Close"; self->quit.needsDisplay = YES;
		});
	});
}

- (NSString *)unzip:(NSString *)zip error:(NSString **)err
{
	tmpDir = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"cs16-package-%d", getpid()]];
	[[NSFileManager defaultManager] removeItemAtPath:tmpDir error:nil];
	NSTask *t = [NSTask new];
	t.launchPath = @"/usr/bin/ditto";
	t.arguments = @[ @"-x", @"-k", zip, tmpDir ];
	[t launch];
	[t waitUntilExit];
	NSString *r = t.terminationStatus == 0 ? GameRoot( tmpDir ) : nil;
	if( !r ) *err = @"That .zip isn't the Counter-Strike game files package (or it's damaged). Download it again.";
	return r;
}

- (void)setStatus:(NSString *)s progress:(double)p
{
	dispatch_async( dispatch_get_main_queue(), ^{
		self->status.stringValue = s;
		self->bar.value = p; self->bar.needsDisplay = YES;
	});
}

- (NSString *)copyFrom:(NSString *)src overlay:(NSString *)overlay
{
	NSFileManager *fm = [NSFileManager defaultManager];
	NSMutableArray *from = [NSMutableArray array], *to = [NSMutableArray array];
	NSMutableArray<NSNumber *> *sizes = [NSMutableArray array];
	unsigned long long total = 0;

	// game content, then this version's own files (always on top)
	NSArray *jobs = @[ @[ src, @[ @"valve", @"cstrike", @"cstrike_hd" ], @NO ], @[ overlay, @[ @"" ], @YES ] ];
	for( NSArray *job in jobs )
	{
		NSString *rootDir = job[0];
		BOOL all = [job[2] boolValue];
		for( NSString *top in job[1] )
		{
			NSString *dir = top.length ? [rootDir stringByAppendingPathComponent:top] : rootDir;
			BOOL isDir = NO;
			if( ![fm fileExistsAtPath:dir isDirectory:&isDir] || !isDir ) continue;
			if( top.length && IsLink( [s_base stringByAppendingPathComponent:top] )) continue;
			NSDirectoryEnumerator *e = [fm enumeratorAtPath:dir];
			for( NSString *rel in e )
			{
				NSDictionary *a = e.fileAttributes;
				if( ![a[NSFileType] isEqualToString:NSFileTypeRegular] ) continue;
				NSString *relTop = top.length ? [top stringByAppendingPathComponent:rel] : rel;
				if( !all && Skip( relTop )) continue;
				if( all && [[rel lastPathComponent] hasPrefix:@"."] ) continue;
				NSString *dst = [s_base stringByAppendingPathComponent:relTop];
				NSDictionary *d = [fm attributesOfItemAtPath:dst error:nil];
				// the same file already there (a repeated setup is quick); this version's files always
				if( !all && d && [d fileSize] == [a fileSize] && [[d fileModificationDate] compare:[a fileModificationDate]] != NSOrderedAscending )
					continue;
				if( all && d && [d fileSize] == [a fileSize] && [fm contentsEqualAtPath:dst andPath:[dir stringByAppendingPathComponent:rel]] )
					continue;
				[from addObject:[dir stringByAppendingPathComponent:rel]];
				[to addObject:dst];
				[sizes addObject:@([a fileSize])];
				total += [a fileSize];
			}
		}
	}

	unsigned long long copied = 0;
	NSDate *last = [NSDate distantPast];
	for( NSUInteger i = 0; i < from.count; i++ )
	{
		NSString *dst = to[i];
		NSError *error = nil;
		[fm createDirectoryAtPath:[dst stringByDeletingLastPathComponent] withIntermediateDirectories:YES attributes:nil error:nil];
		NSString *tmp = [dst stringByAppendingString:@".part"];
		[fm removeItemAtPath:tmp error:nil];
		if( ![fm copyItemAtPath:from[i] toPath:tmp error:&error] )
			return [NSString stringWithFormat:@"Couldn't copy %@: %@", [from[i] lastPathComponent], error.localizedDescription];
		// renamed over the old one: never a half-written file
		if( rename( tmp.fileSystemRepresentation, dst.fileSystemRepresentation ) != 0 )
			return [NSString stringWithFormat:@"Couldn't write %@", dst];
		copied += sizes[i].unsignedLongLongValue;
		if( -[last timeIntervalSinceNow] > 0.05 || i + 1 == from.count )
		{
			last = [NSDate date];
			[self setStatus:[NSString stringWithFormat:@"Copying… %llu of %llu MB", copied >> 20, total >> 20]
				progress:total ? (double)copied / total : 1];
		}
	}

	if( ![fm fileExistsAtPath:[s_base stringByAppendingPathComponent:@"cstrike/liblist.gam"]] )
		return @"Some game files are missing (no cstrike/liblist.gam). Pick another place.";
	[[NSString stringWithFormat:@"1\n%@\n", src] writeToFile:[s_base stringByAppendingPathComponent:@".setup_done"]
		atomically:YES encoding:NSUTF8StringEncoding error:nil];
	return nil;
}

// --- music: a random track, then another one
- (void)startMusic
{
	NSString *dir = [s_res stringByAppendingPathComponent:@"music"];
	NSMutableArray *list = [NSMutableArray array];
	for( NSString *f in [[NSFileManager defaultManager] contentsOfDirectoryAtPath:dir error:nil] )
		if( [@[ @"m4a", @"mp3", @"aac", @"wav", @"aiff", @"caf" ] containsObject:[[f pathExtension] lowercaseString]] )
			[list addObject:[dir stringByAppendingPathComponent:f]];
	tracks = list;
	lastTrack = -1;
	music.hidden = nextSong.hidden = tracks.count == 0;
	[self nextTrack];
}

- (void)nextTrack
{
	if( !tracks.count || muted ) return;
	// shuffled without repeats, across starts too: a random track not heard yet (the names heard
	// are kept in the setup's preferences); once every track has played, a new round starts, but
	// never with the track that just played
	NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
	NSMutableArray *heard = [[ud stringArrayForKey:@"MusicHeard"] mutableCopy] ?: [NSMutableArray array];
	NSString *last = [ud stringForKey:@"MusicLast"];
	NSMutableArray<NSNumber *> *left = [NSMutableArray array];
	for( NSUInteger k = 0; k < tracks.count; k++ )
		if( ![heard containsObject:[tracks[k] lastPathComponent]] ) [left addObject:@( k )];
	if( !left.count )
	{
		[heard removeAllObjects];
		for( NSUInteger k = 0; k < tracks.count; k++ )
			if( tracks.count < 2 || ![[tracks[k] lastPathComponent] isEqualToString:last] ) [left addObject:@( k )];
	}
	NSInteger i = left[arc4random_uniform( (uint32_t)left.count )].integerValue;
	lastTrack = i;
	[heard addObject:[tracks[i] lastPathComponent]];
	[ud setObject:heard forKey:@"MusicHeard"];
	[ud setObject:[tracks[i] lastPathComponent] forKey:@"MusicLast"];
	[ud synchronize];
	player = [[AVAudioPlayer alloc] initWithContentsOfURL:[NSURL fileURLWithPath:tracks[i]] error:nil];
	player.delegate = self;
	player.volume = 0.6f;
	[player play];
	track.stringValue = [@"♫ " stringByAppendingString:[[tracks[i] lastPathComponent] stringByDeletingPathExtension]];
}

- (void)audioPlayerDidFinishPlaying:(AVAudioPlayer *)p successfully:(BOOL)ok { [self nextTrack]; }

- (void)skipSong:(id)sender
{
	[player stop];
	player = nil;
	if( muted ) [self toggleMusic:nil]; // Next while off: music on again, with the next song
	else [self nextTrack];
}

- (void)toggleMusic:(id)sender
{
	muted = !muted;
	music.title = muted ? @"Music: off" : @"Music: on";
	music.needsDisplay = YES;
	if( muted ) [player pause];
	else if( player ) [player play];
	else [self nextTrack];
}

- (void)quit:(id)sender { [self finish:done ? 0 : 1]; }
- (BOOL)windowShouldClose:(NSWindow *)w { if( busy ) return NO; [self finish:done ? 0 : 1]; return YES; }
- (void)finish:(int)code
{
	if( busy ) return;
	[player stop];
	exit( code );
}
// Cmd+Q: like Quit (not "play": the game would start without its files)
- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)app
{
	if( !busy ) [self finish:done ? 0 : 1];
	return NSTerminateCancel;
}
@end

/* "--permissions": run by the launcher before every start. The Mac's permission questions came up in the
   middle of a full screen game (the microphone one when voice chat starts on a server, the local network
   one in the LAN tab) where they hid behind the game. Asked here, on the desktop, before the game opens;
   once answered nothing shows and this returns at once */
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>

static void AskMicrophone( void )
{
	if( @available( macOS 10.14, * ))
	{
		if( [AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeAudio] != AVAuthorizationStatusNotDetermined )
			return;
		dispatch_semaphore_t done = dispatch_semaphore_create( 0 );
		[AVCaptureDevice requestAccessForMediaType:AVMediaTypeAudio completionHandler:^( BOOL granted ) {
			dispatch_semaphore_signal( done );
		}];
		dispatch_semaphore_wait( done, dispatch_time( DISPATCH_TIME_NOW, 300 * NSEC_PER_SEC ));
	}
}

/* local network: no way to ask the state, so once (a marker file): a LAN-search packet like the game's
   LAN tab brings up the question; sending works as soon as it is allowed. Waits for the answer (max 60 s) */
static void AskLocalNetwork( void )
{
	NSString *marker = [s_base stringByAppendingPathComponent:@".lan_permission_asked"];
	if( [[NSFileManager defaultManager] fileExistsAtPath:marker] )
		return;
	int s = socket( AF_INET, SOCK_DGRAM, 0 );
	if( s < 0 )
		return;
	int on = 1;
	setsockopt( s, SOL_SOCKET, SO_BROADCAST, &on, sizeof( on ));
	struct sockaddr_in to = { 0 };
	to.sin_family = AF_INET;
	to.sin_port = htons( 27015 );
	to.sin_addr.s_addr = htonl( INADDR_BROADCAST );
	static const char query[] = "\xff\xff\xff\xffTSource Engine Query";
	for( int i = 0; i < 120; i++ )
	{
		if( sendto( s, query, sizeof( query ), 0, (struct sockaddr *)&to, sizeof( to )) > 0 )
			break;
		usleep( 500000 );
	}
	close( s );
	[[NSData data] writeToFile:marker atomically:YES];
}

int main( int argc, const char **argv )
{
	@autoreleasepool
	{
		if( argc > 1 && !strcmp( argv[1], "--permissions" ))
		{
			const char *b = getenv( "XASH3D_BASEDIR" );
			s_base = b ? [NSString stringWithUTF8String:b] :
				[NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/Xash3D"];
			AskMicrophone();
			AskLocalNetwork();
			return 0;
		}

		NSString *exe = [[NSString stringWithUTF8String:argv[0]] stringByResolvingSymlinksInPath];
		if( ![exe isAbsolutePath] )
			exe = [[[NSFileManager defaultManager] currentDirectoryPath] stringByAppendingPathComponent:exe];
		s_res = [[[exe stringByDeletingLastPathComponent] stringByDeletingLastPathComponent] stringByAppendingPathComponent:@"Resources"];
		const char *base = getenv( "XASH3D_BASEDIR" );
		s_base = base ? [NSString stringWithUTF8String:base] :
			[NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/Xash3D"];
		[[NSFileManager defaultManager] createDirectoryAtPath:s_base withIntermediateDirectories:YES attributes:nil error:nil];

		if( getenv( "CS16_TEST_SHORTCUT" ))
		{
			int n1 = 0, n2 = 0;
			NSString *e1 = AddShortcut( @"/Applications/Counter-Strike.app", &n1 ), *e2 = AddShortcut( @"/Applications/Counter-Strike.app", &n2 );
			printf( "added %d then %d (%s / %s)\n", n1, n2, e1 ? e1.UTF8String : "ok", e2 ? e2.UTF8String : "ok" );
			return 0;
		}
		NSApplication *app = [NSApplication sharedApplication];
		app.activationPolicy = NSApplicationActivationPolicyRegular;
		NSMenu *bar = [NSMenu new], *appMenu = [NSMenu new];
		NSMenuItem *item = [NSMenuItem new];
		[appMenu addItemWithTitle:@"Quit Setup" action:@selector(terminate:) keyEquivalent:@"q"];
		item.submenu = appMenu;
		[bar addItem:item];
		app.mainMenu = bar;
		Setup *s = [Setup new];
		app.delegate = s;
		[app run];
	}
	return 1;
}
