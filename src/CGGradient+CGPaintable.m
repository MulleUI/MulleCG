//
//  CGGradient+CGPaintable.m
//  MulleCG
//
//  Copyright (c) 2026 Nat! - Mulle kybernetiK.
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
#import "CGGradient.h"
#import "CGGradient+Private.h"
#import "CGPaintable.h"
#import "CGContext+Drawing.h"

#import "import-private.h"

#include <math.h>


// helper: compute linear gradient endpoints from rotation + rect
static void   _linearGradientPoints( CGRect rect,
                                     CARotation rotation,
                                     CGFloat smoothness,
                                     BOOL isRectangular,
                                     CGPoint *start,
                                     CGPoint *end)
{
   CGFloat   radians;
   CGFloat   w, h;
   CGPoint   center;
   CGFloat   size;

   radians = CARotationToRadiansAsAngle( rotation);
   if( isRectangular)
   {
      w = rect.size.width * cosf( radians) * smoothness;
      h = rect.size.height * sinf( radians) * smoothness;
   }
   else
   {
      size = CGRectGetMinimumSize( rect);
      w    = size * cosf( radians) * smoothness;
      h    = size * sinf( radians) * smoothness;
   }

   center  = CGRectGetCenter( rect);
   *start  = CGPointMake( center.x - w / 2.0, center.y - h / 2.0);
   *end    = CGPointMake( start->x + w, start->y + h);
}


@implementation CGGradient( CGPaintable)

- (void) fillWithBounds:(CGRect) bounds
                options:(struct CGFillOptions *) options
                context:(CGContext *) context
{
   CGPoint   start, end;
   CGColor   startColor, endColor;
   CGFloat   alpha;

   assert( options);

#ifdef DEBUG
   if( isinf( bounds.origin.x))
   {
      mulle_fprintf( stderr, "The standard linear gradient must be used with"
                             "\"CGContextFillPaintableOptions\" and proper "
                             "bounds being specified\n");
      abort();
   }
#endif

   startColor = [self startColor];
   endColor   = [self endColor];
   alpha      = options->paint.alpha;
   if( alpha < 0.0)
      alpha = 0.0;
   startColor = CGColorMultiplyAlpha( startColor, alpha);
   endColor   = CGColorMultiplyAlpha( endColor, alpha);

   _linearGradientPoints( bounds,
                          options->paint.rotation + [self rotation],
                          options->paint.smoothness,
                          YES,
                          &start, &end);

   CGContextSetFillLinearGradient( context, start, end, startColor, endColor);
   CGContextFill( context);
}


- (void) strokeWithBounds:(CGRect) bounds
              strokeWidth:(CGFloat) strokeWidth
                  options:(struct CGStrokeOptions *) options
                  context:(CGContext *) context
{
   CGPoint   start, end;
   CGColor   startColor, endColor;
   CGFloat   alpha;

   assert( options);
   assert( strokeWidth > 0.0f);

   startColor = [self startColor];
   endColor   = [self endColor];
   alpha      = options->paint.alpha;
   if( alpha < 0.0)
      alpha = 0.0;
   startColor = CGColorMultiplyAlpha( startColor, alpha);
   endColor   = CGColorMultiplyAlpha( endColor, alpha);

   _linearGradientPoints( bounds,
                          options->paint.rotation + [self rotation],
                          options->paint.smoothness,
                          YES,
                          &start, &end);

   CGContextSetStrokeLinearGradient( context, start, end, startColor, endColor);
   CGContextStrokeWidth( context, strokeWidth);
   CGContextStroke( context);
}

@end


//
// A multi color gradient keeps drawing with the two color code path, but now
// forwards all its stops to the backend, which can render real color stops.
//
@implementation _CGMultiColorGradient( CGPaintable)

- (void) fillWithBounds:(CGRect) bounds
                options:(struct CGFillOptions *) options
                context:(CGContext *) context
{
   CGPoint      start, end;
   CGFloat      alpha;
   NSUInteger   count, i;

   assert( options);

   count = [self numberOfColors];
   mulle_alloca_do( tmp_colors, CGColor, count)
   {
      mulle_alloca_do( tmp_locations, CGFloat, count)
      {
         [self getColors:tmp_colors];
         [self getLocations:tmp_locations];

         alpha = options->paint.alpha;
         if( alpha < 0.0)
            alpha = 0.0;
         for( i = 0; i < count; i++)
            tmp_colors[ i] = CGColorMultiplyAlpha( tmp_colors[ i], alpha);

         _linearGradientPoints( bounds,
                                options->paint.rotation + [self rotation],
                                options->paint.smoothness,
                                YES,
                                &start, &end);

         CGContextSetFillLinearGradientStops( context, start, end,
                                              tmp_colors, tmp_locations, count);
         CGContextFill( context);
      }
   }
}


- (void) strokeWithBounds:(CGRect) bounds
              strokeWidth:(CGFloat) strokeWidth
                  options:(struct CGStrokeOptions *) options
                  context:(CGContext *) context
{
   CGPoint      start, end;
   CGFloat      alpha;
   NSUInteger   count, i;

   assert( options);
   assert( strokeWidth > 0.0f);

   count = [self numberOfColors];
   mulle_alloca_do( tmp_colors, CGColor, count)
   {
      mulle_alloca_do( tmp_locations, CGFloat, count)
      {
         [self getColors:tmp_colors];
         [self getLocations:tmp_locations];

         alpha = options->paint.alpha;
         if( alpha < 0.0)
            alpha = 0.0;
         for( i = 0; i < count; i++)
            tmp_colors[ i] = CGColorMultiplyAlpha( tmp_colors[ i], alpha);

         _linearGradientPoints( bounds,
                                options->paint.rotation + [self rotation],
                                options->paint.smoothness,
                                YES,
                                &start, &end);

         CGContextSetStrokeLinearGradientStops( context, start, end,
                                                tmp_colors, tmp_locations, count);
         CGContextStrokeWidth( context, strokeWidth);
         CGContextStroke( context);
      }
   }
}

@end


@implementation CGLinearGradient( CGPaintable)

- (void) fillWithBounds:(CGRect) bounds
                options:(struct CGFillOptions *) options
                context:(CGContext *) context
{
   CGColor      startColor, endColor;
   CARotation   rotation;

   assert( options);

   startColor = CGColorMultiplyAlpha( [self startColor], options->paint.alpha);
   endColor   = CGColorMultiplyAlpha( [self endColor], options->paint.alpha);
   rotation   = options->paint.rotation + [self rotation];

   if( ! CGPointIsNull( [self startPoint]))
   {
      if( rotation == 0.0)
      {
         CGContextSetFillLinearGradient( context, [self startPoint], [self endPoint], startColor, endColor);
         CGContextFill( context);
         return;
      }
      bounds = CGRectMakeWithOriginAndSize( [self startPoint],
                  CGSizeMake( [self endPoint].x - [self startPoint].x,
                              [self endPoint].y - [self startPoint].y));
   }

   bounds = CGRectRotate( bounds, rotation);
   CGContextSetFillLinearGradient( context, CGRectGetOrigin( bounds), CGRectGetOpposite( bounds), startColor, endColor);
   CGContextFill( context);
}


- (void) strokeWithBounds:(CGRect) bounds
              strokeWidth:(CGFloat) strokeWidth
                  options:(struct CGStrokeOptions *) options
                  context:(CGContext *) context
{
   CGColor      startColor, endColor;
   CARotation   rotation;

   assert( options);
   assert( strokeWidth > 0.0f);

   startColor = CGColorMultiplyAlpha( [self startColor], options->paint.alpha);
   endColor   = CGColorMultiplyAlpha( [self endColor], options->paint.alpha);
   rotation   = options->paint.rotation + [self rotation];

   if( ! CGPointIsNull( [self startPoint]))
   {
      if( rotation == 0.0)
      {
         CGContextSetStrokeLinearGradient( context, [self startPoint], [self endPoint], startColor, endColor);
         CGContextStrokeWidth( context, strokeWidth);
         CGContextStroke( context);
         return;
      }
      bounds = CGRectMakeWithOriginAndSize( [self startPoint],
                  CGSizeMake( [self endPoint].x - [self startPoint].x,
                              [self endPoint].y - [self startPoint].y));
   }

   bounds = CGRectRotate( bounds, rotation);
   CGContextSetStrokeLinearGradient( context, CGRectGetOrigin( bounds), CGRectGetOpposite( bounds), startColor, endColor);
   CGContextStrokeWidth( context, strokeWidth);
   CGContextStroke( context);
}

@end


@implementation CGBoxGradient( CGPaintable)

- (void) fillWithBounds:(CGRect) bounds
                options:(struct CGFillOptions *) options
                context:(CGContext *) context
{
   CGColor   startColor, endColor;

   assert( options);

   startColor = CGColorMultiplyAlpha( [self startColor], options->paint.alpha);
   endColor   = CGColorMultiplyAlpha( [self endColor], options->paint.alpha);

   if( ! CGRectIsNull( [self rect]))
      bounds = [self rect];

   CGContextSetFillBoxGradient( context, bounds, [self cornerRadius], startColor, [self feather], endColor);
   CGContextFill( context);
}


- (void) strokeWithBounds:(CGRect) bounds
              strokeWidth:(CGFloat) strokeWidth
                  options:(struct CGStrokeOptions *) options
                  context:(CGContext *) context
{
   CGColor   startColor, endColor;

   assert( options);
   assert( strokeWidth > 0.0f);

   startColor = CGColorMultiplyAlpha( [self startColor], options->paint.alpha);
   endColor   = CGColorMultiplyAlpha( [self endColor], options->paint.alpha);

   if( ! CGRectIsNull( [self rect]))
      bounds = [self rect];

   CGContextSetStrokeBoxGradient( context, bounds, [self cornerRadius], startColor, [self feather], endColor);
   CGContextStrokeWidth( context, strokeWidth);
   CGContextStroke( context);
}

@end


@implementation CGRadialGradient( CGPaintable)

- (void) fillWithBounds:(CGRect) bounds
                options:(struct CGFillOptions *) options
                context:(CGContext *) context
{
   CGColor    startColor, endColor;
   CACircle   circle;

   assert( options);

   startColor = CGColorMultiplyAlpha( [self startColor], options->paint.alpha);
   endColor   = CGColorMultiplyAlpha( [self endColor], options->paint.alpha);

   circle = CACircleIsNull( [self circle]) ? CGRectGetOuterCircle( bounds) : [self circle];

   CGContextSetFillRadialGradient( context, circle, startColor, [self innerRadius], endColor);
   CGContextFill( context);
}


- (void) strokeWithBounds:(CGRect) bounds
              strokeWidth:(CGFloat) strokeWidth
                  options:(struct CGStrokeOptions *) options
                  context:(CGContext *) context
{
   CGColor    startColor, endColor;
   CACircle   circle;

   assert( options);
   assert( strokeWidth > 0.0f);

   startColor = CGColorMultiplyAlpha( [self startColor], options->paint.alpha);
   endColor   = CGColorMultiplyAlpha( [self endColor], options->paint.alpha);

   circle = CACircleIsNull( [self circle]) ? CGRectGetOuterCircle( bounds) : [self circle];

   CGContextSetStrokeRadialGradient( context, circle, startColor, [self innerRadius], endColor);
   CGContextStrokeWidth( context, strokeWidth);
   CGContextStroke( context);
}

@end


void   CGContextFillLinearGradient( CGContext *context, CGPoint start, CGColor startColor, CGPoint end, CGColor endColor)
{
   CGContextSetFillLinearGradient( context, start, end, startColor, endColor);
}

void   CGContextStrokeLinearGradient( CGContext *context, CGPoint start, CGColor startColor, CGPoint end, CGColor endColor, CGFloat strokeWidth)
{
   CGContextSetStrokeLinearGradient( context, start, end, startColor, endColor);
   CGContextStrokeWidth( context, strokeWidth);
   CGContextStroke( context);
}

void   CGContextFillBoxGradient( CGContext *context, CGRect rect, CGFloat cornerRadius, CGColor color, CGFloat feather, CGColor featherColor)
{
   CGContextSetFillBoxGradient( context, rect, cornerRadius, color, feather, featherColor);
}

void   CGContextStrokeBoxGradient( CGContext *context, CGRect rect, CGFloat cornerRadius, CGColor color, CGFloat feather, CGColor featherColor, CGFloat strokeWidth)
{
   rect = CGRectMakeStrokeRect( rect, strokeWidth, CGOutside);
   CGContextSetStrokeBoxGradient( context, rect, cornerRadius, color, feather, featherColor);
   CGContextStrokeWidth( context, strokeWidth);
   CGContextStroke( context);
}

void   CGContextFillRadialGradient( CGContext *context, CACircle circle, CGColor color, CGFloat innerRadius, CGColor innerColor)
{
   CGContextSetFillRadialGradient( context, circle, color, innerRadius, innerColor);
}

void   CGContextStrokeRadialGradient( CGContext *context, CACircle circle, CGColor color, CGFloat innerRadius, CGColor innerColor, CGFloat strokeWidth)
{
   CGRect   rect;

   rect = CGRectMakeStrokeRect( CACircleGetOuterRect( circle), strokeWidth, CGOutside);
   CGContextSetStrokeRadialGradient( context, CGRectGetInnerCircle( rect), color, innerRadius, innerColor);
   CGContextStrokeWidth( context, strokeWidth);
   CGContextStroke( context);
}

void   CGContextFillGradientColors( CGContext *context, CGRect rect, CGColor startColor, CGColor endColor, CGFloat colorRotation)
{
   CGPoint   start, end;

   _linearGradientPoints( rect, colorRotation, 1.0f, YES, &start, &end);
   CGContextSetFillLinearGradient( context, start, end, startColor, endColor);
}

void   CGContextStrokeGradientColors( CGContext *context, CGRect rect, CGColor startColor, CGColor endColor, CGFloat colorRotation, CGFloat strokeWidth)
{
   CGPoint   start, end;

   if( strokeWidth <= 0.0)
      return;
   rect = CGRectMakeStrokeRect( rect, strokeWidth, CGOutside);
   _linearGradientPoints( rect, colorRotation, 1.0f, YES, &start, &end);
   CGContextSetStrokeLinearGradient( context, start, end, startColor, endColor);
   CGContextStrokeWidth( context, strokeWidth);
   CGContextStroke( context);
}
