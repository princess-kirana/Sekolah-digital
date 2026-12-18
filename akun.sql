-- Pembuat akun guru/siswa dari dalam aplikasi (pengganti Edge Function). Jalankan sekali di SQL Editor.
create or replace function public.kirana_akun(p_action text, p_username text, p_password text default null, p_role text default null, p_nama text default null)
returns void language plpgsql security definer set search_path = public, extensions, auth as $$
declare u text := lower(trim(p_username)); v_id uuid; v_email text;
begin
  if public.k_role() is distinct from 'admin' then raise exception 'Hanya administrator yang boleh mengelola akun'; end if;
  if u !~ '^[a-z0-9._-]{3,30}$' then raise exception 'Username 3-30 karakter: huruf kecil, angka, titik, strip'; end if;
  v_email := u || '@kirana.id';
  if p_action = 'create' then
    if p_role not in ('guru','siswa') or coalesce(length(p_password),0) < 6 then raise exception 'Data akun tidak valid (password minimal 6 karakter)'; end if;
    if exists (select 1 from auth.users where email = v_email) then raise exception 'Username sudah dipakai'; end if;
    v_id := gen_random_uuid();
    insert into auth.users (instance_id,id,aud,role,email,encrypted_password,email_confirmed_at,raw_app_meta_data,raw_user_meta_data,created_at,updated_at,confirmation_token,recovery_token,email_change,email_change_token_new,email_change_token_current,phone_change,phone_change_token,reauthentication_token)
    values ('00000000-0000-0000-0000-000000000000',v_id,'authenticated','authenticated',v_email,crypt(p_password,gen_salt('bf')),now(),'{"provider":"email","providers":["email"]}','{}',now(),now(),'','','','','','','','');
    insert into auth.identities (id,user_id,provider_id,identity_data,provider,last_sign_in_at,created_at,updated_at)
    values (gen_random_uuid(),v_id,v_id::text,jsonb_build_object('sub',v_id::text,'email',v_email,'email_verified',true),'email',now(),now(),now());
    insert into public.profiles (id,username,role,nama) values (v_id,u,p_role,coalesce(nullif(p_nama,''),u));
  else
    select id into v_id from public.profiles where username = u;
    if v_id is null then raise exception 'Akun login untuk username ini belum ada'; end if;
    if (select role from public.profiles where id = v_id) = 'admin' then raise exception 'Akun admin tidak bisa diubah dari sini'; end if;
    if p_action = 'update' then
      if coalesce(p_nama,'') <> '' then update public.profiles set nama = p_nama where id = v_id; end if;
      if coalesce(p_password,'') <> '' then
        if length(p_password) < 6 then raise exception 'Password minimal 6 karakter'; end if;
        update auth.users set encrypted_password = crypt(p_password,gen_salt('bf')), updated_at = now() where id = v_id;
      end if;
    elsif p_action = 'delete' then
      delete from auth.users where id = v_id;
    else raise exception 'Aksi tidak dikenal'; end if;
  end if;
end $$;
revoke all on function public.kirana_akun(text,text,text,text,text) from public, anon;
grant execute on function public.kirana_akun(text,text,text,text,text) to authenticated;
