## 0.3.0











* README now explains how to consume MulleCG as a CMake subproject via `FetchContent/add_subdirectory,` alongside `mulle-sde add`
* path clipping is documented: `CGContextClip` / `CGContextResetClip` bind subsequent drawing to the current path
* multi-stop linear gradients are documented: `CGContextSetFillLinearGradientStops` / `CGContextSetStrokeLinearGradientStops`
* color emoji fonts are documented: `CGContextSetColorEmojiFont` / `CGContextSetColorEmojiFontMem` (optional, may be NULL)
* `CGSharedGPUTextureRegistry` is documented as the per-`shareID` index guaranteeing one `CGSharedGPUTexture` per GPU texture, plus the new `+imageWithImage:nameUTF8String:context:` factory
* **BREAKING** `CGImage` no longer exposes the `sharedGPUTexture` property; texture ownership now flows through the shared registry



* CGContextTextInRect now folds contentMode placement into the returned bounds, so text drawn at bounds.origin lands exactly inside the target rect again
* the pen origin is realigned against the actual ink coverage (visual or metric bounds), fixing offset text
* a repossessed framebuffer is handed back to the scratch pool before a replacement is allocated, avoiding a crash when another thread releases the last reference
* abort() calls are replaced with proper Objective-C exceptions for unregistered shaders, out-of-range gradient indices, images assigned to multiple contexts, and framebuffer backends that fail to override their factory methods



* document polygon drawing via path functions and `CGContextClosePath`
* add `CARotation` units section: turns not radians, y-down clockwise
* document `CGContextSave`/`CGContextRestore` pushing drawing and font stacks
* note `CGContextFillCircleWithGradientColors` takes outer color first
* clarify default `CGTextAlignBaseline` vertical alignment for text calls
* correct renamed helpers `CGRectMakeStrokeRect`/`CGRectMakeFillRect` and `CGOverlap`
* point local references at `asset/dox/api/toc/index.md`




  registry, instead of returning nil.
  building a fresh context-local image; cross-context still requires a
  shareID and a wrapper.

feature: shared GPUTexture ownership via CGSharedGPUTextureRegistry


  shareID 0) and releases it in dealloc.
  `_sharedGPUTexture` as a plain hand-retained ivar (no retained getter, which
  used to manufacture owners and leak textures).
  +imageWithImage:nameUTF8String:context: that extracts the wrapper
  internally and returns a plain CGImage view.

feature: add color emoji font from memory API

feature: add path clipping and multi-stop linear gradient APIs

* new `CGContextClip` and `CGContextResetClip` clip drawing to the current path; backends without path clipping silently ignore them
* new `CGContextSetFillLinearGradientStops` and `CGContextSetStrokeLinearGradientStops` set a linear gradient from an arbitrary number of color stops with explicit positions
* gradients with more than two colors now forward all their stops to the backend instead of approximating with the first and last color


feature: add effect-render setup, render-state boundary and framebuffer depth/stencil options

* new `CGContextSetupForEffectRender()` / `-setupForEffectRender` establish the fixed-function GL state for a self-contained effect pass
* `struct CGUniform` gains `vec3` and `sampler` members with `CGUniformTypeVec3` and `CGUniformTypeSampler`
* new `-imageByRenderingImage:...uniforms:count:target:` renders an effect into a caller-supplied `CGFramebuffer`
* new `CGRenderStateBoundary` protocol defines the backend-neutral contract for handing the render context to foreign render code
* `CGFramebuffer` gains `+framebufferWithBitmapSize:backgroundColor:textureFlags:drawFunction:userInfo:nameUTF8String:context:` and a ``-_didEndFBRender:`` hook
* `CGImageFlagDepth` and `CGImageFlagStencilLess` request depth/stencil RBO attachments; `CGImageFlagRBOLess` is now a deprecated alias
* `CGImage` now preserves premultiplied-alpha encoding in its `bitmapInfo`
* `-useFont:` selects a font through the font function table, making it work for NanoVG, Cairo and other backends
* **BREAKING** `CGContextFillLinearGradient` argument order changed to `(context, start, startColor, end, endColor)`
* **BREAKING** `-repossessRenderedFramebuffer` renamed to `-repossessDrawnFramebuffer` for the same-thread drawn framebuffer


## 0.2.0





* README now shows how to add MulleCG and its full dependency graph as git submodules, `add_subdirectory()` each, and link them with `target_link_libraries()`
* API documentation notes the CMake subproject alternative to adding MulleCG via mulle-sde



* fontconfig is now initialized at most once and finalized via FcFini, eliminating process-lifetime "definitely lost" allocations reported by valgrind when querying or resolving system fonts
* the fontconfig backend no longer leaks its parsed configuration (loaded through libexpat) after system font enumeration or resolution



feature: add native system font backends for Apple, Windows and Android

* Core Text backend resolves and enumerates installed fonts on macOS and iOS
* DirectWrite backend for Windows, bound at runtime so cross-build toolchains need no import library
* Android NDK backend using ASystemFontIterator/AFontMatcher on Android 10 (API 29) and later
* system font descriptors now uniformly report family, style, weight, italic and .ttc/.otc face index across backends


## 0.1.0




feature: add CGNullContext headless drawing context

* new CGNullContext class draws nothing yet keeps full text/layout machinery, so views lay out and hit-test even without a GPU backend
* new no-op/trace drawing function table (CGNullContextFunctionTable) so drawing accessors no longer hit NULL function pointers on the headless context
* new CGNullContextFunctionTableSetTrace/SetTraceFile and -setTraceFile: to log CGContext-level drawing calls as no-ops
* CGNullContextPatchFontFunctionTable keeps real text measurement while no-opping text drawing in font-only contexts
* CGContext now captures an optional Metal surface via -backendMetalLayer and tracks framebuffer textureFlags changes when reusing framebuffers
