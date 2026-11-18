//
//  CGSharedGPUTextureRegistry.h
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
#ifdef __has_include
# if __has_include( "CGImage.h")
#  import "CGImage.h"
# endif
#endif

// we want "import.h" always anyway
#import "import.h"

@class CGSharedGPUTexture;


//
// The processor-wide index from GPU texture name to its CGSharedGPUTexture.
// GPU texture names are only unique inside graphics sharing groups, so each
// shareID gets its own registry. All contexts of a sharing group look up the
// same registry, therefore they also share the same CGSharedGPUTexture objects.
//
// The registry does NOT retain its values, the CGImages do. Its lock makes
// lookup-and-retain and last-release-and-remove atomic, so two contexts cannot
// create two wrappers for one GPU texture.
//
@interface CGSharedGPUTextureRegistry : NSObject < MulleObjCThreadSafe >
{
   struct mulle_map      _textures;
   mulle_thread_mutex_t  _lock;
   NSUInteger            _shareID;
}

+ (instancetype) registryForShareID:(NSUInteger) shareID;

// Returns a +1 retained wrapper for the GPU texture, creating it on first sight.
// The caller owns the reference and releases it via -releaseSharedGPUTexture:
// when the image goes away.
- (CGSharedGPUTexture *) sharedGPUTextureForGPUTexture:(CGGPUTextureID) gpuTexture;

// Call with the wrapper still retained. While holding the lock it checks if
// this is the last retain, removes the map entry and releases the wrapper.
// Returns YES if this was the last owner, so the caller must delete the GPU
// texture. Returns NO if other images (in any sharing context) still own it.
- (BOOL) releaseSharedGPUTexture:(CGSharedGPUTexture *) sharedGPUTexture;

// Diagnostic only. Does not retain.
- (CGSharedGPUTexture *) _sharedGPUTextureForGPUTexture:(CGGPUTextureID) gpuTexture;

@end
