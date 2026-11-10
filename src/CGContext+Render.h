//
//  CGContext+Render.h
//  MulleCG
//
//  Copyright (c) 2021 Nat! - Mulle kybernetiK.
//  All rights reserved.
//
//
//  Redistribution and use in source and binary forms, with or without
//  modification, are permitted provided that the following conditions are met:
//
//  Redistributions of source code must retain the above copyright notice, this
//  list of conditions and the following disclaimer.
//
//  Redistributions in binary form must reproduce the above copyright notice,
//  this list of conditions and the following disclaimer in the documentation
//  and/or other materials provided with the distribution.
//
//  Neither the name of Mulle kybernetiK nor the names of its contributors
//  may be used to endorse or promote products derived from this software
//  without specific prior written permission.
//
//  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
//  AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
//  IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
//  ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
//  LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
//  CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
//  SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
//  INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
//  CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
//  ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
//  POSSIBILITY OF SUCH DAMAGE.
//
#ifdef __has_include
# if __has_include( "CGContext.h")
#  import "CGContext.h"
# endif
#endif

#import "import.h"


@protocol CGRenderObject

- (void) renderInContext:(CGContext *) context;

@end


#define MULLE_CG_RENDER_STATE_BOUNDARY  1

//
// Backend-neutral contract for handing the render context to foreign
// render code (a game, a third-party renderer, an embedded pipeline).
//
// A conforming render object MUST publish a documented known-state
// baseline before and after the foreign draw, and MUST preserve the host's
// render target, viewport and scissor across it. Context resources
// (buffers, textures, programs, framebuffers) are never part of the
// boundary; only volatile pipeline state is normalised.
//
// The meaning of "known state" is backend-specific and is supplied by the
// conforming layer (OpenGL, Metal, D3D, ...). The normative rules are in
// MulleCG/ANALYSIS-STATE-NANOVG-OPENGL.md §13.
//
@protocol CGRenderStateBoundary

@property( assign) BOOL   restoresRenderState;

@end


@interface CGContext( Render)

//
// The CGRenderObjects to render.
// They will be rendered front (0) to back (n).
// The objects will *NOT* be retained. The objects array will not be copied or
// kept.
//
- (void) renderObjects:(struct mulle_pointerarray *) layers;

- (void) beginRender:(struct CGFrameInfo *) info;
- (struct CGFrameInfo) bindRender:(struct CGFrameInfo *) info;

// if you do an offscreen render, the framebuffer will be stored via
// provideRenderedBuffer as a "in limbo" framebuffer to gotten either
// by acquire or repossess
- (void) endRender;

// if the context renders to an offscreen (custom) buffer, you will get
// the rendered framebuffer back here. Otherwise and usually nil
//
- (CGFramebuffer *) _endRender; // does not call suspendRender

// betweenbeginRender: and endRender:
- (BOOL) isRendering;

@end


// provided by +nanovg / +nanovg-gl
@interface CGContext( RenderFuture) < MulleObjCFuture>

+ (BOOL) supportsAntiAliasing;

// Viewport for rendering. Default is { 0, 0, -1, -1 } meaning "auto"
// (uses full framebuffer size). Set to a specific CGPixelRect to pin
// rendering to a sub-region of the framebuffer.
- (void) setViewport:(CGPixelRect) rect;
- (CGPixelRect) viewport;

//
// used to intermix OpenGL or other commands, this flushes commands
// cleans some font state and sets the viewport.
// (resumeRender is in OpenGL)
- (void) suspendRender;  // flushes and resets
- (void) flushRender;    // suspends and resumes
- (void) resumeRender;
- (void) changeRender:(struct CGFrameInfo *) info;
- (void) reset;


- (void *) gpuTextureForImageID:(NSInteger) textureID;

//
// framebuffer needs to be bound here, and context must be active
// you need to free the returned bitmap bytes
//
- (struct CGBitmap) readFramebufferBitmap:(CGPixelRect) rect
                    framebufferBitmapType:(CGFramebufferBitmapType) type
                                allocator:(struct mulle_allocator *) allocator;

//
- (struct CGBitmap) RGBABytesBitmapOfImage:(CGImage *) image
                                 allocator:(struct mulle_allocator *) allocator;

@end


@interface CGContext( RenderMultiSample)

- (CGImage *) resolveMultiSampleImage:(CGImage *) image;

@end


// its here because i have no place for it
// rarely used so static inline is likely beneficial
static inline char   *CGTextMetricsUTF8String( CGTextMetrics metrics)
{
   char   *s;

   s = MulleObjC_asprintf( "{ ascender: %.2f, descender: %.2f, lineHeight: %.2f }",
                                    metrics.ascender,
                                    metrics.descender,
                                    metrics.lineHeight);
   return( s);
}

