/*
 * Custom derivatives of MITgcm routines for Enzyme.
 *
 * Enzyme reads each __enzyme_register_gradient* global in the LTO link:
 * the primal routine, its augmented forward pass and its reverse pass
 * (enzyme_rules_*.F), and uses the rule instead of differentiating the
 * routine.
 *
 * Included, with enzyme_inactive.h, by the enzyme_registrations.c that the
 * build generates: with ThinLTO, Enzyme carries the registrations of one
 * object file only into the link.
 */
#include "FC_NAMEMANGLE.h"
#include "PACKAGES_CONFIG.h"

#include <stddef.h>

/* The rules take the arguments of ACTIVE_READ_3D_RL, each followed by its
 * shadow (all by reference), then the hidden lengths of the CHARACTER*(*)
 * argument and of its shadow.  With ThinLTO, Enzyme checks the rules against
 * these prototypes, not against their Fortran definitions. */
#define ENZ_ACTIVE_READ_3D_RL_RULE(f)                                          \
  void f(void *, void *, void *, void *, void *, void *, void *, void *,      \
         void *, void *, void *, void *, void *, void *, void *, void *,      \
         void *, void *, void *, void *, size_t, size_t)

void FC_NAMEMANGLE(active_read_3d_rl)();
ENZ_ACTIVE_READ_3D_RL_RULE(FC_NAMEMANGLE(enz_active_read_3d_rl_fwd));
ENZ_ACTIVE_READ_3D_RL_RULE(FC_NAMEMANGLE(enz_active_read_3d_rl_rev));

__attribute__((used)) void *__enzyme_register_gradient_active_read_3d_rl[3] = {
    (void *)FC_NAMEMANGLE(active_read_3d_rl),
    (void *)FC_NAMEMANGLE(enz_active_read_3d_rl_fwd),
    (void *)FC_NAMEMANGLE(enz_active_read_3d_rl_rev),
};

/* ACTIVE_WRITE_3D_RL has the arguments of ACTIVE_READ_3D_RL without lAdInit. */
#define ENZ_ACTIVE_WRITE_3D_RL_RULE(f)                                         \
  void f(void *, void *, void *, void *, void *, void *, void *, void *,      \
         void *, void *, void *, void *, void *, void *, void *, void *,      \
         void *, void *, size_t, size_t)

void FC_NAMEMANGLE(active_write_3d_rl)();
ENZ_ACTIVE_WRITE_3D_RL_RULE(FC_NAMEMANGLE(enz_active_write_3d_rl_fwd));
ENZ_ACTIVE_WRITE_3D_RL_RULE(FC_NAMEMANGLE(enz_active_write_3d_rl_rev));

__attribute__((used)) void *__enzyme_register_gradient_active_write_3d_rl[3] = {
    (void *)FC_NAMEMANGLE(active_write_3d_rl),
    (void *)FC_NAMEMANGLE(enz_active_write_3d_rl_fwd),
    (void *)FC_NAMEMANGLE(enz_active_write_3d_rl_rev),
};

/* CG2D: its 8 arguments, each followed by its shadow (no CHARACTER). */
#define ENZ_CG2D_RULE(f)                                                       \
  void f(void *, void *, void *, void *, void *, void *, void *, void *,      \
         void *, void *, void *, void *, void *, void *, void *, void *)

void FC_NAMEMANGLE(cg2d)();
ENZ_CG2D_RULE(FC_NAMEMANGLE(enz_cg2d_fwd));
ENZ_CG2D_RULE(FC_NAMEMANGLE(enz_cg2d_rev));

__attribute__((used)) void *__enzyme_register_gradient_cg2d[3] = {
    (void *)FC_NAMEMANGLE(cg2d),
    (void *)FC_NAMEMANGLE(enz_cg2d_fwd),
    (void *)FC_NAMEMANGLE(enz_cg2d_rev),
};

/* The XZ and YZ rules take the arguments of the 3D rules. */
void FC_NAMEMANGLE(active_read_xz_rl)();
ENZ_ACTIVE_READ_3D_RL_RULE(FC_NAMEMANGLE(enz_active_read_xz_rl_fwd));
ENZ_ACTIVE_READ_3D_RL_RULE(FC_NAMEMANGLE(enz_active_read_xz_rl_rev));

__attribute__((used)) void *__enzyme_register_gradient_active_read_xz_rl[3] = {
    (void *)FC_NAMEMANGLE(active_read_xz_rl),
    (void *)FC_NAMEMANGLE(enz_active_read_xz_rl_fwd),
    (void *)FC_NAMEMANGLE(enz_active_read_xz_rl_rev),
};

void FC_NAMEMANGLE(active_write_xz_rl)();
ENZ_ACTIVE_WRITE_3D_RL_RULE(FC_NAMEMANGLE(enz_active_write_xz_rl_fwd));
ENZ_ACTIVE_WRITE_3D_RL_RULE(FC_NAMEMANGLE(enz_active_write_xz_rl_rev));

__attribute__((used)) void *__enzyme_register_gradient_active_write_xz_rl[3] = {
    (void *)FC_NAMEMANGLE(active_write_xz_rl),
    (void *)FC_NAMEMANGLE(enz_active_write_xz_rl_fwd),
    (void *)FC_NAMEMANGLE(enz_active_write_xz_rl_rev),
};

void FC_NAMEMANGLE(active_read_yz_rl)();
ENZ_ACTIVE_READ_3D_RL_RULE(FC_NAMEMANGLE(enz_active_read_yz_rl_fwd));
ENZ_ACTIVE_READ_3D_RL_RULE(FC_NAMEMANGLE(enz_active_read_yz_rl_rev));

__attribute__((used)) void *__enzyme_register_gradient_active_read_yz_rl[3] = {
    (void *)FC_NAMEMANGLE(active_read_yz_rl),
    (void *)FC_NAMEMANGLE(enz_active_read_yz_rl_fwd),
    (void *)FC_NAMEMANGLE(enz_active_read_yz_rl_rev),
};

void FC_NAMEMANGLE(active_write_yz_rl)();
ENZ_ACTIVE_WRITE_3D_RL_RULE(FC_NAMEMANGLE(enz_active_write_yz_rl_fwd));
ENZ_ACTIVE_WRITE_3D_RL_RULE(FC_NAMEMANGLE(enz_active_write_yz_rl_rev));

__attribute__((used)) void *__enzyme_register_gradient_active_write_yz_rl[3] = {
    (void *)FC_NAMEMANGLE(active_write_yz_rl),
    (void *)FC_NAMEMANGLE(enz_active_write_yz_rl_fwd),
    (void *)FC_NAMEMANGLE(enz_active_write_yz_rl_rev),
};

#ifdef ALLOW_PROFILES
/* pkg/profiles active I/O (enzyme_rules_profiles.F): the arguments of
 * ACTIVE_READ_PROFILE (11) and ACTIVE_WRITE_PROFILE (10, without lAdInit),
 * each followed by its shadow. */
#define ENZ_ACTIVE_READ_PROFILE_RULE(f)                                        \
  void f(void *, void *, void *, void *, void *, void *, void *, void *,      \
         void *, void *, void *, void *, void *, void *, void *, void *,      \
         void *, void *, void *, void *, void *, void *)
#define ENZ_ACTIVE_WRITE_PROFILE_RULE(f)                                       \
  void f(void *, void *, void *, void *, void *, void *, void *, void *,      \
         void *, void *, void *, void *, void *, void *, void *, void *,      \
         void *, void *, void *, void *)

void FC_NAMEMANGLE(active_read_profile)();
ENZ_ACTIVE_READ_PROFILE_RULE(FC_NAMEMANGLE(enz_active_read_profile_fwd));
ENZ_ACTIVE_READ_PROFILE_RULE(FC_NAMEMANGLE(enz_active_read_profile_rev));

__attribute__((used)) void *__enzyme_register_gradient_active_read_profile[3] = {
    (void *)FC_NAMEMANGLE(active_read_profile),
    (void *)FC_NAMEMANGLE(enz_active_read_profile_fwd),
    (void *)FC_NAMEMANGLE(enz_active_read_profile_rev),
};

void FC_NAMEMANGLE(active_write_profile)();
ENZ_ACTIVE_WRITE_PROFILE_RULE(FC_NAMEMANGLE(enz_active_write_profile_fwd));
ENZ_ACTIVE_WRITE_PROFILE_RULE(FC_NAMEMANGLE(enz_active_write_profile_rev));

__attribute__((used)) void *__enzyme_register_gradient_active_write_profile[3] = {
    (void *)FC_NAMEMANGLE(active_write_profile),
    (void *)FC_NAMEMANGLE(enz_active_write_profile_fwd),
    (void *)FC_NAMEMANGLE(enz_active_write_profile_rev),
};

/* PROFILES_MAKE_NCFILE (inactive, from profiles.flow) writes the
 * model-equivalent NetCDF files. The memory that its NetCDF and Fortran I/O
 * calls allocate does not escape to its caller, so Enzyme need not
 * differentiate it to manage that memory. */
void FC_NAMEMANGLE(profiles_make_ncfile)();
__attribute__((used)) void *__enzyme_no_escaping_allocation_profiles_make_ncfile =
    (void *)FC_NAMEMANGLE(profiles_make_ncfile);
#endif /* ALLOW_PROFILES */
