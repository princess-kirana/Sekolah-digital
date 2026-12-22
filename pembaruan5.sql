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
