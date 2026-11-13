/*
 * Routines that Enzyme must treat as inactive when it differentiates
 * ENZYME_COST.
 *
 * The timers only keep wall-clock bookkeeping, in COMMON blocks that global
 * activity analysis would otherwise count as possibly active. The MDS file
 * readers and writers move input and output data, and MONITOR and
 * DO_THE_MODEL_IO only print statistics and write output; none of them feed
 * back into the model state. Enzyme reads each __enzyme_inactivefn* global in
 * the LTO link and marks the function it points to (and everything it calls)
 * inactive.
 */
#include "FC_NAMEMANGLE.h"

void FC_NAMEMANGLE(timer_start)();
void FC_NAMEMANGLE(timer_stop)();
void FC_NAMEMANGLE(timer_control)();
void FC_NAMEMANGLE(mds_read_field)();
void FC_NAMEMANGLE(mds_write_field)();
void FC_NAMEMANGLE(monitor)();
void FC_NAMEMANGLE(do_the_model_io)();

__attribute__((used)) void *__enzyme_inactivefn_timer_start =
    (void *)FC_NAMEMANGLE(timer_start);
__attribute__((used)) void *__enzyme_inactivefn_timer_stop =
    (void *)FC_NAMEMANGLE(timer_stop);
__attribute__((used)) void *__enzyme_inactivefn_timer_control =
    (void *)FC_NAMEMANGLE(timer_control);
__attribute__((used)) void *__enzyme_inactivefn_mds_read_field =
    (void *)FC_NAMEMANGLE(mds_read_field);
__attribute__((used)) void *__enzyme_inactivefn_mds_write_field =
    (void *)FC_NAMEMANGLE(mds_write_field);
__attribute__((used)) void *__enzyme_inactivefn_monitor =
    (void *)FC_NAMEMANGLE(monitor);
__attribute__((used)) void *__enzyme_inactivefn_do_the_model_io =
    (void *)FC_NAMEMANGLE(do_the_model_io);
