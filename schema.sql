-- SEKOLAH DIGITAL KIRANA: skema Supabase. Jalankan sekali di SQL Editor.
create table public.profiles(
  id uuid primary key references auth.users on delete cascade,
  username text unique not null,
  role text not null check (role in ('admin','guru','siswa')),
  nama text not null);
create table public.records(
  id text primary key,
  kind text not null,
  ref text not null default '',
  data jsonb not null default '{}',
  updated_at timestamptz not null default now());
create index on public.records(kind);
create index on public.records(ref);
alter table public.profiles enable row level security;
alter table public.records enable row level security;

create function public.k_role() returns text language sql stable security definer set search_path=public as $$select role from profiles where id=auth.uid()$$;
create function public.k_nama() returns text language sql stable security definer set search_path=public as $$select nama from profiles where id=auth.uid()$$;

create policy p_self on public.profiles for select to authenticated using (id=auth.uid() or k_role()='admin');
create policy p_admin on public.profiles for all to authenticated using (k_role()='admin') with check (k_role()='admin');

-- BACA: admin semua; guru semua kecuali gaji orang lain; siswa hanya data umum + data miliknya
create policy r_sel on public.records for select to authenticated using (
  k_role()='admin'
  or (k_role()='guru' and (kind<>'gaji' or ref=k_nama()))
  or (k_role()='siswa' and (
      kind in ('berita','informasi','blog_guru','blog_siswa','agenda','galeri','alumni','mapel','jadwal','cfg','komentar')
      or (kind in ('spp','pelanggaran','akademik','log','siswa') and ref=k_nama()))));

-- TULIS: admin semua; guru sesuai kewenangan; siswa hanya blog dan absen miliknya
create policy r_w on public.records for all to authenticated
using (
  k_role()='admin'
  or (k_role()='guru' and (
      (kind in ('pelanggaran','absen_siswa','akademik','jadwal','siswa','berita','informasi','blog_guru','blog_siswa','agenda','galeri','spp')
        and (kind not like 'blog\_%' or ref=k_nama()))
      or (kind='komentar' and ref=k_nama()) or kind='log' or (kind='guru' and ref=k_nama())))
  or (k_role()='siswa' and kind in ('blog_siswa','log','komentar') and ref=k_nama()))
with check (
  k_role()='admin'
  or (k_role()='guru' and (
      (kind in ('pelanggaran','absen_siswa','akademik','jadwal','siswa','berita','informasi','blog_guru','blog_siswa','agenda','galeri','spp')
        and (kind not like 'blog\_%' or ref=k_nama()))
      or (kind='komentar' and ref=k_nama()) or kind='log' or (kind='guru' and ref=k_nama())))
  or (k_role()='siswa' and kind in ('blog_siswa','log','komentar') and ref=k_nama()));

-- Direktori publik untuk siswa (tanpa NIK, alamat, HP, dll)
create view public.people_public as
  select id,kind,jsonb_build_object('nama',data->'nama','mapel',data->'mapel','jabatan',data->'jabatan','foto',data->'foto','jk',data->'jk','kelas',data->'kelas','tahun',data->'tahun','status',data->'status') as data
  from public.records where kind in ('guru','siswa') and public.k_role() is not null;
revoke all on public.people_public from anon;
grant select on public.people_public to authenticated;

-- Menautkan akun login (Authentication) ke peran. Hanya bisa dijalankan dari SQL Editor.
create function public.kirana_link(u text, r text, n text) returns void language sql security definer set search_path=public as $$
  insert into profiles select id,u,r,n from auth.users where email=u||'@kirana.id'
  on conflict (id) do update set role=r,nama=n $$;
revoke all on function public.kirana_link(text,text,text) from public, anon, authenticated;

-- FOTO: bucket Storage (baca publik lewat tautan acak, tulis hanya pengguna login di foldernya sendiri)
insert into storage.buckets(id,name,public) values('foto','foto',true) on conflict do nothing;
create policy foto_ins on storage.objects for insert to authenticated with check (bucket_id='foto' and (storage.foldername(name))[1]=auth.uid()::text);
create policy foto_del on storage.objects for delete to authenticated using (bucket_id='foto' and ((storage.foldername(name))[1]=auth.uid()::text or public.k_role()='admin'));

-- PEMBARUAN VERSI 01: izin akses, tulisan berjalan di halaman login, tautan/grup WA, chat kelas
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on public.profiles to authenticated;
grant select, insert, update, delete on public.records to authenticated;
grant select on public.records to anon;
grant execute on function public.k_role() to authenticated;
grant execute on function public.k_nama() to authenticated;

drop policy if exists r_anon_cfg on public.records;
create policy r_anon_cfg on public.records for select to anon using (kind='cfg');

drop policy if exists r_sel on public.records;
create policy r_sel on public.records for select to authenticated using (
  k_role()='admin'
  or (k_role()='guru' and (kind<>'gaji' or ref=k_nama()))
  or (k_role()='siswa' and (
      kind in ('berita','informasi','blog_guru','blog_siswa','agenda','galeri','alumni','mapel','jadwal','cfg','komentar','tautan','grupwa')
      or (kind in ('spp','pelanggaran','akademik','log','siswa') and ref=k_nama()))));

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
-- PEMBARUAN VERSI 03: izin untuk Kalender, Pengelola, dan Pentas Seni. Jalankan SEKALI (aman diulang).
drop policy if exists r_sel on public.records;
drop policy if exists r_w on public.records;

create policy r_sel on public.records for select to authenticated using (
  k_role()='admin'
  or (k_role()='guru' and (kind<>'gaji' or ref=k_nama()))
  or (k_role()='siswa' and (
      kind in ('berita','informasi','blog_guru','blog_siswa','agenda','galeri','alumni','mapel','jadwal','cfg','komentar','tautan','grupwa','kalender','pengelola','seni')
      or (kind in ('spp','pelanggaran','akademik','log','siswa') and ref=k_nama()))));

create policy r_w on public.records for all to authenticated
using (
  k_role()='admin'
  or (k_role()='guru' and (
      (kind in ('pelanggaran','absen_siswa','akademik','jadwal','siswa','berita','informasi','blog_guru','blog_siswa','agenda','galeri','spp','seni')
        and (kind not like 'blog\_%' or ref=k_nama()))
      or (kind='komentar' and ref=k_nama()) or kind='log' or (kind='guru' and ref=k_nama())))
  or (k_role()='siswa' and kind in ('blog_siswa','log','komentar','seni') and ref=k_nama()))
with check (
  k_role()='admin'
  or (k_role()='guru' and (
      (kind in ('pelanggaran','absen_siswa','akademik','jadwal','siswa','berita','informasi','blog_guru','blog_siswa','agenda','galeri','spp','seni')
        and (kind not like 'blog\_%' or ref=k_nama()))
      or (kind='komentar' and ref=k_nama()) or kind='log' or (kind='guru' and ref=k_nama())))
  or (k_role()='siswa' and kind in ('blog_siswa','log','komentar','seni') and ref=k_nama()));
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
