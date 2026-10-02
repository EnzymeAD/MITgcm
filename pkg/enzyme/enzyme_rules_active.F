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
C
C     Enzyme passes the rules the argument pointers of the call, not the
C     values they held then.  The augmented forward passes therefore push
C     the file name and the integer arguments on a tape
C     (ENZYME_RULES_TAPE.h), and the reverse passes pop them.

CBOP
C     !ROUTINE: ENZ_TAPE_PUSH
C     !INTERFACE:
      SUBROUTINE ENZ_TAPE_PUSH(
     &     fName, iRec, myNr, theSimulationMode, myOptimIter,
     &     globalFile, useCurrentDir, lAdInit, myThid )
C     !DESCRIPTION:
C     Push the arguments of a rule call on the tape.
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
#include "ENZYME_RULES_TAPE.h"
      CHARACTER*(*) fName
      INTEGER iRec, myNr, theSimulationMode, myOptimIter, myThid
      LOGICAL globalFile, useCurrentDir, lAdInit

      IF ( enzTapeN .GE. enzTapeMax ) THEN
        STOP 'ENZ_TAPE_PUSH: tape full, increase enzTapeMax'
      ENDIF
      enzTapeN = enzTapeN + 1
      enzTapeFil(enzTapeN)   = fName
      enzTapeInt(1,enzTapeN) = iRec
      enzTapeInt(2,enzTapeN) = myNr
      enzTapeInt(3,enzTapeN) = theSimulationMode
      enzTapeInt(4,enzTapeN) = myOptimIter
      enzTapeInt(5,enzTapeN) = 0
      enzTapeInt(6,enzTapeN) = 0
      enzTapeInt(7,enzTapeN) = 0
      IF ( globalFile )    enzTapeInt(5,enzTapeN) = 1
      IF ( useCurrentDir ) enzTapeInt(6,enzTapeN) = 1
      IF ( lAdInit )       enzTapeInt(7,enzTapeN) = 1

      RETURN
      END

CBOP
C     !ROUTINE: ENZ_TAPE_POP
C     !INTERFACE:
      SUBROUTINE ENZ_TAPE_POP(
     &     fName, iRec, myNr, theSimulationMode, myOptimIter,
     &     globalFile, useCurrentDir, lAdInit, myThid )
C     !DESCRIPTION:
C     Pop the arguments of the matching rule call from the tape.
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
#include "ENZYME_RULES_TAPE.h"
      CHARACTER*(MAX_LEN_FNAM) fName
      INTEGER iRec, myNr, theSimulationMode, myOptimIter, myThid
      LOGICAL globalFile, useCurrentDir, lAdInit

      IF ( enzTapeN .LE. 0 ) THEN
        STOP 'ENZ_TAPE_POP: tape empty'
      ENDIF
      fName             = enzTapeFil(enzTapeN)
      iRec              = enzTapeInt(1,enzTapeN)
      myNr              = enzTapeInt(2,enzTapeN)
      theSimulationMode = enzTapeInt(3,enzTapeN)
      myOptimIter       = enzTapeInt(4,enzTapeN)
      globalFile        = enzTapeInt(5,enzTapeN) .EQ. 1
      useCurrentDir     = enzTapeInt(6,enzTapeN) .EQ. 1
      lAdInit           = enzTapeInt(7,enzTapeN) .EQ. 1
      enzTapeN = enzTapeN - 1

      RETURN
      END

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
      CALL ENZ_TAPE_PUSH(
     &     activeVar_file, iRec, myNr, theSimulationMode, myOptimIter,
     &     globalFile, useCurrentDir, lAdInit, myThid )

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

C     the arguments as they were at the forward call
      CHARACTER*(MAX_LEN_FNAM) tFile
      INTEGER tRec, tNr, tMode, tOptimIter
      LOGICAL tGlobal, tCurrentDir, tAdInit
      CHARACTER*(2) adpref
      CHARACTER*(MAX_LEN_FNAM) adfname

      CALL ENZ_TAPE_POP(
     &     tFile, tRec, tNr, tMode, tOptimIter,
     &     tGlobal, tCurrentDir, tAdInit, myThid )
      adpref = 'ad'
      CALL ADD_PREFIX( adpref, tFile, adfname )
      CALL ACTIVE_READ_3D_RL(
     &     adfname, dactive_var, tGlobal,
     &     tCurrentDir, tAdInit, tRec, tNr,
     &     REVERSE_SIMULATION, tOptimIter, myThid )

      RETURN
      END

CBOP
C     !ROUTINE: ENZ_ACTIVE_WRITE_3D_RL_FWD
C     !INTERFACE:
      SUBROUTINE ENZ_ACTIVE_WRITE_3D_RL_FWD(
     &     activeVar_file, dactiveVar_file,
     &     active_var, dactive_var,
     &     globalFile, dglobalFile,
     &     useCurrentDir, duseCurrentDir,
     &     iRec, diRec,
     &     myNr, dmyNr,
     &     theSimulationMode, dtheSimulationMode,
     &     myOptimIter, dmyOptimIter,
     &     myThid, dmyThid )
C     !DESCRIPTION:
C     Augmented forward pass of ACTIVE_WRITE_3D_RL: the plain write.
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
      CHARACTER*(*) activeVar_file, dactiveVar_file
      INTEGER myNr, dmyNr
      _RL     active_var(*), dactive_var(*)
      LOGICAL globalFile, dglobalFile
      LOGICAL useCurrentDir, duseCurrentDir
      INTEGER iRec, diRec
      INTEGER theSimulationMode, dtheSimulationMode
      INTEGER myOptimIter, dmyOptimIter
      INTEGER myThid, dmyThid

      CALL ACTIVE_WRITE_3D_RL(
     &     activeVar_file, active_var, globalFile,
     &     useCurrentDir, iRec, myNr,
     &     theSimulationMode, myOptimIter, myThid )
      CALL ENZ_TAPE_PUSH(
     &     activeVar_file, iRec, myNr, theSimulationMode, myOptimIter,
     &     globalFile, useCurrentDir, .FALSE., myThid )

      RETURN
      END

CBOP
C     !ROUTINE: ENZ_ACTIVE_WRITE_3D_RL_REV
C     !INTERFACE:
      SUBROUTINE ENZ_ACTIVE_WRITE_3D_RL_REV(
     &     activeVar_file, dactiveVar_file,
     &     active_var, dactive_var,
     &     globalFile, dglobalFile,
     &     useCurrentDir, duseCurrentDir,
     &     iRec, diRec,
     &     myNr, dmyNr,
     &     theSimulationMode, dtheSimulationMode,
     &     myOptimIter, dmyOptimIter,
     &     myThid, dmyThid )
C     !DESCRIPTION:
C     Reverse pass of ACTIVE_WRITE_3D_RL: add the adjoint that the
C     reads of the file accumulated in the adjoint file to active_var,
C     and zero that record (as TAF's adactive_write_*).
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
      CHARACTER*(*) activeVar_file, dactiveVar_file
      INTEGER myNr, dmyNr
      _RL     active_var(*), dactive_var(*)
      LOGICAL globalFile, dglobalFile
      LOGICAL useCurrentDir, duseCurrentDir
      INTEGER iRec, diRec
      INTEGER theSimulationMode, dtheSimulationMode
      INTEGER myOptimIter, dmyOptimIter
      INTEGER myThid, dmyThid

C     the arguments as they were at the forward call
      CHARACTER*(MAX_LEN_FNAM) tFile
      INTEGER tRec, tNr, tMode, tOptimIter
      LOGICAL tGlobal, tCurrentDir, tAdInit
      CHARACTER*(2) adpref
      CHARACTER*(MAX_LEN_FNAM) adfname

      CALL ENZ_TAPE_POP(
     &     tFile, tRec, tNr, tMode, tOptimIter,
     &     tGlobal, tCurrentDir, tAdInit, myThid )
      adpref = 'ad'
      CALL ADD_PREFIX( adpref, tFile, adfname )
      CALL ACTIVE_WRITE_3D_RL(
     &     adfname, dactive_var, tGlobal,
     &     tCurrentDir, tRec, tNr,
     &     REVERSE_SIMULATION, tOptimIter, myThid )

      RETURN
      END

CBOP
C     !ROUTINE: ENZ_ACTIVE_READ_XZ_RL_FWD
C     !INTERFACE:
      SUBROUTINE ENZ_ACTIVE_READ_XZ_RL_FWD(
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
C     Augmented forward pass of ACTIVE_READ_XZ_RL: the plain read.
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

      CALL ACTIVE_READ_XZ_RL(
     &     activeVar_file, active_var, globalFile,
     &     useCurrentDir, lAdInit, iRec, myNr,
     &     theSimulationMode, myOptimIter, myThid )
      CALL ENZ_TAPE_PUSH(
     &     activeVar_file, iRec, myNr, theSimulationMode, myOptimIter,
     &     globalFile, useCurrentDir, lAdInit, myThid )

      RETURN
      END

CBOP
C     !ROUTINE: ENZ_ACTIVE_READ_XZ_RL_REV
C     !INTERFACE:
      SUBROUTINE ENZ_ACTIVE_READ_XZ_RL_REV(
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
C     Reverse pass of ACTIVE_READ_XZ_RL: add the adjoint of active_var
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

C     the arguments as they were at the forward call
      CHARACTER*(MAX_LEN_FNAM) tFile
      INTEGER tRec, tNr, tMode, tOptimIter
      LOGICAL tGlobal, tCurrentDir, tAdInit
      CHARACTER*(2) adpref
      CHARACTER*(MAX_LEN_FNAM) adfname

      CALL ENZ_TAPE_POP(
     &     tFile, tRec, tNr, tMode, tOptimIter,
     &     tGlobal, tCurrentDir, tAdInit, myThid )
      adpref = 'ad'
      CALL ADD_PREFIX( adpref, tFile, adfname )
      CALL ACTIVE_READ_XZ_RL(
     &     adfname, dactive_var, tGlobal,
     &     tCurrentDir, tAdInit, tRec, tNr,
     &     REVERSE_SIMULATION, tOptimIter, myThid )

      RETURN
      END

CBOP
C     !ROUTINE: ENZ_ACTIVE_WRITE_XZ_RL_FWD
C     !INTERFACE:
      SUBROUTINE ENZ_ACTIVE_WRITE_XZ_RL_FWD(
     &     activeVar_file, dactiveVar_file,
     &     active_var, dactive_var,
     &     globalFile, dglobalFile,
     &     useCurrentDir, duseCurrentDir,
     &     iRec, diRec,
     &     myNr, dmyNr,
     &     theSimulationMode, dtheSimulationMode,
     &     myOptimIter, dmyOptimIter,
     &     myThid, dmyThid )
C     !DESCRIPTION:
C     Augmented forward pass of ACTIVE_WRITE_XZ_RL: the plain write.
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
      CHARACTER*(*) activeVar_file, dactiveVar_file
      INTEGER myNr, dmyNr
      _RL     active_var(*), dactive_var(*)
      LOGICAL globalFile, dglobalFile
      LOGICAL useCurrentDir, duseCurrentDir
      INTEGER iRec, diRec
      INTEGER theSimulationMode, dtheSimulationMode
      INTEGER myOptimIter, dmyOptimIter
      INTEGER myThid, dmyThid

      CALL ACTIVE_WRITE_XZ_RL(
     &     activeVar_file, active_var, globalFile,
     &     useCurrentDir, iRec, myNr,
     &     theSimulationMode, myOptimIter, myThid )
      CALL ENZ_TAPE_PUSH(
     &     activeVar_file, iRec, myNr, theSimulationMode, myOptimIter,
     &     globalFile, useCurrentDir, .FALSE., myThid )

      RETURN
      END

CBOP
C     !ROUTINE: ENZ_ACTIVE_WRITE_XZ_RL_REV
C     !INTERFACE:
      SUBROUTINE ENZ_ACTIVE_WRITE_XZ_RL_REV(
     &     activeVar_file, dactiveVar_file,
     &     active_var, dactive_var,
     &     globalFile, dglobalFile,
     &     useCurrentDir, duseCurrentDir,
     &     iRec, diRec,
     &     myNr, dmyNr,
     &     theSimulationMode, dtheSimulationMode,
     &     myOptimIter, dmyOptimIter,
     &     myThid, dmyThid )
C     !DESCRIPTION:
C     Reverse pass of ACTIVE_WRITE_XZ_RL: add the adjoint that the
C     reads of the file accumulated in the adjoint file to active_var,
C     and zero that record (as TAF's adactive_write_*).
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
      CHARACTER*(*) activeVar_file, dactiveVar_file
      INTEGER myNr, dmyNr
      _RL     active_var(*), dactive_var(*)
      LOGICAL globalFile, dglobalFile
      LOGICAL useCurrentDir, duseCurrentDir
      INTEGER iRec, diRec
      INTEGER theSimulationMode, dtheSimulationMode
      INTEGER myOptimIter, dmyOptimIter
      INTEGER myThid, dmyThid

C     the arguments as they were at the forward call
      CHARACTER*(MAX_LEN_FNAM) tFile
      INTEGER tRec, tNr, tMode, tOptimIter
      LOGICAL tGlobal, tCurrentDir, tAdInit
      CHARACTER*(2) adpref
      CHARACTER*(MAX_LEN_FNAM) adfname

      CALL ENZ_TAPE_POP(
     &     tFile, tRec, tNr, tMode, tOptimIter,
     &     tGlobal, tCurrentDir, tAdInit, myThid )
      adpref = 'ad'
      CALL ADD_PREFIX( adpref, tFile, adfname )
      CALL ACTIVE_WRITE_XZ_RL(
     &     adfname, dactive_var, tGlobal,
     &     tCurrentDir, tRec, tNr,
     &     REVERSE_SIMULATION, tOptimIter, myThid )

      RETURN
      END

CBOP
C     !ROUTINE: ENZ_ACTIVE_READ_YZ_RL_FWD
C     !INTERFACE:
      SUBROUTINE ENZ_ACTIVE_READ_YZ_RL_FWD(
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
C     Augmented forward pass of ACTIVE_READ_YZ_RL: the plain read.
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

      CALL ACTIVE_READ_YZ_RL(
     &     activeVar_file, active_var, globalFile,
     &     useCurrentDir, lAdInit, iRec, myNr,
     &     theSimulationMode, myOptimIter, myThid )
      CALL ENZ_TAPE_PUSH(
     &     activeVar_file, iRec, myNr, theSimulationMode, myOptimIter,
     &     globalFile, useCurrentDir, lAdInit, myThid )

      RETURN
      END

CBOP
C     !ROUTINE: ENZ_ACTIVE_READ_YZ_RL_REV
C     !INTERFACE:
      SUBROUTINE ENZ_ACTIVE_READ_YZ_RL_REV(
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
C     Reverse pass of ACTIVE_READ_YZ_RL: add the adjoint of active_var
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

C     the arguments as they were at the forward call
      CHARACTER*(MAX_LEN_FNAM) tFile
      INTEGER tRec, tNr, tMode, tOptimIter
      LOGICAL tGlobal, tCurrentDir, tAdInit
      CHARACTER*(2) adpref
      CHARACTER*(MAX_LEN_FNAM) adfname

      CALL ENZ_TAPE_POP(
     &     tFile, tRec, tNr, tMode, tOptimIter,
     &     tGlobal, tCurrentDir, tAdInit, myThid )
      adpref = 'ad'
      CALL ADD_PREFIX( adpref, tFile, adfname )
      CALL ACTIVE_READ_YZ_RL(
     &     adfname, dactive_var, tGlobal,
     &     tCurrentDir, tAdInit, tRec, tNr,
     &     REVERSE_SIMULATION, tOptimIter, myThid )

      RETURN
      END

CBOP
C     !ROUTINE: ENZ_ACTIVE_WRITE_YZ_RL_FWD
C     !INTERFACE:
      SUBROUTINE ENZ_ACTIVE_WRITE_YZ_RL_FWD(
     &     activeVar_file, dactiveVar_file,
     &     active_var, dactive_var,
     &     globalFile, dglobalFile,
     &     useCurrentDir, duseCurrentDir,
     &     iRec, diRec,
     &     myNr, dmyNr,
     &     theSimulationMode, dtheSimulationMode,
     &     myOptimIter, dmyOptimIter,
     &     myThid, dmyThid )
C     !DESCRIPTION:
C     Augmented forward pass of ACTIVE_WRITE_YZ_RL: the plain write.
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
      CHARACTER*(*) activeVar_file, dactiveVar_file
      INTEGER myNr, dmyNr
      _RL     active_var(*), dactive_var(*)
      LOGICAL globalFile, dglobalFile
      LOGICAL useCurrentDir, duseCurrentDir
      INTEGER iRec, diRec
      INTEGER theSimulationMode, dtheSimulationMode
      INTEGER myOptimIter, dmyOptimIter
      INTEGER myThid, dmyThid

      CALL ACTIVE_WRITE_YZ_RL(
     &     activeVar_file, active_var, globalFile,
     &     useCurrentDir, iRec, myNr,
     &     theSimulationMode, myOptimIter, myThid )
      CALL ENZ_TAPE_PUSH(
     &     activeVar_file, iRec, myNr, theSimulationMode, myOptimIter,
     &     globalFile, useCurrentDir, .FALSE., myThid )

      RETURN
      END

CBOP
C     !ROUTINE: ENZ_ACTIVE_WRITE_YZ_RL_REV
C     !INTERFACE:
      SUBROUTINE ENZ_ACTIVE_WRITE_YZ_RL_REV(
     &     activeVar_file, dactiveVar_file,
     &     active_var, dactive_var,
     &     globalFile, dglobalFile,
     &     useCurrentDir, duseCurrentDir,
     &     iRec, diRec,
     &     myNr, dmyNr,
     &     theSimulationMode, dtheSimulationMode,
     &     myOptimIter, dmyOptimIter,
     &     myThid, dmyThid )
C     !DESCRIPTION:
C     Reverse pass of ACTIVE_WRITE_YZ_RL: add the adjoint that the
C     reads of the file accumulated in the adjoint file to active_var,
C     and zero that record (as TAF's adactive_write_*).
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
      CHARACTER*(*) activeVar_file, dactiveVar_file
      INTEGER myNr, dmyNr
      _RL     active_var(*), dactive_var(*)
      LOGICAL globalFile, dglobalFile
      LOGICAL useCurrentDir, duseCurrentDir
      INTEGER iRec, diRec
      INTEGER theSimulationMode, dtheSimulationMode
      INTEGER myOptimIter, dmyOptimIter
      INTEGER myThid, dmyThid

C     the arguments as they were at the forward call
      CHARACTER*(MAX_LEN_FNAM) tFile
      INTEGER tRec, tNr, tMode, tOptimIter
      LOGICAL tGlobal, tCurrentDir, tAdInit
      CHARACTER*(2) adpref
      CHARACTER*(MAX_LEN_FNAM) adfname

      CALL ENZ_TAPE_POP(
     &     tFile, tRec, tNr, tMode, tOptimIter,
     &     tGlobal, tCurrentDir, tAdInit, myThid )
      adpref = 'ad'
      CALL ADD_PREFIX( adpref, tFile, adfname )
      CALL ACTIVE_WRITE_YZ_RL(
     &     adfname, dactive_var, tGlobal,
     &     tCurrentDir, tRec, tNr,
     &     REVERSE_SIMULATION, tOptimIter, myThid )

      RETURN
      END
