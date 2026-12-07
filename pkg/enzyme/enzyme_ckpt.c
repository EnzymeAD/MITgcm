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
 *   augmented forward pass: a checkpointing schedule runs the primal steps
 *     and stores snapshots, up to its first turn (FIRSTUTURN);
 *   reverse pass: the schedule continues; each step to be reversed is
 *     differentiated with a nested __enzyme_autodiff in combined mode
 *     (ENZ_TIME_STEP's primal and adjoint at once), so no tape outlives a
 *     step.
 *
 * The adjoint state lives in the shadows of the COMMON blocks, which the
 * nested derivative shares with the outer one (one LTO module). A snapshot
 * is every COMMON block of the build, whole (the table that
 * tools/enzyme_ckpt_regions generates); smaller snapshots need to know
 * which blocks a step writes.
 *
 * The schedule speaks the action protocol of Revolve / Checkpointing.jl
 * through a scheme table with the layout of Enzyme's checkpoint scheme ABI
 * (version 1), so Checkpointing.jl's schedules compiled with juliac
 * (libckptjl.so) plug in unchanged. Chosen at run time:
 *   ENZYME_CKPT            storeall (default, built in), jl-revolve,
 *                          jl-periodic (libckptjl.so via dlopen)
 *   ENZYME_CKPT_SNAPSHOTS  slots (revolve) or segments (periodic), default 4
 *   ENZYME_CKPT_LIB        path of libckptjl.so (default: found by dlopen)
 *   ENZYME_CKPT_VERBOSE    1 summary, 2 every action
 */
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* ---- the scheme ABI (layout of enzyme/checkpoint.h, version 1) ---- */
enum {
  CK_NONE = 0, CK_STORE = 1, CK_RESTORE = 2, CK_FORWARD = 3,
  CK_FIRSTUTURN = 4, CK_UTURN = 5, CK_ERROR = 6, CK_DONE = 7
};
typedef struct {
  int32_t flag;
  int64_t iteration, startiteration, cpnum;
} ck_action;
typedef struct {
  void *ptr;
  uint64_t bytes;
  uint32_t addrspace, flags;
} ck_region;
typedef struct {
  uint32_t version;
  void *(*init)(void *data, int64_t nsteps, uint64_t snapshot_bytes);
  void (*next_action)(void *state, ck_action *out);
  void (*store)(void *state, int64_t slot, int64_t step, const ck_region *r,
                uint64_t n);
  void (*restore)(void *state, int64_t slot, int64_t step, const ck_region *r,
                  uint64_t n);
  void (*set_nsteps)(void *state, int64_t nsteps);
  void (*finalize)(void *state);
  void *save_state, *load_state, *set_paths;
} ck_scheme;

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

/* ---- built-in StoreAll: a snapshot before every step ---- */
typedef struct {
  int64_t n, next, bytes, nslots;
  void **slot; /* index = slot + 2 */
  int phase;   /* 0 forward stores, 1 reverse */
} sa_state;

static void *sa_init(void *data, int64_t n, uint64_t bytes) {
  sa_state *s = calloc(1, sizeof(*s));
  (void)data;
  s->n = n;
  s->bytes = bytes;
  s->nslots = n + 2;
  s->slot = calloc(s->nslots, sizeof(void *));
  return s;
}
/* store 0, fwd 1, store 1, fwd 2, ..., store n-2, fwd n-1, firstuturn n;
 * then restore n-2, uturn n-1, ..., restore 0, uturn 1, done. */
static void sa_next(void *st, ck_action *a) {
  sa_state *s = st;
  memset(a, 0, sizeof(*a));
  if (s->n == 0) { a->flag = CK_DONE; return; }
  if (s->phase == 0) {
    int64_t j = s->next / 2;
    if (j == s->n - 1) {
      a->flag = CK_FIRSTUTURN; a->iteration = s->n; a->startiteration = j;
      s->phase = 1; s->next = s->n - 2;
      return;
    }
    if (s->next % 2 == 0) {
      a->flag = CK_STORE; a->iteration = j; a->startiteration = j; a->cpnum = j;
    } else {
      a->flag = CK_FORWARD; a->startiteration = j; a->iteration = j + 1;
    }
    s->next++;
    return;
  }
  /* reverse: s->next counts down; even half restore, odd half uturn */
  if (s->next < 0) { a->flag = CK_DONE; return; }
  if (s->phase == 1) {
    a->flag = CK_RESTORE; a->iteration = s->next; a->cpnum = s->next;
    s->phase = 2;
  } else {
    a->flag = CK_UTURN; a->iteration = s->next + 1; a->startiteration = s->next;
    s->phase = 1; s->next--;
  }
}
static void sa_put(void *st, int64_t slot, int64_t step, const ck_region *r,
                   uint64_t n) {
  sa_state *s = st;
  uint64_t i, off = 0;
  (void)step;
  if (slot + 2 >= s->nslots) ck_fail("storeall: slot out of range");
  if (!s->slot[slot + 2]) s->slot[slot + 2] = malloc(s->bytes ? s->bytes : 1);
  for (i = 0; i < n; i++) {
    memcpy((char *)s->slot[slot + 2] + off, r[i].ptr, r[i].bytes);
    off += r[i].bytes;
  }
}
static void sa_get(void *st, int64_t slot, int64_t step, const ck_region *r,
                   uint64_t n) {
  sa_state *s = st;
  uint64_t i, off = 0;
  (void)step;
  if (slot + 2 >= s->nslots || !s->slot[slot + 2])
    ck_fail("storeall: restore of an empty slot");
  for (i = 0; i < n; i++) {
    memcpy(r[i].ptr, (char *)s->slot[slot + 2] + off, r[i].bytes);
    off += r[i].bytes;
  }
  /* a step's snapshot is not needed after its turn */
  if (slot >= 0) { free(s->slot[slot + 2]); s->slot[slot + 2] = NULL; }
}
static void sa_finalize(void *st) {
  sa_state *s = st;
  int64_t i;
  for (i = 0; i < s->nslots; i++) free(s->slot[i]);
  free(s->slot);
  free(s);
}
static const ck_scheme sa_scheme = {1, sa_init, sa_next, sa_put, sa_get,
                                    NULL, sa_finalize, NULL, NULL, NULL};

/* ---- run-time state ---- */
static const ck_scheme *scheme = &sa_scheme;
static void *scheme_data = NULL, *jl_free = NULL;
static const char *scheme_name = "storeall";
static int64_t nsnap = 4;
static int verbose = 0;
static ck_region *regions = NULL;
static uint64_t nreg = 0, snap_bytes = 0;
static void *state = NULL;
static int64_t pending_turn = -1; /* step of FIRSTUTURN, 0-based */
static struct {
  int64_t fwd, taped, stores, restores;
} stats;

static void load_jl(const char *which) {
  const char *lib = getenv("ENZYME_CKPT_LIB");
  void *h, *(*mk)(int64_t);
  const void *(*tab)(void);
  char sym[128];
  if (!lib) lib = "libckptjl.so";
  h = dlopen(lib, RTLD_NOW | RTLD_LOCAL);
  if (!h) ck_fail(dlerror());
  snprintf(sym, sizeof sym, "enzyme_ckpt_jl_%s_scheme", which);
  tab = (const void *(*)(void))dlsym(h, sym);
  snprintf(sym, sizeof sym, "enzyme_ckpt_jl_%s", which);
  mk = (void *(*)(int64_t))dlsym(h, sym);
  jl_free = dlsym(h, "enzyme_ckpt_jl_free");
  if (!tab || !mk) ck_fail("libckptjl: scheme not found");
  scheme = (const ck_scheme *)tab();
  scheme_data = mk(nsnap);
}

/* CALL ENZ_CKPT_SETUP() */
void enz_ckpt_setup_(void) {
  const char *s = getenv("ENZYME_CKPT");
  int64_t i;
  nsnap = getenv("ENZYME_CKPT_SNAPSHOTS") ? atoll(getenv("ENZYME_CKPT_SNAPSHOTS")) : 4;
  verbose = getenv("ENZYME_CKPT_VERBOSE") ? atoi(getenv("ENZYME_CKPT_VERBOSE")) : 0;
  if (!s || !strcmp(s, "storeall")) {
    scheme = &sa_scheme; scheme_name = "storeall";
  } else if (!strcmp(s, "jl-revolve") || !strcmp(s, "revolve")) {
    load_jl("revolve"); scheme_name = "jl-revolve";
  } else if (!strcmp(s, "jl-periodic") || !strcmp(s, "periodic")) {
    load_jl("periodic"); scheme_name = "jl-periodic";
  } else {
    ck_fail("ENZYME_CKPT: storeall, jl-revolve or jl-periodic");
  }
  if (!&enz_ckpt_nregions) ck_fail("no snapshot table (tools/enzyme_ckpt_regions)");
  free(regions);
  regions = calloc(enz_ckpt_nregions ? enz_ckpt_nregions : 1, sizeof(ck_region));
  nreg = 0; snap_bytes = 0;
  for (i = 0; i < enz_ckpt_nregions; i++) {
    if (!enz_ckpt_region_ptr[i]) {
      fprintf(stderr, "ENZ_CKPT: %s not linked, not in the snapshot\n",
              enz_ckpt_region_name[i]);
      continue;
    }
    regions[nreg].ptr = enz_ckpt_region_ptr[i];
    regions[nreg].bytes = enz_ckpt_region_bytes[i];
    snap_bytes += regions[nreg].bytes;
    nreg++;
  }
  memset(&stats, 0, sizeof stats);
}

/* CALL ENZ_CKPT_REPORT() */
void enz_ckpt_report_(void) {
  fprintf(stderr,
          "ENZYME_CKPT rule %s snapshots=%lld: regions=%llu bytes=%llu "
          "forward_steps=%lld taped_steps=%lld stores=%lld restores=%lld\n",
          scheme_name, (long long)nsnap, (unsigned long long)nreg,
          (unsigned long long)snap_bytes, (long long)stats.fwd,
          (long long)stats.taped, (long long)stats.stores,
          (long long)stats.restores);
}

static void trace(const ck_action *a) {
  if (verbose > 1)
    fprintf(stderr, "ENZ_CKPT action %d it=%lld start=%lld cp=%lld\n", a->flag,
            (long long)a->iteration, (long long)a->startiteration,
            (long long)a->cpnum);
}

/* step j (0-based) is ENZ_TIME_STEP( j+1 ) */
static void primal_step(int64_t j, int *myThid) {
  int iloop = (int)(j + 1);
  enz_time_step_(&iloop, myThid);
}

/* combined derivative of step j: its primal, then its adjoint, from and
 * into the shadows of the COMMON blocks */
static void adjoint_step(int64_t j, int *myThid) {
  int iloop = (int)(j + 1);
  __enzyme_autodiff((void *)enz_time_step_, &enzyme_strong_zero,
                    &enzyme_const, &iloop, &enzyme_const, myThid);
}

static void do_store(int64_t slot, int64_t step) {
  scheme->store(state, slot, step, regions, nreg);
  if (slot >= 0) stats.stores++;
}
static void do_restore(int64_t slot, int64_t step) {
  scheme->restore(state, slot, step, regions, nreg);
  if (slot >= 0) stats.restores++;
}

/* The primal: the plain loop. */
void enz_ckpt_time_loop_(int *nTimeSteps, int *myThid) {
  int iloop;
  for (iloop = 1; iloop <= *nTimeSteps; iloop++)
    enz_time_step_(&iloop, myThid);
}

/* Augmented forward pass: the schedule's forward sweep. */
void enz_ckpt_time_loop_fwd_(int *nTimeSteps, int *dnTimeSteps, int *myThid,
                             int *dmyThid) {
  ck_action a;
  int64_t j;
  (void)dnTimeSteps; (void)dmyThid;
  if (!regions) enz_ckpt_setup_();
  if (state) ck_fail("nested time loops");
  state = scheme->init(scheme_data ? scheme_data : NULL, *nTimeSteps, snap_bytes);
  pending_turn = -1;
  for (;;) {
    scheme->next_action(state, &a);
    trace(&a);
    switch (a.flag) {
    case CK_STORE:
      do_store(a.cpnum, a.iteration);
      break;
    case CK_FORWARD:
      for (j = a.startiteration; j < a.iteration; j++) primal_step(j, myThid);
      stats.fwd += a.iteration - a.startiteration;
      break;
    case CK_FIRSTUTURN:
      /* the state before the last step: kept in slot -2, then the last step
       * runs without taping */
      pending_turn = a.iteration - 1;
      do_store(-2, pending_turn);
      primal_step(pending_turn, myThid);
      stats.fwd++;
      return;
    case CK_DONE:
      return; /* no steps */
    default:
      ck_fail("unexpected action in the forward sweep");
    }
  }
}

/* Reverse pass: the schedule's reverse sweep. */
void enz_ckpt_time_loop_rev_(int *nTimeSteps, int *dnTimeSteps, int *myThid,
                             int *dmyThid) {
  ck_action a;
  int64_t j;
  (void)nTimeSteps; (void)dnTimeSteps; (void)dmyThid;
  if (!state) ck_fail("reverse pass without forward pass");
  if (pending_turn >= 0) {
    /* the state the reverse sweep starts from, put back at the end */
    do_store(-1, *nTimeSteps);
    do_restore(-2, pending_turn);
    adjoint_step(pending_turn, myThid);
    stats.taped++;
    for (;;) {
      scheme->next_action(state, &a);
      trace(&a);
      switch (a.flag) {
      case CK_STORE:
        do_store(a.cpnum, a.iteration);
        break;
      case CK_FORWARD:
        for (j = a.startiteration; j < a.iteration; j++) primal_step(j, myThid);
        stats.fwd += a.iteration - a.startiteration;
        break;
      case CK_RESTORE:
        do_restore(a.cpnum, a.iteration);
        break;
      case CK_UTURN:
        adjoint_step(a.iteration - 1, myThid);
        stats.taped++;
        break;
      case CK_DONE:
        goto done;
      default:
        ck_fail("unexpected action in the reverse sweep");
      }
    }
  done:
    do_restore(-1, *nTimeSteps);
  }
  scheme->finalize(state);
  state = NULL;
  if (verbose > 0) enz_ckpt_report_();
}
