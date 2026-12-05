#include "AUTODIFF_OPTIONS.h"

C     Custom reverse-mode rules for active file I/O, registered with
C     Enzyme in enzyme_rules.h.
C
C     Enzyme calling convention for custom rules: every argument that
C     is not a floating-point value is followed by its shadow, active
C     or not (Enzyme passes the primal for inactive ones).  This covers
C     the hidden CHARACTER length that flang appends, so the shadow of
C     a CHARACTER*(*) argument is declared CHARACTER*(*) too: flang then
C     appends (len, dlen) as Enzyme expects.
C
C     The reverse pass runs after the forward run has moved on, so the
C     arguments passed by reference (file name, record, ...) may hold
C     other values by then (e.g. a record loop).  The augmented forward
C     pass therefore tapes them (ENZ_ACTIVE_TAPE) and the reverse pass
C     uses the taped values.

CBOP
C     !ROUTINE: ENZ_ACTIVE_TAPE
C     !INTERFACE:
      SUBROUTINE ENZ_ACTIVE_TAPE( doPush,
     &     fName, globalFile, useCurrentDir, lAdInit,
     &     iRec, myNr, theSimulationMode, myOptimIter )
C     !DESCRIPTION:
C     Push (doPush) or pop the metadata of one active file I/O call.
CEOP
      IMPLICIT NONE
#include "SIZE.h"
#include "EEPARAMS.h"
      LOGICAL doPush
      CHARACTER*(MAX_LEN_FNAM) fName
      LOGICAL globalFile, useCurrentDir, lAdInit
      INTEGER iRec, myNr, theSimulationMode, myOptimIter
      INTEGER nI, nL, nC
      PARAMETER ( nI = 4, nL = 4, nC = MAX_LEN_FNAM )

      IF ( doPush ) THEN
        CALL ENZ_TAPE_PUSH_BYTES( fName, nC )
        CALL ENZ_TAPE_PUSH_BYTES( globalFile, nL )
        CALL ENZ_TAPE_PUSH_BYTES( useCurrentDir, nL )
        CALL ENZ_TAPE_PUSH_BYTES( lAdInit, nL )
        CALL ENZ_TAPE_PUSH_BYTES( iRec, nI )
        CALL ENZ_TAPE_PUSH_BYTES( myNr, nI )
        CALL ENZ_TAPE_PUSH_BYTES( theSimulationMode, nI )
        CALL ENZ_TAPE_PUSH_BYTES( myOptimIter, nI )
      ELSE
        CALL ENZ_TAPE_POP_BYTES( myOptimIter, nI )
        CALL ENZ_TAPE_POP_BYTES( theSimulationMode, nI )
        CALL ENZ_TAPE_POP_BYTES( myNr, nI )
        CALL ENZ_TAPE_POP_BYTES( iRec, nI )
        CALL ENZ_TAPE_POP_BYTES( lAdInit, nL )
        CALL ENZ_TAPE_POP_BYTES( useCurrentDir, nL )
        CALL ENZ_TAPE_POP_BYTES( globalFile, nL )
        CALL ENZ_TAPE_POP_BYTES( fName, nC )
      ENDIF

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
C     Augmented forward pass of ACTIVE_READ_3D_RL: the plain read, and tape
C     its file name and record for the reverse pass.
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
      CHARACTER*(MAX_LEN_FNAM) tFile
      LOGICAL tAdInit

      CALL ACTIVE_READ_3D_RL(
     &     activeVar_file, active_var, globalFile,
     &     useCurrentDir, lAdInit, iRec, myNr,
     &     theSimulationMode, myOptimIter, myThid )
      tFile = activeVar_file
      tAdInit = lAdInit
      CALL ENZ_ACTIVE_TAPE( .TRUE., tFile, globalFile, useCurrentDir,
     &     tAdInit, iRec, myNr, theSimulationMode, myOptimIter )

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
      CHARACTER*(MAX_LEN_FNAM) tFile
      LOGICAL tGlobal, tCurrentDir, tAdInit
      INTEGER tRec, tNr, tMode, tOptimIter
      CHARACTER*(2) adpref
      CHARACTER*(MAX_LEN_FNAM) adfname

      CALL ENZ_ACTIVE_TAPE( .FALSE., tFile, tGlobal, tCurrentDir,
     &     tAdInit, tRec, tNr, tMode, tOptimIter )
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
C     Augmented forward pass of ACTIVE_WRITE_3D_RL: the plain write, and tape
C     its file name and record for the reverse pass.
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
      CHARACTER*(MAX_LEN_FNAM) tFile
      LOGICAL tAdInit

      CALL ACTIVE_WRITE_3D_RL(
     &     activeVar_file, active_var, globalFile,
     &     useCurrentDir, iRec, myNr,
     &     theSimulationMode, myOptimIter, myThid )
      tFile = activeVar_file
      tAdInit = .FALSE.
      CALL ENZ_ACTIVE_TAPE( .TRUE., tFile, globalFile, useCurrentDir,
     &     tAdInit, iRec, myNr, theSimulationMode, myOptimIter )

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
C     Reverse pass of ACTIVE_WRITE_3D_RL: read the adjoint of active_var
C     back from the adjoint file and reset it there (as TAF's
C     adactive_write_*).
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
      CHARACTER*(MAX_LEN_FNAM) tFile
      LOGICAL tGlobal, tCurrentDir, tAdInit
      INTEGER tRec, tNr, tMode, tOptimIter
      CHARACTER*(2) adpref
      CHARACTER*(MAX_LEN_FNAM) adfname

      CALL ENZ_ACTIVE_TAPE( .FALSE., tFile, tGlobal, tCurrentDir,
     &     tAdInit, tRec, tNr, tMode, tOptimIter )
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
C     Augmented forward pass of ACTIVE_READ_XZ_RL: the plain read, and tape
C     its file name and record for the reverse pass.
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
      CHARACTER*(MAX_LEN_FNAM) tFile
      LOGICAL tAdInit

      CALL ACTIVE_READ_XZ_RL(
     &     activeVar_file, active_var, globalFile,
     &     useCurrentDir, lAdInit, iRec, myNr,
     &     theSimulationMode, myOptimIter, myThid )
      tFile = activeVar_file
      tAdInit = lAdInit
      CALL ENZ_ACTIVE_TAPE( .TRUE., tFile, globalFile, useCurrentDir,
     &     tAdInit, iRec, myNr, theSimulationMode, myOptimIter )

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
      CHARACTER*(MAX_LEN_FNAM) tFile
      LOGICAL tGlobal, tCurrentDir, tAdInit
      INTEGER tRec, tNr, tMode, tOptimIter
      CHARACTER*(2) adpref
      CHARACTER*(MAX_LEN_FNAM) adfname

      CALL ENZ_ACTIVE_TAPE( .FALSE., tFile, tGlobal, tCurrentDir,
     &     tAdInit, tRec, tNr, tMode, tOptimIter )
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
C     Augmented forward pass of ACTIVE_WRITE_XZ_RL: the plain write, and tape
C     its file name and record for the reverse pass.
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
      CHARACTER*(MAX_LEN_FNAM) tFile
      LOGICAL tAdInit

      CALL ACTIVE_WRITE_XZ_RL(
     &     activeVar_file, active_var, globalFile,
     &     useCurrentDir, iRec, myNr,
     &     theSimulationMode, myOptimIter, myThid )
      tFile = activeVar_file
      tAdInit = .FALSE.
      CALL ENZ_ACTIVE_TAPE( .TRUE., tFile, globalFile, useCurrentDir,
     &     tAdInit, iRec, myNr, theSimulationMode, myOptimIter )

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
C     Reverse pass of ACTIVE_WRITE_XZ_RL: read the adjoint of active_var
C     back from the adjoint file and reset it there (as TAF's
C     adactive_write_*).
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
      CHARACTER*(MAX_LEN_FNAM) tFile
      LOGICAL tGlobal, tCurrentDir, tAdInit
      INTEGER tRec, tNr, tMode, tOptimIter
      CHARACTER*(2) adpref
      CHARACTER*(MAX_LEN_FNAM) adfname

      CALL ENZ_ACTIVE_TAPE( .FALSE., tFile, tGlobal, tCurrentDir,
     &     tAdInit, tRec, tNr, tMode, tOptimIter )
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
C     Augmented forward pass of ACTIVE_READ_YZ_RL: the plain read, and tape
C     its file name and record for the reverse pass.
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
      CHARACTER*(MAX_LEN_FNAM) tFile
      LOGICAL tAdInit

      CALL ACTIVE_READ_YZ_RL(
     &     activeVar_file, active_var, globalFile,
     &     useCurrentDir, lAdInit, iRec, myNr,
     &     theSimulationMode, myOptimIter, myThid )
      tFile = activeVar_file
      tAdInit = lAdInit
      CALL ENZ_ACTIVE_TAPE( .TRUE., tFile, globalFile, useCurrentDir,
     &     tAdInit, iRec, myNr, theSimulationMode, myOptimIter )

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
      CHARACTER*(MAX_LEN_FNAM) tFile
      LOGICAL tGlobal, tCurrentDir, tAdInit
      INTEGER tRec, tNr, tMode, tOptimIter
      CHARACTER*(2) adpref
      CHARACTER*(MAX_LEN_FNAM) adfname

      CALL ENZ_ACTIVE_TAPE( .FALSE., tFile, tGlobal, tCurrentDir,
     &     tAdInit, tRec, tNr, tMode, tOptimIter )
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
C     Augmented forward pass of ACTIVE_WRITE_YZ_RL: the plain write, and tape
C     its file name and record for the reverse pass.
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
      CHARACTER*(MAX_LEN_FNAM) tFile
      LOGICAL tAdInit

      CALL ACTIVE_WRITE_YZ_RL(
     &     activeVar_file, active_var, globalFile,
     &     useCurrentDir, iRec, myNr,
     &     theSimulationMode, myOptimIter, myThid )
      tFile = activeVar_file
      tAdInit = .FALSE.
      CALL ENZ_ACTIVE_TAPE( .TRUE., tFile, globalFile, useCurrentDir,
     &     tAdInit, iRec, myNr, theSimulationMode, myOptimIter )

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
C     Reverse pass of ACTIVE_WRITE_YZ_RL: read the adjoint of active_var
C     back from the adjoint file and reset it there (as TAF's
C     adactive_write_*).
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
      CHARACTER*(MAX_LEN_FNAM) tFile
      LOGICAL tGlobal, tCurrentDir, tAdInit
      INTEGER tRec, tNr, tMode, tOptimIter
      CHARACTER*(2) adpref
      CHARACTER*(MAX_LEN_FNAM) adfname

      CALL ENZ_ACTIVE_TAPE( .FALSE., tFile, tGlobal, tCurrentDir,
     &     tAdInit, tRec, tNr, tMode, tOptimIter )
      adpref = 'ad'
      CALL ADD_PREFIX( adpref, tFile, adfname )
      CALL ACTIVE_WRITE_YZ_RL(
     &     adfname, dactive_var, tGlobal,
     &     tCurrentDir, tRec, tNr,
     &     REVERSE_SIMULATION, tOptimIter, myThid )

      RETURN
      END
