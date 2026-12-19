-- Jadwal cadangan otomatis tiap tengah malam WIB (17:00 UTC). Jalankan SETELAH pembaruan3.sql.
create extension if not exists pg_cron with schema pg_catalog;
select cron.schedule('kirana-cadangan', '0 17 * * *', 'select public.kirana_snapshot(''otomatis'')');
