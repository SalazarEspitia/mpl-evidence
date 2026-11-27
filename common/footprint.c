/* footprint PID[,PID...] ... : prints two numbers, in KB, summed over these processes (macOS only):
 *   the physical footprint now, and the largest physical footprint each process has had in its life.
 * The footprint counts memory the system has compressed or swapped out, which RSS (ps -o rss) leaves out;
 * it's what Activity Monitor shows as Memory. Processes that are gone count as 0.
 * Built on first use by lib.sh into EV_BUILDS/.tools/ (from the owner's repro/footprint.c, plus the peak). */
#include <libproc.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>

int main(int argc, char **argv) {
  unsigned long long now = 0, peak = 0;
  for (int i = 1; i < argc; i++) {
    char *s = argv[i], *tok;
    while ((tok = strsep(&s, ",")) != NULL) {
      if (*tok == '\0') continue;
      struct rusage_info_v4 ri;
      if (proc_pid_rusage(atoi(tok), RUSAGE_INFO_V4, (rusage_info_t *)&ri) == 0) {
        now += ri.ri_phys_footprint;
        peak += ri.ri_lifetime_max_phys_footprint;
      }
    }
  }
  printf("%llu %llu\n", now / 1024, peak / 1024);
  return 0;
}
