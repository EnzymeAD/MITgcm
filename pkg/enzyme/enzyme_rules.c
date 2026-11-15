/*
 * Custom derivatives of MITgcm routines for Enzyme.
 *
 * Enzyme reads each __enzyme_register_gradient* global in the LTO link:
 * the primal routine, its augmented forward pass and its reverse pass
 * (enzyme_rules_*.F), and uses the rule instead of differentiating the
 * routine.
 */
#include "FC_NAMEMANGLE.h"

void FC_NAMEMANGLE(cg2d)();
void FC_NAMEMANGLE(enz_cg2d_fwd)();
void FC_NAMEMANGLE(enz_cg2d_rev)();

__attribute__((used)) void *__enzyme_register_gradient_cg2d[3] = {
    (void *)FC_NAMEMANGLE(cg2d),
    (void *)FC_NAMEMANGLE(enz_cg2d_fwd),
    (void *)FC_NAMEMANGLE(enz_cg2d_rev),
};

void FC_NAMEMANGLE(active_read_3d_rl)();
void FC_NAMEMANGLE(enz_active_read_3d_rl_fwd)();
void FC_NAMEMANGLE(enz_active_read_3d_rl_rev)();

__attribute__((used)) void *__enzyme_register_gradient_active_read_3d_rl[3] = {
    (void *)FC_NAMEMANGLE(active_read_3d_rl),
    (void *)FC_NAMEMANGLE(enz_active_read_3d_rl_fwd),
    (void *)FC_NAMEMANGLE(enz_active_read_3d_rl_rev),
};
