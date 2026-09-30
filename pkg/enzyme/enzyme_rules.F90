! Registration of MITgcm's custom derivatives with Enzyme.
!
! Enzyme reads the static initializers of module variables whose names
! contain __enzyme_register_gradient (primal, augmented forward, reverse)
! at link time and then removes them. Nothing references them, so the
! link needs -Wl,--undefined-glob=*__enzyme_register_* to keep them
! through LTO dead-symbol elimination.
!
! The rule bodies are F77 routines (enzyme_rules_*.F) that follow Enzyme's
! argument convention: a shadow after every non-floating-point argument.

module enzyme_rules
  implicit none
  private

  interface
    subroutine active_read_3d_rl(activevar_file, active_var, globalfile, &
        usecurrentdir, ladinit, irec, mynr, thesimulationmode,           &
        myoptimiter, mythid)
      character(len=*) :: activevar_file
      real(8) :: active_var(*)
      logical :: globalfile, usecurrentdir, ladinit
      integer :: irec, mynr, thesimulationmode, myoptimiter, mythid
    end subroutine

    subroutine enz_active_read_3d_rl_fwd(activevar_file, dactivevar_file, &
        active_var, dactive_var, globalfile, dglobalfile,                 &
        usecurrentdir, dusecurrentdir, ladinit, dladinit, irec, direc,    &
        mynr, dmynr, thesimulationmode, dthesimulationmode,               &
        myoptimiter, dmyoptimiter, mythid, dmythid)
      character(len=*) :: activevar_file, dactivevar_file
      real(8) :: active_var(*), dactive_var(*)
      logical :: globalfile, dglobalfile, usecurrentdir, dusecurrentdir
      logical :: ladinit, dladinit
      integer :: irec, direc, mynr, dmynr
      integer :: thesimulationmode, dthesimulationmode
      integer :: myoptimiter, dmyoptimiter, mythid, dmythid
    end subroutine
  end interface

  procedure(enz_active_read_3d_rl_fwd) :: enz_active_read_3d_rl_rev

  type :: rule_active_read_3d_rl
    procedure(active_read_3d_rl), pointer, nopass :: primal => &
        active_read_3d_rl
    procedure(enz_active_read_3d_rl_fwd), pointer, nopass :: augmented => &
        enz_active_read_3d_rl_fwd
    procedure(enz_active_read_3d_rl_fwd), pointer, nopass :: reverse => &
        enz_active_read_3d_rl_rev
  end type

  type(rule_active_read_3d_rl), public :: &
      f__enzyme_register_gradient_active_read_3d_rl

end module enzyme_rules
