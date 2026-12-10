-- Cougar Tech Repair: login, roles and shifts.
-- Run in Supabase → SQL Editor. Staff create their own accounts in the app
-- (turn OFF Authentication → Sign In / Providers → Email → "Confirm email").
-- The rows below just pre-fill names and roles for the demo staff emails.
-- Safe to re-run.

create table if not exists technicians (
  email            text primary key,
  name             text not null unique,
  role             text not null check (role in ('front_desk','technician','apple_technician')),
  on_shift         boolean not null default false,
  shift_started_at timestamptz
);

insert into technicians (email, name, role) values
  ('jordan@cougartech.test', 'Jordan', 'front_desk'),
  ('alex@cougartech.test',   'Alex',   'technician'),
  ('sam@cougartech.test',    'Sam',    'technician'),
  ('morgan@cougartech.test', 'Morgan', 'apple_technician')
on conflict (email) do update set name = excluded.name, role = excluded.role;

-- Only signed-in staff can read or change anything now.
alter table work_orders enable row level security;
alter table log_entries enable row level security;
alter table technicians enable row level security;

drop policy if exists "staff all" on work_orders;
drop policy if exists "staff all" on log_entries;
drop policy if exists "staff all" on technicians;
create policy "staff all" on work_orders for all to authenticated using (true) with check (true);
create policy "staff all" on log_entries for all to authenticated using (true) with check (true);
create policy "staff all" on technicians for all to authenticated using (true) with check (true);

revoke all on work_orders, log_entries, technicians from anon;
grant all on work_orders, log_entries, technicians to authenticated;
