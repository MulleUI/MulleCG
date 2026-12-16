//
//  CGSharedGPUTextureRegistry.m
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
#import "CGSharedGPUTextureRegistry.h"

#import "import-private.h"

#import "CGImage.h"
#import "CGTypes.h"


@implementation CGSharedGPUTextureRegistry

// shareID -> registry. The registries are retained, because they are meant to
// live as long as the process, so lookups never resurrect a stale registry.
// shareID 0 (unshared contexts) is deliberately excluded: those contexts must
// not see each other's textures.
static struct mulle_map   RegistryMap;

// MEMO: not super happy about this, i wish this would be more low level and
// each CGSharedGPUTextureRegistry would be passed along instead of a shareID
// a nil registry would mean sharedID 0, no sharing
// maybe next release

static struct
{
   struct mulle_container_keyvaluecallback   callback;
   struct mulle_container_keyvaluecallback   textureCallback;
   mulle_thread_mutex_t                      lock;
} ClassStatic;


+ (void) initialize
{
   if( MulleObjCClassGetID( self) != @selector( CGSharedGPUTextureRegistry))
      return;

   ClassStatic.callback.keycallback          = mulle_container_keycallback_nonowned_pointer;
   ClassStatic.callback.valuecallback        = mulle_container_valuecallback_nonowned_pointer;
   ClassStatic.textureCallback.keycallback   = mulle_container_keycallback_nonowned_pointer;
   ClassStatic.textureCallback.valuecallback = mulle_container_valuecallback_nonowned_pointer;

   mulle_thread_mutex_init( &ClassStatic.lock);
   _mulle_map_init( &RegistryMap, 0, &ClassStatic.callback,
                    &mulle_stdlib_allocator);
}


+ (void) deinitialize
{
   void                         *key;
   CGSharedGPUTextureRegistry   *registry;

   if( MulleObjCClassGetID( self) != @selector( CGSharedGPUTextureRegistry))
      return;

   //
   // The registries live as long as the process, but the universe is going
   // away now. Release them, so that they don't look like a leak to a memory
   // checker at exit.
   //
   mulle_map_for( &RegistryMap, key, registry)
   {
      [registry release];
   }

   mulle_map_done( &RegistryMap);
   mulle_thread_mutex_done( &ClassStatic.lock);
}


+ (instancetype) registryForShareID:(NSUInteger) shareID
{
   CGSharedGPUTextureRegistry   *registry;
   void                         *key;

   assert( shareID);

   // The key is the integer value itself, not the address of a local variable.
   // Never hand mulle_map a pointer to a stack temporary as a key.
   key = (void *) shareID;
   mulle_thread_mutex_do( ClassStatic.lock)
   {
      registry = mulle_map_get( &RegistryMap, key);
      if( ! registry)
      {
         registry = [[self alloc] init];
         registry->_shareID = shareID;
         mulle_map_set( &RegistryMap, key, registry);
      }
   }
   return( registry);
}


- (instancetype) init
{
   struct mulle_allocator   *allocator;

   allocator = MulleObjCInstanceGetAllocator( self);

   // mulle_map keeps the callback pointer, so it must outlive this object.
   _mulle_map_init( &_textures, 0, &ClassStatic.textureCallback, allocator);
   mulle_thread_mutex_init( &_lock);
   return( self);
}


- (void) dealloc
{
   assert( ! mulle_map_get_count( &_textures));
   mulle_map_done( &_textures);
   mulle_thread_mutex_done( &_lock);
   [super dealloc];
}


- (CGSharedGPUTexture *) sharedGPUTextureForGPUTexture:(CGGPUTextureID) gpuTexture
{
   CGSharedGPUTexture   *sharedGPUTexture;

   assert( gpuTexture);

   mulle_thread_mutex_do( _lock)
   {
      sharedGPUTexture = mulle_map_get( &_textures, gpuTexture);
      if( ! sharedGPUTexture)
      {
         sharedGPUTexture = [[CGSharedGPUTexture alloc] initWithGPUTexture:gpuTexture];
         if( sharedGPUTexture)
            mulle_map_set( &_textures, gpuTexture, sharedGPUTexture);
      }
      else
         [sharedGPUTexture retain];
   }
   return( sharedGPUTexture);
}


- (BOOL) releaseSharedGPUTexture:(CGSharedGPUTexture *) sharedGPUTexture
{
   BOOL   last;

   if( ! sharedGPUTexture)
      return( YES);

   mulle_thread_mutex_do( _lock)
   {
      last = [sharedGPUTexture retainCount] == 1;
      if( last)
      {
         assert( mulle_map_get( &_textures, [sharedGPUTexture gpuTexture]) == sharedGPUTexture);
         mulle_map_remove( &_textures, [sharedGPUTexture gpuTexture]);
      }
      [sharedGPUTexture release];
   }
   return( last);
}


- (CGSharedGPUTexture *) _sharedGPUTextureForGPUTexture:(CGGPUTextureID) gpuTexture
{
   CGSharedGPUTexture   *sharedGPUTexture;

   mulle_thread_mutex_do( _lock)
   {
      sharedGPUTexture = mulle_map_get( &_textures, gpuTexture);
   }
   return( sharedGPUTexture);
}

@end
