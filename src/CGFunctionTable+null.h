//
//  CGFunctionTable+null.h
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
// A drawing vtable whose entries do nothing (optionally tracing the call as a
// CGContext-level operation). Installed by CGNullContext so that the C drawing
// accessors (CGContextFN(ctx)->...) resolve to safe no-ops instead of NULL
// function pointers when there is no GPU backend.
//
#ifndef cgfunctiontable_null_h__
#define cgfunctiontable_null_h__

#include "CGFunctionTable.h"
#include "CGFontFunctionTable.h"

#include <stdio.h>


//
// When YES, each no-op drawing call is logged (as a CGContext-level call, not
// an nvg call). Off by default. Toggle via CGNullContextFunctionTableSetTrace().
//
MULLE_CG_GLOBAL
void   CGNullContextFunctionTableSetTrace( BOOL flag);
MULLE_CG_GLOBAL
BOOL   CGNullContextFunctionTableGetTrace( void);

//
// Sets the trace destination and enables/disables tracing (NULL disables).
// Returns the previous trace file. Used to implement -[CGNullContext setTraceFile:].
//
MULLE_CG_GLOBAL
FILE   *CGNullContextFunctionTableSetTraceFile( FILE *file);

MULLE_CG_GLOBAL
CGFunctionTable   CGNullContextFunctionTable;


//
// Overrides the text *drawing* slots of a font function table with no-ops
// (textColor/textBackgroundColor/clearType/text/textBox/attributedText) and
// wraps the style-setting slots for tracing, leaving the measurement slots
// intact. Used by CGNullContext so text drawing through a font-only context
// does not assert.
//
MULLE_CG_GLOBAL
void   CGNullContextPatchFontFunctionTable( CGFontFunctionTable *table);

#endif
