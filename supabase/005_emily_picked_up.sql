-- 005: Complete means "handed back to the customer", so Emily's test order
-- should show the pickup, not "waiting for pickup". Only needed if you already ran 004.
-- Run once in the Supabase SQL Editor. Running it again won't make duplicates.

with emily as (select id from work_orders where customer_name = 'Emily Park')
update log_entries l set created_at = now() - interval '6 hours'
  from emily where l.work_order_id = emily.id
  and l.note in ('Contacted customer', 'Emailed Emily: ready for pickup at the front desk.');

with emily as (select id from work_orders where customer_name = 'Emily Park')
update log_entries l set created_at = now() - interval '3 hours', technician = 'Jordan'
  from emily where l.work_order_id = emily.id and l.note = 'Moved to Complete';

update work_orders set last_contacted_at = now() - interval '6 hours'
  where customer_name = 'Emily Park';

insert into log_entries (work_order_id, technician, note, created_at)
select id, 'Jordan', 'Emily picked up her AirPods; tested both buds at the counter.',
       now() - interval '3 hours' - interval '1 minute'
from work_orders
where customer_name = 'Emily Park'
  and not exists (select 1 from log_entries l
                  where l.work_order_id = work_orders.id and l.note like 'Emily picked up%');
