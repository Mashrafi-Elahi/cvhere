-- CVHere 1.1 tenant isolation and private PDF storage.

alter table public.profiles enable row level security;
alter table public.published_cvs enable row level security;
alter table public.reports enable row level security;
alter table public.tracking_links enable row level security;
alter table public.cv_view_events enable row level security;
alter table public.cv_view_daily_aggregates enable row level security;

create policy profiles_select_own
on public.profiles for select
to authenticated
using ((select auth.uid()) = user_id);

create policy profiles_insert_own
on public.profiles for insert
to authenticated
with check ((select auth.uid()) = user_id);

create policy profiles_update_own
on public.profiles for update
to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

create policy published_cvs_select_own
on public.published_cvs for select
to authenticated
using ((select auth.uid()) = user_id);

create policy published_cvs_insert_own
on public.published_cvs for insert
to authenticated
with check (
  (select auth.uid()) = user_id
  and exists (
    select 1
    from public.profiles p
    where p.user_id = (select auth.uid())
      and p.username = published_cvs.username
      and p.is_active
  )
);

create policy published_cvs_update_own
on public.published_cvs for update
to authenticated
using ((select auth.uid()) = user_id)
with check (
  (select auth.uid()) = user_id
  and exists (
    select 1
    from public.profiles p
    where p.user_id = (select auth.uid())
      and p.username = published_cvs.username
      and p.is_active
  )
);

create policy published_cvs_delete_own
on public.published_cvs for delete
to authenticated
using ((select auth.uid()) = user_id);

create policy tracking_links_select_own
on public.tracking_links for select
to authenticated
using ((select auth.uid()) = owner_id);

create policy tracking_links_insert_own
on public.tracking_links for insert
to authenticated
with check (
  (select auth.uid()) = owner_id
  and exists (
    select 1
    from public.published_cvs cv
    where cv.id = tracking_links.published_cv_id
      and cv.user_id = (select auth.uid())
  )
);

create policy tracking_links_update_own
on public.tracking_links for update
to authenticated
using ((select auth.uid()) = owner_id)
with check (
  (select auth.uid()) = owner_id
  and exists (
    select 1
    from public.published_cvs cv
    where cv.id = tracking_links.published_cv_id
      and cv.user_id = (select auth.uid())
  )
);

create policy tracking_links_delete_own
on public.tracking_links for delete
to authenticated
using ((select auth.uid()) = owner_id);

-- Raw visitor hashes are deliberately not exposed through the REST API.
-- Owners receive sanitized aggregates via get_cv_view_insights().
revoke all on public.profiles from anon, authenticated;
revoke all on public.published_cvs from anon, authenticated;
revoke all on public.tracking_links from anon, authenticated;
revoke all on public.reports from anon, authenticated;
revoke all on public.cv_view_events from anon, authenticated;
revoke all on public.cv_view_daily_aggregates from anon, authenticated;
grant select, insert, update on public.profiles to authenticated;
grant select, insert, update, delete on public.published_cvs to authenticated;
grant select, delete on public.tracking_links to authenticated;
grant update (
  private_label,
  company,
  job_title,
  is_enabled
) on public.tracking_links to authenticated;

insert into storage.buckets (
  id,
  name,
  public,
  file_size_limit,
  allowed_mime_types
)
values (
  'cv-pdfs',
  'cv-pdfs',
  false,
  5242880,
  array['application/pdf']
)
on conflict (id) do update
set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

create policy cv_pdfs_select_own
on storage.objects for select
to authenticated
using (
  bucket_id = 'cv-pdfs'
  and name = (select auth.uid())::text || '/current.pdf'
);

create policy cv_pdfs_insert_own
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'cv-pdfs'
  and name = (select auth.uid())::text || '/current.pdf'
  and exists (
    select 1
    from public.profiles profile
    where profile.user_id = (select auth.uid())
      and profile.is_active
  )
);

create policy cv_pdfs_update_own
on storage.objects for update
to authenticated
using (
  bucket_id = 'cv-pdfs'
  and name = (select auth.uid())::text || '/current.pdf'
)
with check (
  bucket_id = 'cv-pdfs'
  and name = (select auth.uid())::text || '/current.pdf'
  and exists (
    select 1
    from public.profiles profile
    where profile.user_id = (select auth.uid())
      and profile.is_active
  )
);

create policy cv_pdfs_delete_own
on storage.objects for delete
to authenticated
using (
  bucket_id = 'cv-pdfs'
  and name = (select auth.uid())::text || '/current.pdf'
);
