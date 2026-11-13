#include "PACKAGES_CONFIG.h"
#include "CPP_OPTIONS.h"

CBOP
C     !ROUTINE: ENZYME_COST
C     !INTERFACE:
      SUBROUTINE ENZYME_COST( xx, cost, myTime, myIter, myThid )
C     !DESCRIPTION:
C     The function that ENZYME_MAIN differentiates: set the zonal wind
C     stress fu to the control xx, run nTimeSteps time steps from the
C     state that INITIALISE_VARIA set, and return
C       cost = sum_ij rA * etaN**2 .
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
#include "PARAMS.h"
#include "GRID.h"
#include "DYNVARS.h"
#include "FFIELDS.h"

C     !INPUT/OUTPUT PARAMETERS:
      _RS     xx(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL     cost
      _RL     myTime
      INTEGER myIter
      INTEGER myThid

C     !LOCAL VARIABLES:
      _RL costTile(nSx,nSy)
      INTEGER i, j, bi, bj, iloop

      DO bj = myByLo(myThid), myByHi(myThid)
       DO bi = myBxLo(myThid), myBxHi(myThid)
        DO j = 1-OLy, sNy+OLy
         DO i = 1-OLx, sNx+OLx
          fu(i,j,bi,bj) = xx(i,j,bi,bj)
         ENDDO
        ENDDO
       ENDDO
      ENDDO

      myTime = startTime
      myIter = nIter0
      DO iloop = 1, nTimeSteps
       CALL MAIN_DO_LOOP( iloop, myTime, myIter, myThid )
      ENDDO

      DO bj = myByLo(myThid), myByHi(myThid)
       DO bi = myBxLo(myThid), myBxHi(myThid)
        costTile(bi,bj) = 0. _d 0
        DO j = 1, sNy
         DO i = 1, sNx
          costTile(bi,bj) = costTile(bi,bj)
     &         + rA(i,j,bi,bj) * maskInC(i,j,bi,bj)
     &         * etaN(i,j,bi,bj) * etaN(i,j,bi,bj)
         ENDDO
        ENDDO
       ENDDO
      ENDDO
      CALL GLOBAL_SUM_TILE_RL( costTile, cost, myThid )

      RETURN
      END
