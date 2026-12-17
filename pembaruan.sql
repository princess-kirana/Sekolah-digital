-- Jalankan SEKALI jika Anda sudah pernah menjalankan schema.sql versi lama.
drop policy if exists r_sel on public.records;
drop policy if exists r_w on public.records;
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


-- FOTO: bucket Storage (baca publik lewat tautan acak, tulis hanya pengguna login di foldernya sendiri)
insert into storage.buckets(id,name,public) values('foto','foto',true) on conflict do nothing;
create policy foto_ins on storage.objects for insert to authenticated with check (bucket_id='foto' and (storage.foldername(name))[1]=auth.uid()::text);
create policy foto_del on storage.objects for delete to authenticated using (bucket_id='foto' and ((storage.foldername(name))[1]=auth.uid()::text or public.k_role()='admin'));
