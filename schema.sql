-- SR Tractor Stock Manager database schema
create extension if not exists pgcrypto;

create table if not exists public.tractors (
  id uuid primary key default gen_random_uuid(),
  company text not null default 'SWARAJ',
  model text not null,
  chassis_number text not null unique,
  engine_number text,
  manufacturing_month_year text,
  colour text,
  gear_type text,
  status text not null default 'available'
    check (status in ('available','delivered')),
  added_at timestamptz not null default now(),
  delivered_at timestamptz,
  delivery_customer_name text,
  delivery_mobile text,
  delivery_bill_number text,
  plate_photo_path text,
  created_by uuid references auth.users(id),
  updated_at timestamptz not null default now()
);

create table if not exists public.stock_events (
  id uuid primary key default gen_random_uuid(),
  tractor_id uuid not null references public.tractors(id) on delete cascade,
  event_type text not null check (event_type in ('added','delivered','edited','restored')),
  event_at timestamptz not null default now(),
  note text,
  operator_label text,
  device_label text,
  created_by uuid references auth.users(id)
);

create index if not exists tractors_status_idx on public.tractors(status);
create index if not exists tractors_added_at_idx on public.tractors(added_at);
create index if not exists tractors_delivered_at_idx on public.tractors(delivered_at);
create index if not exists stock_events_event_at_idx on public.stock_events(event_at);

alter table public.tractors enable row level security;
alter table public.stock_events enable row level security;

drop policy if exists "authenticated shared tractor access" on public.tractors;
create policy "authenticated shared tractor access"
on public.tractors for all to authenticated
using (true) with check (true);

drop policy if exists "authenticated shared event access" on public.stock_events;
create policy "authenticated shared event access"
on public.stock_events for all to authenticated
using (true) with check (true);

create or replace function public.log_tractor_added()
returns trigger language plpgsql security definer as $$
begin
  insert into public.stock_events(tractor_id,event_type,event_at,created_by)
  values(new.id,'added',new.added_at,auth.uid());
  return new;
end; $$;

drop trigger if exists trg_log_tractor_added on public.tractors;
create trigger trg_log_tractor_added
after insert on public.tractors
for each row execute function public.log_tractor_added();

create or replace function public.log_tractor_delivery()
returns trigger language plpgsql security definer as $$
begin
  if old.status <> 'delivered' and new.status = 'delivered' then
    insert into public.stock_events(tractor_id,event_type,event_at,created_by)
    values(new.id,'delivered',new.delivered_at,auth.uid());
  end if;
  return new;
end; $$;

drop trigger if exists trg_log_tractor_delivery on public.tractors;
create trigger trg_log_tractor_delivery
after update on public.tractors
for each row execute function public.log_tractor_delivery();
