/* exist.c: do the racy pairs of MaPLe's EBR exist in the C11 sense?
 *
 * Each pair, exactly as written at MPLLang/mpl 8fc5819248df (unchanged at ad125186b) (runtime/gc/ebr.c, ebr.h), between two processors
 * that share one EBR_shared, laid out as EBR_new (ebr.c:80-101) lays it out: the struct and the announcement
 * array come from malloc, the array is padded 16 words per processor (ANNOUNCEMENT_PADDING, ebr.c:33).
 * GenMC under RC11 reports a non-atomic race when two conflicting accesses, at least one of them not atomic,
 * are not ordered by happens-before. Nothing here synchronises the two threads (pthread_create orders only
 * the initialisation), which is also the case in MPL: the EBR calls are reached from enter() and the
 * collectors on every processor with no lock or other ordering between them.
 *
 * Pairs (-D):
 *   PAIR_EPOCH  P0 leave's plain read of epoch (ebr.c:108) vs P1's CAS that advances it (ebr.c:129)
 *   PAIR_ANN    P0 leave's plain store of its announcement (ebr.c:133) vs P1's plain read of it (ebr.c:123)
 *   PAIR_QBIT   P0's enterQuiescentState, a plain read-modify-write of its announcement (ebr.c:48)
 *               vs P1's plain read of it (ebr.c:123)
 *   PAIR_EPOCH_CAS  control: two CASes of epoch (both atomic): no race expected
 */
#include <assert.h>
#include <pthread.h>
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>

#define NP 2
#define ANNOUNCEMENT_PADDING 16
#define PACK(epoch, qbit) ((((size_t)(epoch)) << 1) | ((qbit)&1))
#define UNPACK_EPOCH(a) ((a) >> 1)
#define UNPACK_QBIT(a) ((a)&1)
#define SET_Q_TRUE(a) ((a) | (size_t)1)

/* ebr.h: struct EBR_shared (local and freeFun not used here) */
struct EBR_shared {
  size_t epoch;
  size_t *announce;
  void *local;
  void *freeFun;
};
typedef struct EBR_shared *EBR_shared;

_Static_assert(sizeof(size_t) == 8, "LP64: epoch and each announcement are one 8-byte word");
_Static_assert(offsetof(struct EBR_shared, epoch) == 0, "epoch is the first word of a malloc'd struct");

EBR_shared ebr;

static size_t getAnnouncement(uint32_t pid) { return ebr->announce[ANNOUNCEMENT_PADDING * pid]; } /* ebr.c:35-38 */
static void setAnnouncement(uint32_t pid, size_t a) { ebr->announce[ANNOUNCEMENT_PADDING * pid] = a; } /* :40-43 */

void *p0(void *arg)
{
  (void)arg;
#if defined(PAIR_EPOCH)
  size_t globalEpoch = ebr->epoch;                 /* ebr.c:108, plain */
  assert(globalEpoch <= 1);
#elif defined(PAIR_ANN)
  setAnnouncement(0, PACK(1, 0));                  /* ebr.c:133, plain */
#elif defined(PAIR_QBIT)
  setAnnouncement(0, SET_Q_TRUE(getAnnouncement(0)));  /* ebr.c:48, plain */
#elif defined(PAIR_EPOCH_CAS)
  __sync_val_compare_and_swap(&(ebr->epoch), 0, 1);    /* ebr.c:129 */
#endif
  return NULL;
}

void *p1(void *arg)
{
  (void)arg;
#if defined(PAIR_EPOCH) || defined(PAIR_EPOCH_CAS)
  __sync_val_compare_and_swap(&(ebr->epoch), 0, 1);    /* ebr.c:129 */
#else
  size_t otherann = getAnnouncement(0);                /* ebr.c:123, plain */
  assert(UNPACK_EPOCH(otherann) <= 1);
#endif
  return NULL;
}

int main(void)
{
  /* EBR_new (ebr.c:80-101) */
  ebr = malloc(sizeof(struct EBR_shared));
  ebr->epoch = 0;
  ebr->announce = malloc(NP * ANNOUNCEMENT_PADDING * sizeof(size_t));
  for (uint32_t i = 0; i < NP; i++)
    setAnnouncement(i, PACK(0, 0));
  /* word-aligned: malloc returns memory aligned for any fundamental type (at least 8 bytes on LP64) */
  assert(((uintptr_t)&ebr->epoch) % sizeof(size_t) == 0);
  assert(((uintptr_t)&ebr->announce[ANNOUNCEMENT_PADDING]) % sizeof(size_t) == 0);

  pthread_t a, b;
  pthread_create(&a, NULL, p0, NULL);
  pthread_create(&b, NULL, p1, NULL);
  pthread_join(a, NULL);
  pthread_join(b, NULL);
  free(ebr->announce);
  free(ebr);
  return 0;
}
