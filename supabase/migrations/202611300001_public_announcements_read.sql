-- Allow visitors to read only published announcements explicitly addressed to everyone.
-- Member-only and admin-only announcements remain protected by existing authenticated policies.

grant select on public.announcements to anon;

drop policy if exists "Public can read general announcements" on public.announcements;
create policy "Public can read general announcements"
on public.announcements
for select
to anon
using (
  is_published = true
  and audience = 'all'
);
