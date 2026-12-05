/* ebr-repro: the least of the MPL runtime that runtime/gc/ebr.c needs, so that
 * ebr.c (and ebr.h) can be compiled unchanged into a stand-alone test.
 *
 * ebr.c uses: GC_state's procNumber and numberOfProcs; the chunk-list calls of
 * EBR_retire and rotateAndReclaim (a limbo bag is a chunk list whose chunks
 * hold retired pointers); BLOCK_FOR_EBR; assert; malloc. Here a chunk is a
 * malloc'd block with a header {next, frontier, limit}; the signatures follow
 * runtime/gc/chunk.h at ad125186b (the purpose and closure arguments are
 * ignored). Only the processor that owns a limbo bag touches it, as in MPL.
 */
#ifndef EBR_REPRO_STUBS_H
#define EBR_REPRO_STUBS_H

#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>

#ifdef EBR_ASSERT
#include <assert.h>
#else
/* The release runtime's assert (util/assert.h with ASSERT=0) is a no-op. */
#define assert(e) ((void)0)
#endif

typedef unsigned char *pointer;

typedef struct GC_state {
  uint32_t procNumber;
  uint32_t numberOfProcs;
} *GC_state;

typedef struct HM_chunk {
  struct HM_chunk *nextChunk;
  pointer frontier;
  pointer limit;
  uint64_t pad; /* keeps the payload 16-byte aligned */
} *HM_chunk;

struct HM_chunkList {
  HM_chunk firstChunk;
  HM_chunk lastChunk;
};
typedef struct HM_chunkList *HM_chunkList;

enum BlockPurpose { BLOCK_FOR_EBR };
typedef void *writeFreedBlockInfoFnClosure;

#define STUB_CHUNK_BYTES 4096

static inline HM_chunk HM_getChunkListFirstChunk(HM_chunkList l) { return l->firstChunk; }
static inline HM_chunk HM_getChunkListLastChunk(HM_chunkList l) { return l->lastChunk; }
static inline pointer HM_getChunkStart(HM_chunk c) { return (pointer)(c + 1); }
static inline pointer HM_getChunkFrontier(HM_chunk c) { return c->frontier; }
static inline size_t HM_getChunkSizePastFrontier(HM_chunk c) { return (size_t)(c->limit - c->frontier); }
static inline void HM_updateChunkFrontierInList(HM_chunkList l, HM_chunk c, pointer f) { (void)l; c->frontier = f; }
static inline void HM_initChunkList(HM_chunkList l) { l->firstChunk = NULL; l->lastChunk = NULL; }

static inline HM_chunk HM_allocateChunkWithPurpose(GC_state s, HM_chunkList l, size_t bytes, enum BlockPurpose p)
{
  (void)s; (void)p;
  size_t sz = STUB_CHUNK_BYTES;
  if (bytes + sizeof(struct HM_chunk) > sz) sz = bytes + sizeof(struct HM_chunk);
  HM_chunk c = malloc(sz);
  if (c == NULL) abort();
  c->nextChunk = NULL;
  c->frontier = HM_getChunkStart(c);
  c->limit = (pointer)c + sz;
  if (l->lastChunk) l->lastChunk->nextChunk = c; else l->firstChunk = c;
  l->lastChunk = c;
  return c;
}

static inline void HM_freeChunksInListWithInfo(GC_state s, HM_chunkList l, writeFreedBlockInfoFnClosure f, enum BlockPurpose p)
{
  (void)s; (void)f; (void)p;
  HM_chunk c = l->firstChunk;
  while (c) { HM_chunk n = c->nextChunk; free(c); c = n; }
  l->firstChunk = NULL; l->lastChunk = NULL;
}

#endif
