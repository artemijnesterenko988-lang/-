-- MultiCompiler database schema (mirrors the deployed Supabase project).
create table if not exists public.mc_projects (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 80),
  language text not null default 'lua' check (language in ('lua','java','csharp')),
  source_files jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.mc_build_jobs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  project_id uuid not null references public.mc_projects(id) on delete cascade,
  language text not null check (language in ('lua','java','csharp')),
  status text not null default 'queued' check (status in ('queued','running','succeeded','failed','cancelled')),
  target text not null default 'apk',
  source_snapshot jsonb not null default '{}'::jsonb,
  workflow_run_id text,
  error_message text,
  created_at timestamptz not null default now(),
  started_at timestamptz,
  finished_at timestamptz
);
create table if not exists public.mc_artifacts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  build_id uuid not null references public.mc_build_jobs(id) on delete cascade,
  file_name text not null,
  storage_bucket text not null default 'mc-builds',
  storage_path text not null,
  size_bytes bigint,
  sha256 text,
  created_at timestamptz not null default now(),
  unique(storage_bucket, storage_path)
);
create index if not exists mc_projects_user_updated_idx on public.mc_projects(user_id, updated_at desc);
create index if not exists mc_build_jobs_user_created_idx on public.mc_build_jobs(user_id, created_at desc);
create index if not exists mc_build_jobs_project_idx on public.mc_build_jobs(project_id);
create index if not exists mc_artifacts_user_created_idx on public.mc_artifacts(user_id, created_at desc);
create index if not exists mc_artifacts_build_idx on public.mc_artifacts(build_id);
alter table public.mc_projects enable row level security;
alter table public.mc_build_jobs enable row level security;
alter table public.mc_artifacts enable row level security;
create policy "mc_projects_select_own" on public.mc_projects for select to authenticated using ((select auth.uid()) = user_id);
create policy "mc_projects_insert_own" on public.mc_projects for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "mc_projects_update_own" on public.mc_projects for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "mc_projects_delete_own" on public.mc_projects for delete to authenticated using ((select auth.uid()) = user_id);
create policy "mc_build_jobs_select_own" on public.mc_build_jobs for select to authenticated using ((select auth.uid()) = user_id);
create policy "mc_build_jobs_insert_own" on public.mc_build_jobs for insert to authenticated with check ((select auth.uid()) = user_id and exists (select 1 from public.mc_projects p where p.id = project_id and p.user_id = (select auth.uid())));
create policy "mc_build_jobs_delete_own" on public.mc_build_jobs for delete to authenticated using ((select auth.uid()) = user_id);
create policy "mc_artifacts_select_own" on public.mc_artifacts for select to authenticated using ((select auth.uid()) = user_id);
create policy "mc_artifacts_delete_own" on public.mc_artifacts for delete to authenticated using ((select auth.uid()) = user_id);
grant select, insert, update, delete on public.mc_projects to authenticated;
grant select, insert, delete on public.mc_build_jobs to authenticated;
grant select, delete on public.mc_artifacts to authenticated;


-- Stage 3 private APK artifact storage
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('mc-builds','mc-builds',false,104857600,array['application/vnd.android.package-archive','application/zip','application/octet-stream'])
on conflict (id) do update set public=false, file_size_limit=104857600;
create policy "mc_artifacts_read_own_storage" on storage.objects
for select to authenticated
using (bucket_id='mc-builds' and (storage.foldername(name))[1]=(select auth.uid())::text);
