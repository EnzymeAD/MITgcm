/*
 * Checkpointed time loop for the Enzyme adjoint, as an Enzyme custom rule
 * (ALLOW_ENZYME_TIME_LOOP_RULE in CPP_OPTIONS.h).
 *
 * THE_MAIN_LOOP calls ENZ_CKPT_TIME_LOOP( nTimeSteps, myThid ) instead of
 *
 *   DO iloop = 1, nTimeSteps
 *     CALL ENZ_TIME_STEP( iloop, myThid )
 *   ENDDO
 *
 * (ALLOW_ENZYME_TIME_LOOP_RULE in the_main_loop.F). The loop is registered
 * as a custom derivative (in the generated enzyme_registrations.c, by
 * tools/enzyme_ckpt_regions), so no Enzyme support for checkpointing is
 * needed:
 *
 *   augmented forward pass: binomial checkpointing runs the primal steps
 *     and stores snapshots, up to its first turn (the last step);
 *   reverse pass: the schedule continues; each step to be reversed is
 *     differentiated with a nested __enzyme_autodiff in combined mode
 *     (ENZ_TIME_STEP's primal and adjoint at once), so no tape outlives a
 *     step.
 *
 * The schedule is Tapenade's adBinomial (tools/TAP_support/ADFirstAidKit,
 * compiled into enzyme_registrations.c by tools/enzyme_ckpt_regions). With
 * nTimeSteps-1 snapshots or more it stores every step and recomputes none.
 *
 * The adjoint state lives in the shadows of the COMMON blocks, which the
 * nested derivative shares with the outer one. A snapshot is every COMMON
 * block of the build, whole (the table that tools/enzyme_ckpt_regions
 * generates); smaller snapshots need to know which blocks a step writes.
 *
 * Run-time settings:
 *   ENZYME_CKPT_SNAPSHOTS  number of snapshots, default 4, at most 97
 *   ENZYME_CKPT_VERBOSE    1 summary, 2 every action
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* ---- the schedule: adBinomial.h ---- */
enum { AB_PUSHSNAP = 1, AB_LOOKSNAP, AB_POPSNAP, AB_ADVANCE, AB_FIRSTTURN,
       AB_TURN };
extern void adBinomial_init(int length, int nbSnap, int firstStep);
extern int adBinomial_next(int *action, int *step);
#define AB_MAX_SNAPSHOTS 97 /* the static stacks of adBinomial.c */

/* ---- the snapshot (enzyme_registrations.c); weak, as the table is only
 * generated in builds that call ENZ_CKPT_TIME_LOOP ---- */
extern const int64_t enz_ckpt_nregions __attribute__((weak));
extern void *const enz_ckpt_region_ptr[] __attribute__((weak));
extern const uint64_t enz_ckpt_region_bytes[] __attribute__((weak));
extern const char *const enz_ckpt_region_name[] __attribute__((weak));

/* ---- MITgcm and Enzyme ---- */
extern void enz_time_step_(int *iloop, int *myThid);
extern int enzyme_const, enzyme_strong_zero;
extern void __enzyme_autodiff(void *, ...);

static void ck_fail(const char *m) {
  fprintf(stderr, "ENZ_CKPT: %s\n", m);
  abort();
}

/* ---- run-time state ---- */
static int64_t nsnap = 4;
static int verbose = 0;
static int64_t nreg = 0, snap_bytes = 0;
static void **reg_ptr = NULL;
static uint64_t *reg_bytes = NULL;
/* snapshot buffers: stack[0 .. nstack-1] (adBinomial's snapshots, a stack),
 * last (the state before the last step) and final (the state at the end of
 * the forward pass, put back at the end of the reverse pass) */
static void **stack = NULL;
static void *last = NULL, *final = NULL;
static int64_t depth = 0, nstack = 0;
static int pending_turn = 0; /* the last step (1-based), 0: none */
static struct {
  int64_t fwd, taped, stores, restores;
} stats;

static void *buffer(void **b) {
  if (!*b && !(*b = malloc(snap_bytes ? snap_bytes : 1)))
    ck_fail("out of memory for a snapshot");
  return *b;
}
static void save(void *buf) {
  int64_t i, off = 0;
  for (i = 0; i < nreg; i++) {
    memcpy((char *)buf + off, reg_ptr[i], reg_bytes[i]);
    off += reg_bytes[i];
  }
}
/* Restores happen in the reverse pass only, after COST_FINAL has called
 * TURNOFF_MODEL_IO to switch off the model output for the recomputations
 * (as with TAF and Tapenade). The snapshot holds the output frequencies and
 * flags of the forward run (PARAMS.h and the packages' parameters), so a
 * restore switches the output on again: switch it off again, or recomputed
 * steps would write their output a second time. */
extern void turnoff_model_io_(int *seqFlag, int *myThid);
static int io_thid = 1;
static void load(const void *buf) {
  int64_t i, off = 0;
  int seqFlag = 0;
  for (i = 0; i < nreg; i++) {
    memcpy(reg_ptr[i], (const char *)buf + off, reg_bytes[i]);
    off += reg_bytes[i];
  }
  turnoff_model_io_(&seqFlag, &io_thid);
}

/* CALL ENZ_CKPT_SETUP() */
void enz_ckpt_setup_(void) {
  int64_t i;
  nsnap = getenv("ENZYME_CKPT_SNAPSHOTS") ? atoll(getenv("ENZYME_CKPT_SNAPSHOTS")) : 4;
  verbose = getenv("ENZYME_CKPT_VERBOSE") ? atoi(getenv("ENZYME_CKPT_VERBOSE")) : 0;
  if (!&enz_ckpt_nregions) ck_fail("no snapshot table (tools/enzyme_ckpt_regions)");
  free(reg_ptr);
  free(reg_bytes);
  reg_ptr = calloc(enz_ckpt_nregions + 1, sizeof(void *));
  reg_bytes = calloc(enz_ckpt_nregions + 1, sizeof(uint64_t));
  nreg = 0; snap_bytes = 0;
  for (i = 0; i < enz_ckpt_nregions; i++) {
    if (!enz_ckpt_region_ptr[i]) {
      fprintf(stderr, "ENZ_CKPT: %s not linked, not in the snapshot\n",
              enz_ckpt_region_name[i]);
      continue;
    }
    reg_ptr[nreg] = enz_ckpt_region_ptr[i];
    reg_bytes[nreg] = enz_ckpt_region_bytes[i];
    snap_bytes += reg_bytes[nreg];
    nreg++;
  }
  memset(&stats, 0, sizeof stats);
}

/* CALL ENZ_CKPT_REPORT() */
void enz_ckpt_report_(void) {
  fprintf(stderr,
          "ENZYME_CKPT rule binomial snapshots=%lld: regions=%lld bytes=%lld "
          "forward_steps=%lld taped_steps=%lld stores=%lld restores=%lld\n",
          (long long)nstack, (long long)nreg, (long long)snap_bytes,
          (long long)stats.fwd, (long long)stats.taped,
          (long long)stats.stores, (long long)stats.restores);
}

static void trace(int act, int k) {
  static const char *name[] = {"?", "PUSHSNAP", "LOOKSNAP", "POPSNAP",
                               "ADVANCE", "FIRSTTURN", "TURN"};
  if (verbose > 1)
    fprintf(stderr, "ENZ_CKPT %s %d\n", name[act >= 1 && act <= 6 ? act : 0],
            k);
}

/* step k (1-based) */
static void primal_step(int k, int *myThid) {
  enz_time_step_(&k, myThid);
  stats.fwd++;
}
/* combined derivative of step k: its primal, then its adjoint, from and
 * into the shadows of the COMMON blocks */
static void adjoint_step(int k, int *myThid) {
  __enzyme_autodiff((void *)enz_time_step_, &enzyme_strong_zero,
                    &enzyme_const, &k, &enzyme_const, myThid);
  stats.taped++;
}

/* adBinomial numbers steps from 1: ADVANCE k and (FIRST)TURN k run step k,
 * PUSHSNAP k stores and LOOKSNAP / POPSNAP k restore the state after k
 * steps; POPSNAP also drops that snapshot. */
static void snapshot(int act) {
  switch (act) {
  case AB_PUSHSNAP:
    if (depth >= nstack) ck_fail("binomial: more snapshots than allowed");
    save(buffer(&stack[depth++]));
    stats.stores++;
    break;
  case AB_LOOKSNAP:
  case AB_POPSNAP:
    if (depth == 0) ck_fail("binomial: restore without a snapshot");
    load(stack[depth - 1]);
    if (act == AB_POPSNAP) depth--;
    stats.restores++;
    break;
  }
}

/* The primal: the plain loop. */
void enz_ckpt_time_loop_(int *nTimeSteps, int *myThid) {
  int iloop;
  for (iloop = 1; iloop <= *nTimeSteps; iloop++)
    enz_time_step_(&iloop, myThid);
}

/* Augmented forward pass: the schedule up to its first turn. */
void enz_ckpt_time_loop_fwd_(int *nTimeSteps, int *dnTimeSteps, int *myThid,
                             int *dmyThid) {
  int n = *nTimeSteps, act, k;
  (void)dnTimeSteps; (void)dmyThid;
  if (!reg_ptr) enz_ckpt_setup_();
  if (pending_turn) ck_fail("nested time loops");
  if (n <= 0) return;
  nstack = nsnap < n - 1 ? nsnap : n - 1;
  if (n >= 2 && nstack < 1) ck_fail("ENZYME_CKPT_SNAPSHOTS must be >= 1");
  if (nstack > AB_MAX_SNAPSHOTS) ck_fail("ENZYME_CKPT_SNAPSHOTS must be <= 97");
  stack = calloc(nstack + 1, sizeof(void *));
  depth = 0;
  adBinomial_init(n, (int)nstack, 1);
  while (adBinomial_next(&act, &k)) {
    trace(act, k);
    switch (act) {
    case AB_PUSHSNAP:
      snapshot(act);
      break;
    case AB_ADVANCE:
      primal_step(k, myThid);
      break;
    case AB_FIRSTTURN:
      /* keep the state before the last step, then run it without taping */
      save(buffer(&last));
      pending_turn = k;
      primal_step(k, myThid);
      return;
    default:
      ck_fail("binomial: unexpected action in the forward sweep");
    }
  }
  ck_fail("binomial: no first turn");
}

/* Reverse pass: the rest of the schedule. */
void enz_ckpt_time_loop_rev_(int *nTimeSteps, int *dnTimeSteps, int *myThid,
                             int *dmyThid) {
  int act, k;
  int64_t i;
  (void)nTimeSteps; (void)dnTimeSteps; (void)dmyThid;
  if (!pending_turn) return; /* no steps */
  io_thid = *myThid;
  save(buffer(&final));
  load(last);
  adjoint_step(pending_turn, myThid);
  while (adBinomial_next(&act, &k)) {
    trace(act, k);
    switch (act) {
    case AB_PUSHSNAP:
    case AB_LOOKSNAP:
    case AB_POPSNAP:
      snapshot(act);
      break;
    case AB_ADVANCE:
      primal_step(k, myThid);
      break;
    case AB_TURN:
      adjoint_step(k, myThid);
      break;
    default:
      ck_fail("binomial: unexpected action in the reverse sweep");
    }
  }
  load(final);
  for (i = 0; i < nstack; i++) free(stack[i]);
  free(stack);
  free(last);
  free(final);
  stack = NULL; last = final = NULL;
  pending_turn = 0;
  if (verbose > 0) enz_ckpt_report_();
}
