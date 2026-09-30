/*
 * Checkpointed time loop for the Enzyme adjoint (ALLOW_ENZYME_CHECKPOINTING).
 *
 * THE_MAIN_LOOP calls ENZ_CKPT_TIME_LOOP instead of its DO iloop loop. That
 * is the loop
 *
 *   DO iloop = 1, nTimeSteps
 *     CALL ENZ_TIME_STEP( iloop, myThid )
 *   ENDDO
 *
 * written as Enzyme's __enzyme_checkpoint_for: outside differentiation it
 * runs the loop, in the reverse pass a checkpointing scheme decides which
 * steps to snapshot and recompute, and Enzyme keeps the tape of one step at
 * a time. Snapshots hold the globals (COMMON blocks) the step writes, or
 * reads while other code writes them; Enzyme finds them itself.
 *
 * ENZ_CKPT_SETUP, called before enzyme_autodiff, picks the scheme from the
 * environment:
 *   ENZYME_CKPT            revolve (default), periodic, storeall
 *   ENZYME_CKPT_SNAPSHOTS  snapshot slots (revolve) or segments (periodic),
 *                          default 4
 *   ENZYME_CKPT_VERBOSE    0 (default), 1 summary, 2 every action
 * ENZ_CKPT_REPORT prints what the schedule did.
 */

/* Without Enzyme's checkpointing header (an Enzyme build without
 * vc/llvm-checkpointing) this file is empty; ALLOW_ENZYME_CHECKPOINTING
 * then cannot be used. */
#if __has_include(<enzyme/checkpoint.h>)

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <enzyme/checkpoint.h>

extern void enz_time_step_(int *iloop, int *myThid);

static const EnzymeCheckpointScheme *enz_ckpt_scheme = &EnzymeCkptRevolve;
static const char *enz_ckpt_name = "revolve";
static EnzymeCkptStats enz_ckpt_stats;
static EnzymeCkptConfig enz_ckpt_config = {4, 0, NULL, 0, &enz_ckpt_stats};

/* The step: iloop = i, by value as the checkpointing marker wants it. */
static void enz_step(int64_t i, int *myThid) {
  int iloop = (int)i;
  enz_time_step_(&iloop, myThid);
}

/* CALL ENZ_CKPT_TIME_LOOP( nTimeSteps, myThid ) */
void enz_ckpt_time_loop_(int *nTimeSteps, int *myThid) {
  __enzyme_checkpoint_for((void *)enz_step, (int64_t)1, (int64_t)*nTimeSteps,
                          enzyme_scheme, enz_ckpt_scheme, &enz_ckpt_config,
                          myThid);
}

/* CALL ENZ_CKPT_SETUP() */
void enz_ckpt_setup_(void) {
  const char *s = getenv("ENZYME_CKPT");
  if (s && !strcmp(s, "periodic")) {
    enz_ckpt_scheme = &EnzymeCkptPeriodic;
    enz_ckpt_name = "periodic";
  } else if (s && !strcmp(s, "storeall")) {
    enz_ckpt_scheme = &EnzymeCkptStoreAll;
    enz_ckpt_name = "storeall";
  } else {
    enz_ckpt_scheme = &EnzymeCkptRevolve;
    enz_ckpt_name = "revolve";
  }
  s = getenv("ENZYME_CKPT_SNAPSHOTS");
  enz_ckpt_config.snapshots = s ? atoll(s) : 4;
  s = getenv("ENZYME_CKPT_VERBOSE");
  enz_ckpt_config.verbose = s ? atoi(s) : 0;
  memset(&enz_ckpt_stats, 0, sizeof(enz_ckpt_stats));
}

/* CALL ENZ_CKPT_REPORT() */
void enz_ckpt_report_(void) {
  fprintf(stderr,
          "ENZYME_CKPT %s snapshots=%lld: forward_steps=%lld "
          "taped_steps=%lld stores=%lld restores=%lld max_slots=%lld "
          "max_bytes=%llu\n",
          enz_ckpt_name, (long long)enz_ckpt_config.snapshots,
          (long long)enz_ckpt_stats.forward_steps,
          (long long)enz_ckpt_stats.taped_steps,
          (long long)enz_ckpt_stats.stores,
          (long long)enz_ckpt_stats.restores,
          (long long)enz_ckpt_stats.max_slots,
          (unsigned long long)enz_ckpt_stats.max_bytes);
}

#endif /* __has_include(<enzyme/checkpoint.h>) */
