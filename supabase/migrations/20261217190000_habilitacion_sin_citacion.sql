-- ============================================================
-- Habilitaciones: con habilitación de Capacitación se rinde sin citación (pedido del 17/12/2026)
--  · Antes: la persona habilitada quedaba "Esperando citación" y aparecía en Listos para citar.
--  · Ahora: si Capacitación la habilitó para ese nivel (o uno mayor), puede rendir el examen
--    sin estar citada a sala. Quien llega por el plan de carrera sin habilitación sigue
--    necesitando la citación.
--  · Los habilitados ya no aparecen en Listos para citar (no hace falta citarlos).
-- Se puede volver a correr sin romper nada.
-- Correr completo en Supabase > SQL Editor.
-- (Sin signos pesos ni barras invertidas dentro de textos: el SQL Editor de Supabase los interpreta mal.)
-- ============================================================

begin;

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
      -- Habilitado por Capacitación para este nivel (o uno mayor): rinde sin citación.
      if pn.habilitado_hasta < pos and not citado_hoy(p_marca, p_dni) then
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

-- Listos para citar: sin los habilitados por Capacitación (rinden sin citación).
create or replace function public.plan_listos(p_clave text, p_marca text)
returns table (dni text, nombre text, apellido text, local text, examen text)
language plpgsql stable security definer set search_path = public as $fn$
#variable_conflict use_column
begin
  if not clave_valida(p_clave) then raise exception 'clave incorrecta'; end if;
  if p_marca not in ('sabores','hex') then return; end if;
  return query
    with cand as (select c.dni from plan_checks c where c.marca = p_marca
                  union
                  select h.dni from examen_habilitaciones h where h.marca = p_marca),
         est as (select cand.dni, plan_estado(p_marca, cand.dni)::jsonb as e from cand)
    select est.dni, r.nombre, r.apellido, r.local, est.e ->> 'examen'
      from est
      cross join lateral perfil_registrado(p_marca, est.dni) r
     where (est.e ->> 'sigue_plan')::boolean and (est.e ->> 'completo')::boolean
       and not coalesce((est.e ->> 'habilitado')::boolean, false)
       and est.e ->> 'examen' is not null
       and not ((est.e ->> 'examen') = any(niveles_aprobados(p_marca, est.dni)))
       and not exists (select 1 from examen_citaciones c
                        where c.marca = p_marca and c.dni = est.dni and c.estado = 'citado'
                          and c.fecha >= (now() at time zone 'America/Argentina/Buenos_Aires')::date)
     order by r.local, r.apellido;
end;
$fn$;

revoke all on function public.iniciar_examen(text,text,text,text,text,text,text) from public;
grant execute on function public.iniciar_examen(text,text,text,text,text,text,text) to anon;
revoke all on function public.plan_listos(text,text) from public;
grant execute on function public.plan_listos(text,text) to anon;

commit;
