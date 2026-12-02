/* asm-probe.c: what the racy accesses of ebr.c compile to (clang -O2 -S, x86-64 and arm64).
 * EBR_leaveQuiescentState and EBR_enterQuiescentState copied from MPLLang/mpl 8fc5819248df (unchanged at ad125186b) runtime/gc/ebr.c
 * (:45-49, :103-134), with GC_state reduced to the two fields they read and rotateAndReclaim left external.
 * Questions: is each access one aligned 8-byte load or store; is epoch loaded once (no re-load between
 * :108, :113, :124, :129 and :133); what does __sync_val_compare_and_swap become; and what is the seq_cst
 * store that follows the concurrent collector's leave (cc_done: concurrent-collection.c:559 and :594, the
 * first atomic operation after EBR_leaveQuiescentState at :1113). */
#include <stddef.h>
#include <stdint.h>
#define PACK(epoch, qbit) ((((size_t)(epoch)) << 1) | ((qbit)&1))
#define UNPACK_EPOCH(announcement) ((announcement) >> 1)
#define UNPACK_QBIT(announcement) ((announcement)&1)
#define SET_Q_TRUE(announcement) ((announcement) | (size_t)1)
#define ANNOUNCEMENT_PADDING 16
struct EBR_local { char limboBags[3][32]; int limboIdx; uint32_t checkNext; } __attribute__((aligned(128)));
typedef struct EBR_shared { size_t epoch; size_t *announce; struct EBR_local *local; void *freeFun; } *EBR_shared;
typedef struct { uint32_t procNumber; uint32_t numberOfProcs; } *GC_state;
void rotateAndReclaim(GC_state s, EBR_shared ebr);

static inline size_t getAnnouncement(EBR_shared ebr, uint32_t pid)
{ return ebr->announce[ANNOUNCEMENT_PADDING * pid]; }
static inline void setAnnouncement(EBR_shared ebr, uint32_t pid, size_t ann)
{ ebr->announce[ANNOUNCEMENT_PADDING * pid] = ann; }

void EBR_enterQuiescentState(GC_state s, EBR_shared ebr)
{
  uint32_t mypid = s->procNumber;
  setAnnouncement(ebr, mypid, SET_Q_TRUE(getAnnouncement(ebr, mypid)));
}

void EBR_leaveQuiescentState(GC_state s, EBR_shared ebr)
{
  uint32_t mypid = s->procNumber;
  uint32_t numProcs = s->numberOfProcs;
  size_t globalEpoch = ebr->epoch;
  size_t myann = getAnnouncement(ebr, mypid);
  size_t myEpoch = UNPACK_EPOCH(myann);
  if (myEpoch != globalEpoch) {
    ebr->local[mypid].checkNext = 0;
    rotateAndReclaim(s, ebr);
  }
  uint32_t otherpid = (ebr->local[mypid].checkNext) % numProcs;
  size_t otherann = getAnnouncement(ebr, otherpid);
  if (UNPACK_EPOCH(otherann) == globalEpoch || UNPACK_QBIT(otherann)) {
    uint32_t c = ++ebr->local[mypid].checkNext;
    if (c >= numProcs)
      __sync_val_compare_and_swap(&(ebr->epoch), globalEpoch, globalEpoch + 1);
  }
  setAnnouncement(ebr, mypid, PACK(globalEpoch, 0));
}

/* concurrent-collection.c:559, :594: __atomic_store_n(&(...->ccstate), CC_DONE, __ATOMIC_SEQ_CST) */
void cc_done(int *ccstate)
{
  __atomic_store_n(ccstate, 3, __ATOMIC_SEQ_CST);
}
