-- One Shot: Nerve Runner cloud progress.
-- Run this in the Supabase SQL editor for the project behind the publishable key.
-- This prototype stores only gameplay progress, not private player data.

create table if not exists public.one_shot_profiles (
  device_id text primary key,
  selected_pilot text not null default 'pulse',
  selected_stage text not null default 'neonAlley',
  best_score integer not null default 0,
  total_runs integer not null default 0,
  traits jsonb not null default '{"reflex":0,"precision":0,"aggression":0,"nerve":0}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.one_shot_profiles
  add column if not exists selected_stage text not null default 'neonAlley';

alter table public.one_shot_profiles enable row level security;

drop policy if exists "One Shot clients can read profiles" on public.one_shot_profiles;
drop policy if exists "One Shot clients can insert profiles" on public.one_shot_profiles;
drop policy if exists "One Shot clients can update profiles" on public.one_shot_profiles;

create policy "One Shot clients can read profiles"
  on public.one_shot_profiles
  for select
  to anon, authenticated
  using (true);

create policy "One Shot clients can insert profiles"
  on public.one_shot_profiles
  for insert
  to anon, authenticated
  with check (true);

create policy "One Shot clients can update profiles"
  on public.one_shot_profiles
  for update
  to anon, authenticated
  using (true)
  with check (true);
