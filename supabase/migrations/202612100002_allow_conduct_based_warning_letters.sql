-- Allow manual warning letters for conduct violations without attendance thresholds.
alter table public.member_warning_letters
  add column if not exists basis text not null default 'attendance';

alter table public.member_warning_letters
  drop constraint if exists member_warning_letters_absence_count_check;

alter table public.member_warning_letters
  add constraint member_warning_letters_basis_check
  check (
    absence_count >= 0
    and basis in ('attendance', 'conduct')
    and (basis = 'conduct' or absence_count >= 3)
  );

alter table public.staff_warning_letters
  add column if not exists basis text not null default 'attendance';

alter table public.staff_warning_letters
  drop constraint if exists staff_warning_letters_absence_count_check;

alter table public.staff_warning_letters
  add constraint staff_warning_letters_basis_check
  check (
    absence_count >= 0
    and basis in ('attendance', 'conduct')
    and (basis = 'conduct' or absence_count >= 4)
  );
