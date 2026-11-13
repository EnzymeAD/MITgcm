#include "PACKAGES_CONFIG.h"
#include "CPP_OPTIONS.h"

CBOP
C     !ROUTINE: ENZYME_MAIN
C     !INTERFACE:
      SUBROUTINE ENZYME_MAIN( myTime, myIter, myThid )
C     !DESCRIPTION:
C     Smallest adjoint of MITgcm with Enzyme.
C
C     The cost J = sum_ij rA * etaN**2 after nTimeSteps (ENZYME_COST)
C     depends on the control xx, the zonal wind stress fu.  Enzyme
C     computes dJ/dxx in reverse mode; this routine prints it at a few
C     grid points next to central finite differences and stops with an
C     error if they disagree.
C
C     The model state is re-initialised (INITIALISE_VARIA) before every
C     evaluation of J, outside the differentiated code.
C
C     Single process, single thread: the check points are on tile (1,1).
CEOP
      USE enzyme, ONLY: enzyme_autodiff, enzyme_const, enzyme_dup
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
#include "PARAMS.h"
#include "FFIELDS.h"

C     !INPUT/OUTPUT PARAMETERS:
      _RL     myTime
      INTEGER myIter
      INTEGER myThid

C     !LOCAL VARIABLES:
      EXTERNAL ENZYME_COST
      INTEGER nCheck
      PARAMETER( nCheck = 3 )
      _RS xx  (1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RS adxx(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL cost, adcost, costP, costM, fd, eps, relErr, tol
      _RS xx0
      INTEGER i, j, bi, bj, k
      LOGICAL pass
      CHARACTER*(MAX_LEN_MBUF) msgBuf

C     control: the wind stress that INITIALISE_VARIA read
      CALL INITIALISE_VARIA( myThid )
      DO bj = myByLo(myThid), myByHi(myThid)
       DO bi = myBxLo(myThid), myBxHi(myThid)
        DO j = 1-OLy, sNy+OLy
         DO i = 1-OLx, sNx+OLx
          xx(i,j,bi,bj)   = fu(i,j,bi,bj)
          adxx(i,j,bi,bj) = 0. _d 0
         ENDDO
        ENDDO
       ENDDO
      ENDDO

C--   reverse mode: adxx = dJ/dxx
      cost   = 0. _d 0
      adcost = 1. _d 0
      CALL enzyme_autodiff( ENZYME_COST,
     &     enzyme_dup,   xx, adxx,
     &     enzyme_dup,   cost, adcost,
     &     enzyme_const, myTime,
     &     enzyme_const, myIter,
     &     enzyme_const, myThid )

      WRITE(msgBuf,'(A,1PE22.14)') 'ENZYME_MAIN: cost J = ', cost
      CALL PRINT_MESSAGE( msgBuf, standardMessageUnit,
     &                    SQUEEZE_RIGHT, myThid )

C--   central finite differences at nCheck points of tile (1,1)
      eps  = 1. _d -4
      tol  = 1. _d -5
      pass = .TRUE.
      bi = 1
      bj = 1
      DO k = 1, nCheck
       i = MAX( 1, (k*sNx)/(nCheck+1) )
       j = MAX( 1, (k*sNy)/(nCheck+1) )
       xx0 = xx(i,j,bi,bj)
       xx(i,j,bi,bj) = xx0 + eps
       CALL INITIALISE_VARIA( myThid )
       CALL ENZYME_COST( xx, costP, myTime, myIter, myThid )
       xx(i,j,bi,bj) = xx0 - eps
       CALL INITIALISE_VARIA( myThid )
       CALL ENZYME_COST( xx, costM, myTime, myIter, myThid )
       xx(i,j,bi,bj) = xx0
       fd = ( costP - costM ) / ( 2. _d 0 * eps )
       relErr = ABS( adxx(i,j,bi,bj) - fd )
     &        / MAX( ABS( fd ), 1. _d -30 )
       IF ( relErr .GT. tol ) pass = .FALSE.
       WRITE(msgBuf,'(A,2I4,A,1PE22.14,A,1PE22.14,A,1PE10.2)')
     &      'ENZYME_MAIN: grad i,j =', i, j,
     &      '  enzyme ', adxx(i,j,bi,bj),
     &      '  fd ', fd, '  rel.err ', relErr
       CALL PRINT_MESSAGE( msgBuf, standardMessageUnit,
     &                     SQUEEZE_RIGHT, myThid )
      ENDDO

      IF ( pass ) THEN
       WRITE(msgBuf,'(A)') 'ENZYME_MAIN: gradient check PASSED'
       CALL PRINT_MESSAGE( msgBuf, standardMessageUnit,
     &                     SQUEEZE_RIGHT, myThid )
      ELSE
       WRITE(msgBuf,'(A)') 'ENZYME_MAIN: gradient check FAILED'
       CALL PRINT_ERROR( msgBuf, myThid )
       STOP 'ABNORMAL END: S/R ENZYME_MAIN'
      ENDIF

      RETURN
      END
