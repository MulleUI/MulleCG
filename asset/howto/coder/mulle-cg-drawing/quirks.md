<!-- keywords: mulle-cg-drawing, quirks, coordinates, antialiasing, stroke, rotation, CARotation, CGContextRotate -->
# Quirks

- Coordinates address the space between pixels. The first pixel spans 0 to 1. `CGRectMake(0, 0, 1, 1)` fills exactly one pixel.
- Strokes emanate perpendicular to the path. A strokeWidth of 1 covers half a pixel on each side of the line center.
- AntiAliasing only kicks in when geometry doesn't align to pixel boundaries. Use integer coordinates and `CGRectMakeStrokeRect`/`CGRectMakeFillRect` to stay pixel-perfect.
- `CGContextStrokeRectWithColor` strokes centered on the rect edges. Use `CGContextStrokeInsideOfRectWithColor` to keep the stroke fully inside.

## Fill/stroke state and convenience functions

The CGContext carries a current fill paint and a current stroke paint. These are **last-write-wins** — there is no composition or stacking.

- `CGContextSetFillLinearGradient(...)` sets the fill paint to a gradient.
- `CGContextFillColor(ctx, color)` sets the fill paint to a solid color, **replacing** any gradient.
- `CGContextFill(ctx)` draws the current path using whatever fill paint was last set.

**The `*WithColor` convenience functions reset fill state.** They call `CGContextFillColor` internally, so a previously set gradient is gone:

```c
// WRONG: gradient is replaced by red before the fill happens
CGContextSetFillLinearGradient( ctx, start, end, blue, white);
CGContextFillRoundedRectWithColor( ctx, wingRect, 4.0, red);  // fills solid red

// RIGHT: gradient fill, then solid color for a different shape
CGContextSetFillLinearGradient( ctx, start, end, blue, white);
CGContextBeginPath( ctx);
CGContextRect( ctx, bodyRect);
CGContextFill( ctx);                    // uses the gradient

CGContextFillRectWithColor( ctx, wingRect, red);  // now solid red
```

Rule: if you want gradient fills, use `CGContextSetFill*Gradient` + path + bare `CGContextFill()`. Do NOT mix with `*WithColor` convenience functions on the same shape.

## Rotation units (`CARotation`)

`CARotation` is **turns**, not radians: `1.0` is a full turn (360°), `0.25` is
90°, `0.5` is 180°. The origin is twelve o'clock and the coordinate system is
y-down, so positive values turn clockwise on screen.

```c
CGContextRotate( context, CARotation90);    // 0.25 turn = 90°
```

Prefer the named constants over raw fractions:

- `CARotationNone`, `CARotation45` … `CARotation360` — absolute multiples of 45°
- `CARotation90Right` / `CARotation90Left` — directional variants

`CGContextRotate` is a **transform** applied to the current drawing state; it
stays in effect until `CGContextRestore` or a reset transform. Do not confuse it
with paint rotation (`paintWithStartColor:endColor:rotation:`), which rotates the
gradient inside the paint and takes the same `CARotation` unit.

