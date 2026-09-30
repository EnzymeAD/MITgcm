#include "AUTODIFF_OPTIONS.h"

C     Custom reverse-mode rules for active file I/O, registered with
C     Enzyme in enzyme_rules.F90.
C
C     Enzyme calling convention for custom rules: every argument that
C     is not a floating-point value is followed by its shadow, active
C     or not (Enzyme passes the primal for inactive ones).  This covers
C     the hidden CHARACTER length that flang appends, so the shadow of
C     a CHARACTER*(*) argument is declared CHARACTER*(*) too: flang then
C     appends (len, dlen) as Enzyme expects.

CBOP
C     !ROUTINE: ENZ_ACTIVE_READ_3D_RL_FWD
C     !INTERFACE:
      SUBROUTINE ENZ_ACTIVE_READ_3D_RL_FWD(
     &     activeVar_file, dactiveVar_file,
     &     active_var, dactive_var,
     &     globalFile, dglobalFile,
     &     useCurrentDir, duseCurrentDir,
     &     lAdInit, dlAdInit,
     &     iRec, diRec,
     &     myNr, dmyNr,
     &     theSimulationMode, dtheSimulationMode,
     &     myOptimIter, dmyOptimIter,
     &     myThid, dmyThid )
C     !DESCRIPTION:
C     Augmented forward pass of ACTIVE_READ_3D_RL: the plain read.
C     With lAdInit it also creates the zeroed adjoint file ("ad"
C     prefix) that the reverse pass accumulates into.
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
      CHARACTER*(*) activeVar_file, dactiveVar_file
      INTEGER myNr, dmyNr
      _RL     active_var(*), dactive_var(*)
      LOGICAL globalFile, dglobalFile
      LOGICAL useCurrentDir, duseCurrentDir
      LOGICAL lAdInit, dlAdInit
      INTEGER iRec, diRec
      INTEGER theSimulationMode, dtheSimulationMode
      INTEGER myOptimIter, dmyOptimIter
      INTEGER myThid, dmyThid

      CALL ACTIVE_READ_3D_RL(
     &     activeVar_file, active_var, globalFile,
     &     useCurrentDir, lAdInit, iRec, myNr,
     &     theSimulationMode, myOptimIter, myThid )

      RETURN
      END

CBOP
C     !ROUTINE: ENZ_ACTIVE_READ_3D_RL_REV
C     !INTERFACE:
      SUBROUTINE ENZ_ACTIVE_READ_3D_RL_REV(
     &     activeVar_file, dactiveVar_file,
     &     active_var, dactive_var,
     &     globalFile, dglobalFile,
     &     useCurrentDir, duseCurrentDir,
     &     lAdInit, dlAdInit,
     &     iRec, diRec,
     &     myNr, dmyNr,
     &     theSimulationMode, dtheSimulationMode,
     &     myOptimIter, dmyOptimIter,
     &     myThid, dmyThid )
C     !DESCRIPTION:
C     Reverse pass of ACTIVE_READ_3D_RL: add the adjoint of active_var
C     to the adjoint file and zero it (as TAF's adactive_read_*).
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
      CHARACTER*(*) activeVar_file, dactiveVar_file
      INTEGER myNr, dmyNr
      _RL     active_var(*), dactive_var(*)
      LOGICAL globalFile, dglobalFile
      LOGICAL useCurrentDir, duseCurrentDir
      LOGICAL lAdInit, dlAdInit
      INTEGER iRec, diRec
      INTEGER theSimulationMode, dtheSimulationMode
      INTEGER myOptimIter, dmyOptimIter
      INTEGER myThid, dmyThid

      CHARACTER*(2) adpref
      CHARACTER*(MAX_LEN_FNAM) adfname

      adpref = 'ad'
      CALL ADD_PREFIX( adpref, activeVar_file, adfname )
      CALL ACTIVE_READ_3D_RL(
     &     adfname, dactive_var, globalFile,
     &     useCurrentDir, lAdInit, iRec, myNr,
     &     REVERSE_SIMULATION, myOptimIter, myThid )

      RETURN
      END
