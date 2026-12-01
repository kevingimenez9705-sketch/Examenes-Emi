-- ============================================================
-- El local siempre sale de la lista oficial (pedido de Capacitación, 01/12/2026)
--  · Citaciones: para un DNI registrado, nombre, apellido y local salen del registro
--    (listado de RR.HH. o perfil del manual), aunque se pegue otra cosa en la lista.
--    Sin registro (Mania), el local tiene que ser uno de la lista de esa marca.
--  · Examen: si el local no sale del registro, tiene que ser uno de la lista de la marca.
--  · Perfiles del manual con el local mal escrito: se corrige al nombre oficial
--    (mayúsculas) o al local del listado de RR.HH. de esa persona.
-- Se puede volver a correr sin romper nada.
-- Correr completo en Supabase > SQL Editor.
-- (Sin signos pesos ni barras invertidas dentro de textos: el SQL Editor de Supabase los interpreta mal.)
-- ============================================================

begin;

-- ---------- Perfiles del manual ----------
update public.manual_perfiles m set local = p.local
  from public.personal p
 where p.dni = m.dni and p.marca = m.marca and p.activo
   and m.local is distinct from p.local
   and not exists (select 1 from public.locales l where l.marca = m.marca and l.local = m.local);

update public.manual_perfiles m set local = l.local
  from public.locales l
 where l.marca = m.marca and lower(l.local) = lower(btrim(m.local)) and l.local <> m.local;

-- ---------- Citaciones ----------
create or replace function public.citar_personas(p_clave text, p_marca text, p_fecha date, p_personas jsonb)
returns json language plpgsql security definer set search_path = public as $fn$
declare
  p jsonb;
  v_dni text;
  v_nivel text;
  v_nombre text;
  v_apellido text;
  v_local text;
  reg record;
  ok int := 0;
  errores jsonb := '[]'::jsonb;
begin
  if not clave_valida(p_clave) then raise exception 'clave incorrecta'; end if;
  if p_marca not in ('sabores','hex','mania') or p_fecha is null or jsonb_typeof(p_personas) <> 'array' then
    raise exception 'datos inválidos';
  end if;
  for p in select * from jsonb_array_elements(p_personas) loop
    v_dni := regexp_replace(coalesce(p->>'dni', ''), '[^0-9]', '', 'g');
    v_nivel := lower(trim(coalesce(p->>'nivel', '')));
    v_nombre := left(trim(p->>'nombre'), 80);
    v_apellido := left(trim(p->>'apellido'), 80);
    v_local := left(trim(p->>'local'), 80);
    reg := null;
    if length(v_dni) between 7 and 8 then
      select * into reg from perfil_registrado(p_marca, v_dni);
    end if;
    if reg.nombre is not null then
      v_nombre := reg.nombre; v_apellido := reg.apellido; v_local := reg.local;
    end if;
    if length(v_dni) not between 7 and 8 or v_nivel not in ('entrenador','encargado','gerente')
       or (p_marca in ('sabores','hex') and not persona_registrada(p_marca, v_dni))
       or (reg.nombre is null and not exists (select 1 from locales l where l.marca = p_marca and l.local = v_local)) then
      errores := errores || jsonb_build_array(p);
      continue;
    end if;
    update examen_citaciones
       set fecha = p_fecha, nombre = v_nombre, apellido = v_apellido, local = v_local
     where marca = p_marca and dni = v_dni and nivel = v_nivel and estado = 'citado';
    if not found then
      insert into examen_citaciones (marca, dni, nivel, nombre, apellido, local, fecha)
      values (p_marca, v_dni, v_nivel, v_nombre, v_apellido, v_local, p_fecha);
    end if;
    ok := ok + 1;
  end loop;
  return json_build_object('cargados', ok, 'rechazados', errores);
end;
$fn$;

-- ---------- Examen ----------
create or replace function public.iniciar_examen(
  p_marca text, p_dni text, p_nivel text, p_nombre text, p_apellido text, p_local text, p_correo text)
returns json language plpgsql security definer set search_path = public as $fn$
declare
  orden text[] := array['entrenador','encargado','gerente'];
  pos int := array_position(orden, p_nivel);
  aprob text[];
  tope int;
  t examen_intentos;
  nuevo uuid;
  reg record;
  v_nombre text := p_nombre;
  v_apellido text := p_apellido;
  v_local text := btrim(p_local);
begin
  if length(coalesce(p_dni, '')) not between 7 and 8 or p_dni ~ '[^0-9]' or pos is null
     or p_marca not in ('sabores','hex','mania') then
    raise exception 'datos inválidos';
  end if;

  -- Intentos que quedaron abiertos (página cerrada o recargada) cuentan como desaprobados.
  for t in select * from examen_intentos where marca = p_marca and dni = p_dni and not entregado loop
    perform cerrar_intento_abandonado(t);
  end loop;
  -- Citaciones vencidas sin presentarse cuentan como desaprobadas.
  perform cerrar_ausencias();

  -- Estos rechazos se devuelven como {error} (sin exception) para que quede
  -- guardado el cierre de los intentos abandonados y ausencias de arriba.
  if p_marca in ('sabores','hex') and not persona_registrada(p_marca, p_dni) then
    return json_build_object('error', 'no registrado');
  end if;
  select * into reg from perfil_registrado(p_marca, p_dni);
  if reg.nombre is not null then
    v_nombre := reg.nombre; v_apellido := reg.apellido; v_local := coalesce(nullif(btrim(reg.local), ''), v_local);
  elsif not exists (select 1 from locales l where l.marca = p_marca and l.local = v_local) then
    return json_build_object('error', 'local invalido');
  end if;
  if coalesce(trim(v_nombre), '') = '' or coalesce(trim(v_apellido), '') = '' or coalesce(trim(v_local), '') = '' then
    raise exception 'datos inválidos';
  end if;
  if not exists (select 1 from preguntas where marca = p_marca and nivel = p_nivel) then
    return json_build_object('error', 'nivel no habilitado');
  end if;
  aprob := niveles_aprobados(p_marca, p_dni);
  -- Nivel habilitado más alto (0 = ninguno): los anteriores a él no se exigen.
  select coalesce(max(array_position(orden, h)), 0) into tope from unnest(niveles_habilitados(p_marca, p_dni)) h;
  if p_nivel = any(aprob) then return json_build_object('error', 'nivel ya aprobado'); end if;
  if pos > 1 and not (orden[greatest(tope, 1):pos-1] <@ aprob) then
    return json_build_object('error', 'nivel no habilitado');
  end if;
  if exists (select 1 from examen_resultados where marca = p_marca and dni = p_dni and nivel = p_nivel
             and condicion is distinct from 'Aprobado' and creado > now() - interval '48 hours') then
    return json_build_object('error', 'debe esperar 48 hs para volver a rendir');
  end if;

  insert into examen_intentos (marca, dni, nivel, nombre, apellido, local, correo)
  values (p_marca, p_dni, p_nivel, left(trim(v_nombre), 80), left(trim(v_apellido), 80), left(trim(v_local), 80), left(trim(p_correo), 120))
  returning token into nuevo;

  -- Presente: la citación de este nivel, o cualquier citación de hoy (antes de las 20 hs).
  update examen_citaciones set estado = 'presente'
   where marca = p_marca and dni = p_dni and estado = 'citado'
     and (nivel = p_nivel or (fecha = (now() at time zone 'America/Argentina/Buenos_Aires')::date
                              and now() < limite_citacion(fecha)));

  return json_build_object(
    'token', nuevo,
    'minutos', 15,
    'aprobado', 80,
    'preguntas', (select coalesce(json_agg(json_build_object(
        'id', id, 'tipo', tipo, 'texto', texto, 'opciones', opciones, 'filas', filas, 'columnas', columnas)
        order by random()), '[]'::json)
      from preguntas where marca = p_marca and nivel = p_nivel));
end;
$fn$;

revoke all on function public.citar_personas(text,text,date,jsonb) from public;
revoke all on function public.iniciar_examen(text,text,text,text,text,text,text) from public;
grant execute on function public.citar_personas(text,text,date,jsonb) to anon;
grant execute on function public.iniciar_examen(text,text,text,text,text,text,text) to anon;

commit;
