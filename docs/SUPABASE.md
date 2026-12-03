# Supabase setup

Project ref currently connected: `dbnjzsojaykewhrcfatv`.

Tables deployed:
- `public.mc_projects`
- `public.mc_build_jobs`
- `public.mc_artifacts`

All tables have RLS enabled. Policies restrict project/job/artifact rows to their owner. The mobile app must use only a publishable key and authenticated sessions; never embed a service-role key.

The SQL source of truth is `supabase/schema.sql`. The Storage bucket `mc-builds` and trusted build-dispatch Edge Function are follow-up tasks; they are intentionally not exposed to the client yet.
