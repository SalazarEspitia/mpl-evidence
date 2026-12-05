/* ebr-repro: runtime/gc/ebr.c compiled unchanged, in its own translation unit
 * (as in the runtime, where gc.c includes it; here nothing of the harness is
 * visible to it, so nothing is inlined across). Build with -I pointing at a
 * directory holding the ebr.h and ebr.c under test. */
#include "stubs.h"
#define MLTON_GC_INTERNAL_TYPES
#define MLTON_GC_INTERNAL_FUNCS
#include "ebr.h"
#include "ebr.c"
