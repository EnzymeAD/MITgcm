#include "ENZYME_OPTIONS.h"

C     Custom reverse-mode rule for the 2-D pressure solver CG2D,
C     registered with Enzyme in enzyme_rules.F90: as TAF's CG2D_MAD,
C     the adjoint of the solve x = A^-1 b is a second solve with the
C     (self-adjoint) matrix A, db += A^-1 dx, dx = 0, instead of the
C     derivative of the CG iterations.  As in TAF (pkg/autodiff/
C     cg2d.flow), the matrix is not active unless cg2dFullAdjoint: then,
C     as CG2D_MAD, the reverse pass adds the adjoint of the matrix
C     coefficients aW2d, aS2d, aC2d (to the shadow of COMMON /CG2D_I_RS/)
C     and the preconditioner keeps a zero adjoint.  The matrix changes
C     from step to step (NONLIN_FRSURF), so the augmented forward pass
C     tapes it, and with cg2dFullAdjoint the solution, (enzyme_tape.c)
C     and the reverse pass solves with it.
C
C     Calling convention of Enzyme custom rules: every argument is
C     followed by its shadow (see enzyme_rules_active.F).

CBOP
C     !ROUTINE: ENZ_CG2D_TAPE
C     !INTERFACE:
      SUBROUTINE ENZ_CG2D_TAPE( doPush )
C     !DESCRIPTION:
C     Push (doPush) or pop the matrix and normalisation of CG2D.
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
#include "CG2D.h"
      LOGICAL doPush
      INTEGER nRS, nRL

      nRS = (sNx+2*OLx)*(sNy+2*OLy)*nSx*nSy*(STORAGE_SIZE(aW2d)/8)
      nRL = STORAGE_SIZE(cg2dNorm)/8
      IF ( doPush ) THEN
        CALL ENZ_TAPE_PUSH_BYTES( aW2d, nRS )
        CALL ENZ_TAPE_PUSH_BYTES( aS2d, nRS )
        CALL ENZ_TAPE_PUSH_BYTES( aC2d, nRS )
        CALL ENZ_TAPE_PUSH_BYTES( pW,   nRS )
        CALL ENZ_TAPE_PUSH_BYTES( pS,   nRS )
        CALL ENZ_TAPE_PUSH_BYTES( pC,   nRS )
        CALL ENZ_TAPE_PUSH_BYTES( cg2dNorm, nRL )
        CALL ENZ_TAPE_PUSH_BYTES( cg2dTolerance_sq, nRL )
      ELSE
        CALL ENZ_TAPE_POP_BYTES( cg2dTolerance_sq, nRL )
        CALL ENZ_TAPE_POP_BYTES( cg2dNorm, nRL )
        CALL ENZ_TAPE_POP_BYTES( pC,   nRS )
        CALL ENZ_TAPE_POP_BYTES( pS,   nRS )
        CALL ENZ_TAPE_POP_BYTES( pW,   nRS )
        CALL ENZ_TAPE_POP_BYTES( aC2d, nRS )
        CALL ENZ_TAPE_POP_BYTES( aS2d, nRS )
        CALL ENZ_TAPE_POP_BYTES( aW2d, nRS )
      ENDIF

      RETURN
      END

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
C     Augmented forward pass of CG2D: tape the matrix, then solve.
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
#ifdef ALLOW_AUTODIFF
# include "AUTODIFF_PARAMS.h"
#endif
      _RL  cg2d_b (1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  dcg2d_b(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  cg2d_x (1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  dcg2d_x(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  firstResidual, dfirstResidual
      _RL  minResidualSq, dminResidualSq
      _RL  lastResidual, dlastResidual
      INTEGER numIters, dnumIters, nIterMin, dnIterMin
      INTEGER myThid, dmyThid

      CALL ENZ_CG2D_TAPE( .TRUE. )
      CALL CG2D(
     U     cg2d_b, cg2d_x,
     O     firstResidual, minResidualSq, lastResidual,
     U     numIters, nIterMin,
     I     myThid )
#if (defined ALLOW_AUTODIFF && (defined NONLIN_FRSURF || defined ALLOW_DEPTH_CONTROL))
C     the solution for the matrix adjoint, as CG2D_STORE
      IF ( cg2dFullAdjoint ) CALL ENZ_TAPE_PUSH_BYTES( cg2d_x,
     &     (sNx+2*OLx)*(sNy+2*OLy)*nSx*nSy*(STORAGE_SIZE(cg2d_x)/8) )
#endif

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
C     Reverse pass of CG2D (as CG2D_MAD): with the matrix of the forward
C     call, solve A s = dx, add s to db and zero dx.
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
#include "PARAMS.h"
#include "CG2D.h"
#ifdef ALLOW_AUTODIFF
# include "AUTODIFF_PARAMS.h"
#endif
      _RL  cg2d_b (1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  dcg2d_b(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  cg2d_x (1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  dcg2d_x(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  firstResidual, dfirstResidual
      _RL  minResidualSq, dminResidualSq
      _RL  lastResidual, dlastResidual
      INTEGER numIters, dnumIters, nIterMin, dnIterMin
      INTEGER myThid, dmyThid

C     the matrix as it is now, restored after the adjoint solve
      _RS  sW2d(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RS  sS2d(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RS  sC2d(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RS  sPW (1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RS  sPS (1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RS  sPC (1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  sNorm, sTol
C     right-hand side and solution of the adjoint solve
      _RL  rhs(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  sol(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  res1, resMin, resLast
      INTEGER nIt, nMin
      INTEGER i, j, bi, bj
#if (defined ALLOW_AUTODIFF && (defined NONLIN_FRSURF || defined ALLOW_DEPTH_CONTROL))
C     solution of the forward solve and adjoint of the matrix coefficients
      _RL  fwdX(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  aW2d_ad(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  aS2d_ad(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  aC2d_ad(1-OLx:sNx+OLx,1-OLy:sNy+OLy,nSx,nSy)
      _RL  recip_cg2dNorm
      INTEGER nA
#endif

      DO bj = 1, nSy
       DO bi = 1, nSx
        DO j = 1-OLy, sNy+OLy
         DO i = 1-OLx, sNx+OLx
          sW2d(i,j,bi,bj) = aW2d(i,j,bi,bj)
          sS2d(i,j,bi,bj) = aS2d(i,j,bi,bj)
          sC2d(i,j,bi,bj) = aC2d(i,j,bi,bj)
          sPW (i,j,bi,bj) = pW  (i,j,bi,bj)
          sPS (i,j,bi,bj) = pS  (i,j,bi,bj)
          sPC (i,j,bi,bj) = pC  (i,j,bi,bj)
          rhs (i,j,bi,bj) = dcg2d_x(i,j,bi,bj)
          sol (i,j,bi,bj) = 0. _d 0
         ENDDO
        ENDDO
       ENDDO
      ENDDO
      sNorm = cg2dNorm
      sTol  = cg2dTolerance_sq
#if (defined ALLOW_AUTODIFF && (defined NONLIN_FRSURF || defined ALLOW_DEPTH_CONTROL))
      nA = (sNx+2*OLx)*(sNy+2*OLy)*nSx*nSy
      IF ( cg2dFullAdjoint ) THEN
       CALL ENZ_TAPE_POP_BYTES( fwdX, nA*(STORAGE_SIZE(fwdX)/8) )
C     CG2D leaves the overlaps of its solution stale (SOLVE_FOR_PRESSURE
C     exchanges it after the call); the matrix adjoint needs them
       CALL EXCH_XY_RL( fwdX, myThid )
      ENDIF
#endif
      CALL ENZ_CG2D_TAPE( .FALSE. )

C     as SOLVE_FOR_PRESSURE sets them for the forward solve
      nIt  = cg2dMaxIters
      nMin = cg2dUseMinResSol - 1
      CALL CG2D(
     U     rhs, sol,
     O     res1, resMin, resLast,
     U     nIt, nMin,
     I     myThid )

#if (defined ALLOW_AUTODIFF && (defined NONLIN_FRSURF || defined ALLOW_DEPTH_CONTROL))
      IF ( cg2dFullAdjoint ) THEN
C     as CG2D_MAD: adjoint of the matrix of the forward solve, with the
C     adjoint of the right-hand side, sol, and the forward solution
       IF ( STORAGE_SIZE(aW2d) .NE. STORAGE_SIZE(fwdX) )
     &   STOP 'ENZ_CG2D_REV: cg2dFullAdjoint needs _RS = _RL'
       recip_cg2dNorm = 1. _d 0
       IF ( cg2dNorm .NE. 0. _d 0 ) recip_cg2dNorm = 1. _d 0 / cg2dNorm
       DO bj = 1, nSy
        DO bi = 1, nSx
         DO j = 1-OLy, sNy+OLy
          DO i = 1-OLx, sNx+OLx
           aW2d_ad(i,j,bi,bj) = 0. _d 0
           aS2d_ad(i,j,bi,bj) = 0. _d 0
           aC2d_ad(i,j,bi,bj) = 0. _d 0
          ENDDO
         ENDDO
         DO j = 1, sNy
          DO i = 1, sNx
           aC2d_ad(i,j,bi,bj) = aC2d_ad(i,j,bi,bj)
     &          - sol(i,j,bi,bj) * fwdX(i,j,bi,bj) * recip_cg2dNorm
           aW2d_ad(i,  j,bi,bj) = aW2d_ad(i,j,bi,bj)
     &          - sol(i,j,bi,bj) * fwdX(i-1,j,bi,bj) * recip_cg2dNorm
           aW2d_ad(i+1,j,bi,bj) = aW2d_ad(i+1,j,bi,bj)
     &          - sol(i,j,bi,bj) * fwdX(i+1,j,bi,bj) * recip_cg2dNorm
           aS2d_ad(i,j,  bi,bj) = aS2d_ad(i,j,bi,bj)
     &          - sol(i,j,bi,bj) * fwdX(i,j-1,bi,bj) * recip_cg2dNorm
           aS2d_ad(i,j+1,bi,bj) = aS2d_ad(i,j+1,bi,bj)
     &          - sol(i,j,bi,bj) * fwdX(i,j+1,bi,bj) * recip_cg2dNorm
          ENDDO
         ENDDO
        ENDDO
       ENDDO
       CALL ENZYME_SHADOW_ADD_RL( aW2d, nA, aW2d_ad )
       CALL ENZYME_SHADOW_ADD_RL( aS2d, nA, aS2d_ad )
       CALL ENZYME_SHADOW_ADD_RL( aC2d, nA, aC2d_ad )
      ENDIF
#endif

      DO bj = 1, nSy
       DO bi = 1, nSx
        DO j = 1-OLy, sNy+OLy
         DO i = 1-OLx, sNx+OLx
          dcg2d_b(i,j,bi,bj) = dcg2d_b(i,j,bi,bj) + sol(i,j,bi,bj)
          dcg2d_x(i,j,bi,bj) = 0. _d 0
          aW2d(i,j,bi,bj) = sW2d(i,j,bi,bj)
          aS2d(i,j,bi,bj) = sS2d(i,j,bi,bj)
          aC2d(i,j,bi,bj) = sC2d(i,j,bi,bj)
          pW  (i,j,bi,bj) = sPW (i,j,bi,bj)
          pS  (i,j,bi,bj) = sPS (i,j,bi,bj)
          pC  (i,j,bi,bj) = sPC (i,j,bi,bj)
         ENDDO
        ENDDO
       ENDDO
      ENDDO
      cg2dNorm         = sNorm
      cg2dTolerance_sq = sTol

      RETURN
      END
