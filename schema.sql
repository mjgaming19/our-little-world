-- OUR LITTLE WORLD — run once in Supabase SQL Editor.
-- This schema keeps all couple content scoped to members of the same private space.
create extension if not exists pgcrypto;

create table if not exists public.couples (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  invite_code text not null unique default upper(substr(encode(gen_random_bytes(8),'hex'),1,8)),
  created_by uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  relationship_start date
);
create table if not exists public.couple_members (
  couple_id uuid not null references public.couples(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  display_name text not null,
  joined_at timestamptz not null default now(),
  primary key(couple_id,user_id),
  unique(user_id)
);
create or replace function public.is_couple_member(target_couple uuid)
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.couple_members m where m.couple_id=target_couple and m.user_id=(select auth.uid())) $$;
revoke all on function public.is_couple_member(uuid) from public;
grant execute on function public.is_couple_member(uuid) to authenticated;

create or replace function public.create_couple_space(p_name text,p_display_name text)
returns uuid language plpgsql security definer set search_path=public
as $$
declare new_id uuid;
begin
 if auth.uid() is null then raise exception 'Please sign in first.'; end if;
 if exists(select 1 from public.couple_members where user_id=auth.uid()) then raise exception 'You already belong to a space.'; end if;
 if length(trim(coalesce(p_display_name,'')))=0 then raise exception 'Please add your name.'; end if;
 insert into public.couples(name,created_by) values (coalesce(nullif(trim(p_name),''),'Our Little World'),auth.uid()) returning id into new_id;
 insert into public.couple_members(couple_id,user_id,display_name) values(new_id,auth.uid(),trim(p_display_name));
 return new_id;
end $$;
create or replace function public.join_couple_space(p_invite_code text,p_display_name text)
returns uuid language plpgsql security definer set search_path=public
as $$
declare target_id uuid; member_count int;
begin
 if auth.uid() is null then raise exception 'Please sign in first.'; end if;
 if exists(select 1 from public.couple_members where user_id=auth.uid()) then raise exception 'This account already belongs to a space.'; end if;
 select id into target_id from public.couples where invite_code=upper(trim(p_invite_code)) for update;
 if target_id is null then raise exception 'That invite code was not found.'; end if;
 select count(*) into member_count from public.couple_members where couple_id=target_id;
 if member_count>=2 then raise exception 'This space already has two members.'; end if;
 insert into public.couple_members(couple_id,user_id,display_name) values(target_id,auth.uid(),trim(p_display_name));
 return target_id;
end $$;
revoke all on function public.create_couple_space(text,text) from public;
revoke all on function public.join_couple_space(text,text) from public;
grant execute on function public.create_couple_space(text,text) to authenticated;
grant execute on function public.join_couple_space(text,text) to authenticated;

create table if not exists public.memories (
 id uuid primary key default gen_random_uuid(), couple_id uuid not null references public.couples(id) on delete cascade,
 created_by uuid not null references auth.users(id), title text not null, memory_date date not null default current_date,
 file_path text, note text, created_at timestamptz not null default now()
);
create table if not exists public.special_days (
 id uuid primary key default gen_random_uuid(), couple_id uuid not null references public.couples(id) on delete cascade,
 created_by uuid not null references auth.users(id), title text not null, event_date date not null, kind text, created_at timestamptz not null default now()
);
create table if not exists public.love_letters (
 id uuid primary key default gen_random_uuid(), couple_id uuid not null references public.couples(id) on delete cascade,
 created_by uuid not null references auth.users(id), title text not null, body text not null, open_on date, created_at timestamptz not null default now()
);
create table if not exists public.diary_entries (
 id uuid primary key default gen_random_uuid(), couple_id uuid not null references public.couples(id) on delete cascade,
 created_by uuid not null references auth.users(id), title text not null, body text not null, entry_date date not null default current_date, created_at timestamptz not null default now()
);
create table if not exists public.songs (
 id uuid primary key default gen_random_uuid(), couple_id uuid not null references public.couples(id) on delete cascade,
 created_by uuid not null references auth.users(id), title text not null, artist text, url text, created_at timestamptz not null default now()
);
create table if not exists public.places (
 id uuid primary key default gen_random_uuid(), couple_id uuid not null references public.couples(id) on delete cascade,
 created_by uuid not null references auth.users(id), title text not null, location text, note text, created_at timestamptz not null default now()
);
create table if not exists public.notifications (
 id uuid primary key default gen_random_uuid(), couple_id uuid not null references public.couples(id) on delete cascade,
 sender_id uuid not null references auth.users(id), user_id uuid references auth.users(id),
 message text not null, type text not null default 'note', read_at timestamptz, created_at timestamptz not null default now()
);

do $$ declare t text; begin
 foreach t in array array['memories','special_days','love_letters','diary_entries','songs','places'] loop
  execute format('alter table public.%I enable row level security',t);
  execute format('create policy "couple members can read" on public.%I for select to authenticated using (public.is_couple_member(couple_id))',t);
  execute format('create policy "couple members can insert as self" on public.%I for insert to authenticated with check (public.is_couple_member(couple_id) and created_by = (select auth.uid()))',t);
  execute format('create policy "creators can update own rows" on public.%I for update to authenticated using (public.is_couple_member(couple_id) and created_by = (select auth.uid())) with check (public.is_couple_member(couple_id) and created_by = (select auth.uid()))',t);
  execute format('create policy "creators can delete own rows" on public.%I for delete to authenticated using (public.is_couple_member(couple_id) and created_by = (select auth.uid()))',t);
 end loop;
end $$;
-- notifications use sender_id rather than created_by; replace insert/update/delete policies.
drop policy if exists "couple members can insert as self" on public.notifications;
drop policy if exists "creators can update own rows" on public.notifications;
drop policy if exists "creators can delete own rows" on public.notifications;
create policy "members can send notifications" on public.notifications for insert to authenticated
with check (public.is_couple_member(couple_id) and sender_id=(select auth.uid()));
create policy "members can mark notifications read" on public.notifications for update to authenticated
using (public.is_couple_member(couple_id) and (user_id is null or user_id=(select auth.uid())))
with check (public.is_couple_member(couple_id) and (user_id is null or user_id=(select auth.uid())));
create policy "members can delete notifications" on public.notifications for delete to authenticated
using (public.is_couple_member(couple_id));

alter table public.couples enable row level security;
create policy "members can read their couple" on public.couples for select to authenticated using(public.is_couple_member(id));
create policy "creator can update couple" on public.couples for update to authenticated using(created_by=(select auth.uid())) with check(created_by=(select auth.uid()));
alter table public.couple_members enable row level security;
create policy "members can see their own couple members" on public.couple_members for select to authenticated using(public.is_couple_member(couple_id));
-- Member creation is only through the checked RPC functions above.

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('our-little-world','our-little-world',false,31457280,array['image/jpeg','image/png','image/webp','image/gif','video/mp4','video/quicktime'])
on conflict(id) do nothing;
create policy "couple members can read media" on storage.objects for select to authenticated
using(bucket_id='our-little-world' and public.is_couple_member(((storage.foldername(name))[1])::uuid));
create policy "couple members can upload media" on storage.objects for insert to authenticated
with check(bucket_id='our-little-world' and public.is_couple_member(((storage.foldername(name))[1])::uuid));
create policy "couple members can update media" on storage.objects for update to authenticated
using(bucket_id='our-little-world' and public.is_couple_member(((storage.foldername(name))[1])::uuid))
with check(bucket_id='our-little-world' and public.is_couple_member(((storage.foldername(name))[1])::uuid));
create policy "couple members can delete media" on storage.objects for delete to authenticated
using(bucket_id='our-little-world' and public.is_couple_member(((storage.foldername(name))[1])::uuid));

-- Optional: enable realtime notifications. If already added, this block safely ignores it.
do $$ begin alter publication supabase_realtime add table public.notifications; exception when duplicate_object then null; when undefined_object then null; end $$;


-- Shared couple goals checklist
create table if not exists public.couple_goals (id uuid primary key default gen_random_uuid(),couple_id uuid not null references public.couples(id) on delete cascade,created_by uuid not null references auth.users(id),title text not null check (char_length(trim(title)) between 1 and 240),is_completed boolean not null default false,completed_by uuid references auth.users(id),completed_at timestamptz,created_at timestamptz not null default now());
alter table public.couple_goals enable row level security;
revoke all on table public.couple_goals from anon, authenticated;
grant select, insert, update, delete on table public.couple_goals to authenticated;
create policy "Couple members can read goals" on public.couple_goals for select to authenticated using (public.is_couple_member(couple_id));
create policy "Couple members can add goals as themselves" on public.couple_goals for insert to authenticated with check (public.is_couple_member(couple_id) and created_by = (select auth.uid()));
create policy "Couple members can update goals" on public.couple_goals for update to authenticated using (public.is_couple_member(couple_id)) with check (public.is_couple_member(couple_id));
create policy "Couple members can delete goals" on public.couple_goals for delete to authenticated using (public.is_couple_member(couple_id));
