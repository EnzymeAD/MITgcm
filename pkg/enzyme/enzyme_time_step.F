#include "PACKAGES_CONFIG.h"
#include "CPP_OPTIONS.h"
#include "ENZYME_OPTIONS.h"

CBOP
C     !ROUTINE: ENZ_TIME_STEP
C     !INTERFACE:
      SUBROUTINE ENZ_TIME_STEP( iloop, myThid )
C     !DESCRIPTION:
C     One time step of THE_MAIN_LOOP, for the checkpointed time loop of
C     the Enzyme adjoint (enzyme_ckpt.c).  A step must be a function of
C     iloop and the COMMON blocks only, since a checkpointing scheme
C     recomputes steps from snapshots of the COMMON blocks: myIter and
C     myTime are set from iloop, as in the ALLOW_AUTODIFF loop body of
C     THE_MAIN_LOOP.
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
#include "PARAMS.h"
      INTEGER iloop
      INTEGER myThid

#ifdef ALLOW_ENZYME_CHECKPOINTING
      INTEGER myIter
      _RL     myTime

# if (defined ALLOW_ECCO || defined ALLOW_PROFILES || defined ALLOW_OBSFIT)
#  error ENZ_TIME_STEP: ECCO, PROFILES, OBSFIT in-loop calls not handled
# endif

      nIter0 = NINT( (startTime-baseTime)/deltaTClock )
      myIter = nIter0 + (iloop-1)
      myTime = startTime + deltaTClock*(iloop-1)
      CALL MAIN_DO_LOOP( iloop, myTime, myIter, myThid )
#endif /* ALLOW_ENZYME_CHECKPOINTING */

      RETURN
      END
