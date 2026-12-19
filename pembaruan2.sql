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
