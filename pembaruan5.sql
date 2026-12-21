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
