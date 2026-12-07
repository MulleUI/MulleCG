//
//  CGFunctionTable+null.m
//  MulleCG
//
//  Copyright (c) 2026 Nat! - Mulle kybernetiK.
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
//  All rights reserved.
//
// The "null" drawing backend vtable. Every entry is a no-op. When tracing is
// enabled each call is logged as a CGContext-level operation (mirroring the way
// the nanovg backend can trace, but expressed as CGContext calls rather than
// nvg calls). Value-returning entries return zero / identity.
//
// This table is installed into CGNullContext's _cgBackend.functions, so the C
// drawing accessors CGContextFN(ctx)->foo(...) dispatch here instead of to a
// NULL pointer.
//
#import "import-private.h"

#include "CGFunctionTable+null.h"

#import "CGColor+UTF8String.h"

#include <stdio.h>


static BOOL    CGNullTrace     = NO;
static FILE   *CGNullTraceFile = NULL;   // defaults to stderr when tracing on

void   CGNullContextFunctionTableSetTrace( BOOL flag)
{
   CGNullTrace = flag;
}

BOOL   CGNullContextFunctionTableGetTrace( void)
{
   return( CGNullTrace);
}


//
// Set the destination for trace output and enable/disable tracing accordingly.
// Returns the previous file. Passing NULL disables tracing.
//
FILE   *CGNullContextFunctionTableSetTraceFile( FILE *file)
{
   FILE   *previous;

   previous        = CGNullTraceFile;
   CGNullTraceFile = file;
   CGNullTrace     = (file != NULL);
   return( previous);
}


//
// Trace helper. "vg" is the backend context pointer; for CGNullContext it is
// NULL/unused, so we only log the operation name and its salient arguments.
//
#define CGNULL_TRACE( ...)                                       \
   do {                                                          \
      if( CGNullTrace)                                           \
      {                                                          \
         FILE   *_fp = CGNullTraceFile ? CGNullTraceFile : stderr; \
         fprintf( _fp, "CGNullContext: ");                       \
         fprintf( _fp, __VA_ARGS__);                             \
         fprintf( _fp, "\n");                                    \
      }                                                          \
   } while( 0)


#pragma mark - state / frame

static void   _save( void *vg)                                                       { CGNULL_TRACE( "save"); }
static void   _restore( void *vg)                                                    { CGNULL_TRACE( "restore"); }
static void   _reset( void *vg)                                                      { CGNULL_TRACE( "reset"); }

static void   _beginFrame( void *vg, CGSize s, CGFloat r)                            { CGNULL_TRACE( "beginFrame { %.1f, %.1f } @%.2f", s.width, s.height, (double) r); }
static void   _cancelFrame( void *vg)                                                { CGNULL_TRACE( "cancelFrame"); }
static void   _endFrame( void *vg)                                                   { CGNULL_TRACE( "endFrame"); }


#pragma mark - composite

static void   _globalCompositeOperation( void *vg, NSInteger op)                     { CGNULL_TRACE( "globalCompositeOperation %ld", (long) op); }
static void   _globalCompositeBlendFunc( void *vg, NSUInteger sf, NSUInteger df)     { CGNULL_TRACE( "globalCompositeBlendFunc %lu %lu", (unsigned long) sf, (unsigned long) df); }
static void   _globalCompositeBlendFuncSeparate( void *vg, NSUInteger sr, NSUInteger dr, NSUInteger sa, NSUInteger da) { CGNULL_TRACE( "globalCompositeBlendFuncSeparate %lu %lu %lu %lu", (unsigned long) sr, (unsigned long) dr, (unsigned long) sa, (unsigned long) da); }


#pragma mark - transform

static void              _resetTransform( void *vg)                                  { CGNULL_TRACE( "resetTransform"); }
static void              _transform( void *vg, CGAffineTransform *x)                 { if( ! x) { CGNULL_TRACE( "transform (null)"); return; } CGNULL_TRACE( "transform { %.3f, %.3f, %.3f, %.3f, %.3f, %.3f }", x->a, x->b, x->c, x->d, x->tx, x->ty); }
static CGAffineTransform _currentTransform( void *vg)                                { CGAffineTransform x = CGAffineTransformIdentity; CGNULL_TRACE( "currentTransform"); return( x); }
static void              _translate( void *vg, CGPoint p)                            { CGNULL_TRACE( "translate { %.1f, %.1f }", p.x, p.y); }
static void              _rotate( void *vg, CARotation r)                            { CGNULL_TRACE( "rotate %.3f", (double) r); }
static void              _scale( void *vg, CGVector v)                               { CGNULL_TRACE( "scale { %.3f, %.3f }", v.dx, v.dy); }
static void              _skewX( void *vg, CAAngle a)                                { CGNULL_TRACE( "skewX %.3f", (double) a); }
static void              _skewY( void *vg, CAAngle a)                                { CGNULL_TRACE( "skewY %.3f", (double) a); }


#pragma mark - images

static CGTextureID _createImage( void *vg, char *f, NSUInteger fl)                              { CGNULL_TRACE( "createImage \"%s\" %lu", f ? f : "", (unsigned long) fl); return( 0); }
static CGTextureID _createImageMem( void *vg, NSInteger fl, void *d, size_t n)                  { CGNULL_TRACE( "createImageMem %ld %p %lu", (long) fl, d, (unsigned long) n); return( 0); }
static CGTextureID _createImageRGBA( void *vg, NSInteger w, NSInteger h, NSUInteger fl, void *d){ CGNULL_TRACE( "createImageRGBA %ldx%ld %lu %p", (long) w, (long) h, (unsigned long) fl, d); return( 0); }
static void        _updateImage( void *vg, CGTextureID img, void *d)                            { CGNULL_TRACE( "updateImage %ld %p", (long) img, d); }
static CGPixelSize _imageSize( void *vg, CGTextureID img)                                        { CGPixelSize z = { 0, 0 }; CGNULL_TRACE( "imageSize %ld", (long) img); return( z); }
static void        _deleteImage( void *vg, CGTextureID img)                                     { CGNULL_TRACE( "deleteImage %ld", (long) img); }


#pragma mark - scissor

static void   _scissor( void *vg, CGRect r)                                          { CGNULL_TRACE( "scissor { %.1f, %.1f, %.1f, %.1f }", r.origin.x, r.origin.y, r.size.width, r.size.height); }
static void   _intersectScissor( void *vg, CGRect r)                                 { CGNULL_TRACE( "intersectScissor { %.1f, %.1f, %.1f, %.1f }", r.origin.x, r.origin.y, r.size.width, r.size.height); }
static void   _resetScissor( void *vg)                                               { CGNULL_TRACE( "resetScissor"); }

static void   _clip( void *vg)                                                       { CGNULL_TRACE( "clip"); }
static void   _resetClip( void *vg)                                                  { CGNULL_TRACE( "resetClip"); }


#pragma mark - render style

static void   _shapeAntiAlias( void *vg, BOOL e)                                     { CGNULL_TRACE( "shapeAntiAlias %d", (int) e); }
static void   _bezierTessellation( void *vg, CGTessellation m)                       { CGNULL_TRACE( "bezierTessellation %s", CGTessellationUTF8String( (NSUInteger) m)); }
static void   _strokeColor( void *vg, CGColor c)                                     { CGNULL_TRACE( "strokeColor %s", CGColorUTF8String( c)); }
static void   _fillColor( void *vg, CGColor c)                                       { CGNULL_TRACE( "fillColor %s", CGColorUTF8String( c)); }
static void   _miterLimit( void *vg, CGFloat l)                                      { CGNULL_TRACE( "miterLimit %.2f", (double) l); }
static void   _strokeWidth( void *vg, CGFloat s)                                     { CGNULL_TRACE( "strokeWidth %.2f", (double) s); }
static void   _lineCap( void *vg, NSInteger c)                                       { CGNULL_TRACE( "lineCap %ld", (long) c); }
static void   _lineJoin( void *vg, NSInteger j)                                      { CGNULL_TRACE( "lineJoin %ld", (long) j); }
static void   _globalAlpha( void *vg, CGFloat a)                                     { CGNULL_TRACE( "globalAlpha %.2f", (double) a); }


#pragma mark - path

static void   _beginPath( void *vg)                                                  { CGNULL_TRACE( "beginPath"); }
static void   _moveTo( void *vg, CGPoint p)                                          { CGNULL_TRACE( "moveTo { %.1f, %.1f }", p.x, p.y); }
static void   _lineTo( void *vg, CGPoint p)                                          { CGNULL_TRACE( "lineTo { %.1f, %.1f }", p.x, p.y); }
static void   _bezierTo( void *vg, CGPoint c1, CGPoint c2, CGPoint p)                { CGNULL_TRACE( "bezierTo { %.1f, %.1f } { %.1f, %.1f } { %.1f, %.1f }", c1.x, c1.y, c2.x, c2.y, p.x, p.y); }
static void   _quadTo( void *vg, CGPoint c, CGPoint p)                               { CGNULL_TRACE( "quadTo { %.1f, %.1f } { %.1f, %.1f }", c.x, c.y, p.x, p.y); }
static void   _arcTo( void *vg, CGPoint t1, CGPoint t2, CGFloat r)                   { CGNULL_TRACE( "arcTo { %.1f, %.1f } { %.1f, %.1f } %.1f", t1.x, t1.y, t2.x, t2.y, (double) r); }
static void   _closePath( void *vg)                                                  { CGNULL_TRACE( "closePath"); }
static void   _pathWinding( void *vg, CGPathFillStyle s)                             { CGNULL_TRACE( "pathWinding %s", CGWindingUTF8String( (NSUInteger) s)); }


#pragma mark - shapes

static void   _rect( void *vg, CGRect r)                                             { CGNULL_TRACE( "rect { %.1f, %.1f, %.1f, %.1f }", r.origin.x, r.origin.y, r.size.width, r.size.height); }
static void   _roundedRect( void *vg, CGRect r, CGFloat rad)                         { CGNULL_TRACE( "roundedRect { %.1f, %.1f, %.1f, %.1f } %.1f", r.origin.x, r.origin.y, r.size.width, r.size.height, (double) rad); }
static void   _roundedRectVarying( void *vg, CGRect r, struct MulleCornerInsets i)   { CGNULL_TRACE( "roundedRectVarying { %.1f, %.1f, %.1f, %.1f } { %.1f, %.1f, %.1f, %.1f }", r.origin.x, r.origin.y, r.size.width, r.size.height, i.topLeft, i.topRight, i.bottomRight, i.bottomLeft); }
static void   _ellipse( void *vg, CGPoint c, CGFloat rx, CGFloat ry)                 { CGNULL_TRACE( "ellipse { %.1f, %.1f } %.1f %.1f", c.x, c.y, (double) rx, (double) ry); }
static void   _arc( void *vg, CACircle c, CAAngle a, CARotation rot)                 { CGNULL_TRACE( "arc { %.1f, %.1f, %.1f } %.3f %.3f", c.center.x, c.center.y, (double) c.radius, (double) a, (double) rot); }
static void   _arcRadians( void *vg, CACircle c, CGFloat r1, CGFloat r2, CARotationDirection dir) { CGNULL_TRACE( "arcRadians { %.1f, %.1f, %.1f } %.3f %.3f %s", c.center.x, c.center.y, (double) c.radius, (double) r1, (double) r2, CGWindingUTF8String( (NSUInteger) dir)); }
static void   _fill( void *vg)                                                       { CGNULL_TRACE( "fill"); }
static void   _stroke( void *vg)                                                     { CGNULL_TRACE( "stroke"); }
static void   _addCGPath( void *vg, struct CGPath *path)                             { CGNULL_TRACE( "addCGPath %p", path); }
static void   _copyPath( void *vg, void *src_vg)                                     { CGNULL_TRACE( "copyPath %p", src_vg); }
static void   _precompilePath( void *vg)                                             { CGNULL_TRACE( "precompilePath"); }


#pragma mark - paint

static void   _setFillLinearGradient( void *vg, CGPoint s, CGPoint e, CGColor sc, CGColor ec)          { CGNULL_TRACE( "setFillLinearGradient { %.1f, %.1f } { %.1f, %.1f } %s %s", s.x, s.y, e.x, e.y, CGColorUTF8String( sc), CGColorUTF8String( ec)); }
static void   _setStrokeLinearGradient( void *vg, CGPoint s, CGPoint e, CGColor sc, CGColor ec)        { CGNULL_TRACE( "setStrokeLinearGradient { %.1f, %.1f } { %.1f, %.1f } %s %s", s.x, s.y, e.x, e.y, CGColorUTF8String( sc), CGColorUTF8String( ec)); }static void   _setFillLinearGradientStops( void *vg, CGPoint s, CGPoint e, CGColor *colors, CGFloat *locations, NSUInteger count)   { CGNULL_TRACE( "setFillLinearGradientStops { %.1f, %.1f } { %.1f, %.1f } %lu stops", s.x, s.y, e.x, e.y, (unsigned long) count); }
static void   _setStrokeLinearGradientStops( void *vg, CGPoint s, CGPoint e, CGColor *colors, CGFloat *locations, NSUInteger count) { CGNULL_TRACE( "setStrokeLinearGradientStops { %.1f, %.1f } { %.1f, %.1f } %lu stops", s.x, s.y, e.x, e.y, (unsigned long) count); }
static void   _setFillBoxGradient( void *vg, CGRect r, CGFloat cr, CGColor c, CGFloat f, CGColor fc)    { CGNULL_TRACE( "setFillBoxGradient { %.1f, %.1f, %.1f, %.1f } %.1f %s %.1f %s", r.origin.x, r.origin.y, r.size.width, r.size.height, (double) cr, CGColorUTF8String( c), (double) f, CGColorUTF8String( fc)); }
static void   _setStrokeBoxGradient( void *vg, CGRect r, CGFloat cr, CGColor c, CGFloat f, CGColor fc) { CGNULL_TRACE( "setStrokeBoxGradient { %.1f, %.1f, %.1f, %.1f } %.1f %s %.1f %s", r.origin.x, r.origin.y, r.size.width, r.size.height, (double) cr, CGColorUTF8String( c), (double) f, CGColorUTF8String( fc)); }
static void   _setFillRadialGradient( void *vg, CACircle ci, CGColor oc, CGFloat ir, CGColor ic)       { CGNULL_TRACE( "setFillRadialGradient { %.1f, %.1f, %.1f } %s %.1f %s", ci.center.x, ci.center.y, (double) ci.radius, CGColorUTF8String( oc), (double) ir, CGColorUTF8String( ic)); }
static void   _setStrokeRadialGradient( void *vg, CACircle ci, CGColor oc, CGFloat ir, CGColor ic)     { CGNULL_TRACE( "setStrokeRadialGradient { %.1f, %.1f, %.1f } %s %.1f %s", ci.center.x, ci.center.y, (double) ci.radius, CGColorUTF8String( oc), (double) ir, CGColorUTF8String( ic)); }
static void   _setFillImagePattern( void *vg, CGTextureID t, CGRect r, CARotation rot, CGFloat a)      { CGNULL_TRACE( "setFillImagePattern %ld { %.1f, %.1f, %.1f, %.1f } %.3f %.3f", (long) t, r.origin.x, r.origin.y, r.size.width, r.size.height, (double) rot, (double) a); }
static void   _setStrokeImagePattern( void *vg, CGTextureID t, CGRect r, CARotation rot, CGFloat a)    { CGNULL_TRACE( "setStrokeImagePattern %ld { %.1f, %.1f, %.1f, %.1f } %.3f %.3f", (long) t, r.origin.x, r.origin.y, r.size.width, r.size.height, (double) rot, (double) a); }


#pragma mark - debugging

static void   _trace( void *vg, FILE *fp)                                            { }
static void   _traceComment( void *vg, char *comment)                                { }


#pragma mark - font-context text DRAWING no-ops

//
// The font context (nanovg font-only) supports measurement, but its text
// *drawing* entrypoints assert NOT_AVAILABLE_IN_FONT_CONTEXT. Since a
// CGNullContext draws nothing, we replace just those drawing slots with no-ops
// and keep the measurement slots (textBounds/textMetrics/glyphPositions/
// breakLines/...) delegating to the real font context, so layout still works.
//
static void      _font_textColor( void *vg, CGColor c)                               { CGNULL_TRACE( "textColor %s", CGColorUTF8String( c)); }
static void      _font_textBackgroundColor( void *vg, CGColor c)                     { CGNULL_TRACE( "textBackgroundColor %s", CGColorUTF8String( c)); }
static void      _font_clearType( void *vg, BOOL e)                                  { CGNULL_TRACE( "clearType %d", (int) e); }
static CGFloat   _font_text( void *vg, CGPoint p, char *s, size_t len)               { CGNULL_TRACE( "text \"%.*s\"", (int) (len == (size_t) -1 ? 0 : len), s ? s : ""); return( p.x); }
static void      _font_textBox( void *vg, CGPoint p, CGFloat w, char *s, size_t len) { CGNULL_TRACE( "textBox { %.1f, %.1f } %.1f \"%.*s\"", p.x, p.y, (double) w, (int) (len == (size_t) -1 ? 0 : len), s ? s : ""); }
static CGFloat   _font_attributedText( void *vg, CGPoint p, char *s, size_t len, struct CGTextAttribute *a, int n) { CGNULL_TRACE( "attributedText \"%.*s\"", (int) (len == (size_t) -1 ? 0 : len), s ? s : ""); return( p.x); }


//
// The font table is shared by all null contexts (it is copied from
// CGNanoVGFontFunctionTable). Wrap the style-setting entries so tracing can
// log them, while still delegating to the real font backend for measurement.
//
static CGFloat   (*CGNullOriginalFontSize)( void *vg, CGFloat size);
static void      (*CGNullOriginalTextLetterSpacing)( void *vg, CGFloat spacing);
static void      (*CGNullOriginalTextLineHeight)( void *vg, CGFloat lineHeight);
static void      (*CGNullOriginalTextAlign)( void *vg, CGCombinedTextAlign align);
static void      (*CGNullOriginalFontFace)( void *vg, char *fontname);


static CGFloat   _font_fontSize( void *vg, CGFloat size)
{
   CGNULL_TRACE( "fontSize %.2f", (double) size);
   if( CGNullOriginalFontSize)
      return( CGNullOriginalFontSize( vg, size));
   return( size);
}


static void   _font_textLetterSpacing( void *vg, CGFloat spacing)
{
   CGNULL_TRACE( "textLetterSpacing %.2f", (double) spacing);
   if( CGNullOriginalTextLetterSpacing)
      CGNullOriginalTextLetterSpacing( vg, spacing);
}


static void   _font_textLineHeight( void *vg, CGFloat lineHeight)
{
   CGNULL_TRACE( "textLineHeight %.2f", (double) lineHeight);
   if( CGNullOriginalTextLineHeight)
      CGNullOriginalTextLineHeight( vg, lineHeight);
}


static void   _font_textAlign( void *vg, CGCombinedTextAlign align)
{
   CGNULL_TRACE( "textAlign %ld", (long) align);
   if( CGNullOriginalTextAlign)
      CGNullOriginalTextAlign( vg, align);
}


static void   _font_fontFace( void *vg, char *fontname)
{
   CGNULL_TRACE( "fontFace \"%s\"", fontname ? fontname : "");
   if( CGNullOriginalFontFace)
      CGNullOriginalFontFace( vg, fontname);
}


void   CGNullContextPatchFontFunctionTable( CGFontFunctionTable *table)
{
   if( ! table)
      return;

   // Only the drawing entrypoints; measurement stays real.
   table->textColor           = _font_textColor;
   table->textBackgroundColor = _font_textBackgroundColor;
   table->clearType           = _font_clearType;
   table->text                = _font_text;
   table->textBox             = _font_textBox;
   table->attributedText      = _font_attributedText;

   // Remember the real entries before replacing them with tracing wrappers.
   // All null contexts copy the same font function table, so a single set of
   // originals is sufficient. Skip entries that are NULL (no font backend),
   // otherwise a wrapper could call a stale original with this context.
   if( table->fontSize && table->fontSize != _font_fontSize)
   {
      CGNullOriginalFontSize = table->fontSize;
      table->fontSize        = _font_fontSize;
   }
   if( table->textLetterSpacing && table->textLetterSpacing != _font_textLetterSpacing)
   {
      CGNullOriginalTextLetterSpacing = table->textLetterSpacing;
      table->textLetterSpacing        = _font_textLetterSpacing;
   }
   if( table->textLineHeight && table->textLineHeight != _font_textLineHeight)
   {
      CGNullOriginalTextLineHeight = table->textLineHeight;
      table->textLineHeight        = _font_textLineHeight;
   }
   if( table->textAlign && table->textAlign != _font_textAlign)
   {
      CGNullOriginalTextAlign = table->textAlign;
      table->textAlign        = _font_textAlign;
   }
   if( table->fontFace && table->fontFace != _font_fontFace)
   {
      CGNullOriginalFontFace = table->fontFace;
      table->fontFace        = _font_fontFace;
   }
}


MULLE_CG_GLOBAL_VAR
CGFunctionTable   CGNullContextFunctionTable =
{
   .beginFrame                    = _beginFrame,
   .cancelFrame                   = _cancelFrame,
   .endFrame                      = _endFrame,

   .save                          = _save,
   .restore                       = _restore,
   .reset                         = _reset,

   .globalCompositeOperation      = _globalCompositeOperation,
   .globalCompositeBlendFunc      = _globalCompositeBlendFunc,
   .globalCompositeBlendFuncSeparate = _globalCompositeBlendFuncSeparate,

   .resetTransform                = _resetTransform,
   .transform                     = _transform,
   .currentTransform              = _currentTransform,
   .translate                     = _translate,
   .rotate                        = _rotate,
   .scale                         = _scale,
   .skewX                         = _skewX,
   .skewY                         = _skewY,

   .createImage                   = _createImage,
   .createImageMem                = _createImageMem,
   .createImageRGBA               = _createImageRGBA,
   .updateImage                   = _updateImage,
   .imageSize                     = _imageSize,
   .deleteImage                   = _deleteImage,

   .scissor                       = _scissor,
   .intersectScissor              = _intersectScissor,
   .resetScissor                  = _resetScissor,
   .clip                          = _clip,
   .resetClip                     = _resetClip,

   .shapeAntiAlias                = _shapeAntiAlias,
   .bezierTessellation            = _bezierTessellation,
   .strokeColor                   = _strokeColor,
   .fillColor                     = _fillColor,
   .miterLimit                    = _miterLimit,
   .strokeWidth                   = _strokeWidth,
   .lineCap                       = _lineCap,
   .lineJoin                      = _lineJoin,
   .globalAlpha                   = _globalAlpha,

   .beginPath                     = _beginPath,
   .moveTo                        = _moveTo,
   .lineTo                        = _lineTo,
   .bezierTo                      = _bezierTo,
   .quadTo                        = _quadTo,
   .arcTo                         = _arcTo,
   .closePath                     = _closePath,
   .pathWinding                   = _pathWinding,

   .rect                          = _rect,
   .roundedRect                   = _roundedRect,
   .roundedRectVarying            = _roundedRectVarying,
   .ellipse                       = _ellipse,
   .arc                           = _arc,
   .arcRadians                    = _arcRadians,
   .fill                          = _fill,
   .stroke                        = _stroke,
   .addCGPath                     = _addCGPath,
   .copyPath                      = _copyPath,
   .precompilePath                = _precompilePath,

   .setFillLinearGradient         = _setFillLinearGradient,
   .setStrokeLinearGradient       = _setStrokeLinearGradient,
   .setFillLinearGradientStops    = _setFillLinearGradientStops,
   .setStrokeLinearGradientStops  = _setStrokeLinearGradientStops,
   .setFillBoxGradient            = _setFillBoxGradient,
   .setStrokeBoxGradient          = _setStrokeBoxGradient,
   .setFillRadialGradient         = _setFillRadialGradient,
   .setStrokeRadialGradient       = _setStrokeRadialGradient,
   .setFillImagePattern           = _setFillImagePattern,
   .setStrokeImagePattern         = _setStrokeImagePattern,

   .trace                         = _trace,
   .traceComment                  = _traceComment,
};
