-- Ensure both Pengurus and Pembina can only read and acknowledge their own active staff SP.
drop policy if exists "Pengurus read own warning letters" on public.staff_warning_letters;
drop policy if exists "Pengurus acknowledge own warning letters" on public.staff_warning_letters;

create policy "Staff read own warning letters"
on public.staff_warning_letters
for select to authenticated
using (
  staff_id = (select auth.uid())
  and exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid())
      and lower(trim(p.role)) in ('pengurus', 'pembina')
  )
);

create policy "Staff acknowledge own warning letters"
on public.staff_warning_letters
for update to authenticated
using (
  staff_id = (select auth.uid())
  and read_at is null
  and revoked_at is null
  and exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid())
      and lower(trim(p.role)) in ('pengurus', 'pembina')
  )
)
with check (
  staff_id = (select auth.uid())
  and read_at is not null
  and revoked_at is null
  and exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid())
      and lower(trim(p.role)) in ('pengurus', 'pembina')
  )
);
