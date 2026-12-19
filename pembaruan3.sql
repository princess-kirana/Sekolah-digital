-- PEMBARUAN VERSI 02: cadangan otomatis di dalam database. Jalankan SEKALI di SQL Editor (aman diulang).
create table if not exists public.cadangan(
  snapshot_at timestamptz not null,
  label text not null default 'otomatis',
  id text not null,
  kind text not null,
  ref text not null default '',
  data jsonb not null default '{}',
  primary key (snapshot_at, id));
alter table public.cadangan enable row level security;
revoke all on public.cadangan from anon, authenticated;

create or replace function public.kirana_snapshot(p_label text default 'otomatis') returns timestamptz
language plpgsql security definer set search_path = public as $$
declare t timestamptz := clock_timestamp();
begin
  insert into cadangan(snapshot_at,label,id,kind,ref,data) select t,p_label,id,kind,ref,data from records;
  delete from cadangan where label = 'otomatis' and snapshot_at < now() - interval '14 days';
  delete from cadangan where label <> 'otomatis' and snapshot_at < now() - interval '90 days';
  return t;
end $$;
revoke all on function public.kirana_snapshot(text) from public, anon, authenticated;

create or replace function public.kirana_cadangan_buat() returns timestamptz
language plpgsql security definer set search_path = public as $$
begin
  if public.k_role() is distinct from 'admin' then raise exception 'Hanya administrator'; end if;
  return public.kirana_snapshot('manual');
end $$;

create or replace function public.kirana_cadangan_daftar() returns table(waktu timestamptz, label text, jumlah bigint)
language plpgsql security definer set search_path = public as $$
begin
  if public.k_role() is distinct from 'admin' then raise exception 'Hanya administrator'; end if;
  return query select c.snapshot_at, c.label, count(*) from cadangan c group by c.snapshot_at, c.label order by c.snapshot_at desc limit 40;
end $$;

create or replace function public.kirana_cadangan_pulihkan(p_waktu timestamptz) returns integer
language plpgsql security definer set search_path = public as $$
declare n integer;
begin
  if public.k_role() is distinct from 'admin' then raise exception 'Hanya administrator'; end if;
  if not exists (select 1 from cadangan where snapshot_at = p_waktu) then raise exception 'Salinan tidak ditemukan'; end if;
  perform public.kirana_snapshot('sebelum-pulih');
  delete from records where true;
  insert into records(id,kind,ref,data) select id,kind,ref,data from cadangan where snapshot_at = p_waktu;
  get diagnostics n = row_count;
  return n;
end $$;

revoke all on function public.kirana_cadangan_buat() from public, anon;
revoke all on function public.kirana_cadangan_daftar() from public, anon;
revoke all on function public.kirana_cadangan_pulihkan(timestamptz) from public, anon;
grant execute on function public.kirana_cadangan_buat() to authenticated;
grant execute on function public.kirana_cadangan_daftar() to authenticated;
grant execute on function public.kirana_cadangan_pulihkan(timestamptz) to authenticated;
select public.kirana_snapshot('otomatis');
