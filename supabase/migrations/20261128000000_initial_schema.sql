create extension if not exists pgcrypto;

create type public.finding_category as enum (
  'Novelty Improvements',
  'Literature Review Improvements',
  'Major Problems',
  'Improvement Opportunities',
  'New Scientific References'
);
create type public.finding_status as enum (
  'Not Started', 'In Progress', 'Submitted', 'Under Review', 'Accepted', 'Rejected', 'Completed'
);

create table public.researchers (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  role text not null default 'researcher' check (role in ('researcher', 'admin')),
  created_at timestamptz not null default now()
);

create table public.findings (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.researchers(id),
  claimed_by uuid references public.researchers(id),
  category public.finding_category not null,
  title text not null default '',
  details jsonb not null default '{}'::jsonb,
  status public.finding_status not null default 'Not Started',
  severity text,
  section text,
  merged_into uuid references public.findings(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index findings_category_idx on public.findings(category);
create index findings_author_idx on public.findings(author_id);
create index findings_status_idx on public.findings(status);
create index findings_title_search_idx on public.findings using gin (to_tsvector('english', title));

create table public.finding_comments (
  id uuid primary key default gen_random_uuid(),
  finding_id uuid not null references public.findings(id),
  author_id uuid not null references public.researchers(id),
  body text not null check (length(trim(body)) > 0),
  created_at timestamptz not null default now()
);

create table public.finding_history (
  id uuid primary key default gen_random_uuid(),
  finding_id uuid not null references public.findings(id),
  editor_id uuid not null references public.researchers(id),
  before jsonb not null,
  after jsonb not null,
  created_at timestamptz not null default now()
);

create table public.manuscript_references (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  authors text,
  year integer,
  journal text,
  doi text,
  created_at timestamptz not null default now()
);
create unique index manuscript_references_doi_idx
  on public.manuscript_references(lower(regexp_replace(trim(doi), '^https?://(dx[.])?doi[.]org/|^doi:[[:space:]]*', '', 'i')))
  where doi is not null and trim(doi) <> '';
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;
create trigger findings_set_updated_at before update on public.findings
for each row execute function public.set_updated_at();

create or replace function public.record_finding_history()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.finding_history(finding_id, editor_id, before, after)
  values (old.id, auth.uid(), to_jsonb(old), to_jsonb(new));
  return new;
end;
$$;
create trigger findings_record_history after update on public.findings
for each row execute function public.record_finding_history();

create or replace function public.handle_new_researcher()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.researchers(id, display_name)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data->>'display_name'), ''), split_part(new.email, '@', 1))
  );
  return new;
end;
$$;
create trigger on_auth_user_created after insert on auth.users
for each row execute function public.handle_new_researcher();

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.researchers where id = auth.uid() and role = 'admin');
$$;

create or replace function public.claim_finding(finding_id uuid)
returns void language plpgsql security definer set search_path = public as $$
declare
  current_claimant uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select claimed_by into current_claimant
  from public.findings
  where id = finding_id and merged_into is null
  for update;
  if not found then raise exception 'Finding not found'; end if;
  if current_claimant is not null and current_claimant <> auth.uid() then
    raise exception 'This finding is already claimed by another researcher';
  end if;
  update public.findings
  set claimed_by = case when current_claimant = auth.uid() then null else auth.uid() end,
      status = case when current_claimant = auth.uid() then status else 'In Progress'::public.finding_status end
  where id = finding_id;
end;
$$;

create or replace function public.merge_findings(source_id uuid, target_id uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'Administrator access required'; end if;
  if source_id = target_id then raise exception 'A finding cannot be merged into itself'; end if;
  if not exists (select 1 from public.findings where id = source_id and merged_into is null)
     or not exists (select 1 from public.findings where id = target_id and merged_into is null) then
    raise exception 'Both findings must be active findings';
  end if;
  update public.findings set merged_into = target_id, status = 'Rejected' where id = source_id;
end;
$$;

alter table public.researchers enable row level security;
alter table public.findings enable row level security;
alter table public.finding_comments enable row level security;
alter table public.finding_history enable row level security;
alter table public.manuscript_references enable row level security;

create policy "Researchers can view profiles" on public.researchers
for select to authenticated using (true);
create policy "Researchers can update their profile name" on public.researchers
for update to authenticated using (id = auth.uid()) with check (id = auth.uid() and role = 'researcher');

create policy "Researchers can view findings" on public.findings
for select to authenticated using (true);
create policy "Researchers can create own findings" on public.findings
for insert to authenticated with check (author_id = auth.uid());
create policy "Authors and admins can edit findings" on public.findings
for update to authenticated using (author_id = auth.uid() or public.is_admin())
with check (author_id = auth.uid() or public.is_admin());

create policy "Researchers can read comments" on public.finding_comments
for select to authenticated using (true);
create policy "Researchers can add own comments" on public.finding_comments
for insert to authenticated with check (author_id = auth.uid());

create policy "Researchers can read history" on public.finding_history
for select to authenticated using (true);

create policy "Researchers can view manuscript references" on public.manuscript_references
for select to authenticated using (true);
create policy "Admins can manage manuscript references" on public.manuscript_references
for all to authenticated using (public.is_admin()) with check (public.is_admin());

grant select on public.findings to authenticated;
grant insert (author_id, category, title, details, status, severity, section) on public.findings to authenticated;
grant update (category, title, details, status, severity, section) on public.findings to authenticated;
grant select, insert on public.finding_comments to authenticated;
grant select on public.finding_history, public.researchers, public.manuscript_references to authenticated;
grant insert, update, delete on public.manuscript_references to authenticated;
grant update (display_name) on public.researchers to authenticated;
grant execute on function public.merge_findings(uuid, uuid) to authenticated;
grant execute on function public.claim_finding(uuid) to authenticated;

alter table public.findings replica identity full;
alter table public.finding_comments replica identity full;
alter publication supabase_realtime add table public.findings;
alter publication supabase_realtime add table public.finding_comments;
alter publication supabase_realtime add table public.manuscript_references;
