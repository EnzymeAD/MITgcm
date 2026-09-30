#ifndef ENZYME_OPTIONS_H
#define ENZYME_OPTIONS_H
#include "PACKAGES_CONFIG.h"
#include "CPP_OPTIONS.h"

CBOP
C !ROUTINE: ENZYME_OPTIONS.h
C !INTERFACE:
C #include "ENZYME_OPTIONS.h"

C !DESCRIPTION:
C *==================================================================*
C | CPP options file for pkg "enzyme":
C | adjoint of MITgcm with the Enzyme AD engine (LLVM, via flang).
C *==================================================================*
CEOP

#ifdef ALLOW_ENZYME

C     Differentiate the time loop with Enzyme's checkpointing
C     (__enzyme_checkpoint_for, enzyme_ckpt.c) instead of keeping the
C     tape of every time step.  The scheme is chosen at run time from
C     the environment variables ENZYME_CKPT, ENZYME_CKPT_SNAPSHOTS.
#define ALLOW_ENZYME_CHECKPOINTING
#if (defined ALLOW_ENZYME_CHECKPOINTING && defined ALLOW_TAMC_CHECKPOINTING)
# error ALLOW_ENZYME_CHECKPOINTING replaces ALLOW_TAMC_CHECKPOINTING
#endif

#endif /* ALLOW_ENZYME */
#endif /* ENZYME_OPTIONS_H */
