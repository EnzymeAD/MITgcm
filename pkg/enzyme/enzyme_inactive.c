/*
 * MITgcm routines that do not affect derivatives, in addition to those the
 * TAF flow files declare passive (the build generates their registrations
 * with tools/enzyme_inactive_from_flow).
 *
 * Each entry registers the routine with Enzyme at link time through two
 * globals that Enzyme reads and then removes:
 *   __enzyme_inactivefn_*  the routine and the calls in it are inactive,
 *   __enzyme_nofree_*      the routine frees no memory the adjoint needs
 *                          (else Enzyme builds a "nofree" copy of its body,
 *                          which fails for flang runtime calls in it).
 */

#define ENZYME_INACTIVE(f)                                                     \
  extern void f(void);                                                         \
  __attribute__((used)) void *__enzyme_inactivefn_##f = (void *)f;             \
  __attribute__((used)) void *__enzyme_nofree_##f = (void *)f;

/* e.g. ENZYME_INACTIVE(my_diagnostic_) */
