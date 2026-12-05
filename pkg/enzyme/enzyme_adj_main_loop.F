#include "PACKAGES_CONFIG.h"
#include "CPP_OPTIONS.h"
#include "AD_CONFIG.h"

CBOP
C     !ROUTINE: ENZYME_ADJ_MAIN_LOOP
C     !INTERFACE:
      SUBROUTINE ENZYME_ADJ_MAIN_LOOP( myTime, myIter, myThid )
C     !DESCRIPTION:
C     Adjoint run with Enzyme: reverse-mode derivative of the cost fc
C     with respect to the controls.
C
C     Enzyme differentiates ENZYME_FC, which runs THE_MAIN_LOOP and
C     returns fc, so the adjoint of fc is seeded through its argument.
C     The model state lives in COMMON blocks, which get shadows from
C     Enzyme's global activity analysis.  The controls enter through
C     ACTIVE_READ_3D_RL, whose custom reverse rule
C     (enzyme_rules_active.F) writes their adjoints to the adxx_* files,
C     as with TAF and Tapenade.  CTRL_PACK then packs the gradient as
C     usual.
C
C     The whole time loop is differentiated in one call: Enzyme keeps
C     every value it needs (no checkpointing).
CEOP
      USE enzyme, ONLY: enzyme_autodiff, enzyme_const, enzyme_dup
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"

C     !INPUT/OUTPUT PARAMETERS:
      _RL     myTime
      INTEGER myIter
      INTEGER myThid

C     !LOCAL VARIABLES:
      EXTERNAL ENZYME_FC
      _RL     cost, adcost
      CHARACTER*(MAX_LEN_MBUF) msgBuf
C     enzyme_strong_zero (a zero adjoint times inf or NaN is zero):
C     MITgcm guards divisions by masks, IF (x.NE.0) r = 1/x, which LLVM
C     turns into a select that evaluates 1/x also at land points.
      INTEGER enzStrongZero
      COMMON /enzyme_strong_zero/ enzStrongZero
      BIND(C, name='enzyme_strong_zero') :: /enzyme_strong_zero/

#ifdef ALLOW_ADJOINT_RUN
C     d fc / d fc = 1
      cost   = 0. _d 0
      adcost = 1. _d 0
      CALL enzyme_autodiff( ENZYME_FC,
     &     enzStrongZero,
     &     enzyme_dup,   cost, adcost,
     &     enzyme_const, myTime,
     &     enzyme_const, myIter,
     &     enzyme_const, myThid )

      _BEGIN_MASTER( myThid )
      WRITE(msgBuf,'(A,1PE22.14)')
     &     ' ENZYME_ADJ_MAIN_LOOP: fc = ', cost
      CALL PRINT_MESSAGE( msgBuf, standardMessageUnit,
     &                    SQUEEZE_RIGHT, myThid )
      _END_MASTER( myThid )
#endif /* ALLOW_ADJOINT_RUN */

      RETURN
      END

CBOP
C     !ROUTINE: ENZYME_FC
C     !INTERFACE:
      SUBROUTINE ENZYME_FC( cost, myTime, myIter, myThid )
C     !DESCRIPTION:
C     The function that Enzyme differentiates: run the model and return
C     the cost fc.
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
#ifdef ALLOW_COST
# include "cost.h"
#endif

C     !INPUT/OUTPUT PARAMETERS:
      _RL     cost
      _RL     myTime
      INTEGER myIter
      INTEGER myThid

      CALL THE_MAIN_LOOP( myTime, myIter, myThid )
#ifdef ALLOW_COST
      cost = fc
#else
      cost = 0. _d 0
#endif

      RETURN
      END
