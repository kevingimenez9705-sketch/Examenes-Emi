-- ============================================================
-- Plan de carrera (pedido de Capacitación, 02/12/2026)
--  · 4 niveles: 1 Polivalente, 2 Entrenador, 3 Encargado de turno, 4 Gerente.
--    Los ítems de cada nivel son los del plan de carrera, más la parte del manual
--    que corresponde a ese nivel.
--  · De dónde sale cada check:
--      manual       el manual guarda qué partes completó (fichas leídas y actividades tildadas)
--      cronograma   Evaluación de puesto en el local = sus objetivos de la primera etapa
--                   completos en el cronograma del entrenador; Nivel 2 pide haber
--                   completado al menos un cronograma como entrenador
--      examen       examen online aprobado
--      taller       la persona se registra con DNI + código del día (o lo carga Capacitación)
--      evaluacion / capacitacion   lo tilda Capacitación en el Campus
--  · Entrenadores, encargados y gerentes actuales (por su puesto) quedan con todo
--    aprobado hasta su nivel (el gerente, hasta el 3: el 4 completo lo marca como
--    referente para Zonal). Polivalentes e ingresos nuevos hacen el plan.
--  · Examen: quien sigue el plan solo puede empezarlo con el nivel completo y
--    citado a sala ese día. El resto rinde como hasta ahora.
-- Se puede volver a correr sin romper nada.
-- Correr completo en Supabase > SQL Editor.
-- (Sin signos pesos ni barras invertidas dentro de textos: el SQL Editor de Supabase los interpreta mal.)
-- ============================================================

begin;

-- ---------- Ítems del plan ----------
create table if not exists public.plan_items (
  id text primary key,
  nivel smallint not null check (nivel between 1 and 4),
  orden smallint not null,
  nombre text not null,
  tipo text not null check (tipo in ('manual','cronograma_aprendiz','cronograma_entrenador','examen','taller','evaluacion','capacitacion')),
  examen text check (examen in ('entrenador','encargado','gerente')),
  partes text[],
  activo boolean not null default true
);
alter table public.plan_items enable row level security;
revoke all on public.plan_items from anon, authenticated;

insert into public.plan_items (id, nivel, orden, nombre, tipo, examen, partes) values
  ('n1_manual',           1, 1, 'Manual de Empleado completo',                    'manual', null, array['emp']),
  ('n1_onboarding',       1, 2, 'Onboarding',                                     'taller', null, null),
  ('n1_eval_local',       1, 3, 'Evaluación de puesto en el local',               'cronograma_aprendiz', null, null),
  ('n1_induccion',        1, 4, 'Inducción en la sala de capacitación',           'taller', null, null),
  ('n1_examen',           1, 5, 'Examen Nivel 1',                                 'examen', 'entrenador', null),
  ('n2_manual',           2, 1, 'Manuales de Empleado y Entrenador completos',    'manual', null, array['emp','ent']),
  ('n2_cronograma',       2, 2, 'Al menos un cronograma de aprendiz completo',    'cronograma_entrenador', null, null),
  ('n2_examen_n1',        2, 3, 'Examen Nivel 1',                                 'examen', 'entrenador', null),
  ('n2_comunicacion',     2, 4, 'Curso de comunicación',                          'taller', null, null),
  ('n2_manejo_turno',     2, 5, 'Curso de manejo de turno',                       'taller', null, null),
  ('n2_eval_puesto',      2, 6, 'Evaluación de puesto',                           'evaluacion', null, null),
  ('n2_examen',           2, 7, 'Examen Nivel 2',                                 'examen', 'encargado', null),
  ('n3_manual',           3, 1, 'Manual de Encargado completo',                   'manual', null, array['enc']),
  ('n3_examen_n2',        3, 2, 'Examen Nivel 2 aprobado',                        'examen', 'encargado', null),
  ('n3_sanciones',        3, 3, 'Sin sanciones en el último trimestre',           'capacitacion', null, null),
  ('n3_manejo_turno',     3, 4, 'Curso de manejo de turno',                       'taller', null, null),
  ('n3_liderazgo',        3, 5, 'Curso de liderazgo y comunicación',              'taller', null, null),
  ('n3_gestion_personal', 3, 6, 'Gestión de personal',                            'taller', null, null),
  ('n3_quejas',           3, 7, 'Manejo de quejas y situaciones difíciles',       'taller', null, null),
  ('n3_eval_competencia', 3, 8, 'Evaluación de puesto por competencia',           'evaluacion', null, null),
  ('n3_eval_turnos',      3, 9, 'Evaluación de puesto turno mañana y noche',      'evaluacion', null, null),
  ('n4_manual',           4, 1, 'Manual de Gerente completo',                     'manual', null, array['ger']),
  ('n4_examen_n3',        4, 2, 'Examen Nivel 3 aprobado',                        'examen', 'gerente', null),
  ('n4_sanciones',        4, 3, 'Sin sanciones en el último trimestre',           'capacitacion', null, null),
  ('n4_caja',             4, 4, 'Diferencias de caja',                            'capacitacion', null, null),
  ('n4_pedidos',          4, 5, 'Curso de realización de pedidos',                'taller', null, null),
  ('n4_rrhh',             4, 6, 'Curso de RRHH e inspecciones',                   'taller', null, null),
  ('n4_tiempo',           4, 7, 'Curso del manejo del tiempo',                    'taller', null, null),
  ('n4_examen',           4, 8, 'Examen Nivel 4',                                 'capacitacion', null, null),
  ('n4_eval_competencia', 4, 9, 'Evaluación de puesto por competencia',           'evaluacion', null, null)
on conflict (id) do update set nivel = excluded.nivel, orden = excluded.orden, nombre = excluded.nombre,
  tipo = excluded.tipo, examen = excluded.examen, partes = excluded.partes;

-- ---------- Checks cargados (talleres y lo que tilda Capacitación) ----------
create table if not exists public.plan_checks (
  marca text not null check (marca in ('sabores','hex')),
  dni text not null check (dni ~ '^[0-9]{7,8}$'),
  item text not null references public.plan_items(id),
  fecha date not null,
  fuente text not null check (fuente in ('taller','capacitacion')),
  sesion_id bigint,
  creado timestamptz not null default now(),
  primary key (marca, dni, item)
);
create index if not exists plan_checks_sesion_idx on public.plan_checks (sesion_id);
alter table public.plan_checks enable row level security;
revoke all on public.plan_checks from anon, authenticated;

-- ---------- Sesiones de taller con código del día ----------
create table if not exists public.taller_sesiones (
  id bigint generated always as identity primary key,
  item text not null references public.plan_items(id),
  marca text not null check (marca in ('sabores','hex')),
  fecha date not null,
  sala text check (sala is null or char_length(sala) <= 60),
  codigo text not null check (codigo ~ '^[A-Z0-9]{4,6}$'),
  cerrada boolean not null default false,
  creado timestamptz not null default now(),
  unique (codigo, fecha)
);
alter table public.taller_sesiones enable row level security;
revoke all on public.taller_sesiones from anon, authenticated;

-- ---------- Nivel de cada persona ----------
-- nivel: el más alto entre su puesto y los exámenes aprobados.
-- aprobado_hasta: entrenadores, encargados y gerentes actuales tienen todo aprobado hasta su nivel (gerente hasta el 3).
-- nivel_puesto: 1 a 4 según el puesto (sus exámenes anteriores se dan por aprobados).
drop function if exists public.plan_nivel(text,text);
create or replace function public.plan_nivel(p_marca text, p_dni text)
returns table (nivel int, aprobado_hasta int, nivel_puesto int)
language sql stable security definer set search_path = public as $fn$
  with np as (select case nivel_manual(p_marca, p_dni) when 'entrenador' then 2 when 'encargado' then 3
                                                       when 'gerente' then 4 else 1 end as n),
       ex as (select niveles_aprobados(p_marca, p_dni) as a)
  select greatest(np.n,
           case when 'gerente' = any(ex.a) then 4 when 'encargado' = any(ex.a) then 3
                when 'entrenador' = any(ex.a) then 2 else 1 end),
         case np.n when 2 then 2 when 3 then 3 when 4 then 3 else 0 end,
         np.n
    from np, ex;
$fn$;

-- Fecha en que un cronograma de primera etapa tiene sus 6 objetivos tildados (null si no).
create or replace function public.entrenamiento_objetivos_fecha(p_id bigint)
returns date language sql stable security definer set search_path = public as $fn$
  select case when count(*) filter (where x.valor = 'si') = 6
              then (max(x.creado) at time zone 'America/Argentina/Buenos_Aires')::date end
    from (select distinct on (r.item) r.item, r.valor, r.creado
            from entrenamiento_registros r
           where r.entrenamiento_id = p_id
             and r.item in ('u.obj.local','u.obj.vestimenta','u.obj.seguridad','u.obj.equipos','u.obj.productos','u.obj.pedidos')
           order by r.item, r.id desc) x;
$fn$;

-- Estado de cada ítem para una persona. gate = el examen que cierra su nivel.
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
          when i.tipo = 'manual' then 'manual'
          when i.tipo in ('cronograma_aprendiz','cronograma_entrenador') then 'cronograma'
          else c.fuente
        end as fuente
    ) v
   where i.activo
   order by i.nivel, i.orden;
end;
$fn$;

-- ¿Está citado a sala hoy (antes del cierre de las 20 hs)?
create or replace function public.citado_hoy(p_marca text, p_dni text)
returns boolean language sql stable security definer set search_path = public as $fn$
  select exists (select 1 from examen_citaciones c
                  where c.marca = p_marca and c.dni = p_dni and c.estado = 'citado'
                    and c.fecha = (now() at time zone 'America/Argentina/Buenos_Aires')::date
                    and now() < limite_citacion(c.fecha));
$fn$;

-- Resumen del plan de una persona.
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

-- ---------- Para la persona (manual y examen, con su DNI) ----------
create or replace function public.plan_mio(p_marca text, p_dni text)
returns json language plpgsql stable security definer set search_path = public as $fn$
declare
  v_dni text := regexp_replace(coalesce(p_dni, ''), '[^0-9]', '', 'g');
begin
  if p_marca not in ('sabores','hex') or v_dni !~ '^[0-9]{7,8}$' then raise exception 'datos invalidos'; end if;
  if not persona_registrada(p_marca, v_dni) then return null; end if;
  return plan_estado(p_marca, v_dni);
end;
$fn$;

-- Ítems que son talleres (para elegir al abrir una sesión).
create or replace function public.plan_talleres()
returns json language sql stable security definer set search_path = public as $fn$
  select coalesce(json_agg(json_build_object('id', id, 'nivel', nivel, 'nombre', nombre) order by nivel, orden), '[]'::json)
    from plan_items where activo and tipo = 'taller';
$fn$;

-- Registro de asistencia con el código del día.
create or replace function public.taller_registrar(p_codigo text, p_dni text)
returns json language plpgsql security definer set search_path = public as $fn$
declare
  v_dni text := regexp_replace(coalesce(p_dni, ''), '[^0-9]', '', 'g');
  v_cod text := upper(regexp_replace(coalesce(p_codigo, ''), '[^A-Za-z0-9]', '', 'g'));
  hoy date := (now() at time zone 'America/Argentina/Buenos_Aires')::date;
  s taller_sesiones;
  v_taller text;
  reg record;
begin
  if v_dni !~ '^[0-9]{7,8}$' then raise exception 'dni invalido'; end if;
  select * into s from taller_sesiones where codigo = v_cod and fecha = hoy and not cerrada;
  if s.id is null then return json_build_object('error', 'codigo invalido'); end if;
  if not persona_registrada(s.marca, v_dni) then return json_build_object('error', 'no registrado'); end if;
  select nombre into v_taller from plan_items where id = s.item;
  select * into reg from perfil_registrado(s.marca, v_dni);
  if exists (select 1 from plan_checks where marca = s.marca and dni = v_dni and item = s.item) then
    return json_build_object('ok', true, 'ya', true, 'taller', v_taller, 'nombre', split_part(btrim(reg.nombre), ' ', 1));
  end if;
  insert into plan_checks (marca, dni, item, fecha, fuente, sesion_id)
  values (s.marca, v_dni, s.item, hoy, 'taller', s.id);
  return json_build_object('ok', true, 'ya', false, 'taller', v_taller, 'nombre', split_part(btrim(reg.nombre), ' ', 1));
end;
$fn$;

-- ---------- Para el Campus (con la clave de Capacitación) ----------
create or replace function public.plan_local(p_clave text, p_marca text, p_local text)
returns table (dni text, nivel int, aprobado_hasta int, hechos int, total int, completo boolean, citado boolean, referente boolean)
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
           pn.nivel = 4 and not bool_or(e.nivel = 4 and not e.ok)
      from personal p
      cross join lateral plan_nivel(p.marca, p.dni) pn
      cross join lateral plan_items_estado(p.marca, p.dni) e
     where p.marca = p_marca and p.local = p_local and p.activo
     group by p.dni, p.marca, pn.nivel, pn.aprobado_hasta;
end;
$fn$;

create or replace function public.plan_persona(p_clave text, p_marca text, p_dni text)
returns json language plpgsql stable security definer set search_path = public as $fn$
declare
  reg record;
begin
  if not clave_valida(p_clave) then raise exception 'clave incorrecta'; end if;
  if p_marca not in ('sabores','hex') or not persona_registrada(p_marca, p_dni) then return null; end if;
  select * into reg from perfil_registrado(p_marca, p_dni);
  return (plan_estado(p_marca, p_dni)::jsonb
          || jsonb_build_object('dni', p_dni, 'nombre', reg.nombre, 'apellido', reg.apellido, 'local', reg.local))::json;
end;
$fn$;

-- Capacitación tilda o destilda talleres, evaluaciones y lo que no se completa solo.
create or replace function public.plan_marcar(p_clave text, p_marca text, p_dni text, p_item text, p_ok boolean)
returns json language plpgsql security definer set search_path = public as $fn$
declare
  v_tipo text;
begin
  if not clave_valida(p_clave) then raise exception 'clave incorrecta'; end if;
  if p_marca not in ('sabores','hex') or not persona_registrada(p_marca, p_dni) then raise exception 'datos invalidos'; end if;
  select tipo into v_tipo from plan_items where id = p_item and activo;
  if v_tipo is null or v_tipo not in ('taller','evaluacion','capacitacion') then raise exception 'item invalido'; end if;
  if p_ok then
    insert into plan_checks (marca, dni, item, fecha, fuente)
    values (p_marca, p_dni, p_item, (now() at time zone 'America/Argentina/Buenos_Aires')::date, 'capacitacion')
    on conflict (marca, dni, item) do nothing;
  else
    delete from plan_checks where marca = p_marca and dni = p_dni and item = p_item;
  end if;
  return plan_persona(p_clave, p_marca, p_dni);
end;
$fn$;

-- Quienes completaron su nivel y esperan que los citen a sala.
create or replace function public.plan_listos(p_clave text, p_marca text)
returns table (dni text, nombre text, apellido text, local text, examen text)
language plpgsql stable security definer set search_path = public as $fn$
#variable_conflict use_column
begin
  if not clave_valida(p_clave) then raise exception 'clave incorrecta'; end if;
  if p_marca not in ('sabores','hex') then return; end if;
  return query
    with cand as (select distinct c.dni from plan_checks c where c.marca = p_marca),
         est as (select cand.dni, plan_estado(p_marca, cand.dni)::jsonb as e from cand)
    select est.dni, r.nombre, r.apellido, r.local, est.e ->> 'examen'
      from est
      cross join lateral perfil_registrado(p_marca, est.dni) r
     where (est.e ->> 'sigue_plan')::boolean and (est.e ->> 'completo')::boolean
       and est.e ->> 'examen' is not null
       and not exists (select 1 from examen_citaciones c
                        where c.marca = p_marca and c.dni = est.dni and c.estado = 'citado'
                          and c.fecha >= (now() at time zone 'America/Argentina/Buenos_Aires')::date)
     order by r.local, r.apellido;
end;
$fn$;

create or replace function public.taller_abrir(p_clave text, p_marca text, p_item text, p_sala text)
returns json language plpgsql security definer set search_path = public as $fn$
declare
  hoy date := (now() at time zone 'America/Argentina/Buenos_Aires')::date;
  alfabeto text := 'ACDEFHJKMNPRTUVWXY3479';
  v_cod text;
  k int;
  v_id bigint;
begin
  if not clave_valida(p_clave) then raise exception 'clave incorrecta'; end if;
  if p_marca not in ('sabores','hex') then raise exception 'datos invalidos'; end if;
  if not exists (select 1 from plan_items where id = p_item and tipo = 'taller' and activo) then raise exception 'item invalido'; end if;
  loop
    v_cod := '';
    for k in 1..4 loop
      v_cod := v_cod || substr(alfabeto, 1 + floor(random() * length(alfabeto))::int, 1);
    end loop;
    exit when not exists (select 1 from taller_sesiones where codigo = v_cod and fecha = hoy);
  end loop;
  insert into taller_sesiones (item, marca, fecha, sala, codigo)
  values (p_item, p_marca, hoy, nullif(left(btrim(coalesce(p_sala, '')), 60), ''), v_cod)
  returning id into v_id;
  return (select json_build_object('id', s.id, 'codigo', s.codigo, 'fecha', s.fecha, 'sala', s.sala, 'marca', s.marca,
                                   'item', s.item, 'taller', i.nombre, 'asistentes', 0, 'cerrada', s.cerrada)
            from taller_sesiones s join plan_items i on i.id = s.item where s.id = v_id);
end;
$fn$;

create or replace function public.taller_sesiones_recientes(p_clave text)
returns json language plpgsql stable security definer set search_path = public as $fn$
begin
  if not clave_valida(p_clave) then raise exception 'clave incorrecta'; end if;
  return coalesce((
    select json_agg(json_build_object('id', s.id, 'codigo', s.codigo, 'fecha', s.fecha, 'sala', s.sala, 'marca', s.marca,
                                      'item', s.item, 'taller', i.nombre, 'cerrada', s.cerrada,
                                      'vigente', not s.cerrada and s.fecha = (now() at time zone 'America/Argentina/Buenos_Aires')::date,
                                      'asistentes', (select count(*) from plan_checks c where c.sesion_id = s.id))
                    order by s.fecha desc, s.id desc)
      from taller_sesiones s join plan_items i on i.id = s.item
     where s.fecha >= (now() at time zone 'America/Argentina/Buenos_Aires')::date - 14), '[]'::json);
end;
$fn$;

create or replace function public.taller_asistentes(p_clave text, p_id bigint)
returns json language plpgsql stable security definer set search_path = public as $fn$
begin
  if not clave_valida(p_clave) then raise exception 'clave incorrecta'; end if;
  return coalesce((
    select json_agg(json_build_object('dni', c.dni, 'nombre', r.nombre, 'apellido', r.apellido, 'local', r.local, 'hora', c.creado)
                    order by c.creado)
      from plan_checks c
      join taller_sesiones s on s.id = c.sesion_id
      cross join lateral perfil_registrado(s.marca, c.dni) r
     where c.sesion_id = p_id), '[]'::json);
end;
$fn$;

create or replace function public.taller_cerrar(p_clave text, p_id bigint)
returns void language plpgsql security definer set search_path = public as $fn$
begin
  if not clave_valida(p_clave) then raise exception 'clave incorrecta'; end if;
  update taller_sesiones set cerrada = true where id = p_id;
end;
$fn$;

-- ---------- Examen: quien sigue el plan rinde con el nivel completo y citado ----------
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

  -- Intentos que quedaron abiertos (página cerrada o recargada) cuentan como desaprobados.
  for t in select * from examen_intentos where marca = p_marca and dni = p_dni and not entregado loop
    perform cerrar_intento_abandonado(t);
  end loop;
  -- Citaciones vencidas sin presentarse cuentan como desaprobadas.
  perform cerrar_ausencias();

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
  select coalesce(max(array_position(orden, h)), 0) into tope from unnest(niveles_habilitados(p_marca, p_dni)) h;
  if p_nivel = any(aprob) then return json_build_object('error', 'nivel ya aprobado'); end if;
  if pos > 1 and not (orden[greatest(tope, 1):pos-1] <@ aprob) then
    return json_build_object('error', 'nivel no habilitado');
  end if;
  if exists (select 1 from examen_resultados where marca = p_marca and dni = p_dni and nivel = p_nivel
             and condicion is distinct from 'Aprobado' and creado > now() - interval '48 hours') then
    return json_build_object('error', 'debe esperar 48 hs para volver a rendir');
  end if;

  -- Plan de carrera: el examen de cada nivel pide ese nivel completo y estar citado a sala hoy.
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

-- estado_dni suma el plan, para avisar antes de elegir el examen.
create or replace function public.estado_dni(p_marca text, p_dni text)
returns json language sql stable security definer set search_path = public as $fn$
  select json_build_object(
    'aprobados', niveles_aprobados(p_marca, p_dni),
    'habilitados', niveles_habilitados(p_marca, p_dni),
    'desaprobados', coalesce((
      select json_object_agg(nivel, ultimo) from (
        select nivel, max(creado) as ultimo from examen_resultados
        where marca = p_marca and dni = p_dni and condicion is distinct from 'Aprobado'
        group by nivel) t), '{}'::json),
    'requiere_registro', p_marca in ('sabores','hex'),
    'registrado', persona_registrada(p_marca, p_dni),
    'perfil', (select json_build_object('nombre', split_part(btrim(r.nombre), ' ', 1), 'local', r.local)
                 from perfil_registrado(p_marca, p_dni) r),
    'plan', case when p_marca in ('sabores','hex') and persona_registrada(p_marca, p_dni)
                 then plan_estado(p_marca, p_dni) end);
$fn$;

revoke all on function public.plan_nivel(text,text) from public, anon, authenticated;
revoke all on function public.entrenamiento_objetivos_fecha(bigint) from public, anon, authenticated;
revoke all on function public.plan_items_estado(text,text) from public, anon, authenticated;
revoke all on function public.citado_hoy(text,text) from public, anon, authenticated;
revoke all on function public.plan_estado(text,text) from public, anon, authenticated;
revoke all on function public.plan_mio(text,text) from public;
revoke all on function public.plan_talleres() from public;
revoke all on function public.taller_registrar(text,text) from public;
revoke all on function public.plan_local(text,text,text) from public;
revoke all on function public.plan_persona(text,text,text) from public;
revoke all on function public.plan_marcar(text,text,text,text,boolean) from public;
revoke all on function public.plan_listos(text,text) from public;
revoke all on function public.taller_abrir(text,text,text,text) from public;
revoke all on function public.taller_sesiones_recientes(text) from public;
revoke all on function public.taller_asistentes(text,bigint) from public;
revoke all on function public.taller_cerrar(text,bigint) from public;
revoke all on function public.iniciar_examen(text,text,text,text,text,text,text) from public;
revoke all on function public.estado_dni(text,text) from public;
grant execute on function public.plan_mio(text,text) to anon, authenticated;
grant execute on function public.plan_talleres() to anon, authenticated;
grant execute on function public.taller_registrar(text,text) to anon, authenticated;
grant execute on function public.plan_local(text,text,text) to anon;
grant execute on function public.plan_persona(text,text,text) to anon;
grant execute on function public.plan_marcar(text,text,text,text,boolean) to anon;
grant execute on function public.plan_listos(text,text) to anon;
grant execute on function public.taller_abrir(text,text,text,text) to anon;
grant execute on function public.taller_sesiones_recientes(text) to anon;
grant execute on function public.taller_asistentes(text,bigint) to anon;
grant execute on function public.taller_cerrar(text,bigint) to anon;
grant execute on function public.iniciar_examen(text,text,text,text,text,text,text) to anon;
grant execute on function public.estado_dni(text,text) to anon;

commit;
