#include "PACKAGES_CONFIG.h"
#include "CPP_OPTIONS.h"
#ifdef ALLOW_PROFILES
# include "PROFILES_OPTIONS.h"
#endif
#ifdef ALLOW_PROFILES

C     Enzyme rules for the active profile I/O of pkg/profiles, as the
C     Tapenade adjoints in pkg/profiles/active_file_profiles_tap_adj.F:
C     the reverse pass reads (writes) the adjoint record of the
C     "adjoint" profile file.  The forward pass saves the integer
C     arguments on the rule tape, which the reverse pass needs as they
C     were then.

CBOP
C     !ROUTINE: ENZ_PROF_TAPE
C     !INTERFACE:
      SUBROUTINE ENZ_PROF_TAPE( doPush, iArgs )
C     !DESCRIPTION:
C     Push or pop the 8 integer arguments of a profile rule.
CEOP
      IMPLICIT NONE
      LOGICAL doPush
      INTEGER iArgs(8)
      INTEGER nBytes
      nBytes = 8*STORAGE_SIZE(iArgs(1))/8
      IF ( doPush ) THEN
        CALL ENZ_TAPE_PUSH_BYTES( iArgs, nBytes )
      ELSE
        CALL ENZ_TAPE_POP_BYTES( iArgs, nBytes )
      ENDIF
      RETURN
      END

      SUBROUTINE ENZ_ACTIVE_READ_PROFILE_FWD(
     &     active_num_file, dactive_num_file,
     &     nactive_var, dnactive_var,
     &     active_var, dactive_var,
     &     active_varnum, dactive_varnum,
     &     irec, direc,
     &     lAdInit, dlAdInit,
     &     myOptimIter, dmyOptimIter,
     &     bi, dbi, bj, dbj,
     &     myThid, dmyThid,
     &     dummy, ddummy )
      IMPLICIT NONE
#include "EEPARAMS.h"
#include "SIZE.h"
      INTEGER active_num_file, dactive_num_file
      INTEGER nactive_var, dnactive_var
      _RL     active_var(*), dactive_var(*)
      INTEGER active_varnum, dactive_varnum
      INTEGER irec, direc
      LOGICAL lAdInit, dlAdInit
      INTEGER myOptimIter, dmyOptimIter
      INTEGER bi, dbi, bj, dbj
      INTEGER myThid, dmyThid
      _RL     dummy, ddummy
      INTEGER iArgs(8)

      CALL ACTIVE_READ_PROFILE( active_num_file, nactive_var,
     &     active_var, active_varnum, irec, lAdInit, myOptimIter,
     &     bi, bj, myThid, dummy )
      iArgs(1) = active_num_file
      iArgs(2) = nactive_var
      iArgs(3) = active_varnum
      iArgs(4) = irec
      iArgs(5) = 0
      IF ( lAdInit ) iArgs(5) = 1
      iArgs(6) = myOptimIter
      iArgs(7) = bi
      iArgs(8) = bj
      CALL ENZ_PROF_TAPE( .TRUE., iArgs )
      RETURN
      END

      SUBROUTINE ENZ_ACTIVE_READ_PROFILE_REV(
     &     active_num_file, dactive_num_file,
     &     nactive_var, dnactive_var,
     &     active_var, dactive_var,
     &     active_varnum, dactive_varnum,
     &     irec, direc,
     &     lAdInit, dlAdInit,
     &     myOptimIter, dmyOptimIter,
     &     bi, dbi, bj, dbj,
     &     myThid, dmyThid,
     &     dummy, ddummy )
      IMPLICIT NONE
#include "EEPARAMS.h"
#include "SIZE.h"
#ifdef ALLOW_PROFILES
# include "PROFILES_SIZE.h"
# include "profiles.h"
#endif
      INTEGER active_num_file, dactive_num_file
      INTEGER nactive_var, dnactive_var
      _RL     active_var(*), dactive_var(*)
      INTEGER active_varnum, dactive_varnum
      INTEGER irec, direc
      LOGICAL lAdInit, dlAdInit
      INTEGER myOptimIter, dmyOptimIter
      INTEGER bi, dbi, bj, dbj
      INTEGER myThid, dmyThid
      _RL     dummy, ddummy
#ifdef ALLOW_PROFILES
      INTEGER iArgs(8)
      LOGICAL tAdInit

      CALL ENZ_PROF_TAPE( .FALSE., iArgs )
      tAdInit = iArgs(5) .EQ. 1
      CALL ACTIVE_READ_PROFILE_RL(
     &     fidadjoint(iArgs(1),iArgs(7),iArgs(8)), iArgs(1),
     &     iArgs(2), dactive_var, iArgs(3), tAdInit,
     &     iArgs(4), prof_ind_glob(iArgs(1),iArgs(4),iArgs(7),iArgs(8)),
     &     REVERSE_SIMULATION, iArgs(6), iArgs(7), iArgs(8), myThid )
#endif
      RETURN
      END

      SUBROUTINE ENZ_ACTIVE_WRITE_PROFILE_FWD(
     &     active_num_file, dactive_num_file,
     &     nactive_var, dnactive_var,
     &     active_var, dactive_var,
     &     active_varnum, dactive_varnum,
     &     irec, direc,
     &     myOptimIter, dmyOptimIter,
     &     bi, dbi, bj, dbj,
     &     myThid, dmyThid,
     &     dummy, ddummy )
      IMPLICIT NONE
#include "EEPARAMS.h"
#include "SIZE.h"
      INTEGER active_num_file, dactive_num_file
      INTEGER nactive_var, dnactive_var
      _RL     active_var(*), dactive_var(*)
      INTEGER active_varnum, dactive_varnum
      INTEGER irec, direc
      INTEGER myOptimIter, dmyOptimIter
      INTEGER bi, dbi, bj, dbj
      INTEGER myThid, dmyThid
      _RL     dummy, ddummy
      INTEGER iArgs(8)

      CALL ACTIVE_WRITE_PROFILE( active_num_file, nactive_var,
     &     active_var, active_varnum, irec, myOptimIter,
     &     bi, bj, myThid, dummy )
      iArgs(1) = active_num_file
      iArgs(2) = nactive_var
      iArgs(3) = active_varnum
      iArgs(4) = irec
      iArgs(5) = 0
      iArgs(6) = myOptimIter
      iArgs(7) = bi
      iArgs(8) = bj
      CALL ENZ_PROF_TAPE( .TRUE., iArgs )
      RETURN
      END

      SUBROUTINE ENZ_ACTIVE_WRITE_PROFILE_REV(
     &     active_num_file, dactive_num_file,
     &     nactive_var, dnactive_var,
     &     active_var, dactive_var,
     &     active_varnum, dactive_varnum,
     &     irec, direc,
     &     myOptimIter, dmyOptimIter,
     &     bi, dbi, bj, dbj,
     &     myThid, dmyThid,
     &     dummy, ddummy )
      IMPLICIT NONE
#include "EEPARAMS.h"
#include "SIZE.h"
#ifdef ALLOW_PROFILES
# include "PROFILES_SIZE.h"
# include "profiles.h"
#endif
      INTEGER active_num_file, dactive_num_file
      INTEGER nactive_var, dnactive_var
      _RL     active_var(*), dactive_var(*)
      INTEGER active_varnum, dactive_varnum
      INTEGER irec, direc
      INTEGER myOptimIter, dmyOptimIter
      INTEGER bi, dbi, bj, dbj
      INTEGER myThid, dmyThid
      _RL     dummy, ddummy
#ifdef ALLOW_PROFILES
      INTEGER iArgs(8)

      CALL ENZ_PROF_TAPE( .FALSE., iArgs )
      CALL ACTIVE_WRITE_PROFILE_RL(
     &     fidadjoint(iArgs(1),iArgs(7),iArgs(8)), iArgs(1),
     &     iArgs(2), dactive_var, iArgs(3),
     &     iArgs(4), prof_ind_glob(iArgs(1),iArgs(4),iArgs(7),iArgs(8)),
     &     REVERSE_SIMULATION, iArgs(6), iArgs(7), iArgs(8), myThid )
#endif
      RETURN
      END
#endif /* ALLOW_PROFILES */
