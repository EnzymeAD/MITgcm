#include "PACKAGES_CONFIG.h"
#include "CPP_OPTIONS.h"
#include "AD_CONFIG.h"
#include "ENZYME_OPTIONS.h"

CBOP
C     !ROUTINE: ENZYME_ADJ_MAIN_LOOP
C     !INTERFACE:
      SUBROUTINE ENZYME_ADJ_MAIN_LOOP( myTime, myIter, myThid )
C     !DESCRIPTION:
C     Adjoint run with Enzyme: reverse-mode derivative of THE_MAIN_LOOP
C     with respect to the controls, for the cost fc.
C
C     The model state lives in COMMON blocks.  Their shadows are the
C     arrays in the build-generated enzyme_shadow_table.c (from
C     tools/enzyme_shadow_table), which also provides the helpers that
C     zero and seed them.  The controls enter through ACTIVE_READ_3D_RL,
C     whose custom reverse rule (enzyme_rules_active.F) writes their
C     adjoints to the adxx_* files, as with TAF and Tapenade.  CTRL_PACK
C     then packs the gradient as usual.
C
C     The whole time loop is differentiated in one call: Enzyme keeps
C     every value it needs (no checkpointing yet).
CEOP
      USE enzyme, ONLY: enzyme_autodiff, enzyme_const
      USE enzyme_rules, ONLY: enzyme_strong_zero
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
#include "PARAMS.h"
#ifdef ALLOW_COST
# include "cost.h"
#endif
#include "ENZYME_RULES_TAPE.h"

C     !INPUT/OUTPUT PARAMETERS:
      _RL     myTime
      INTEGER myIter
      INTEGER myThid

C     !LOCAL VARIABLES:
      EXTERNAL THE_MAIN_LOOP
      CHARACTER*(MAX_LEN_MBUF) msgBuf

#ifdef ALLOW_ADJOINT_RUN
      enzTapeN = 0
#ifdef ALLOW_ENZYME_CHECKPOINTING
      CALL ENZ_CKPT_SETUP()
#endif
      CALL ENZYME_SHADOWS_ZERO()
#ifdef ALLOW_COST
C     d fc / d fc = 1 : seed the shadow of the cost function. fc is the
C     global sum of the tile costs (MPI_Allreduce), replicated on every
C     process, and Enzyme differentiates that sum: seed one copy only, or
C     the gradient would be counted once per process.
      IF ( myProcId .EQ. 0 ) THEN
        CALL ENZYME_SHADOW_SEED_RL( fc, 1. _d 0 )
      ELSE
        CALL ENZYME_SHADOW_SEED_RL( fc, 0. _d 0 )
      ENDIF
#endif

      IF ( debugMode )
     &     CALL ENZYME_SHADOWS_REPORT( 'seeded' )
      CALL enzyme_autodiff( THE_MAIN_LOOP,
     &     enzyme_strong_zero,
     &     enzyme_const, myTime,
     &     enzyme_const, myIter,
     &     enzyme_const, myThid )
      IF ( debugMode )
     &     CALL ENZYME_SHADOWS_REPORT( 'after reverse pass' )
#ifdef ALLOW_ENZYME_CHECKPOINTING
      CALL ENZ_CKPT_REPORT()
#endif
C     every rule call of the forward pass had its reverse pass
      IF ( enzTapeN .NE. 0 ) THEN
        WRITE(msgBuf,'(A,I8,A)') ' ENZYME_ADJ_MAIN_LOOP: ', enzTapeN,
     &       ' rule calls without reverse pass'
        CALL PRINT_ERROR( msgBuf, myThid )
        STOP 'ABNORMAL END: S/R ENZYME_ADJ_MAIN_LOOP'
      ENDIF

#ifdef ALLOW_COST
      _BEGIN_MASTER( myThid )
      WRITE(msgBuf,'(A,1PE22.14)')
     &     ' ENZYME_ADJ_MAIN_LOOP: fc = ', fc
      CALL PRINT_MESSAGE( msgBuf, standardMessageUnit,
     &                    SQUEEZE_RIGHT, myThid )
      _END_MASTER( myThid )
#endif
#endif /* ALLOW_ADJOINT_RUN */

      RETURN
      END
