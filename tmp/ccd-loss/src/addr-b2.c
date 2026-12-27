/* tests/model-holes-20261222/common/addr.c (2026-12-22): where an int array is and how the collector sees it, for
 * the tests' diagnostic lines. Linked by compile.sh. It reads the runtime's records directly (the runtime's own
 * functions are not visible to a linked file), so it follows MPL main 41dbc1ad9: the header is the word before the
 * first element (pin.h, entanglement-suspects.h, object.h); a chunk starts at the block boundary below the object
 * (chunk.h, HM_getChunkOf; the block size is max(page size, 4096), init.c); its first word is its union-find node,
 * whose representative chain ends at the node whose payload is the heap record, which has its depth at offset 8
 * (chunk.c HM_getLevelHead; hierarchical-heap.h). */
#include <stdint.h>
#include <unistd.h>

uint64_t mh_addr(void *p) { return (uint64_t)(uintptr_t)p; }

/* Packed as tests/ent-holes' Probe.examine (common.sml, decode): bit 0 the header is a forwarding pointer;
 * bits 1-2 pin type (0 none, 2 down, 3 any); bit 3 suspect; bits 8-15 unpin depth; bits 16-23 the heap's depth. */
uint64_t mh_state(void *p) {
  uint64_t h = *(uint64_t *)((char *)p - 8);
  uint64_t r = 0;
  if (!(h & 1)) r |= 1;
  else {
    r |= ((h >> 28) & 3) << 1;
    r |= ((h >> 30) & 1) << 3;
    r |= ((h >> 20) & 0xFF) << 8;
  }
  long bs = sysconf(_SC_PAGESIZE);
  if (bs < 4096) bs = 4096;
  void **chunk = (void **)((uintptr_t)p & ~((uintptr_t)bs - 1));
  void **uf = (void **)chunk[0];
  int guard = 0;
  while (uf && uf[0] && guard++ < 64) uf = (void **)uf[0];
  if (uf && uf[1]) r |= ((uint64_t)(*(uint32_t *)((char *)uf[1] + 8) & 0xFF)) << 16;
  else r |= 0xFFull << 16;
  return r;
}

/* 2026-12-23, tests/p82-drops-20261223: the heap record of p's chunk, as a number, to tell two heaps apart. */
uint64_t mh_heap(void *p) {
  long bs = sysconf(_SC_PAGESIZE);
  if (bs < 4096) bs = 4096;
  void **uf = (void **)((void **)((uintptr_t)p & ~((uintptr_t)bs - 1)))[0];
  int guard = 0;
  while (uf && uf[0] && guard++ < 64) uf = (void **)uf[0];
  return uf ? (uint64_t)(uintptr_t)uf[1] : 0;
}

/* 2026-12-25, tests/cc-chain-20261225/b2: the same by address, so that the program need not hold the object. A chunk's
 * magic (chunk.h, offset 80) is 0xcafeface while the chunk is in use and 0xfacefade from HM_freeChunkWithInfo until the
 * blocks are used again; numSuspects is at offset 84. */
static char *b2_chunk(uint64_t w) {
  long bs = sysconf(_SC_PAGESIZE);
  if (bs < 4096) bs = 4096;
  return (char *)(uintptr_t)(w & ~((uint64_t)bs - 1));
}
/* 0 in use, 1 freed and not used again, 2 anything else */
uint64_t b2_magic(uint64_t w) {
  uint32_t m = *(volatile uint32_t *)(b2_chunk(w) + 80);
  return m == 0xcafeface ? 0 : m == 0xfacefade ? 1 : 2;
}
uint64_t b2_nsus(uint64_t w) { return *(volatile uint32_t *)(b2_chunk(w) + 84); }
uint64_t b2_heap(uint64_t w) { return b2_magic(w) ? 0 : mh_heap((void *)(uintptr_t)w); }
uint64_t b2_state(uint64_t w) { return b2_magic(w) ? 0 : mh_state((void *)(uintptr_t)w); }
