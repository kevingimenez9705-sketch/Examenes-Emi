-- ============================================================
-- Accesos especiales a los manuales por DNI
--  · manual_accesos: Capacitación habilita a mano un nivel del manual para un DNI
--    (Entrenador, Encargado o Gerente), aunque no esté en el listado de RR.HH.
--    ni tenga el examen aprobado. Cuenta el nivel más alto entre el listado y este acceso.
--      entrenador -> Empleado, Entrenador y Encargado
--      encargado / gerente -> todas las partes (Empleado, Entrenador, Encargado y Gerente)
--  · La sección Entrenador (cronograma) también lo toma en cuenta.
--  · Los DNIs se cargan directo en Supabase: este repo es público.
-- Se puede volver a correr sin romper nada.
-- Correr completo en Supabase > SQL Editor.
-- (Sin signos pesos ni barras invertidas dentro de textos: el SQL Editor de Supabase los interpreta mal.)
-- ============================================================

begin;

create table if not exists public.manual_accesos (
  marca text not null check (marca in ('sabores','hex')),
  dni text not null check (dni ~ '^[0-9]{7,8}$'),
  nivel text not null check (nivel in ('entrenador','encargado','gerente')),
  motivo text,
  creado timestamptz not null default now(),
  primary key (marca, dni)
);
alter table public.manual_accesos enable row level security;
revoke all on public.manual_accesos from anon, authenticated;

-- Nivel del manual de un DNI: el más alto entre el listado de RR.HH. y el acceso especial.
create or replace function public.nivel_manual(p_marca text, p_dni text)
returns text language sql stable security definer set search_path = public as $fn$
  select n from (
    select p.nivel as n from personal p where p.marca = p_marca and p.dni = p_dni and p.activo
    union all
    select a.nivel from manual_accesos a where a.marca = p_marca and a.dni = p_dni
  ) t
  order by array_position(array['crew','entrenador','encargado','gerente'], n) desc nulls last
  limit 1;
$fn$;

create or replace function public.manual_ingresar(p_marca text, p_dni text)
returns json language plpgsql security definer set search_path to 'public' as $fn$
declare
  v_dni text := regexp_replace(coalesce(p_dni,''), '[^0-9]', '', 'g');
  pf manual_perfiles;
  c record;
  aprob text[];
  roles text[] := array['emp'];
  puesto text;
  nivel_puesto text;
begin
  if p_marca not in ('sabores','hex') then raise exception 'marca invalida'; end if;
  if v_dni !~ '^[0-9]{7,8}$' then raise exception 'dni invalido'; end if;

  select * into pf from manual_perfiles where marca = p_marca and dni = v_dni;
  if not found then
    select * into c from manual_datos_campus(p_marca, v_dni);
    if c.nombre is null then
      return json_build_object('nuevo', true);
    end if;
    insert into manual_perfiles (marca, dni, nombre, apellido, local, origen)
    values (p_marca, v_dni, left(btrim(c.nombre),60), left(coalesce(nullif(btrim(c.apellido),''),'-'),60), nullif(left(btrim(coalesce(c.local,'')),80),''), 'campus')
    on conflict (marca, dni) do nothing;
    select * into pf from manual_perfiles where marca = p_marca and dni = v_dni;
  end if;

  update manual_perfiles set accesos = accesos + 1, ultimo_acceso = now() where id = pf.id;

  nivel_puesto := nivel_manual(p_marca, v_dni);
  aprob := niveles_aprobados(p_marca, v_dni);
  if aprob && array['entrenador','encargado','gerente'] or nivel_puesto in ('entrenador','encargado','gerente') then roles := array_append(roles, 'enc'); end if;
  if aprob && array['encargado','gerente'] or nivel_puesto in ('encargado','gerente') then roles := array_append(roles, 'ger'); end if;
  puesto := case
    when 'gerente' = any(aprob) or nivel_puesto = 'gerente' then 'Gerente'
    when 'encargado' = any(aprob) or nivel_puesto = 'encargado' then 'Encargado de turno'
    when 'entrenador' = any(aprob) or nivel_puesto = 'entrenador' then 'Entrenador'
    else 'Empleado / Polivalente' end;

  return json_build_object(
    'nuevo', false,
    'nombre', pf.nombre,
    'apellido_inicial', left(pf.apellido, 1),
    'local', pf.local,
    'origen', pf.origen,
    'creado', pf.creado,
    'puesto', puesto,
    'aprobados', aprob,
    'roles', roles,
    'progreso', pf.progreso);
end;
$fn$;

create or replace function public.es_entrenador(p_marca text, p_dni text)
returns boolean language sql stable security definer set search_path = public as $fn$
  select nivel_manual(p_marca, p_dni) in ('entrenador','encargado','gerente')
      or niveles_aprobados(p_marca, p_dni) && array['entrenador','encargado','gerente'];
$fn$;

revoke all on function public.nivel_manual(text,text) from public, anon, authenticated;
revoke all on function public.es_entrenador(text,text) from public, anon, authenticated;
grant execute on function public.manual_ingresar(text,text) to anon, authenticated;

commit;
