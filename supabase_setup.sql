-- IMPULSO RIDES - SEGURIDAD Y OPERACIONES (proyecto nuevo)
-- Ejecutar en Supabase > SQL Editor, después del esquema inicial.
-- No contiene claves secretas.

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = ''
as $$ select exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='admin' and p.is_active=true); $$;

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.profiles(id,full_name,phone,role,city_id)
  values(new.id,coalesce(nullif(new.raw_user_meta_data->>'full_name',''),'Usuario'),
         new.raw_user_meta_data->>'phone',
         case when new.raw_user_meta_data->>'role'='driver' then 'driver' else 'client' end,
         nullif(new.raw_user_meta_data->>'city_id','')::uuid);
  return new;
end; $$;

drop trigger if exists on_signup on auth.users;
create trigger on_signup after insert on auth.users for each row execute function public.handle_new_user();

create or replace function public.profiles_guard()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
 if not public.is_admin() and (new.role is distinct from old.role or new.is_active is distinct from old.is_active) then
   raise exception 'No puedes cambiar el rol ni el estado de la cuenta';
 end if;
 return new;
end; $$;
drop trigger if exists t_profiles_guard on public.profiles;
create trigger t_profiles_guard before update on public.profiles for each row execute function public.profiles_guard();

create or replace function public.drivers_guard()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
 if not public.is_admin() and (
   new.status is distinct from old.status or new.rating is distinct from old.rating
   or new.rating_count is distinct from old.rating_count or new.moto_model is distinct from old.moto_model
   or new.moto_photo_url is distinct from old.moto_photo_url
 ) then raise exception 'No puedes modificar los datos reservados al administrador'; end if;
 return new;
end; $$;
drop trigger if exists t_drivers_guard on public.drivers;
create trigger t_drivers_guard before update on public.drivers for each row execute function public.drivers_guard();

-- RLS: reemplaza las políticas iniciales
alter table public.cities enable row level security;
alter table public.profiles enable row level security;
alter table public.drivers enable row level security;
alter table public.tariffs enable row level security;
alter table public.trips enable row level security;

do $$ declare r record; begin
 for r in select schemaname,tablename,policyname from pg_policies
          where schemaname='public' and tablename in ('cities','profiles','drivers','tariffs','trips')
 loop execute format('drop policy %I on %I.%I',r.policyname,r.schemaname,r.tablename); end loop;
end $$;

create policy cities_read on public.cities for select to authenticated using(true);
create policy profiles_read on public.profiles for select to authenticated using(id=(select auth.uid()) or public.is_admin());
create policy profiles_update on public.profiles for update to authenticated using(id=(select auth.uid()) or public.is_admin()) with check(id=(select auth.uid()) or public.is_admin());

create policy drivers_read on public.drivers for select to authenticated using(
 id=(select auth.uid()) or public.is_admin()
 or (status='approved' and online=true and exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='client' and p.is_active))
 or exists(select 1 from public.trips t where t.driver_id=drivers.id and t.client_id=(select auth.uid()) and t.status in ('accepted','in_progress'))
);
create policy drivers_insert on public.drivers for insert to authenticated with check(
 id=(select auth.uid()) and status='pending' and online=false and busy=false and rating=5.0 and rating_count=0
 and exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='driver' and p.is_active)
);
create policy drivers_update on public.drivers for update to authenticated using(id=(select auth.uid()) or public.is_admin()) with check(id=(select auth.uid()) or public.is_admin());

create policy tariffs_read on public.tariffs for select to authenticated using(true);
create policy tariffs_admin on public.tariffs for all to authenticated using(public.is_admin()) with check(public.is_admin());

create policy trips_read on public.trips for select to authenticated using(
 client_id=(select auth.uid()) or driver_id=(select auth.uid()) or public.is_admin()
 or (status='requested' and driver_id is null and exists(
   select 1 from public.drivers d join public.profiles p on p.id=d.id
   where d.id=(select auth.uid()) and d.status='approved' and d.online=true and d.busy=false and p.is_active=true
 ))
);
create policy trips_insert on public.trips for insert to authenticated with check(
 client_id=(select auth.uid()) and driver_id is null and status='requested'
 and exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='client' and p.is_active=true)
);

-- Permisos mínimos: los cambios críticos pasan por funciones RPC.
revoke update on public.profiles from authenticated;
grant update(full_name,phone,city_id) on public.profiles to authenticated;
revoke update on public.drivers from authenticated;
grant update(online,lat,lng,location_at) on public.drivers to authenticated;
grant select,insert on public.drivers to authenticated;
grant select,insert on public.trips to authenticated;
revoke update,delete on public.trips from authenticated;
grant select on public.cities,public.tariffs,public.profiles to authenticated;
grant usage on schema public to authenticated;

-- Aceptación atómica: evita que dos motorizados acepten el mismo servicio.
create or replace function public.accept_trip(p_trip_id uuid)
returns void language plpgsql security definer set search_path = ''
as $$
declare v_driver public.drivers%rowtype;
begin
 select * into v_driver from public.drivers where id=(select auth.uid()) for update;
 if not found or v_driver.status<>'approved' or not v_driver.online or v_driver.busy then
   raise exception 'Debes estar aprobado, conectado y disponible';
 end if;
 update public.trips set driver_id=(select auth.uid()),status='accepted',updated_at=now()
 where id=p_trip_id and status='requested' and driver_id is null;
 if not found then raise exception 'Esta solicitud ya fue tomada o no está disponible'; end if;
 update public.drivers set busy=true where id=(select auth.uid());
end; $$;

create or replace function public.driver_advance_trip(p_trip_id uuid,p_new_status text)
returns void language plpgsql security definer set search_path = ''
as $$
begin
 if p_new_status not in ('in_progress','completed') then raise exception 'Estado no permitido'; end if;
 update public.trips set status=p_new_status,updated_at=now()
 where id=p_trip_id and driver_id=(select auth.uid())
 and ((status='accepted' and p_new_status='in_progress') or (status='in_progress' and p_new_status='completed'));
 if not found then raise exception 'No se puede cambiar el estado de este servicio'; end if;
 if p_new_status='completed' then update public.drivers set busy=false where id=(select auth.uid()); end if;
end; $$;

create or replace function public.cancel_trip(p_trip_id uuid)
returns void language plpgsql security definer set search_path = ''
as $$
declare v_driver uuid;
begin
 update public.trips set status='cancelled',updated_at=now()
 where id=p_trip_id and client_id=(select auth.uid()) and status in ('requested','accepted')
 returning driver_id into v_driver;
 if not found then raise exception 'No se puede cancelar este servicio'; end if;
 if v_driver is not null then update public.drivers set busy=false where id=v_driver; end if;
end; $$;

create or replace function public.admin_set_driver_status(p_driver_id uuid,p_status text)
returns void language plpgsql security definer set search_path = ''
as $$
begin
 if not public.is_admin() then raise exception 'Solo el administrador puede hacer esto'; end if;
 if p_status not in ('approved','rejected','pending') then raise exception 'Estado inválido'; end if;
 update public.drivers set status=p_status,online=false where id=p_driver_id;
 if not found then raise exception 'Motorizado no encontrado'; end if;
end; $$;

grant execute on function public.is_admin() to authenticated;
grant execute on function public.accept_trip(uuid) to authenticated;
grant execute on function public.driver_advance_trip(uuid,text) to authenticated;
grant execute on function public.cancel_trip(uuid) to authenticated;
grant execute on function public.admin_set_driver_status(uuid,text) to authenticated;

-- IMPORTANTE: la primera cuenta se registra como cliente.
-- Para convertirla en admin, después de registrarse ejecutar en SQL Editor:
-- update public.profiles set role='admin' where id=(select id from auth.users where email='TU_CORREO');
-- Si el trigger profiles_guard bloquea el cambio desde SQL Editor, avísame antes de probar otro método.
