#include "PACKAGES_CONFIG.h"
#include "CPP_OPTIONS.h"

C     Custom reverse-mode rule for the 2-D pressure solver CG2D,
C     registered with Enzyme in enzyme_rules.c.  As TAF's CG2D_MAD, the
C     adjoint of the solve x = A^-1 b is a second solve with the
C     symmetric matrix A, db = db + A^-1 dx, dx = 0, instead of the
C     derivative of the CG iterations, which converges more slowly than
C     the solution itself.  The matrix stays inactive and must not
C     change during the run, so the reverse pass can solve with the
C     matrix as it is then.
C
C     Calling convention of Enzyme custom rules: every argument is
C     followed by its shadow.

#ifdef NONLIN_FRSURF
# error "pkg/enzyme CG2D rule: the matrix changes with NONLIN_FRSURF"
#endif

CBOP
C     !ROUTINE: ENZ_CG2D_FWD
C     !INTERFACE:
      SUBROUTINE ENZ_CG2D_FWD(
     &     cg2d_b, dcg2d_b, cg2d_x, dcg2d_x,
     &     firstResidual, dfirstResidual,
     &     minResidualSq, dminResidualSq,
     &     lastResidual, dlastResidual,
     &     numIters, dnumIters, nIterMin, dnIterMin,
     &     myThid, dmyThid )
C     !DESCRIPTION:
C     Augmented forward pass of CG2D: the solve itself.
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
      _RL  cg2d_b (1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  dcg2d_b(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  cg2d_x (1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  dcg2d_x(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  firstResidual, dfirstResidual
      _RL  minResidualSq, dminResidualSq
      _RL  lastResidual, dlastResidual
      INTEGER numIters, dnumIters, nIterMin, dnIterMin
      INTEGER myThid, dmyThid

      CALL CG2D(
     U     cg2d_b, cg2d_x,
     O     firstResidual, minResidualSq, lastResidual,
     U     numIters, nIterMin,
     I     myThid )

      RETURN
      END

CBOP
C     !ROUTINE: ENZ_CG2D_REV
C     !INTERFACE:
      SUBROUTINE ENZ_CG2D_REV(
     &     cg2d_b, dcg2d_b, cg2d_x, dcg2d_x,
     &     firstResidual, dfirstResidual,
     &     minResidualSq, dminResidualSq,
     &     lastResidual, dlastResidual,
     &     numIters, dnumIters, nIterMin, dnIterMin,
     &     myThid, dmyThid )
C     !DESCRIPTION:
C     Reverse pass of CG2D: solve A s = dx, add s to db, zero dx.
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
#include "PARAMS.h"
      _RL  cg2d_b (1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  dcg2d_b(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  cg2d_x (1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  dcg2d_x(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  firstResidual, dfirstResidual
      _RL  minResidualSq, dminResidualSq
      _RL  lastResidual, dlastResidual
      INTEGER numIters, dnumIters, nIterMin, dnIterMin
      INTEGER myThid, dmyThid

C     right-hand side and solution of the adjoint solve
      _RL  rhs(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  sol(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  res1, resMin, resLast
      INTEGER nIt, nMin
      INTEGER i, j, bi, bj

      DO bj = myByLo(myThid), myByHi(myThid)
       DO bi = myBxLo(myThid), myBxHi(myThid)
        DO j = 1-OLy, sNy+OLy
         DO i = 1-OLx, sNx+OLx
          rhs(i,j,bi,bj) = dcg2d_x(i,j,bi,bj)
          sol(i,j,bi,bj) = 0. _d 0
         ENDDO
        ENDDO
       ENDDO
      ENDDO

C     as SOLVE_FOR_PRESSURE sets them for the forward solve
      nIt  = cg2dMaxIters
      nMin = cg2dUseMinResSol - 1
      CALL CG2D(
     U     rhs, sol,
     O     res1, resMin, resLast,
     U     nIt, nMin,
     I     myThid )

      DO bj = myByLo(myThid), myByHi(myThid)
       DO bi = myBxLo(myThid), myBxHi(myThid)
C     CG2D reads only the interior of its right-hand side
        DO j = 1, sNy
         DO i = 1, sNx
          dcg2d_b(i,j,bi,bj) = dcg2d_b(i,j,bi,bj) + sol(i,j,bi,bj)
         ENDDO
        ENDDO
        DO j = 1-OLy, sNy+OLy
         DO i = 1-OLx, sNx+OLx
          dcg2d_x(i,j,bi,bj) = 0. _d 0
         ENDDO
        ENDDO
       ENDDO
      ENDDO

      RETURN
      END
