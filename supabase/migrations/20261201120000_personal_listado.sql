-- ============================================================
-- Personal por DNI (listado de RR.HH.) para exámenes, manuales y Campus
--  · Tabla personal: una fila por DNI con marca, local (mismo nombre que en el
--    examen y el Campus), puesto y nivel (crew / entrenador / encargado / gerente).
--    Los datos se cargan directo en Supabase: este repo es público y no lleva
--    DNIs ni nombres. No se guardan CUIL ni correo.
--  · Exámenes: el puesto habilita el siguiente nivel, como una habilitación manual
--    (los niveles anteriores quedan eximidos):
--      Entrenador -> Encargado · Encargado / Encargado de turno -> Gerente · Gerente -> Gerente
--    Part Time y Full Time arrancan por Entrenador. Solo cuenta si la marca tiene
--    preguntas para ese nivel (Mania hoy solo tiene Entrenador).
--  · Manuales: además de los exámenes aprobados, el puesto abre las partes del manual:
--      Part/Full Time: Empleado · Entrenador: Empleado y Encargado ·
--      Encargado y Gerente: Empleado, Encargado y Gerente.
--    Quien está en el listado entra al manual con su DNI sin registrarse.
--  · Corrige manual_ingresar: el manual fallaba al entrar para quien tenía algún
--    examen aprobado (roles || 'enc' no es válido; ahora usa array_append).
--  · Campus: personal_local (con la clave de Capacitación) lista el personal de un
--    local con su puesto, exámenes aprobados, próximo examen y último resultado.
-- Se puede volver a correr sin romper nada.
-- Correr completo en Supabase > SQL Editor.
-- (Sin signos pesos ni barras invertidas dentro de textos: el SQL Editor de Supabase los interpreta mal.)
-- ============================================================

begin;

create table if not exists public.personal (
  dni text primary key check (dni ~ '^[0-9]{7,8}$'),
  marca text not null check (marca in ('sabores','hex','mania')),
  nombre text not null check (char_length(btrim(nombre)) between 1 and 80),
  apellido text not null check (char_length(btrim(apellido)) between 1 and 80),
  local text not null check (char_length(btrim(local)) between 1 and 80),
  nivel text not null check (nivel in ('crew','entrenador','encargado','gerente')),
  puesto text not null,
  activo boolean not null default true,
  fuente text,
  actualizado timestamptz not null default now()
);
create index if not exists personal_marca_local_idx on public.personal (marca, local);
alter table public.personal enable row level security;
revoke all on public.personal from anon, authenticated;

-- Nivel de examen que habilita el puesto (null = arranca por Entrenador).
create or replace function public.habilita_por_puesto(p_nivel text)
returns text language sql immutable set search_path = public as $fn$
  select case p_nivel when 'entrenador' then 'encargado' when 'encargado' then 'gerente' when 'gerente' then 'gerente' end;
$fn$;

-- Habilitados: los cargados a mano por Capacitación + el que da el puesto del listado.
create or replace function public.niveles_habilitados(p_marca text, p_dni text)
returns text[] language sql stable security definer set search_path = public as $fn$
  select coalesce(array_agg(distinct t.nivel), '{}') from (
    select h.nivel from examen_habilitaciones h where h.marca = p_marca and h.dni = p_dni
    union all
    select habilita_por_puesto(p.nivel) from personal p
     where p.marca = p_marca and p.dni = p_dni and p.activo
       and exists (select 1 from preguntas q where q.marca = p.marca and q.nivel = habilita_por_puesto(p.nivel))
  ) t where t.nivel is not null;
$fn$;

-- Próximo examen que puede rendir un DNI en una marca (null = no le queda ninguno).
create or replace function public.proximo_nivel(p_marca text, p_dni text)
returns text language sql stable security definer set search_path = public as $fn$
  with a as (select niveles_aprobados(p_marca, p_dni) as aprob),
       h as (select coalesce(max(array_position(array['entrenador','encargado','gerente'], x)), 0) as tope
               from unnest(niveles_habilitados(p_marca, p_dni)) x)
  select l.nivel
    from unnest(array['entrenador','encargado','gerente']) with ordinality as l(nivel, pos), a, h
   where l.pos >= greatest(h.tope, 1) and not (l.nivel = any(a.aprob))
     and exists (select 1 from preguntas q where q.marca = p_marca and q.nivel = l.nivel)
   order by l.pos limit 1;
$fn$;

-- Datos para crear el perfil del manual: primero el listado de personal, después lo del Campus.
create or replace function public.manual_datos_campus(p_marca text, p_dni text)
returns table(nombre text, apellido text, local text)
language sql stable security definer set search_path to 'public' as $fn$
  select nombre, apellido, local from (
    select nombre, apellido, local, marca, now() as creado, 1 as prio from personal where dni = p_dni and activo
    union all select nombre, apellido, local, marca, creado, 0 from examen_resultados where dni = p_dni
    union all select nombre, apellido, local, marca, creado, 0 from examen_citaciones where dni = p_dni
    union all select nombre, apellido, null, marca, creado, 0 from examen_habilitaciones where dni = p_dni
    union all select nombre, apellido, local, marca, inicio, 0 from examen_intentos where dni = p_dni
  ) t
  where coalesce(btrim(nombre),'') <> ''
  order by (marca = p_marca) desc, prio desc, creado desc
  limit 1;
$fn$;

-- manual_ingresar: igual que antes + el puesto del listado abre partes del manual.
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

  select p.nivel into nivel_puesto from personal p where p.marca = p_marca and p.dni = v_dni and p.activo;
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

-- Campus: personal de un local con su situación en los exámenes (pide la clave de Capacitación).
create or replace function public.personal_local(p_clave text, p_marca text, p_local text)
returns table (dni text, apellido text, nombre text, puesto text, nivel text, aprobados text[], proximo text,
               ultimo_nivel text, ultimo_porcentaje int, ultima_condicion text, ultimo_fecha timestamptz)
language plpgsql stable security definer set search_path = public as $fn$
#variable_conflict use_column
begin
  if not clave_valida(p_clave) then raise exception 'clave incorrecta'; end if;
  return query
    select p.dni, p.apellido, p.nombre, p.puesto, p.nivel, niveles_aprobados(p.marca, p.dni), proximo_nivel(p.marca, p.dni),
           u.nivel, u.porcentaje, u.condicion, u.creado
      from personal p
      left join lateral (
        select r.nivel, r.porcentaje, r.condicion, r.creado from examen_resultados r
         where r.marca = p.marca and r.dni = p.dni order by r.creado desc limit 1) u on true
     where p.marca = p_marca and p.local = p_local and p.activo
     order by case p.nivel when 'gerente' then 1 when 'encargado' then 2 when 'entrenador' then 3 else 4 end,
              p.apellido, p.nombre;
end;
$fn$;

revoke all on function public.habilita_por_puesto(text) from public, anon, authenticated;
revoke all on function public.niveles_habilitados(text,text) from public;
revoke all on function public.proximo_nivel(text,text) from public, anon, authenticated;
revoke all on function public.manual_datos_campus(text,text) from public, anon, authenticated;
revoke all on function public.personal_local(text,text,text) from public;
grant execute on function public.manual_ingresar(text,text) to anon, authenticated;
grant execute on function public.personal_local(text,text,text) to anon;

commit;
