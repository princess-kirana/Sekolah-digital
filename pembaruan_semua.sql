-- SEKOLAH DIGITAL KIRANA: SEMUA PEMBARUAN SEKALIGUS (versi 01 sampai 04). Aman dijalankan berulang.

-- Jalankan SEKALI di SQL Editor (aman diulang).
-- PEMBARUAN VERSI 01: izin akses, tulisan berjalan di halaman login, tautan/grup WA, chat kelas
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on public.profiles to authenticated;
grant select, insert, update, delete on public.records to authenticated;
grant select on public.records to anon;
grant execute on function public.k_role() to authenticated;
grant execute on function public.k_nama() to authenticated;

drop policy if exists r_anon_cfg on public.records;
create policy r_anon_cfg on public.records for select to anon using (kind='cfg');

create or replace function public.k_kelas() returns text language sql stable security definer set search_path=public as $$
  select data->>'kelas' from records where kind='siswa' and ref=k_nama() limit 1 $$;
grant execute on function public.k_kelas() to authenticated;

create table if not exists public.pesan(
  id uuid primary key default gen_random_uuid(),
  kelas text not null,
  pengirim text not null,
  peran text not null,
  isi text not null check (char_length(isi) between 1 and 500),
  uid uuid not null default auth.uid(),
  waktu timestamptz not null default now());
create index if not exists pesan_kelas_waktu on public.pesan(kelas, waktu);
alter table public.pesan enable row level security;
drop policy if exists pesan_sel on public.pesan;
drop policy if exists pesan_ins on public.pesan;
drop policy if exists pesan_del on public.pesan;
create policy pesan_sel on public.pesan for select to authenticated using (
  k_role() in ('admin','guru') or (k_role()='siswa' and kelas=k_kelas()));
create policy pesan_ins on public.pesan for insert to authenticated with check (
  uid=auth.uid() and pengirim=k_nama() and peran=k_role()
  and (k_role() in ('admin','guru') or (k_role()='siswa' and kelas=k_kelas())));
create policy pesan_del on public.pesan for delete to authenticated using (
  k_role() in ('admin','guru') or uid=auth.uid());
grant select, insert, delete on public.pesan to authenticated;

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

-- PEMBARUAN VERSI 04: izin untuk Kantin dan Klinik UKS (aman dijalankan berulang).
drop policy if exists r_sel on public.records;
drop policy if exists r_w on public.records;

create policy r_sel on public.records for select to authenticated using (
  k_role()='admin'
  or (k_role()='guru' and (kind<>'gaji' or ref=k_nama()))
  or (k_role()='siswa' and (
      kind in ('berita','informasi','blog_guru','blog_siswa','agenda','galeri','alumni','mapel','jadwal','cfg','komentar','tautan','grupwa','kalender','pengelola','seni','kantin')
      or (kind in ('spp','pelanggaran','akademik','log','siswa','kantin_pesan','klinik','kesehatan') and ref=k_nama()))));

create policy r_w on public.records for all to authenticated
using (
  k_role()='admin'
  or (k_role()='guru' and (
      (kind in ('pelanggaran','absen_siswa','akademik','jadwal','siswa','berita','informasi','blog_guru','blog_siswa','agenda','galeri','spp','seni','kantin','kantin_pesan','klinik','kesehatan','obat')
        and (kind not like 'blog\_%' or ref=k_nama()))
      or (kind='komentar' and ref=k_nama()) or kind='log' or (kind='guru' and ref=k_nama())))
  or (k_role()='siswa' and kind in ('blog_siswa','log','komentar','seni','kantin_pesan') and ref=k_nama()))
with check (
  k_role()='admin'
  or (k_role()='guru' and (
      (kind in ('pelanggaran','absen_siswa','akademik','jadwal','siswa','berita','informasi','blog_guru','blog_siswa','agenda','galeri','spp','seni','kantin','kantin_pesan','klinik','kesehatan','obat')
        and (kind not like 'blog\_%' or ref=k_nama()))
      or (kind='komentar' and ref=k_nama()) or kind='log' or (kind='guru' and ref=k_nama())))
  or (k_role()='siswa' and kind in ('blog_siswa','log','komentar','seni','kantin_pesan') and ref=k_nama()));

-- PENGAMANAN HAK AKSES (versi 04): cabut hak bawaan yang tidak perlu. Aman dijalankan berulang.
revoke all on public.people_public from anon, authenticated;
grant select on public.people_public to authenticated;
revoke all on public.profiles from anon, authenticated;
revoke all on public.records from anon, authenticated;
revoke all on public.pesan from anon, authenticated;
grant select, insert, update, delete on public.profiles to authenticated;
grant select, insert, update, delete on public.records to authenticated;
grant select on public.records to anon;
grant select, insert, delete on public.pesan to authenticated;
revoke execute on function public.k_role(), public.k_nama(), public.k_kelas() from public, anon;
grant execute on function public.k_role(), public.k_nama(), public.k_kelas() to authenticated;
