#include "PACKAGES_CONFIG.h"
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
  use, intrinsic :: iso_c_binding, only: c_int
  implicit none
  private

  ! Option marker for enzyme_autodiff (not in Enzyme's Fortran bindings):
  ! a zero derivative times anything, also inf or NaN, is zero. MITgcm
  ! guards divisions by masks (IF (x.NE.0) r = 1/x); LLVM turns that into a
  ! select that evaluates 1/x also at x = 0, and without strong zero the
  ! derivative of the unused branch, 0 * (-1/x**2), is NaN at land points.
  integer(c_int), public, bind(C, name="enzyme_strong_zero") :: &
      enzyme_strong_zero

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
    subroutine active_write_3d_rl(activevar_file, active_var, globalfile, &
        usecurrentdir, irec, mynr, thesimulationmode, myoptimiter, mythid)
      character(len=*) :: activevar_file
      real(8) :: active_var(*)
      logical :: globalfile, usecurrentdir
      integer :: irec, mynr, thesimulationmode, myoptimiter, mythid
    end subroutine

    subroutine enz_active_write_3d_rl_fwd(activevar_file, dactivevar_file, &
        active_var, dactive_var, globalfile, dglobalfile,                  &
        usecurrentdir, dusecurrentdir, irec, direc, mynr, dmynr,           &
        thesimulationmode, dthesimulationmode, myoptimiter, dmyoptimiter,  &
        mythid, dmythid)
      character(len=*) :: activevar_file, dactivevar_file
      real(8) :: active_var(*), dactive_var(*)
      logical :: globalfile, dglobalfile, usecurrentdir, dusecurrentdir
      integer :: irec, direc, mynr, dmynr
      integer :: thesimulationmode, dthesimulationmode
      integer :: myoptimiter, dmyoptimiter, mythid, dmythid
    end subroutine
    subroutine cg2d(cg2d_b, cg2d_x, firstresidual, minresidualsq, &
        lastresidual, numiters, nitermin, mythid)
      real(8) :: cg2d_b(*), cg2d_x(*)
      real(8) :: firstresidual, minresidualsq, lastresidual
      integer :: numiters, nitermin, mythid
    end subroutine

    subroutine enz_cg2d_fwd(cg2d_b, dcg2d_b, cg2d_x, dcg2d_x,             &
        firstresidual, dfirstresidual, minresidualsq, dminresidualsq,   &
        lastresidual, dlastresidual, numiters, dnumiters,               &
        nitermin, dnitermin, mythid, dmythid)
      real(8) :: cg2d_b(*), dcg2d_b(*), cg2d_x(*), dcg2d_x(*)
      real(8) :: firstresidual, dfirstresidual
      real(8) :: minresidualsq, dminresidualsq
      real(8) :: lastresidual, dlastresidual
      integer :: numiters, dnumiters, nitermin, dnitermin
      integer :: mythid, dmythid
    end subroutine
    subroutine active_read_xz_rl(activevar_file, active_var, globalfile, &
        usecurrentdir, ladinit, irec, mynr, thesimulationmode,           &
        myoptimiter, mythid)
      character(len=*) :: activevar_file
      real(8) :: active_var(*)
      logical :: globalfile, usecurrentdir, ladinit
      integer :: irec, mynr, thesimulationmode, myoptimiter, mythid
    end subroutine
    subroutine enz_active_read_xz_rl_fwd(activevar_file, dactivevar_file, &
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
    subroutine active_write_xz_rl(activevar_file, active_var, globalfile, &
        usecurrentdir, irec, mynr, thesimulationmode, myoptimiter, mythid)
      character(len=*) :: activevar_file
      real(8) :: active_var(*)
      logical :: globalfile, usecurrentdir
      integer :: irec, mynr, thesimulationmode, myoptimiter, mythid
    end subroutine
    subroutine enz_active_write_xz_rl_fwd(activevar_file, dactivevar_file, &
        active_var, dactive_var, globalfile, dglobalfile,                  &
        usecurrentdir, dusecurrentdir, irec, direc, mynr, dmynr,           &
        thesimulationmode, dthesimulationmode, myoptimiter, dmyoptimiter,  &
        mythid, dmythid)
      character(len=*) :: activevar_file, dactivevar_file
      real(8) :: active_var(*), dactive_var(*)
      logical :: globalfile, dglobalfile, usecurrentdir, dusecurrentdir
      integer :: irec, direc, mynr, dmynr
      integer :: thesimulationmode, dthesimulationmode
      integer :: myoptimiter, dmyoptimiter, mythid, dmythid
    end subroutine
    subroutine active_read_yz_rl(activevar_file, active_var, globalfile, &
        usecurrentdir, ladinit, irec, mynr, thesimulationmode,           &
        myoptimiter, mythid)
      character(len=*) :: activevar_file
      real(8) :: active_var(*)
      logical :: globalfile, usecurrentdir, ladinit
      integer :: irec, mynr, thesimulationmode, myoptimiter, mythid
    end subroutine
    subroutine enz_active_read_yz_rl_fwd(activevar_file, dactivevar_file, &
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
    subroutine active_write_yz_rl(activevar_file, active_var, globalfile, &
        usecurrentdir, irec, mynr, thesimulationmode, myoptimiter, mythid)
      character(len=*) :: activevar_file
      real(8) :: active_var(*)
      logical :: globalfile, usecurrentdir
      integer :: irec, mynr, thesimulationmode, myoptimiter, mythid
    end subroutine
    subroutine enz_active_write_yz_rl_fwd(activevar_file, dactivevar_file, &
        active_var, dactive_var, globalfile, dglobalfile,                  &
        usecurrentdir, dusecurrentdir, irec, direc, mynr, dmynr,           &
        thesimulationmode, dthesimulationmode, myoptimiter, dmyoptimiter,  &
        mythid, dmythid)
      character(len=*) :: activevar_file, dactivevar_file
      real(8) :: active_var(*), dactive_var(*)
      logical :: globalfile, dglobalfile, usecurrentdir, dusecurrentdir
      integer :: irec, direc, mynr, dmynr
      integer :: thesimulationmode, dthesimulationmode
      integer :: myoptimiter, dmyoptimiter, mythid, dmythid
    end subroutine
#ifdef ALLOW_PROFILES
    subroutine active_read_profile(active_num_file, nactive_var, active_var, &
        active_varnum, irec, ladinit, myoptimiter, bi, bj, mythid, dummy)
      integer :: active_num_file, nactive_var, active_varnum, irec
      real(8) :: active_var(*), dummy
      logical :: ladinit
      integer :: myoptimiter, bi, bj, mythid
    end subroutine

    subroutine enz_active_read_profile_fwd(active_num_file, dactive_num_file, &
        nactive_var, dnactive_var, active_var, dactive_var, active_varnum,   &
        dactive_varnum, irec, direc, ladinit, dladinit, myoptimiter,         &
        dmyoptimiter, bi, dbi, bj, dbj, mythid, dmythid, dummy, ddummy)
      integer :: active_num_file, dactive_num_file, nactive_var, dnactive_var
      real(8) :: active_var(*), dactive_var(*), dummy, ddummy
      integer :: active_varnum, dactive_varnum, irec, direc
      logical :: ladinit, dladinit
      integer :: myoptimiter, dmyoptimiter, bi, dbi, bj, dbj, mythid, dmythid
    end subroutine

    subroutine active_write_profile(active_num_file, nactive_var, active_var, &
        active_varnum, irec, myoptimiter, bi, bj, mythid, dummy)
      integer :: active_num_file, nactive_var, active_varnum, irec
      real(8) :: active_var(*), dummy
      integer :: myoptimiter, bi, bj, mythid
    end subroutine

    subroutine enz_active_write_profile_fwd(active_num_file,              &
        dactive_num_file, nactive_var, dnactive_var, active_var,          &
        dactive_var, active_varnum, dactive_varnum, irec, direc,          &
        myoptimiter, dmyoptimiter, bi, dbi, bj, dbj, mythid, dmythid,     &
        dummy, ddummy)
      integer :: active_num_file, dactive_num_file, nactive_var, dnactive_var
      real(8) :: active_var(*), dactive_var(*), dummy, ddummy
      integer :: active_varnum, dactive_varnum, irec, direc
      integer :: myoptimiter, dmyoptimiter, bi, dbi, bj, dbj, mythid, dmythid
    end subroutine
#endif
  end interface

  procedure(enz_active_read_3d_rl_fwd) :: enz_active_read_3d_rl_rev
  procedure(enz_cg2d_fwd) :: enz_cg2d_rev
#ifdef ALLOW_PROFILES
  procedure(enz_active_read_profile_fwd) :: enz_active_read_profile_rev
  procedure(enz_active_write_profile_fwd) :: enz_active_write_profile_rev
#endif
  procedure(enz_active_read_xz_rl_fwd) :: enz_active_read_xz_rl_rev
  procedure(enz_active_write_xz_rl_fwd) :: enz_active_write_xz_rl_rev
  procedure(enz_active_read_yz_rl_fwd) :: enz_active_read_yz_rl_rev
  procedure(enz_active_write_yz_rl_fwd) :: enz_active_write_yz_rl_rev
  procedure(enz_active_write_3d_rl_fwd) :: enz_active_write_3d_rl_rev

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

  type :: rule_active_write_3d_rl
    procedure(active_write_3d_rl), pointer, nopass :: primal => &
        active_write_3d_rl
    procedure(enz_active_write_3d_rl_fwd), pointer, nopass :: augmented => &
        enz_active_write_3d_rl_fwd
    procedure(enz_active_write_3d_rl_fwd), pointer, nopass :: reverse => &
        enz_active_write_3d_rl_rev
  end type

  type(rule_active_write_3d_rl), public :: &
      f__enzyme_register_gradient_active_write_3d_rl

  ! CG2D: the adjoint is a second solve with the same matrix (CG2D_MAD)
  type :: rule_cg2d
    procedure(cg2d), pointer, nopass :: primal => cg2d
    procedure(enz_cg2d_fwd), pointer, nopass :: augmented => enz_cg2d_fwd
    procedure(enz_cg2d_fwd), pointer, nopass :: reverse => enz_cg2d_rev
  end type

  type(rule_cg2d), public :: f__enzyme_register_gradient_cg2d

  type :: rule_active_read_xz_rl
    procedure(active_read_xz_rl), pointer, nopass :: primal => &
        active_read_xz_rl
    procedure(enz_active_read_xz_rl_fwd), pointer, nopass :: augmented => &
        enz_active_read_xz_rl_fwd
    procedure(enz_active_read_xz_rl_fwd), pointer, nopass :: reverse => &
        enz_active_read_xz_rl_rev
  end type

  type(rule_active_read_xz_rl), public :: &
      f__enzyme_register_gradient_active_read_xz_rl

  type :: rule_active_write_xz_rl
    procedure(active_write_xz_rl), pointer, nopass :: primal => &
        active_write_xz_rl
    procedure(enz_active_write_xz_rl_fwd), pointer, nopass :: augmented => &
        enz_active_write_xz_rl_fwd
    procedure(enz_active_write_xz_rl_fwd), pointer, nopass :: reverse => &
        enz_active_write_xz_rl_rev
  end type

  type(rule_active_write_xz_rl), public :: &
      f__enzyme_register_gradient_active_write_xz_rl

  type :: rule_active_read_yz_rl
    procedure(active_read_yz_rl), pointer, nopass :: primal => &
        active_read_yz_rl
    procedure(enz_active_read_yz_rl_fwd), pointer, nopass :: augmented => &
        enz_active_read_yz_rl_fwd
    procedure(enz_active_read_yz_rl_fwd), pointer, nopass :: reverse => &
        enz_active_read_yz_rl_rev
  end type

  type(rule_active_read_yz_rl), public :: &
      f__enzyme_register_gradient_active_read_yz_rl

  type :: rule_active_write_yz_rl
    procedure(active_write_yz_rl), pointer, nopass :: primal => &
        active_write_yz_rl
    procedure(enz_active_write_yz_rl_fwd), pointer, nopass :: augmented => &
        enz_active_write_yz_rl_fwd
    procedure(enz_active_write_yz_rl_fwd), pointer, nopass :: reverse => &
        enz_active_write_yz_rl_rev
  end type

  type(rule_active_write_yz_rl), public :: &
      f__enzyme_register_gradient_active_write_yz_rl

#ifdef ALLOW_PROFILES
  ! pkg/profiles active I/O (pkg/enzyme/enzyme_rules_profiles.F)
  type :: rule_active_read_profile
    procedure(active_read_profile), pointer, nopass :: primal => &
        active_read_profile
    procedure(enz_active_read_profile_fwd), pointer, nopass :: augmented => &
        enz_active_read_profile_fwd
    procedure(enz_active_read_profile_fwd), pointer, nopass :: reverse => &
        enz_active_read_profile_rev
  end type

  type(rule_active_read_profile), public :: &
      f__enzyme_register_gradient_active_read_profile

  type :: rule_active_write_profile
    procedure(active_write_profile), pointer, nopass :: primal => &
        active_write_profile
    procedure(enz_active_write_profile_fwd), pointer, nopass :: augmented => &
        enz_active_write_profile_fwd
    procedure(enz_active_write_profile_fwd), pointer, nopass :: reverse => &
        enz_active_write_profile_rev
  end type

  type(rule_active_write_profile), public :: &
      f__enzyme_register_gradient_active_write_profile
#endif

end module enzyme_rules
