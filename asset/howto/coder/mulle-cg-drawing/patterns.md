<!-- keywords: mulle-cg-drawing, patterns, pixel-perfect, stroke, fill, border, CGRectMakeStrokeRect, CGRectMakeFillRect, polygon -->
# Patterns

## Pixel-perfect bordered rectangle

The most common pattern: a filled rect with a border drawn inside.

```objc
CGRect   strokeRect;
CGRect   fillRect;

// Compute stroke rect (border inside the given rect)
strokeRect = CGRectMakeStrokeRect( rect, strokeWidth, CGInside);

// Compute fill rect (area inside the border)
fillRect = CGRectMakeFillRect( strokeRect, strokeWidth, CGInside);

// Draw
CGContextFillRectWithColor( context, fillRect, backgroundColor);
CGContextStrokeInsideOfRectWithColor( context, strokeRect, strokeWidth, borderColor);
```

Relations:
- `CGInside` — border drawn inside the rect
- `CGOutside` — border drawn outside the rect
- `CGOverlap` — half inside, half outside (nop on stroke rect)

## Fill three pixels horizontally

```objc
// Fills pixels at column 1, 2, 3 in row 1
CGContextFillRectWithColor( context, CGRectMake( 1, 1, 3, 1), color);
```

## Stroke to cover same pixels

Stroke goes perpendicular to the line. Center the stroke through pixel centers:

```objc
// Horizontal line through pixel centers
CGContextStrokeLineWithColor( context,
                              CGPointMake( 1.0, 1.5),
                              CGPointMake( 4.0, 1.5),
                              1.0,
                              color);
```

## Simple filled rounded rect

```objc
CGContextFillRoundedRectWithColor( context, rect, 8.0, color);
```

## Polygon (arbitrary path)

There is no dedicated polygon call. Build the path with the path functions,
then fill or stroke it. The final `CGContextClosePath` is what joins the last
vertex back to the first.

```objc
CGContextBeginPath( context);
CGContextMoveTo( context, CGPointMake( 100.0, 20.0));
CGContextLineTo( context, CGPointMake( 160.0, 80.0));
CGContextLineTo( context, CGPointMake( 40.0, 80.0));
CGContextClosePath( context);

CGContextFillColor( context, color);   // or CGContextStrokeWidth + CGContextStroke
CGContextFill( context);
```

To gradient-fill the polygon, use `CGContextSetFillLinearGradient` (or another
`CGContextSetFill*Gradient`) before `CGContextFill` — see `mulle-cg-paint`.

## Prefer fill over stroke

If you can achieve the same result with a fill, prefer it — no half-pixel offset math needed.
