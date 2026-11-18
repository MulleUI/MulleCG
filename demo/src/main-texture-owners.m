#import "import-private.h"

#include <GL/gl.h>
#include <GL/glext.h>

// mulle-sde run -t 30 texture-owners
// Exercises the registry in two genuinely shared GL contexts, then displays the
// surviving texture in both windows for four verified frames before teardown.

@interface TextureOwnerWindow : GLFWOSWindow <UIOSWindow>
@property( retain) CGContext   *context;
@property( retain) CGImage     *testImage;
@end

@implementation TextureOwnerWindow
+ (UIGraphicsBackend) defaultBackend
{
   return( UIGraphicsBackendGL3_2);
}
@end

static NSUInteger   checks;
static NSUInteger   frames;
static unsigned char   green[] = { 32, 128, 64, 255 };


static void   check( BOOL passed, char *message)
{
   if( ! passed)
   {
      fprintf( stderr, "FAIL: %s\n", message);
      abort();
   }
   ++checks;
}


static GLuint   textureName( CGContext *context, CGImage *image)
{
   return( (GLuint) (uintptr_t) [context gpuTextureForTextureID:[image textureID]]);
}


static CGImage   *makeImage( CGContext *context)
{
   return( [CGImage imageWithRGBABytes:green
                             bitmapSize:CGPixelSizeMake( 1, 1)
                           textureFlags:0
                                context:context]);
}


static CGSharedGPUTexture   *registryToken( CGContext *context, GLuint texture)
{
   CGSharedGPUTextureRegistry   *registry;

   registry = [CGSharedGPUTextureRegistry registryForShareID:[context shareID]];
   return( [registry _sharedGPUTextureForGPUTexture:(void *) (uintptr_t) texture]);
}


static void   exerciseOwners( TextureOwnerWindow *a, TextureOwnerWindow *b)
{
   CGContext            *ca;
   CGContext            *cb;
   CGImage              *extra;
   CGImage              *imported;
   CGImage              *original;
   CGImage              *remote;
   CGImage              *resized;
   CGSharedGPUTexture   *token;
   GLuint               texture;
   CGImage              *variant;

   ca = [a context];
   cb = [b context];
   [a os_activateGraphicsContext];
   original = makeImage( ca);
   texture  = textureName( ca, original);
   token    = registryToken( ca, texture);
   check( original && token, "original initializer registers ownership");
   check( [original shareWithContext:ca textureFlags:0] == original, "same-context reuse");
   variant = [original shareWithContext:ca textureFlags:CGTextureRepeatX];
   check( variant && variant != original, "flags variant is a separate view");
   extra = [original shareWithContext:ca textureFlags:CGTextureRepeatX];
   check( extra && registryToken( ca, texture) == token,
          "additional views reuse the ownership token");
   [ca removeResource:extra];
   resized = [ca imageWithGPUTexture:(void *) (uintptr_t) texture
                           bitmapSize:CGPixelSizeMake( 2, 1)
                         textureFlags:CGTextureRepeatX
                       nameUTF8String:"metadata variant"];
   check( resized && resized != variant, "legacy raw factory permits a size variant");
   check( ! [original shareWithContext:ca textureFlags:CGImageFlagMSAA],
          "flags cannot reinterpret a single-sample texture as MSAA");
   [a os_deactivateGraphicsContext];

   [b os_activateGraphicsContext];
   remote = [original shareWithContext:cb textureFlags:0];
   check( remote && remote != original, "cross-context view is created");
   extra = [original shareWithContext:cb textureFlags:0];
   check( extra != nil, "repeated cross-context sharing creates another valid view");
   [cb removeResource:extra];
   check( registryToken( cb, texture) == token,
          "contexts index the same ownership token");
   [b os_deactivateGraphicsContext];

   [a os_activateGraphicsContext];
   [ca removeResource:original];
   check( ! [original textureID], "resource removal invalidates a still-retained image");
   check( registryToken( ca, texture) == token,
          "removing original preserves the variants' token");
   imported = [ca imageWithGPUTexture:(void *) (uintptr_t) texture
                            bitmapSize:CGPixelSizeMake( 1, 1)
                          textureFlags:0
                        nameUTF8String:"re-import"];
   check( imported && registryToken( ca, texture) == token,
          "raw re-import after original removal keeps ownership unified");
   extra = [CGImage imageWithGPUTexture:(void *) (uintptr_t) texture
                            bitmapSize:CGPixelSizeMake( 1, 1)
                          textureFlags:0
                               context:ca];
   check( extra && registryToken( ca, texture) == token,
          "public GPU factory also uses the canonical token");
   [ca removeResource:extra];
   [ca removeResource:variant];
   [ca removeResource:resized];
   check( registryToken( ca, texture) == token,
          "non-last variant removal preserves canonical ownership");
   [ca removeResource:imported];
   check( registryToken( ca, texture) == token,
          "remote owner keeps the token registered");
   [ca deleteTextureIDs];
   check( glIsTexture( texture), "remote owner still keeps GL texture alive");
   imported = [remote shareWithContext:ca textureFlags:0];
   check( imported && registryToken( ca, texture) == token,
          "sharing back into an empty context reuses the remote token");
   [a os_deactivateGraphicsContext];

   [b os_activateGraphicsContext];
   [cb deleteTextureIDs];
   check( glIsTexture( texture), "local drop in other context keeps texture alive");
   [b os_deactivateGraphicsContext];

   [a os_activateGraphicsContext];
   [ca removeResource:imported];
   [ca deleteTextureIDs];
   check( glIsTexture( texture), "remote still owns after local drop");
   [a os_deactivateGraphicsContext];

   [b os_activateGraphicsContext];
   [cb removeAllResources];
   check( ! registryToken( cb, texture),
          "last owner unregisters its token");
   [cb deleteTextureIDs];
   check( ! glIsTexture( texture), "last GLOBAL owner actually deletes GL storage");
   [b os_deactivateGraphicsContext];

   [a os_activateGraphicsContext];
   check( glGetError() == GL_NO_ERROR, "no GL errors during owner lifecycle");
   [a os_deactivateGraphicsContext];
}


static void   exerciseFramebuffer( TextureOwnerWindow *window)
{
   CGContext       *context;
   CGFramebuffer   *framebuffer;
   GLuint          texture;
   CGImage         *view;

   [window os_activateGraphicsContext];
   context = [window context];
   framebuffer = [CGFramebuffer framebufferWithBitmapSize:CGPixelSizeMake( 32, 32)
                                             textureFlags:0 context:context];
   texture = textureName( context, framebuffer);
   // a framebuffer carries a wrapper, so viewing it yields a plain CGImage
   view = [CGImage imageWithImage:framebuffer
                   nameUTF8String:"FBO view"
                          context:context];
   check( view && view != (CGImage *) framebuffer, "FBO view is a distinct CGImage");
   check( [view class] == [CGImage class], "FBO view is a plain CGImage");
   check( registryToken( context, texture) != nil,
          "FBO view shares the framebuffer's ownership token");
   [window os_deactivateGraphicsContext];
}


static void   exerciseNonsharing( TextureOwnerWindow *window)
{
   CGContext   *context;
   CGImage     *image;
   GLuint      texture;
   CGImage     *variant;

   [window os_activateGraphicsContext];
   @autoreleasepool
   {
      context = [[[CGContext alloc] initWithOSGraphicsContext:window
                                             nameUTF8String:"not shared"
                                                    shareID:0 options:0] autorelease];
      image   = makeImage( context);
      texture = textureName( context, image);
      variant = [image shareWithContext:context textureFlags:CGTextureRepeatY];
      check( variant != nil, "nonsharing context supports local views");
      check( ! [image shareWithContext:[window context] textureFlags:0],
             "nonsharing context cannot export to another context");
      [context removeResource:image];
      [context removeResource:variant];
      [context deleteTextureIDs];
      check( ! glIsTexture( texture), "nonsharing texture deleted");
   }
   [window os_deactivateGraphicsContext];
}


static UIWindowDisplayBits   display( id <UIOSWindow> object)
{
   CGRect               canvas;
   CGContext            *context;
   CGFrameInfo          info;
   unsigned char        pixel[ 4];
   TextureOwnerWindow   *window;

   window        = (TextureOwnerWindow *) object;
   context       = [window context];
   canvas.origin = CGPointZero;
   canvas.size   = [window os_windowSize];
   info = CGFrameInfoSFMake( canvas, [window os_framebufferSize], 1.0);
   [context beginRender:&info];
   [context clearFramebufferWithHexColor:0x802060FF];
   [[window testImage] drawRect:CGRectInset( canvas, 12, 12) options:NULL context:context];
   [context flushRender];
   glReadPixels( info.window.framebufferSize.width / 2,
                 info.window.framebufferSize.height / 2,
                 1, 1, GL_RGBA, GL_UNSIGNED_BYTE, pixel);
   check( pixel[ 0] == 32 && pixel[ 1] == 128 && pixel[ 2] == 64,
          "shared texture renders the expected pixel in its own context");
   [context endRender];
   if( ++frames == 4)
   {
      fprintf( stderr, "PASS: %tu registry/GL checks, %tu visible shared-texture frames\n", checks, frames);
      [[UIApplication sharedInstance] requestTerminate];
   }
   return( 1);
}


int   main( int argc, char *argv[])
{
   TextureOwnerWindow   *a;
   UIApplication        *app;
   TextureOwnerWindow   *b;
   CGContext            *context;
   CGImage              *image;
   NSUInteger           i;
   TextureOwnerWindow   *window;

   app = [UIApplication sharedInstance];
   @autoreleasepool
   {
      a = nil;
      b = nil;
      for( i = 0; i < 2; i++)
      {
         window = [[[TextureOwnerWindow alloc] initWithFrame:CGRectMake( 100 + i * 350, 100, 320, 240)
                                                      titleUTF8String:"Texture ownership regression"
                                                            styleMask:GLFWOSWindowStyleMaskDefault
                                                        graphicsHints:GLFWGraphicsHintsGL3_2
                                                        sharingWindow:a] autorelease];
         check( window != nil, "GL window created");
         [window os_activateGraphicsContext];
         context = [[[CGContext alloc] initWithOSGraphicsContext:window
                                                 nameUTF8String:"texture ownership"
                                                        shareID:[window shareID] options:0] autorelease];
         [window setContext:context];
         [window setFrameCallback:display];
         [window setFrameRateHz:60];
         [window os_deactivateGraphicsContext];
         [app addWindow:window];
         if( ! i)
            a = window;
         else
            b = window;
      }
      check( [[a context] shareID] && [[a context] shareID] == [[b context] shareID],
             "real OS contexts share a graphics group");
      exerciseOwners( a, b);
      exerciseFramebuffer( a);
      exerciseNonsharing( a);
      [a os_activateGraphicsContext];
      image = makeImage( [a context]);
      [a setTestImage:image];
      [a os_deactivateGraphicsContext];
      [b os_activateGraphicsContext];
      [b setTestImage:[image shareWithContext:[b context] textureFlags:0]];
      [b os_deactivateGraphicsContext];
   }
   return( [app runApp]);
}
