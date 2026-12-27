/* tests/model-holes-20261222/common/addr.c (2026-12-22): where an int array is and how the collector sees it, for
 * the tests' diagnostic lines. Linked by compile.sh. It reads the runtime's records directly (the runtime's own
 * functions are not visible to a linked file), so it follows MPL main 41dbc1ad9: the header is the word before the
 * first element (pin.h, entanglement-suspects.h, object.h); a chunk starts at the block boundary below the object
 * (chunk.h, HM_getChunkOf; the block size is max(page size, 4096), init.c); its first word is its union-find node,
 * whose representative chain ends at the node whose payload is the heap record, which has its depth at offset 8
 * (chunk.c HM_getLevelHead; hierarchical-heap.h). */
#ifdef __linux__
#define _GNU_SOURCE   /* process_vm_readv */
#endif
#include <stdint.h>
#include <unistd.h>
#ifdef __linux__
#include <sys/uio.h>
#else
#include <mach/mach.h>
#include <mach/mach_vm.h>
#endif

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

/* 2026-12-25, tests/cc-chain-20261225/e: heap records and objects by address (a word is not a root, so looking keeps nothing alive).
 * Offsets in the heap record: offsets.c, for main 41dbc1ad9 (the four fix builds have the same headers). */
/* Once o's chunk is free its first word can be anything, so read through the kernel: 0 where nothing is mapped. */
static uint64_t peek(uint64_t a) {
#ifdef __linux__
  uint64_t v = 0;
  struct iovec to = { &v, 8 }, from = { (void *)(uintptr_t)a, 8 };
  return process_vm_readv(getpid(), &to, 1, &from, 1, 0) == 8 ? v : 0;
#else
  uint64_t v = 0; mach_vm_size_t n = 0;
  if (mach_vm_read_overwrite(mach_task_self(), a, 8, (mach_vm_address_t)(uintptr_t)&v, &n) != KERN_SUCCESS || n != 8) return 0;
  return v;
#endif
}
/* 0: the chunk has no heap (freed); 1: its first word isn't a heap's node (freed, the word used for something else) */
uint64_t mh_heapw(uint64_t p) {
  uint64_t bs = (uint64_t)sysconf(_SC_PAGESIZE), uf = peek(p & ~(bs - 1)), up;
  if (!uf) return 0;
  for (int guard = 0; guard < 64 && (up = peek(uf)) != 0; guard++) uf = up;
  up = peek(uf + 8);                     /* the heap record; its first word points back to its node */
  return up && peek(up) == uf ? up : 1;
}
uint64_t mh_statew(uint64_t p) { return mh_state((void *)(uintptr_t)p); }
/* the raw first field of an array of arrays, without the read barrier */
uint64_t mh_raw(void *p) { return *(volatile uint64_t *)p; }
void mh_rawset(void *p, void *q) { *(void *volatile *)p = q; }
/* the state of a heap record's CC: 0 not registered, 1 registered, 2 collecting, 3 done */
int32_t mh_ccstate(uint64_t h) { return h ? __atomic_load_n((int32_t *)(uintptr_t)(h + 212), __ATOMIC_ACQUIRE) : -1; }
/* how many CCs hang off this primary heap (subHeapForCC) */
int32_t mh_chain(uint64_t h) {
  int32_t n = 0;
  while (h && n < 64) { h = *(uint64_t *)(uintptr_t)(h + 48); if (h) n++; }
  return n;
}
uint64_t mh_size(uint64_t h) { return h ? *(uint64_t *)(uintptr_t)(h + 40) : 0; }
/* suspects counted in the chunk of the object at p */
int32_t mh_nsus(uint64_t p) {
  long bs = sysconf(_SC_PAGESIZE);
  return *(int32_t *)(uintptr_t)((p & ~((uint64_t)bs - 1)) + 84);
}
/* how many of the n 8-byte words at p differ from want; *(the first one that differs) by mh_first */
int64_t mh_scan(uint64_t p, int64_t n, int64_t want) {
  int64_t bad = 0;
  for (int64_t i = 0; i < n; i++) if (((volatile int64_t *)(uintptr_t)p)[i] != want) bad++;
  return bad;
}
int64_t mh_first(uint64_t p, int64_t n, int64_t want) {
  for (int64_t i = 0; i < n; i++) { int64_t v = ((volatile int64_t *)(uintptr_t)p)[i]; if (v != want) return v; }
  return want;
}
/* the array's length word (two words before the first element: counter, length, header) */
int64_t mh_len(uint64_t p) { return ((volatile int64_t *)(uintptr_t)p)[-2]; }
