-- ============================================================
-- Habilitaciones: Capacitación habilita a quien quiera (pedido del 02/12/2026)
--  · Si el DNI todavía no está registrado (ni en el listado ni en el manual), se lo da
--    de alta en el momento como Ingresante con nombre, apellido y local (de la lista
--    de locales de la marca) y queda habilitado. Después puede entrar al manual y rendir.
--  · El nivel se acepta escrito de varias formas: Entrenador/a, Encargado (de turno),
--    Gerente, o 1, 2, 3.
--  · Cada rechazo vuelve con su motivo para mostrarlo en el Campus.
--  · Plan de carrera: con una habilitación (por ejemplo a Encargado), el Examen Nivel 1
--    de los niveles anteriores también se da por cumplido.
-- Se puede volver a correr sin romper nada.
-- Correr completo en Supabase > SQL Editor.
-- (Sin signos pesos ni barras invertidas dentro de textos: el SQL Editor de Supabase los interpreta mal.)
-- ============================================================

begin;

create or replace function public.nivel_desde_texto(p text)
returns text language sql immutable set search_path = public as $fn$
  select case
    when x in ('1','nivel 1','n1') or x like 'entren%' then 'entrenador'
    when x in ('2','nivel 2','n2') or x like 'encarg%' then 'encargado'
    when x in ('3','nivel 3','n3') or x like 'gerent%' or x like 'gte%' then 'gerente'
  end
  from (select lower(btrim(coalesce(p, ''))) as x) t;
$fn$;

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
    v_nombre := nullif(left(btrim(coalesce(p->>'nombre', '')), 80), '');
    v_apellido := nullif(left(btrim(coalesce(p->>'apellido', '')), 80), '');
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
      select * into reg from perfil_registrado(p_marca, v_dni);
      v_nombre := coalesce(v_nombre, left(btrim(reg.nombre), 80));
      v_apellido := coalesce(v_apellido, left(btrim(reg.apellido), 80));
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

-- Con una habilitación, los exámenes de los niveles anteriores también se dan por cumplidos.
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
                                      or i.nivel <= pn.habilitado_hasta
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
          when i.tipo = 'examen' and not i.examen = any(aprob)
               and array_position(array['entrenador','encargado','gerente'], i.examen) < pn.nivel_puesto then 'puesto'
          when i.tipo = 'examen' and not i.examen = any(aprob) then 'habilitado'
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

revoke all on function public.plan_items_estado(text,text) from public, anon, authenticated;
revoke all on function public.nivel_desde_texto(text) from public, anon, authenticated;
revoke all on function public.habilitar_personas(text,text,jsonb) from public;
grant execute on function public.habilitar_personas(text,text,jsonb) to anon;

commit;
