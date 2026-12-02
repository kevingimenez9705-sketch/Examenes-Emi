-- ============================================================
-- Plan de carrera: Capacitación habilita a quien decida (pedido del 02/12/2026)
--  · Una habilitación (examen_habilitaciones, la misma de la pantalla Habilitaciones
--    del Campus) da por cumplido el plan hasta ese nivel, aunque la persona no haya
--    completado los talleres, el manual o las evaluaciones.
--      Entrenador -> Nivel 1 · Encargado -> Niveles 1 y 2 · Gerente -> Niveles 1 a 3
--  · La persona aparece en Listos para citar: el examen se sigue rindiendo citado a sala.
--  · plan_habilitar: habilita o quita la habilitación desde la ficha de la persona.
-- Se puede volver a correr sin romper nada.
-- Correr completo en Supabase > SQL Editor.
-- (Sin signos pesos ni barras invertidas dentro de textos: el SQL Editor de Supabase los interpreta mal.)
-- ============================================================

begin;

drop function if exists public.plan_nivel(text,text);
create or replace function public.plan_nivel(p_marca text, p_dni text)
returns table (nivel int, aprobado_hasta int, nivel_puesto int, habilitado_hasta int)
language sql stable security definer set search_path = public as $fn$
  with np as (select case nivel_manual(p_marca, p_dni) when 'entrenador' then 2 when 'encargado' then 3
                                                       when 'gerente' then 4 else 1 end as n),
       ex as (select niveles_aprobados(p_marca, p_dni) as a),
       hb as (select coalesce(max(array_position(array['entrenador','encargado','gerente'], h.nivel)), 0) as n
                from examen_habilitaciones h where h.marca = p_marca and h.dni = p_dni)
  select greatest(np.n, hb.n,
           case when 'gerente' = any(ex.a) then 4 when 'encargado' = any(ex.a) then 3
                when 'entrenador' = any(ex.a) then 2 else 1 end),
         case np.n when 2 then 2 when 3 then 3 when 4 then 3 else 0 end,
         np.n,
         hb.n
    from np, ex, hb;
$fn$;

create or replace function public.plan_items_estado(p_marca text, p_dni text)
returns table (item text, nivel int, orden int, nombre text, tipo text, gate boolean, ok boolean, fecha date, fuente text)
language plpgsql stable security definer set search_path = public as $fn$
declare
  pn record;
  aprob text[];
  prog jsonb;
  crono_apr date;
  crono_ent date;
begin
  select * into pn from plan_nivel(p_marca, p_dni);
  aprob := niveles_aprobados(p_marca, p_dni);
  select m.progreso into prog from manual_perfiles m where m.marca = p_marca and m.dni = p_dni;
  select min(entrenamiento_objetivos_fecha(e.id)) into crono_apr
    from entrenamientos e where e.marca = p_marca and e.dni = p_dni;
  select min(entrenamiento_objetivos_fecha(e.id)) into crono_ent
    from entrenamientos e
   where e.marca = p_marca
     and (e.entrenador_dni = p_dni
          or exists (select 1 from entrenamiento_registros r where r.entrenamiento_id = e.id and r.por_dni = p_dni));
  return query
  select i.id, i.nivel::int, i.orden::int, i.nombre, i.tipo,
         (i.tipo = 'examen' and i.examen is not distinct from (array['entrenador','encargado','gerente'])[i.nivel]) as gate,
         coalesce(v.ok, false), case when v.ok then v.fecha end, case when v.ok then v.fuente end
    from plan_items i
    left join plan_checks c on c.marca = p_marca and c.dni = p_dni and c.item = i.id
    cross join lateral (
      select
        case
          when i.nivel <= pn.aprobado_hasta then true
          when i.tipo = 'examen' then i.examen = any(aprob)
                                      or array_position(array['entrenador','encargado','gerente'], i.examen) < pn.nivel_puesto
          when i.nivel <= pn.habilitado_hasta then true
          when i.tipo = 'manual' then coalesce((prog -> 'completo') ?& i.partes, false)
          when i.tipo = 'cronograma_aprendiz' then crono_apr is not null
          when i.tipo = 'cronograma_entrenador' then crono_ent is not null
          else c.item is not null
        end as ok,
        case
          when i.nivel <= pn.aprobado_hasta then null
          when i.tipo = 'examen' then (select min(r.creado at time zone 'America/Argentina/Buenos_Aires')::date
                                         from examen_resultados r
                                        where r.marca = p_marca and r.dni = p_dni and r.nivel = i.examen and r.condicion = 'Aprobado')
          when i.nivel <= pn.habilitado_hasta then (select min(h.creado at time zone 'America/Argentina/Buenos_Aires')::date
                                                      from examen_habilitaciones h where h.marca = p_marca and h.dni = p_dni)
          when i.tipo = 'manual' then (select max((prog -> 'completo' ->> k)::date) from unnest(i.partes) k
                                        where coalesce(prog -> 'completo' ->> k, '') ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$')
          when i.tipo = 'cronograma_aprendiz' then crono_apr
          when i.tipo = 'cronograma_entrenador' then crono_ent
          else c.fecha
        end as fecha,
        case
          when i.nivel <= pn.aprobado_hasta then 'puesto'
          when i.tipo = 'examen' and not i.examen = any(aprob) then 'puesto'
          when i.tipo = 'examen' then 'examen'
          when i.nivel <= pn.habilitado_hasta then 'habilitado'
          when i.tipo = 'manual' then 'manual'
          when i.tipo in ('cronograma_aprendiz','cronograma_entrenador') then 'cronograma'
          else c.fuente
        end as fuente
    ) v
   where i.activo
   order by i.nivel, i.orden;
end;
$fn$;

create or replace function public.plan_estado(p_marca text, p_dni text)
returns json language plpgsql stable security definer set search_path = public as $fn$
declare
  pn record;
  v_examen text;
  r json;
begin
  select * into pn from plan_nivel(p_marca, p_dni);
  v_examen := (array['entrenador','encargado','gerente'])[pn.nivel];
  with e as (select * from plan_items_estado(p_marca, p_dni)),
       req as (select * from e where e.nivel = pn.nivel and not e.gate)
  select json_build_object(
    'nivel', pn.nivel,
    'aprobado_hasta', pn.aprobado_hasta,
    'habilitado_hasta', pn.habilitado_hasta,
    'habilitado', pn.habilitado_hasta >= pn.nivel,
    'examen', v_examen,
    'sigue_plan', pn.aprobado_hasta < pn.nivel,
    'hechos', (select count(*) from req where req.ok),
    'total', (select count(*) from req),
    'completo', not exists (select 1 from req where not req.ok),
    'faltan', coalesce((select json_agg(req.nombre order by req.orden) from req where not req.ok), '[]'::json),
    'citado_hoy', citado_hoy(p_marca, p_dni),
    'referente_zonal', pn.nivel = 4 and not exists (select 1 from e where e.nivel = 4 and not e.ok),
    'items', (select json_agg(json_build_object('id', e.item, 'nivel', e.nivel, 'nombre', e.nombre, 'tipo', e.tipo,
                                                'gate', e.gate, 'ok', e.ok, 'fecha', e.fecha, 'fuente', e.fuente)
                              order by e.nivel, e.orden) from e))
    into r;
  return r;
end;
$fn$;

drop function if exists public.plan_local(text,text,text);
create or replace function public.plan_local(p_clave text, p_marca text, p_local text)
returns table (dni text, nivel int, aprobado_hasta int, hechos int, total int, completo boolean, citado boolean,
               referente boolean, habilitado boolean)
language plpgsql stable security definer set search_path = public as $fn$
#variable_conflict use_column
begin
  if not clave_valida(p_clave) then raise exception 'clave incorrecta'; end if;
  if p_marca not in ('sabores','hex') then return; end if;
  return query
    select p.dni, pn.nivel, pn.aprobado_hasta,
           (count(*) filter (where e.nivel = pn.nivel and not e.gate and e.ok))::int,
           (count(*) filter (where e.nivel = pn.nivel and not e.gate))::int,
           not bool_or(e.nivel = pn.nivel and not e.gate and not e.ok),
           citado_hoy(p.marca, p.dni),
           pn.nivel = 4 and not bool_or(e.nivel = 4 and not e.ok),
           pn.habilitado_hasta >= pn.nivel
      from personal p
      cross join lateral plan_nivel(p.marca, p.dni) pn
      cross join lateral plan_items_estado(p.marca, p.dni) e
     where p.marca = p_marca and p.local = p_local and p.activo
     group by p.dni, p.marca, pn.nivel, pn.aprobado_hasta, pn.habilitado_hasta;
end;
$fn$;

-- Listos para citar: también quienes habilitó Capacitación.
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
       and est.e ->> 'examen' is not null
       and not ((est.e ->> 'examen') = any(niveles_aprobados(p_marca, est.dni)))
       and not exists (select 1 from examen_citaciones c
                        where c.marca = p_marca and c.dni = est.dni and c.estado = 'citado'
                          and c.fecha >= (now() at time zone 'America/Argentina/Buenos_Aires')::date)
     order by r.local, r.apellido;
end;
$fn$;

-- Habilita (o quita la habilitación) para el examen de su nivel actual, sin completar el plan.
create or replace function public.plan_habilitar(p_clave text, p_marca text, p_dni text, p_ok boolean)
returns json language plpgsql security definer set search_path = public as $fn$
declare
  pn record;
  v_examen text;
  reg record;
begin
  if not clave_valida(p_clave) then raise exception 'clave incorrecta'; end if;
  if p_marca not in ('sabores','hex') or not persona_registrada(p_marca, p_dni) then raise exception 'datos invalidos'; end if;
  if p_ok then
    select * into pn from plan_nivel(p_marca, p_dni);
    v_examen := (array['entrenador','encargado','gerente'])[pn.nivel];
    if v_examen is null then raise exception 'sin examen para habilitar'; end if;
    select * into reg from perfil_registrado(p_marca, p_dni);
    insert into examen_habilitaciones (marca, dni, nivel, nombre, apellido, motivo)
    values (p_marca, p_dni, v_examen, left(btrim(reg.nombre), 80), left(btrim(reg.apellido), 80),
            'Habilitado desde el plan de carrera')
    on conflict (marca, dni, nivel) do nothing;
  else
    delete from examen_habilitaciones h
     where h.marca = p_marca and h.dni = p_dni
       and not (h.nivel = any(niveles_aprobados(p_marca, p_dni)));
  end if;
  return plan_persona(p_clave, p_marca, p_dni);
end;
$fn$;

revoke all on function public.plan_nivel(text,text) from public, anon, authenticated;
revoke all on function public.plan_items_estado(text,text) from public, anon, authenticated;
revoke all on function public.plan_estado(text,text) from public, anon, authenticated;
revoke all on function public.plan_local(text,text,text) from public;
revoke all on function public.plan_listos(text,text) from public;
revoke all on function public.plan_habilitar(text,text,text,boolean) from public;
grant execute on function public.plan_local(text,text,text) to anon;
grant execute on function public.plan_listos(text,text) to anon;
grant execute on function public.plan_habilitar(text,text,text,boolean) to anon;

commit;
