-- ============================================================
-- Cronograma de entrenamiento - Primera etapa (sección Entrenador de los manuales)
--  · entrenamientos: un cronograma por aprendiz (marca + DNI + etapa) con el
--    encabezado del PDF: aprendiz, entrenador, posición, duración, inicio, fin y local.
--  · entrenamiento_registros: cada tilde, cruz, observación o cambio del encabezado
--    es una fila nueva. Nada se pisa ni se borra (un trigger lo impide): el estado
--    de cada punto es su último registro y el historial queda completo.
--      u.*      puntos del cronograma que se tildan una vez (con la fecha del día)
--      d.*      puntos del registro diario (calendario: uno por día)
--      ficha.*  cambios del encabezado (posición, duración, inicio, fin)
--  · Solo entrena quien tiene el puesto de Entrenador, Encargado o Gerente en el
--    listado, o aprobó algún examen (lo mismo que abre la parte de Encargado del manual).
--  · El aprendiz tiene que estar registrado (listado de RR.HH. o perfil del manual).
-- Se puede volver a correr sin romper nada.
-- Correr completo en Supabase > SQL Editor.
-- (Sin signos pesos ni barras invertidas dentro de textos: el SQL Editor de Supabase los interpreta mal.)
-- ============================================================

begin;

create table if not exists public.entrenamientos (
  id bigint generated always as identity primary key,
  marca text not null check (marca in ('sabores','hex')),
  etapa smallint not null default 1 check (etapa between 1 and 9),
  dni text not null check (dni ~ '^[0-9]{7,8}$'),
  nombre text not null check (char_length(btrim(nombre)) between 1 and 80),
  apellido text not null check (char_length(btrim(apellido)) between 1 and 80),
  local text,
  entrenador_dni text not null check (entrenador_dni ~ '^[0-9]{7,8}$'),
  entrenador text not null,
  posicion text check (posicion is null or char_length(posicion) <= 60),
  duracion text check (duracion is null or char_length(duracion) <= 60),
  fecha_inicio date,
  fecha_fin date,
  creado timestamptz not null default now(),
  actualizado timestamptz not null default now(),
  unique (marca, dni, etapa)
);
create index if not exists entrenamientos_local_idx on public.entrenamientos (marca, local);
create index if not exists entrenamientos_entrenador_idx on public.entrenamientos (marca, entrenador_dni);
alter table public.entrenamientos enable row level security;
revoke all on public.entrenamientos from anon, authenticated;

create table if not exists public.entrenamiento_registros (
  id bigint generated always as identity primary key,
  entrenamiento_id bigint not null references public.entrenamientos(id),
  fecha date not null,
  item text not null check (item ~ '^(u|d|ficha)[.][a-z0-9_.-]{1,70}$'),
  valor text check (valor in ('si','no')),
  nota text check (nota is null or char_length(nota) <= 1000),
  por_dni text not null,
  por text not null,
  creado timestamptz not null default now()
);
create index if not exists entrenamiento_registros_idx on public.entrenamiento_registros (entrenamiento_id, id);
create index if not exists entrenamiento_registros_por_idx on public.entrenamiento_registros (por_dni);
alter table public.entrenamiento_registros enable row level security;
revoke all on public.entrenamiento_registros from anon, authenticated;

-- El historial no se modifica ni se borra.
create or replace function public.entrenamiento_registros_inmutable()
returns trigger language plpgsql as $fn$
begin
  raise exception 'el historial del cronograma no se modifica ni se borra';
end;
$fn$;
drop trigger if exists entrenamiento_registros_inmutable on public.entrenamiento_registros;
create trigger entrenamiento_registros_inmutable before update or delete on public.entrenamiento_registros
  for each row execute function public.entrenamiento_registros_inmutable();
drop trigger if exists entrenamiento_registros_sin_truncate on public.entrenamiento_registros;
create trigger entrenamiento_registros_sin_truncate before truncate on public.entrenamiento_registros
  for each statement execute function public.entrenamiento_registros_inmutable();

-- ---------- Ayudas internas ----------
create or replace function public.es_entrenador(p_marca text, p_dni text)
returns boolean language sql stable security definer set search_path = public as $fn$
  select exists (select 1 from personal p where p.marca = p_marca and p.dni = p_dni and p.activo
                   and p.nivel in ('entrenador','encargado','gerente'))
      or niveles_aprobados(p_marca, p_dni) && array['entrenador','encargado','gerente'];
$fn$;

-- Nombre corto de quien registra: Nombre + inicial del apellido.
create or replace function public.entrenamiento_firma(p_marca text, p_dni text)
returns text language sql stable security definer set search_path = public as $fn$
  select coalesce((select left(btrim(r.nombre), 60) || coalesce(' ' || nullif(left(btrim(r.apellido), 1), '-') || '.', '')
                     from perfil_registrado(p_marca, p_dni) r where r.nombre is not null), 'Entrenador');
$fn$;

-- Lo ve quien lo abrió, el resto de los entrenadores del local y quien ya registró algo en él.
create or replace function public.entrenamiento_visible(p_marca text, p_dni text, p_id bigint)
returns boolean language sql stable security definer set search_path = public as $fn$
  select exists (
    select 1 from entrenamientos e
     where e.id = p_id and e.marca = p_marca
       and (e.entrenador_dni = p_dni
            or e.local = (select r.local from perfil_registrado(p_marca, p_dni) r)
            or exists (select 1 from entrenamiento_registros x where x.entrenamiento_id = e.id and x.por_dni = p_dni)));
$fn$;

create or replace function public.entrenamiento_detalle(p_id bigint)
returns json language sql stable security definer set search_path = public as $fn$
  select json_build_object(
    'ficha', json_build_object(
        'id', e.id, 'nombre', e.nombre, 'apellido', e.apellido, 'dni', '***' || right(e.dni, 3),
        'local', e.local, 'entrenador', e.entrenador, 'posicion', e.posicion, 'duracion', e.duracion,
        'inicio', e.fecha_inicio, 'fin', e.fecha_fin, 'creado', e.creado),
    'registros', coalesce((
        select json_agg(json_build_object('id', r.id, 'f', r.fecha, 'i', r.item, 'v', r.valor, 'n', r.nota, 'p', r.por, 't', r.creado) order by r.id)
          from entrenamiento_registros r where r.entrenamiento_id = e.id), '[]'::json))
    from entrenamientos e where e.id = p_id;
$fn$;

-- ---------- Para el manual (sección Entrenador) ----------

-- Aprendices del entrenador y de su local, con el avance.
create or replace function public.entrenamiento_lista(p_marca text, p_dni text)
returns json language plpgsql stable security definer set search_path = public as $fn$
declare
  v_dni text := regexp_replace(coalesce(p_dni, ''), '[^0-9]', '', 'g');
  v_local text;
begin
  if p_marca not in ('sabores','hex') or v_dni !~ '^[0-9]{7,8}$' then raise exception 'datos invalidos'; end if;
  if not es_entrenador(p_marca, v_dni) then raise exception 'sin permiso de entrenador'; end if;
  select r.local into v_local from perfil_registrado(p_marca, v_dni) r;
  return coalesce((
    select json_agg(x order by x.ultimo desc)
      from (
        select e.id, e.nombre, e.apellido, e.local, e.entrenador, e.posicion,
               e.fecha_inicio as inicio, e.fecha_fin as fin, (e.entrenador_dni = v_dni) as mio,
               (select count(*) from (
                  select distinct on (r.item) r.valor from entrenamiento_registros r
                   where r.entrenamiento_id = e.id and r.item like 'u.%' order by r.item, r.id desc) u
                 where u.valor = 'si') as hechos,
               (select count(distinct r.fecha) from entrenamiento_registros r
                 where r.entrenamiento_id = e.id and r.item like 'd.%') as dias,
               greatest(e.actualizado, (select max(r.creado) from entrenamiento_registros r where r.entrenamiento_id = e.id)) as ultimo
          from entrenamientos e
         where e.marca = p_marca
           and (e.entrenador_dni = v_dni
                or (v_local is not null and e.local = v_local)
                or exists (select 1 from entrenamiento_registros r where r.entrenamiento_id = e.id and r.por_dni = v_dni))
         order by ultimo desc
         limit 300) x), '[]'::json);
end;
$fn$;

-- Abre el cronograma de un aprendiz por su DNI (lo crea si no existe).
create or replace function public.entrenamiento_abrir(p_marca text, p_dni text, p_aprendiz text)
returns json language plpgsql security definer set search_path = public as $fn$
declare
  v_dni text := regexp_replace(coalesce(p_dni, ''), '[^0-9]', '', 'g');
  v_apr text := regexp_replace(coalesce(p_aprendiz, ''), '[^0-9]', '', 'g');
  reg record;
  yo record;
  v_id bigint;
begin
  if p_marca not in ('sabores','hex') or v_dni !~ '^[0-9]{7,8}$' then raise exception 'datos invalidos'; end if;
  if v_apr !~ '^[0-9]{7,8}$' then raise exception 'dni del aprendiz invalido'; end if;
  if not es_entrenador(p_marca, v_dni) then raise exception 'sin permiso de entrenador'; end if;
  if v_apr = v_dni then raise exception 'no podes ser tu propio aprendiz'; end if;

  select id into v_id from entrenamientos where marca = p_marca and dni = v_apr and etapa = 1;
  if v_id is null then
    select * into reg from perfil_registrado(p_marca, v_apr);
    if reg.nombre is null then raise exception 'aprendiz no registrado'; end if;
    select * into yo from perfil_registrado(p_marca, v_dni);
    insert into entrenamientos (marca, dni, nombre, apellido, local, entrenador_dni, entrenador, fecha_inicio)
    values (p_marca, v_apr, left(btrim(reg.nombre), 80), left(coalesce(nullif(btrim(reg.apellido), ''), '-'), 80),
            nullif(left(btrim(coalesce(reg.local, '')), 80), ''), v_dni,
            coalesce(nullif(btrim(coalesce(yo.nombre, '') || ' ' || coalesce(yo.apellido, '')), ''), 'Entrenador'),
            (now() at time zone 'America/Argentina/Buenos_Aires')::date)
    on conflict (marca, dni, etapa) do nothing
    returning id into v_id;
    if v_id is null then
      select id into v_id from entrenamientos where marca = p_marca and dni = v_apr and etapa = 1;
    end if;
  end if;
  return entrenamiento_detalle(v_id);
end;
$fn$;

create or replace function public.entrenamiento_ver(p_marca text, p_dni text, p_id bigint)
returns json language plpgsql stable security definer set search_path = public as $fn$
declare
  v_dni text := regexp_replace(coalesce(p_dni, ''), '[^0-9]', '', 'g');
begin
  if p_marca not in ('sabores','hex') or v_dni !~ '^[0-9]{7,8}$' then raise exception 'datos invalidos'; end if;
  if not es_entrenador(p_marca, v_dni) then raise exception 'sin permiso de entrenador'; end if;
  if not entrenamiento_visible(p_marca, v_dni, p_id) then raise exception 'sin acceso a este cronograma'; end if;
  return entrenamiento_detalle(p_id);
end;
$fn$;

-- Agrega registros (nunca pisa): p_items = [{"i": item, "v": "si"|"no"|null, "n": nota}, ...]
create or replace function public.entrenamiento_registrar(p_marca text, p_dni text, p_id bigint, p_fecha date, p_items jsonb)
returns json language plpgsql security definer set search_path = public as $fn$
declare
  v_dni text := regexp_replace(coalesce(p_dni, ''), '[^0-9]', '', 'g');
  hoy date := (now() at time zone 'America/Argentina/Buenos_Aires')::date;
  it jsonb;
  v_item text;
  v_valor text;
  v_nota text;
  v_fecha date;
  v_por text;
  nuevos bigint[] := '{}';
  v_rid bigint;
begin
  if p_marca not in ('sabores','hex') or v_dni !~ '^[0-9]{7,8}$' then raise exception 'datos invalidos'; end if;
  if not es_entrenador(p_marca, v_dni) then raise exception 'sin permiso de entrenador'; end if;
  if not entrenamiento_visible(p_marca, v_dni, p_id) then raise exception 'sin acceso a este cronograma'; end if;
  if p_fecha is null or p_fecha > hoy or p_fecha < hoy - 400 then raise exception 'fecha invalida'; end if;
  if jsonb_typeof(p_items) is distinct from 'array' or jsonb_array_length(p_items) not between 1 and 300 then
    raise exception 'datos invalidos';
  end if;
  v_por := entrenamiento_firma(p_marca, v_dni);

  for it in select * from jsonb_array_elements(p_items) loop
    v_item := lower(coalesce(it->>'i', ''));
    v_valor := nullif(it->>'v', '');
    v_nota := nullif(left(btrim(coalesce(it->>'n', '')), 1000), '');
    if v_item !~ '^(u|d|ficha)[.][a-z0-9_.-]{1,70}$' or (v_valor is not null and v_valor not in ('si','no')) then
      raise exception 'item invalido';
    end if;
    if v_item like 'ficha.%' then
      v_valor := null;
      if v_item = 'ficha.posicion' then
        update entrenamientos set posicion = left(v_nota, 60) where id = p_id;
      elsif v_item = 'ficha.duracion' then
        update entrenamientos set duracion = left(v_nota, 60) where id = p_id;
      elsif v_item in ('ficha.inicio', 'ficha.fin') then
        begin
          v_fecha := v_nota::date;
        exception when others then
          raise exception 'fecha invalida';
        end;
        if v_item = 'ficha.inicio' then
          update entrenamientos set fecha_inicio = v_fecha where id = p_id;
        else
          update entrenamientos set fecha_fin = v_fecha where id = p_id;
        end if;
      else
        raise exception 'item invalido';
      end if;
    end if;
    insert into entrenamiento_registros (entrenamiento_id, fecha, item, valor, nota, por_dni, por)
    values (p_id, case when v_item like 'ficha.%' then hoy else p_fecha end, v_item, v_valor, v_nota, v_dni, v_por)
    returning id into v_rid;
    nuevos := array_append(nuevos, v_rid);
  end loop;

  update entrenamientos set actualizado = now() where id = p_id;
  return (select json_agg(json_build_object('id', r.id, 'f', r.fecha, 'i', r.item, 'v', r.valor, 'n', r.nota, 'p', r.por, 't', r.creado) order by r.id)
            from entrenamiento_registros r where r.id = any(nuevos));
end;
$fn$;

revoke all on function public.entrenamiento_registros_inmutable() from public, anon, authenticated;
revoke all on function public.es_entrenador(text,text) from public, anon, authenticated;
revoke all on function public.entrenamiento_firma(text,text) from public, anon, authenticated;
revoke all on function public.entrenamiento_visible(text,text,bigint) from public, anon, authenticated;
revoke all on function public.entrenamiento_detalle(bigint) from public, anon, authenticated;
revoke all on function public.entrenamiento_lista(text,text) from public;
revoke all on function public.entrenamiento_abrir(text,text,text) from public;
revoke all on function public.entrenamiento_ver(text,text,bigint) from public;
revoke all on function public.entrenamiento_registrar(text,text,bigint,date,jsonb) from public;
grant execute on function public.entrenamiento_lista(text,text) to anon, authenticated;
grant execute on function public.entrenamiento_abrir(text,text,text) to anon, authenticated;
grant execute on function public.entrenamiento_ver(text,text,bigint) to anon, authenticated;
grant execute on function public.entrenamiento_registrar(text,text,bigint,date,jsonb) to anon, authenticated;

commit;
