-- 003: what kind of device a Work Order is for, so the app can show the right icon.
-- Run once in the Supabase SQL Editor, after 002. Safe to run again.

alter table public.work_orders
  add column if not exists device_type text not null default 'laptop'
  check (device_type in ('phone', 'tablet', 'laptop', 'earbuds'));

-- Best guess for orders that already exist.
update public.work_orders set device_type = 'tablet'
  where device_type = 'laptop' and (device_make || ' ' || device_model) ilike '%ipad%';
update public.work_orders set device_type = 'phone'
  where device_type = 'laptop' and (device_make || ' ' || device_model) ~* '(iphone|pixel|galaxy s|phone)';
update public.work_orders set device_type = 'earbuds'
  where device_type = 'laptop' and (device_make || ' ' || device_model) ~* '(airpods|buds)';
