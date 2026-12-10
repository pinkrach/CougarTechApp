-- Cougar Tech Repair: tables + seed data
-- Paste all of this into Supabase → SQL Editor → New query → Run.
-- Safe to re-run: it drops and recreates both tables (wipes data).

drop table if exists log_entries;
drop table if exists work_orders;

create table work_orders (
  id                uuid primary key default gen_random_uuid(),
  customer_name     text not null,
  phone             text,
  email             text,
  device_make       text not null,
  device_model      text not null,
  problem           text not null,
  under_warranty    boolean not null default false,
  lane              text not null default 'ready'
                    check (lane in ('ready','in_progress','contact_owner','complete')),
  last_contacted_at timestamptz not null default now(),
  is_archived       boolean not null default false,
  needs_apple_tech  boolean not null default false,
  assigned_to       text,
  created_at        timestamptz not null default now(),
  check (phone is not null or email is not null)
);

create table log_entries (
  id            uuid primary key default gen_random_uuid(),
  work_order_id uuid not null references work_orders(id) on delete cascade,
  technician    text not null,
  note          text not null,
  created_at    timestamptz not null default now()
);

-- No login in this app: RLS off so the anon/publishable key can read and write.
alter table work_orders disable row level security;
alter table log_entries disable row level security;
grant all on work_orders, log_entries to anon, authenticated;

-- Seed: Priya (amber, 30h since contact) and Tom (red, 3 days since contact)
with priya as (
  insert into work_orders (customer_name, phone, email, device_make, device_model, problem,
                           under_warranty, lane, last_contacted_at, created_at)
  values ('Priya Shah', '(801) 555-0177', null, 'HP', 'Pavilion 15', 'RAM upgrade to 16 GB',
          false, 'in_progress', now() - interval '30 hours', now() - interval '30 hours')
  returning id
), tom as (
  insert into work_orders (customer_name, phone, email, device_make, device_model, problem,
                           under_warranty, lane, last_contacted_at, created_at)
  values ('Tom Nguyen', null, 'tom.nguyen@example.com', 'Dell', 'XPS 13', 'Windows won''t boot',
          false, 'in_progress', now() - interval '3 days', now() - interval '3 days')
  returning id
)
insert into log_entries (work_order_id, technician, note, created_at)
select id, 'Alex', 'Ordered 16 GB RAM kit; waiting on delivery.', now() - interval '29 hours' from priya
union all
select id, 'Sam', 'Boot loop. Ran startup repair, no luck. Next: check SSD health.', now() - interval '70 hours' from tom;
