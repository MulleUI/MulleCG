#define _GNU_SOURCE

#import "import-private.h"

#include <GL/gl.h>
#include <GL/glext.h>
#include <unistd.h>

// mulle-sde run -t 90 msaa-offscreen-leak [frames [mode]]
// mode 0: MSAA offscreen, 1: single-sample offscreen, 2: window only.
// The window displays the actual resolved image, not a second copy of the scene.

static NSUInteger   frame;
static NSUInteger   frameLimit = 600;
static int          mode;
static GLuint       previousRenderTexture;
static NSUInteger   checkedRenderTextures;
static NSUInteger   deletedRenderTextures;
static GLuint       previousResolvedTexture;
static GLuint       olderResolvedTexture;
static NSUInteger   checkedResolvedTextures;
static NSUInteger   deletedResolvedTextures;
static size_t       initialRSS;
static size_t       warmRSS;
static NSUInteger   pixelFailures;
static int          exitStatus;


static size_t   residentBytes( void)
{
   FILE   *file;
   long   resident;
   long   size;

   resident = 0;
   file     = fopen( "/proc/self/statm", "r");
   if( file)
   {
      if( fscanf( file, "%ld %ld", &size, &resident) != 2)
         resident = 0;
      fclose( file);
   }
   return( (size_t) resident * (size_t) sysconf( _SC_PAGESIZE));
}


@interface FramebufferProbeContext : CGContext
@end

@implementation FramebufferProbeContext

- (CGFramebuffer *) framebufferWithSize:(CGPixelSize) size
                           textureFlags:(NSUInteger) flags
                         nameUTF8String:(char *) nameUTF8String
{
   // beginRender has drained deferred GPU deletions, but has not allocated
   // this frame's render target yet. Check before GL can reuse its old name.
   if( previousRenderTexture)
   {
      ++checkedRenderTextures;
      if( ! glIsTexture( previousRenderTexture))
         ++deletedRenderTextures;
   }
   // The most recent resolved target is still in the scratch slot. Its
   // predecessor was displaced last frame and should now have been deleted.
   if( mode == 0 && olderResolvedTexture)
   {
      ++checkedResolvedTextures;
      if( ! glIsTexture( olderResolvedTexture))
         ++deletedResolvedTextures;
   }
   return( [super framebufferWithSize:size
                         textureFlags:flags
                       nameUTF8String:nameUTF8String]);
}

@end


@interface FramebufferProbeWindow : GLFWOSWindow <UIOSWindow>
@property( retain) CGContext   *context;
@end

@implementation FramebufferProbeWindow
+ (UIGraphicsBackend) defaultBackend
{
   return( UIGraphicsBackendGL3_2);
}
@end


static void   text( CGContext *context, char *s, CGFloat y, CGFloat size)
{
   [context useFont:[context fontWithNameUTF8String:"sans"]];
   CGContextFontSize( context, size);
   CGContextCombinedTextAlignment( context, CGTextAlignLeft | CGTextAlignMiddle);
   CGContextTextColor( context, CGColorMakeWithHexColor( 0xFFFFFFFF));
   CGContextText( context, CGPointMake( 30, y), s, (size_t) -1);
}


static void   scene( CGContext *context, CGRect canvas)
{
   CGFloat   x;

   // MSAA = green, single-sample = orange. Clear stencil as well as color.
   [context clearFramebufferWithHexColor:mode == 0 ? 0x208040FF : 0xC06020FF];
   x = 30 + (frame * 7) % (NSUInteger) (canvas.size.width - 100);
   CGContextBeginPath( context);
   CGContextRect( context, CGRectMake( x, 170, 60, 60));
   CGContextFillColor( context, CGColorMakeWithHexColor( 0xFFFF40FF));
   CGContextFill( context);
   text( context, mode == 0 ? "MSAA source (green)" : "Single-sample source (orange)", 130, 28);
   text( context, MulleObjC_asprintf( "OFFSCREEN frame %tu", frame), 280, 48);
}


static void   snapshot( CGPixelSize size)
{
   FILE            *file;
   size_t          length;
   unsigned char   *pixels;

   length = (size_t) size.width * size.height * 3;
   mulle_alloca_do( pixels, unsigned char, length)
   {
      glPixelStorei( GL_PACK_ALIGNMENT, 1);
      glReadPixels( 0, 0, size.width, size.height, GL_RGB, GL_UNSIGNED_BYTE, pixels);
      file = fopen( "/tmp/msaa-framebuffer.ppm", "wb");
      if( file)
      {
         fprintf( file, "P6\n%u %u\n255\n", (unsigned) size.width, (unsigned) size.height);
         fwrite( pixels, 1, length, file);
         fclose( file);
      }
      glPixelStorei( GL_PACK_ALIGNMENT, 4);
   }
}


static UIWindowDisplayBits   display( id <UIOSWindow> windowObject)
{
   CGRect                        canvas;
   CGContext                     *context;
   CGFrameInfo                   info;
   struct CGContextFramebuffer   bound;
   GLint                         fbo;
   GLuint                        glTexture;
   CGFramebuffer                 *layer;
   GLint                         layerFBO;
   GLuint                        layerTexture;
   CGTextureID                   nvgTexture;
   unsigned char                 pixel[ 4];
   CGPixelSize                   size;
   GLint                         samples;
   size_t                        rss;
   FramebufferProbeWindow        *window;

   window        = (FramebufferProbeWindow *) windowObject;
   context       = [window context];
   canvas.origin = CGPointZero;
   canvas.size   = [window os_windowSize];
   size          = [window os_framebufferSize];
   info          = CGFrameInfoSFMake( canvas, size, 1.0);
   layer         = nil;
   layerFBO      = 0;
   layerTexture  = 0;
   nvgTexture    = 0;
   glTexture     = 0;

   // GLFW activates the OS context around this callback.
   [context setRendersOffScreen:mode != 2];
   [context beginRender:&info];
   glGetIntegerv( GL_FRAMEBUFFER_BINDING, &fbo);
   glGetIntegerv( GL_SAMPLES, &samples);
   if( mode != 2)
   {
      bound      = [context currentFramebuffer];
      nvgTexture = [(CGFramebuffer *) bound.handle textureID];
      glTexture  = (GLuint) (uintptr_t) [context gpuTextureForTextureID:nvgTexture];
   }
   scene( context, canvas);
   [context endRender];

   if( mode != 2)
   {
      layer = [context repossessDrawnFramebuffer];
      assert( layer);
      layerTexture = (GLuint) (uintptr_t) [context gpuTextureForTextureID:[layer textureID]];

      // Paint the actual resolved image over a magenta window background.
      // Its magenta border identifies the presentation buffer unambiguously.
      [context setRendersOffScreen:NO];
      [context beginRender:&info];
      [context clearFramebufferWithHexColor:0x802060FF];
      [layer drawRect:CGRectInset( canvas, 12, 12) options:NULL context:context];
   }
   else
      [context beginRender:&info];

   text( context, MulleObjC_asprintf( "frame %tu | source FBO %d | NVG %td | GL texture %u | samples %d",
                                     frame, fbo, (intptr_t) nvgTexture, glTexture, samples), 35, 21);
   text( context, MulleObjC_asprintf( "resolved NVG %td | GL texture %u | deleted source textures %tu/%tu",
                                     layer ? (intptr_t) [layer textureID] : 0,
                                     layerTexture, deletedRenderTextures, checkedRenderTextures), 70, 21);

   [context flushRender];
   glGetIntegerv( GL_FRAMEBUFFER_BINDING, &layerFBO);
   glReadPixels( size.width / 2, size.height / 2, 1, 1, GL_RGBA, GL_UNSIGNED_BYTE, pixel);
   if( (mode == 0 && (pixel[ 0] != 32 || pixel[ 1] != 128 || pixel[ 2] != 64)) ||
       (mode != 0 && (pixel[ 0] != 192 || pixel[ 1] != 96 || pixel[ 2] != 32)))
      ++pixelFailures;
   if( frame == 10)
      snapshot( size);
   [context endRender];

   if( layer)
      [context recycleRenderedFramebuffer:layer];

   previousRenderTexture = glTexture;
   olderResolvedTexture  = previousResolvedTexture;
   previousResolvedTexture = layerTexture;
   rss = residentBytes();
   if( frame == 0)
      initialRSS = rss;
   if( frame == 60)
      warmRSS = rss;
   if( frame < 5 || frame % 60 == 0)
      fprintf( stderr, "frame=%tu source={FBO=%d NVG=%td GL=%u samples=%d} resolvedGL=%u windowFBO=%d pixel=%u,%u,%u deleted=%tu/%tu RSS=%.2f MiB\n",
               frame, fbo, (intptr_t) nvgTexture, glTexture, samples,
               layerTexture, layerFBO, pixel[ 0], pixel[ 1], pixel[ 2],
               deletedRenderTextures, checkedRenderTextures, rss / 1048576.0);
   if( ++frame >= frameLimit)
   {
      fprintf( stderr, "SUMMARY frames=%tu pixelFailures=%tu deletedSourceTextures=%tu/%tu deletedResolvedTextures=%tu/%tu RSSgrowth=%.2f MiB afterWarmup=%.2f MiB\n",
               frame, pixelFailures, deletedRenderTextures, checkedRenderTextures,
               deletedResolvedTextures, checkedResolvedTextures,
               ((double) rss - initialRSS) / 1048576.0,
               warmRSS ? ((double) rss - warmRSS) / 1048576.0 : 0.0);
      exitStatus = pixelFailures ||
                   (mode == 0 && (deletedRenderTextures != checkedRenderTextures ||
                                  deletedResolvedTextures != checkedResolvedTextures)) ? 2 : 0;
      [[UIApplication sharedInstance] setReturnStatus:exitStatus];
      [[UIApplication sharedInstance] requestTerminate];
   }
   return( 1);
}


int   main( int argc, char *argv[])
{
   UIApplication            *app;
   CGContext                *context;
   UIGraphicsOptions        options;
   FramebufferProbeWindow   *window;

   if( argc > 1)
      frameLimit = strtoul( argv[ 1], NULL, 10);
   if( argc > 2)
      mode = atoi( argv[ 2]);
   options = UIGraphicsEdgeAntiAliasing;
   if( mode == 0)
      options |= UIGraphicsUseMSAA;
   app = [UIApplication sharedInstance];
   @autoreleasepool
   {
      window = [[[FramebufferProbeWindow alloc] initWithFrame:CGRectMake( 100, 100, 1160, 700)
                                              titleUTF8String:"Framebuffer lifetime: actual offscreen image + IDs"
                                                    styleMask:GLFWOSWindowStyleMaskDefault
                                                graphicsHints:GLFWGraphicsHintsGL3_2
                                                sharingWindow:nil] autorelease];
      [window os_activateGraphicsContext];
      context = [[[FramebufferProbeContext alloc] initWithOSGraphicsContext:window
                                                            nameUTF8String:"framebuffer-lifetime"
                                                                   shareID:[window shareID]
                                                                   options:options] autorelease];
      [window setContext:context];
      [window setFrameCallback:display];
      [window setFrameRateHz:60.0];
      [window os_deactivateGraphicsContext];
      [app addWindow:window];
   }
   return( [app runApp]);
}
