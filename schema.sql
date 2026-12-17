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
