-- ============================================================
-- Habilitaciones en una marca para personas registradas en otra (pedido del 02/12/2026)
--  · Ejemplo: alguien del listado de Sabores habilitado por Capacitación en Extremas.
--    Antes no tenía perfil en Extremas: no aparecía en "Listos para citar", no se lo
--    podía citar sin local y el examen quedaba en "Esperando citación".
--  · Ahora la habilitación alcanza: rinde con su nombre del listado (o el cargado en la
--    habilitación) y aparece para citar. Si al habilitarlo se elige un local de la marca,
--    queda registrado en ese local.
--  · Sabores y Extremas solamente (Manía no pide registro).
-- Se puede volver a correr sin romper nada.
-- Correr completo en Supabase > SQL Editor.
-- (Sin signos pesos ni barras invertidas dentro de textos: el SQL Editor de Supabase los interpreta mal.)
-- ============================================================

begin;

create or replace function public.persona_registrada(p_marca text, p_dni text)
returns boolean
language sql stable security definer set search_path = public as $fn$
  select exists (select 1 from personal where dni = p_dni and activo)
      or exists (select 1 from manual_perfiles where marca = p_marca and dni = p_dni)
      or exists (select 1 from examen_habilitaciones h where h.marca = p_marca and h.dni = p_dni
                    and coalesce(btrim(h.nombre), '') <> '' and coalesce(btrim(h.apellido), '') <> '');
$fn$;

create or replace function public.perfil_registrado(p_marca text, p_dni text)
returns table (nombre text, apellido text, local text)
language sql stable security definer set search_path = public as $fn$
  select nombre, apellido, local from (
    select nombre, apellido, local, 1 as prio from personal where marca = p_marca and dni = p_dni and activo
    union all
    select nombre, apellido, local, 2 from manual_perfiles where marca = p_marca and dni = p_dni
    union all
    -- Habilitado en esta marca pero registrado en otra: rinde con su nombre, sin local de esta marca.
    select o.nombre, o.apellido, null::text, o.prio from (
      select nombre, apellido, 3 as prio from personal where dni = p_dni and activo
      union all
      select nombre, apellido, 4 from manual_perfiles where dni = p_dni
      union all
      select nombre, apellido, 5 from examen_habilitaciones
       where marca = p_marca and dni = p_dni
         and coalesce(btrim(nombre), '') <> '' and coalesce(btrim(apellido), '') <> ''
    ) o
    where p_marca in ('sabores','hex')
      and exists (select 1 from examen_habilitaciones h where h.marca = p_marca and h.dni = p_dni)
  ) t order by prio limit 1;
$fn$;

-- Al habilitar a alguien de otra marca con un local de esta marca, queda registrado en ese local.
create or replace function public.habilitar_personas(p_clave text, p_marca text, p_personas jsonb)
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
  altas int := 0;
  errores jsonb := '[]'::jsonb;
begin
  if not clave_valida(p_clave) then raise exception 'clave incorrecta'; end if;
  if p_marca not in ('sabores','hex','mania') or jsonb_typeof(p_personas) <> 'array' then
    raise exception 'datos inválidos';
  end if;
  for p in select * from jsonb_array_elements(p_personas) loop
    v_dni := regexp_replace(coalesce(p->>'dni', ''), '[^0-9]', '', 'g');
    v_nivel := nivel_desde_texto(p->>'nivel');
    v_nombre := nullif(left(btrim(coalesce(p->>'nombre', '')), 60), '');
    v_apellido := nullif(left(btrim(coalesce(p->>'apellido', '')), 60), '');
    v_local := null;
    select l.local into v_local from locales l
     where l.marca = p_marca and lower(l.local) = lower(btrim(coalesce(p->>'local', ''))) limit 1;
    if length(v_dni) not between 7 and 8 then
      errores := errores || jsonb_build_array(p || jsonb_build_object('motivo_rechazo', 'DNI inválido'));
      continue;
    end if;
    if v_nivel is null then
      errores := errores || jsonb_build_array(p || jsonb_build_object('motivo_rechazo', 'nivel inválido (Entrenador, Encargado o Gerente)'));
      continue;
    end if;
    -- Sin registro: se lo da de alta como Ingresante (hace falta nombre, apellido y local de la lista).
    if p_marca in ('sabores','hex') and not persona_registrada(p_marca, v_dni) then
      if v_nombre is null or v_apellido is null or v_local is null then
        errores := errores || jsonb_build_array(p || jsonb_build_object('motivo_rechazo',
          'no está registrado: para darlo de alta poné nombre, apellido y un local de la lista'));
        continue;
      end if;
      insert into personal (dni, marca, nombre, apellido, local, nivel, puesto, activo, fuente, actualizado)
      values (v_dni, p_marca, v_nombre, v_apellido, v_local, 'crew', 'Ingresante', true, 'Habilitación de Capacitación', now())
      on conflict (dni) do update
        set marca = excluded.marca, nombre = excluded.nombre, apellido = excluded.apellido, local = excluded.local,
            nivel = excluded.nivel, puesto = excluded.puesto, activo = true, fuente = excluded.fuente, actualizado = now()
        where personal.activo = false;
      altas := altas + 1;
    end if;
    if v_nombre is null or v_apellido is null then
      reg := null;
      select * into reg from perfil_registrado(p_marca, v_dni);
      if reg.nombre is null then
        select pe.nombre, pe.apellido, null::text as local into reg from personal pe where pe.dni = v_dni and pe.activo limit 1;
      end if;
      v_nombre := coalesce(v_nombre, left(btrim(reg.nombre), 60));
      v_apellido := coalesce(v_apellido, left(btrim(reg.apellido), 60));
    end if;
    -- Registrado en otra marca y con local elegido de esta marca: queda con perfil en esta marca.
    if p_marca in ('sabores','hex') and v_local is not null
       and coalesce(btrim(v_nombre), '') <> '' and coalesce(btrim(v_apellido), '') <> ''
       and not exists (select 1 from personal pe where pe.marca = p_marca and pe.dni = v_dni and pe.activo)
       and not exists (select 1 from manual_perfiles m where m.marca = p_marca and m.dni = v_dni) then
      insert into manual_perfiles (marca, dni, nombre, apellido, local, origen)
      values (p_marca, v_dni, v_nombre, v_apellido, v_local, 'campus')
      on conflict (marca, dni) do nothing;
    end if;
    insert into examen_habilitaciones (marca, dni, nivel, nombre, apellido, motivo)
    values (p_marca, v_dni, v_nivel, v_nombre, v_apellido, left(trim(p->>'motivo'), 200))
    on conflict (marca, dni, nivel) do update
      set nombre = coalesce(excluded.nombre, examen_habilitaciones.nombre),
          apellido = coalesce(excluded.apellido, examen_habilitaciones.apellido),
          motivo = coalesce(excluded.motivo, examen_habilitaciones.motivo);
    ok := ok + 1;
  end loop;
  return json_build_object('cargados', ok, 'altas', altas, 'rechazados', errores);
end;
$fn$;

-- Citar: con perfil sin local de esta marca se usa el local que se mande (si es de la lista).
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
      v_nombre := reg.nombre; v_apellido := reg.apellido;
      v_local := coalesce(nullif(btrim(reg.local), ''),
                          (select l.local from locales l where l.marca = p_marca and l.local = v_local));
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

-- Iniciar examen: con perfil sin local de esta marca, se usa el local elegido o el de la citación.
create or replace function public.iniciar_examen(p_marca text, p_dni text, p_nivel text, p_nombre text, p_apellido text, p_local text, p_correo text)
returns json language plpgsql security definer set search_path = public as $fn$
declare
  orden text[] := array['entrenador','encargado','gerente'];
  pos int := array_position(orden, p_nivel);
  aprob text[];
  tope int;
  t examen_intentos;
  nuevo uuid;
  reg record;
  pn record;
  v_faltan json;
  v_nombre text := p_nombre;
  v_apellido text := p_apellido;
  v_local text := btrim(p_local);
begin
  if length(coalesce(p_dni, '')) not between 7 and 8 or p_dni ~ '[^0-9]' or pos is null
     or p_marca not in ('sabores','hex','mania') then
    raise exception 'datos inválidos';
  end if;

  for t in select * from examen_intentos where marca = p_marca and dni = p_dni and not entregado loop
    perform cerrar_intento_abandonado(t);
  end loop;
  perform cerrar_ausencias();

  if p_marca in ('sabores','hex') and not persona_registrada(p_marca, p_dni) then
    return json_build_object('error', 'no registrado');
  end if;
  select * into reg from perfil_registrado(p_marca, p_dni);
  if reg.nombre is not null then
    v_nombre := reg.nombre; v_apellido := reg.apellido;
    v_local := coalesce(nullif(btrim(reg.local), ''),
                        (select l.local from locales l where l.marca = p_marca and l.local = v_local),
                        (select c.local from examen_citaciones c
                          where c.marca = p_marca and c.dni = p_dni and c.estado = 'citado' and c.local is not null
                          order by c.fecha desc limit 1));
  elsif not exists (select 1 from locales l where l.marca = p_marca and l.local = v_local) then
    return json_build_object('error', 'local invalido');
  end if;
  if coalesce(trim(v_nombre), '') = '' or coalesce(trim(v_apellido), '') = ''
     or (reg.nombre is null and coalesce(trim(v_local), '') = '') then
    raise exception 'datos inválidos';
  end if;
  if not exists (select 1 from preguntas where marca = p_marca and nivel = p_nivel) then
    return json_build_object('error', 'nivel no habilitado');
  end if;
  aprob := niveles_aprobados(p_marca, p_dni);
  select coalesce(max(array_position(orden, h)), 0) into tope from unnest(niveles_habilitados(p_marca, p_dni)) h;
  if p_nivel = any(aprob) then return json_build_object('error', 'nivel ya aprobado'); end if;
  if pos > 1 and not (orden[greatest(tope, 1):pos-1] <@ aprob) then
    return json_build_object('error', 'nivel no habilitado');
  end if;
  if exists (select 1 from examen_resultados where marca = p_marca and dni = p_dni and nivel = p_nivel
             and condicion is distinct from 'Aprobado' and creado > now() - interval '48 hours') then
    return json_build_object('error', 'debe esperar 48 hs para volver a rendir');
  end if;

  if p_marca in ('sabores','hex') then
    select * into pn from plan_nivel(p_marca, p_dni);
    if pn.aprobado_hasta < pos then
      select json_agg(e.nombre order by e.orden) into v_faltan
        from plan_items_estado(p_marca, p_dni) e where e.nivel = pos and not e.gate and not e.ok;
      if v_faltan is not null then
        return json_build_object('error', 'plan incompleto', 'faltan', v_faltan, 'nivel_plan', pos);
      end if;
      if not citado_hoy(p_marca, p_dni) then
        return json_build_object('error', 'sin citacion', 'nivel_plan', pos);
      end if;
    end if;
  end if;

  insert into examen_intentos (marca, dni, nivel, nombre, apellido, local, correo)
  values (p_marca, p_dni, p_nivel, left(trim(v_nombre), 80), left(trim(v_apellido), 80), left(trim(v_local), 80), left(trim(p_correo), 120))
  returning token into nuevo;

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

revoke all on function public.persona_registrada(text,text) from public, anon, authenticated;
revoke all on function public.perfil_registrado(text,text) from public, anon, authenticated;
revoke all on function public.habilitar_personas(text,text,jsonb) from public;
grant execute on function public.habilitar_personas(text,text,jsonb) to anon;
revoke all on function public.citar_personas(text,text,date,jsonb) from public;
grant execute on function public.citar_personas(text,text,date,jsonb) to anon;
revoke all on function public.iniciar_examen(text,text,text,text,text,text,text) from public;
grant execute on function public.iniciar_examen(text,text,text,text,text,text,text) to anon;

commit;
