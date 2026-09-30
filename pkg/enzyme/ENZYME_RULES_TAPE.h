CBOP
C     !ROUTINE: ENZYME_RULES_TAPE.h
C     !INTERFACE:
C     include "ENZYME_RULES_TAPE.h"
C     !DESCRIPTION:
C     Tape of the custom derivative rules (enzyme_rules_active.F).
C     Enzyme passes a rule the argument pointers of the call, not the
C     values they held then: by the reverse pass a record number (e.g.
C     a loop index) has changed.  The augmented forward pass of a rule
C     pushes the arguments its reverse pass needs; the reverse pass,
C     which Enzyme runs in the reverse order of the forward calls, pops
C     them.  The blocks are named *_I and *_C: they have no shadows.
C
C     enzTapeMax :: maximum number of rule calls between the forward
C                   and the reverse pass
C     enzTapeN   :: number of entries on the tape
C     enzTapeInt :: iRec, myNr, theSimulationMode, myOptimIter,
C                   globalFile, useCurrentDir, lAdInit (0 or 1)
C     enzTapeFil :: file name
CEOP
      INTEGER enzTapeMax, enzTapeNInt
      PARAMETER ( enzTapeMax = 100000, enzTapeNInt = 7 )
      INTEGER enzTapeN
      INTEGER enzTapeInt(enzTapeNInt, enzTapeMax)
      COMMON /ENZ_RULES_TAPE_I/ enzTapeN, enzTapeInt
      CHARACTER*(MAX_LEN_FNAM) enzTapeFil(enzTapeMax)
      COMMON /ENZ_RULES_TAPE_C/ enzTapeFil
