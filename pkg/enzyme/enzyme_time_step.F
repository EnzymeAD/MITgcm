#include "PACKAGES_CONFIG.h"
#include "CPP_OPTIONS.h"

CBOP
C     !ROUTINE: ENZ_TIME_STEP
C     !INTERFACE:
      SUBROUTINE ENZ_TIME_STEP( iloop, myThid )
C     !DESCRIPTION:
C     One time step of THE_MAIN_LOOP, for the checkpointed time loop of
C     the Enzyme adjoint (enzyme_ckpt.c, ALLOW_ENZYME_TIME_LOOP_RULE):
C     the loop body of THE_MAIN_LOOP with ALLOW_AUTODIFF.
C
C     A step must be a function of iloop and the COMMON blocks only,
C     since the checkpointing schedule recomputes steps from snapshots of
C     the COMMON blocks: myIter and myTime are set from iloop, as in the
C     ALLOW_AUTODIFF loop body of THE_MAIN_LOOP.
C
C     The in-loop calls of the cost packages meet this:
C     - ECCO (COST_AVERAGESFIELDS) accumulates the time averages of the
C       cost terms and their period counters in COMMON blocks (ECCO.h)
C       and writes the average of a period with ACTIVE_WRITE_*;
C     - PROFILES (PROFILES_INLOOP) writes the model equivalents of the
C       profiles of the step with ACTIVE_WRITE_PROFILE; the observation
C       buffers are COMMON blocks (profiles.h).
C     The active writes have custom rules that tape their records within
C     the step. A recomputed step writes the same records again, and the
C     reverse passes of the rules read and write the adjoint records
C     ("ad" files) in the order of the step adjoints, as without
C     checkpointing.
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
#include "PARAMS.h"
      INTEGER iloop
      INTEGER myThid

#ifdef ALLOW_ENZYME_TIME_LOOP_RULE
      INTEGER myIter
      _RL     myTime

# ifdef USE_PDAF
#  error ENZ_TIME_STEP: PDAF analysis step not handled
# endif
# ifdef ALLOW_OBSFIT
C     pkg/enzyme has no rules for the active I/O of pkg/obsfit
#  error ENZ_TIME_STEP: OBSFIT in-loop call not handled
# endif

      nIter0 = NINT( (startTime-baseTime)/deltaTClock )
      myIter = nIter0 + (iloop-1)
      myTime = startTime + deltaTClock*(iloop-1)

# ifdef ALLOW_ECCO
C--   Accumulate time averages of the ECCO cost terms
      IF ( useECCO ) CALL COST_AVERAGESFIELDS( myTime, myThid )
# endif
# ifdef ALLOW_PROFILES
C--   Model equivalents of the profiles of this step
      IF ( usePROFILES ) CALL PROFILES_INLOOP( myTime, myThid )
# endif

      CALL MAIN_DO_LOOP( iloop, myTime, myIter, myThid )
#endif /* ALLOW_ENZYME_TIME_LOOP_RULE */

      RETURN
      END
