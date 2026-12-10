-- 004: two more test Work Orders so every Lane has at least one.
--   Ready:    Marcus Lee, iPhone 15 with a cracked screen, just checked in (unassigned).
--   Complete: Emily Park, AirPods Pro, fixed and picked up (Sam did the work).
-- Run once in the Supabase SQL Editor, after 003. Running it again won't make duplicates.

with marcus as (
  insert into work_orders (customer_name, phone, email, device_make, device_model, device_type,
                           problem, under_warranty, lane, last_contacted_at, created_at)
  select 'Marcus Lee', '(801) 555-0142', 'marcus.lee@example.com', 'Apple', 'iPhone 15', 'phone',
         'Cracked screen after a drop; touch still works', true, 'ready',
         now() - interval '2 hours', now() - interval '2 hours'
  where not exists (select 1 from work_orders where customer_name = 'Marcus Lee')
  returning id
), emily as (
  insert into work_orders (customer_name, phone, email, device_make, device_model, device_type,
                           problem, under_warranty, lane, last_contacted_at, created_at, assigned_to)
  select 'Emily Park', null, 'emily.park@example.com', 'Apple', 'AirPods Pro (2nd gen)', 'earbuds',
         'Left earbud won''t charge in the case', false, 'complete',
         now() - interval '6 hours', now() - interval '2 days', 'Sam'
  where not exists (select 1 from work_orders where customer_name = 'Emily Park')
  returning id
)
insert into log_entries (work_order_id, technician, note, created_at)
select id, 'Jordan', 'Work order created at intake', now() - interval '2 hours' from marcus
union all
select id, 'Jordan', 'Work order created at intake', now() - interval '2 days' from emily
union all
select id, 'Sam', 'Cleaned the case contacts; left bud charging again. Tested 30 min, holds charge.', now() - interval '26 hours' from emily
union all
select id, 'Sam', 'Contacted customer', now() - interval '6 hours' from emily
union all
select id, 'Sam', 'Emailed Emily: ready for pickup at the front desk.', now() - interval '6 hours' from emily
union all
select id, 'Jordan', 'Emily picked up her AirPods; tested both buds at the counter.', now() - interval '3 hours 1 minute' from emily
union all
select id, 'Jordan', 'Moved to Complete', now() - interval '3 hours' from emily;
