-- ============================================================
-- Todo empieza en el registro del manual (pedido de Capacitación, 01/12/2026)
--  · Locales: tabla única con los locales vigentes de cada marca (los mismos del
--    selector del examen). locales_marca la usa el registro del manual.
--    Se unifican nombres: Recoleta = Santa Fe 1 y Villa Soldati = Lugano (Sabores),
--    Obelisco = Pellegrini (Sabores y Extremas). Lavalle 2, Moreno 3 y Lezama (Extremas) ya no existen.
--  · Registro: quien no está en el listado de RR.HH. crea su perfil en el manual,
--    eligiendo su local de la lista. Queda en personal como Ingresante, así aparece
--    en el Campus y puede rendir.
--  · Examen (Sabores y Extremas): solo rinden DNIs registrados (listado de RR.HH. o
--    perfil del manual). El examen toma nombre, apellido y local del registro.
--    Mania no tiene manual: sigue como hasta ahora.
--  · Citaciones y habilitaciones (Sabores y Extremas): solo DNIs registrados.
-- Se puede volver a correr sin romper nada.
-- Correr completo en Supabase > SQL Editor.
-- (Sin signos pesos ni barras invertidas dentro de textos: el SQL Editor de Supabase los interpreta mal.)
-- ============================================================

begin;

-- ---------- Locales vigentes ----------
create table if not exists public.locales (
  marca text not null check (marca in ('sabores','hex','mania')),
  local text not null check (char_length(btrim(local)) between 1 and 80),
  primary key (marca, local)
);
alter table public.locales enable row level security;
revoke all on public.locales from anon, authenticated;

delete from public.locales;
insert into public.locales (marca, local) values
  ('sabores', 'Adrogue'),
  ('sabores', 'Banfield'),
  ('sabores', 'Barracas'),
  ('sabores', 'Belgrano'),
  ('sabores', 'Bella Vista'),
  ('sabores', 'Benavidez'),
  ('sabores', 'Berazategui 1'),
  ('sabores', 'Berazategui 2'),
  ('sabores', 'Boedo'),
  ('sabores', 'Boulogne'),
  ('sabores', 'Burzaco'),
  ('sabores', 'Caballito 1'),
  ('sabores', 'Caballito 2'),
  ('sabores', 'Campana'),
  ('sabores', 'Caseros 1'),
  ('sabores', 'Caseros 2'),
  ('sabores', 'Chilavert'),
  ('sabores', 'Ciudadela'),
  ('sabores', 'Claypole'),
  ('sabores', 'Constitucion'),
  ('sabores', 'Cordoba'),
  ('sabores', 'Corrientes 1'),
  ('sabores', 'Corrientes 2'),
  ('sabores', 'Corrientes 3'),
  ('sabores', 'Corrientes 4'),
  ('sabores', 'Crovara'),
  ('sabores', 'Cruce Castelar'),
  ('sabores', 'Cruce Varela'),
  ('sabores', 'Del Viso'),
  ('sabores', 'Don Torcuato'),
  ('sabores', 'El Jaguel'),
  ('sabores', 'El Palomar'),
  ('sabores', 'El Talar'),
  ('sabores', 'Entre Rios'),
  ('sabores', 'Escobar 1'),
  ('sabores', 'Escobar 2'),
  ('sabores', 'Ezeiza'),
  ('sabores', 'Flores'),
  ('sabores', 'Flores 2'),
  ('sabores', 'Florida'),
  ('sabores', 'Garin'),
  ('sabores', 'General Rodriguez'),
  ('sabores', 'Gerli'),
  ('sabores', 'Glew'),
  ('sabores', 'Gonzalez Catan'),
  ('sabores', 'Grand Bourg'),
  ('sabores', 'Haedo'),
  ('sabores', 'Hurlingham 1'),
  ('sabores', 'Hurlingham 2'),
  ('sabores', 'Ituzaingo'),
  ('sabores', 'Jose C Paz 1'),
  ('sabores', 'Jose C Paz 2'),
  ('sabores', 'Jose Leon Suarez'),
  ('sabores', 'La Plata 1'),
  ('sabores', 'La Plata 2'),
  ('sabores', 'La Plata 3'),
  ('sabores', 'La Plata 4'),
  ('sabores', 'Lacroze'),
  ('sabores', 'Laferrere 1'),
  ('sabores', 'Laferrere 2'),
  ('sabores', 'Lanus 2'),
  ('sabores', 'Lanus 3'),
  ('sabores', 'Lanus 4'),
  ('sabores', 'Lavalle 1'),
  ('sabores', 'Lezama'),
  ('sabores', 'Liniers 1'),
  ('sabores', 'Liniers 2'),
  ('sabores', 'Loma Hermosa'),
  ('sabores', 'Lomas de Zamora 3'),
  ('sabores', 'Lomas de Zamora 4'),
  ('sabores', 'Lomas de Zamora 5'),
  ('sabores', 'Lomas del Mirador'),
  ('sabores', 'Los Polvorines'),
  ('sabores', 'Lugano'),
  ('sabores', 'Lujan'),
  ('sabores', 'Manuel Alberti'),
  ('sabores', 'Mar del Plata 1'),
  ('sabores', 'Mar del Plata 2'),
  ('sabores', 'Mar del Plata 3'),
  ('sabores', 'Mar del Plata 4'),
  ('sabores', 'Mar del Plata 5'),
  ('sabores', 'Mar del Plata 6'),
  ('sabores', 'Martinez'),
  ('sabores', 'Maschwitz'),
  ('sabores', 'Merlo 1'),
  ('sabores', 'Merlo 2'),
  ('sabores', 'Merlo 3'),
  ('sabores', 'Monte Grande 1'),
  ('sabores', 'Monte Grande 2'),
  ('sabores', 'Moreno 1'),
  ('sabores', 'Moreno 2'),
  ('sabores', 'Moron 1'),
  ('sabores', 'Moron 2'),
  ('sabores', 'Moron 3'),
  ('sabores', 'Moron 4'),
  ('sabores', 'Moron 5'),
  ('sabores', 'Munro'),
  ('sabores', 'Olivos'),
  ('sabores', 'Pacheco 1'),
  ('sabores', 'Pacheco 2'),
  ('sabores', 'Pacheco 3'),
  ('sabores', 'Padua'),
  ('sabores', 'Palermo'),
  ('sabores', 'Parana'),
  ('sabores', 'Parque Chacabuco'),
  ('sabores', 'Paso del Rey'),
  ('sabores', 'Pellegrini'),
  ('sabores', 'Pergamino'),
  ('sabores', 'Pilar 1'),
  ('sabores', 'Pilar 2'),
  ('sabores', 'Pompeya'),
  ('sabores', 'Pte Saavedra'),
  ('sabores', 'Pueyrredon 1'),
  ('sabores', 'Pueyrredon 2'),
  ('sabores', 'Quilmes 1'),
  ('sabores', 'Quilmes 2'),
  ('sabores', 'Quilmes 3'),
  ('sabores', 'Rafael Castillo'),
  ('sabores', 'Ramos Mejia 1'),
  ('sabores', 'Ramos Mejia 2'),
  ('sabores', 'Ramos Mejia 3'),
  ('sabores', 'Retiro'),
  ('sabores', 'Rosario 1'),
  ('sabores', 'Rosario 2'),
  ('sabores', 'Rosario 3'),
  ('sabores', 'San Fernando'),
  ('sabores', 'San Isidro 1'),
  ('sabores', 'San Isidro 2'),
  ('sabores', 'San Justo 1'),
  ('sabores', 'San Justo 2'),
  ('sabores', 'San Justo 3'),
  ('sabores', 'San Martin 1'),
  ('sabores', 'San Martin 2'),
  ('sabores', 'San Miguel 1'),
  ('sabores', 'San Miguel 2'),
  ('sabores', 'San Miguel 3'),
  ('sabores', 'San Nicolas'),
  ('sabores', 'Santa Fe 1'),
  ('sabores', 'Santa Fe Capital'),
  ('sabores', 'Santos Lugares'),
  ('sabores', 'Savio'),
  ('sabores', 'Solano'),
  ('sabores', 'Sourdeaux'),
  ('sabores', 'Tandil'),
  ('sabores', 'Tapiales'),
  ('sabores', 'Temperley 1'),
  ('sabores', 'Temperley 2'),
  ('sabores', 'Tigre'),
  ('sabores', 'Tortuguitas'),
  ('sabores', 'Tristan Suarez'),
  ('sabores', 'Tucuman'),
  ('sabores', 'Valentina Alsina'),
  ('sabores', 'Varela'),
  ('sabores', 'Varela 2'),
  ('sabores', 'Vicente Lopez'),
  ('sabores', 'Villa Adelina'),
  ('sabores', 'Villa Ballester 1'),
  ('sabores', 'Villa Ballester 2'),
  ('sabores', 'Villa Maria'),
  ('sabores', 'Villa Real'),
  ('sabores', 'Villa Urquiza'),
  ('sabores', 'Villa del Parque'),
  ('sabores', 'Virreyes'),
  ('sabores', 'Wilde'),
  ('sabores', 'William Morris'),
  ('sabores', 'Zarate'),
  ('hex', 'Adrogué'),
  ('hex', 'Alberti'),
  ('hex', 'Avellaneda'),
  ('hex', 'Banfield'),
  ('hex', 'Berazategui'),
  ('hex', 'Boulogne'),
  ('hex', 'Caballito'),
  ('hex', 'Callao'),
  ('hex', 'Caseros'),
  ('hex', 'Castelar'),
  ('hex', 'Chilavert'),
  ('hex', 'Cordoba'),
  ('hex', 'Crovara'),
  ('hex', 'El Palomar'),
  ('hex', 'Escobar'),
  ('hex', 'Flores'),
  ('hex', 'Flores 2'),
  ('hex', 'Florida'),
  ('hex', 'Garin'),
  ('hex', 'Glew'),
  ('hex', 'Grand Bourg'),
  ('hex', 'Hurlingham'),
  ('hex', 'Jose C. Paz'),
  ('hex', 'José L. Suarez'),
  ('hex', 'La Plata'),
  ('hex', 'Laferrere'),
  ('hex', 'Lanus'),
  ('hex', 'Liniers'),
  ('hex', 'Loma Hermosa'),
  ('hex', 'Lomas de Zamora'),
  ('hex', 'Lujan'),
  ('hex', 'Mataderos'),
  ('hex', 'Merlo'),
  ('hex', 'Monte Grande'),
  ('hex', 'Moreno'),
  ('hex', 'Moron'),
  ('hex', 'Munro'),
  ('hex', 'Olivos'),
  ('hex', 'Once'),
  ('hex', 'Pacheco'),
  ('hex', 'Pellegrini'),
  ('hex', 'Pilar'),
  ('hex', 'Polvorines'),
  ('hex', 'Pompeya'),
  ('hex', 'Pueyrredon'),
  ('hex', 'Quilmes'),
  ('hex', 'Ramos'),
  ('hex', 'Rodriguez'),
  ('hex', 'Rosario'),
  ('hex', 'San Fernando'),
  ('hex', 'San Isidro'),
  ('hex', 'San Justo'),
  ('hex', 'San Martin'),
  ('hex', 'San Miguel'),
  ('hex', 'Solano'),
  ('hex', 'Talar'),
  ('hex', 'Temperley'),
  ('hex', 'Tortuguitas'),
  ('hex', 'Tucuman'),
  ('hex', 'Varela'),
  ('hex', 'Vicente Lopez'),
  ('hex', 'Villa Adelina'),
  ('hex', 'Villa Ballester'),
  ('hex', 'Virreyes'),
  ('hex', 'Wilde'),
  ('hex', 'Zarate'),
  ('mania', 'Ciudadela'),
  ('mania', 'Del Viso'),
  ('mania', 'Isidro Casanova'),
  ('mania', 'Monte Castro');

create or replace function public.locales_marca(p_marca text)
returns text[] language sql stable security definer set search_path = public as $fn$
  select coalesce(array_agg(local order by local), '{}') from locales where marca = p_marca;
$fn$;

-- Nombres unificados en lo ya cargado.
update public.examen_resultados set local = 'Santa Fe 1' where marca = 'sabores' and local = 'Recoleta';
update public.examen_intentos   set local = 'Santa Fe 1' where marca = 'sabores' and local = 'Recoleta';
update public.examen_citaciones set local = 'Santa Fe 1' where marca = 'sabores' and local = 'Recoleta';
update public.examen_resultados set local = 'Lugano'     where marca = 'sabores' and local = 'Villa Soldati';
update public.examen_intentos   set local = 'Lugano'     where marca = 'sabores' and local = 'Villa Soldati';
update public.examen_citaciones set local = 'Lugano'     where marca = 'sabores' and local = 'Villa Soldati';
update public.examen_resultados set local = 'Pellegrini' where marca in ('sabores','hex') and local = 'Obelisco';
update public.examen_intentos   set local = 'Pellegrini' where marca in ('sabores','hex') and local = 'Obelisco';
update public.examen_citaciones set local = 'Pellegrini' where marca in ('sabores','hex') and local = 'Obelisco';

-- ---------- Registro ----------
-- Registrado: está en el listado de RR.HH. (cualquier marca) o tiene perfil en el manual de esa marca.
create or replace function public.persona_registrada(p_marca text, p_dni text)
returns boolean language sql stable security definer set search_path = public as $fn$
  select exists (select 1 from personal where dni = p_dni and activo)
      or exists (select 1 from manual_perfiles where marca = p_marca and dni = p_dni);
$fn$;

-- Datos con los que rinde: el listado de esa marca o, si no, el perfil del manual de esa marca.
create or replace function public.perfil_registrado(p_marca text, p_dni text)
returns table (nombre text, apellido text, local text)
language sql stable security definer set search_path = public as $fn$
  select nombre, apellido, local from (
    select nombre, apellido, local, 1 as prio from personal where marca = p_marca and dni = p_dni and activo
    union all
    select nombre, apellido, local, 2 from manual_perfiles where marca = p_marca and dni = p_dni
  ) t order by prio limit 1;
$fn$;

-- Registro desde el manual: el local tiene que ser uno de la lista y la persona queda en personal.
create or replace function public.manual_crear_perfil(p_marca text, p_dni text, p_nombre text, p_apellido text, p_local text)
returns json language plpgsql security definer set search_path to 'public' as $fn$
declare
  v_dni text := regexp_replace(coalesce(p_dni,''), '[^0-9]', '', 'g');
begin
  if p_marca not in ('sabores','hex') then raise exception 'marca invalida'; end if;
  if v_dni !~ '^[0-9]{7,8}$' then raise exception 'dni invalido'; end if;
  if char_length(btrim(coalesce(p_nombre,''))) not between 1 and 60
     or char_length(btrim(coalesce(p_apellido,''))) not between 1 and 60
     or char_length(btrim(coalesce(p_local,''))) not between 1 and 80 then
    raise exception 'datos incompletos';
  end if;
  if not exists (select 1 from locales where marca = p_marca and local = btrim(p_local)) then
    raise exception 'local invalido';
  end if;
  if not exists (select 1 from manual_perfiles where marca = p_marca and dni = v_dni)
     and not exists (select 1 from manual_datos_campus(p_marca, v_dni)) then
    insert into manual_perfiles (marca, dni, nombre, apellido, local, origen)
    values (p_marca, v_dni, btrim(p_nombre), btrim(p_apellido), btrim(p_local), 'nuevo');
    insert into personal (dni, marca, nombre, apellido, local, nivel, puesto, activo, fuente, actualizado)
    values (v_dni, p_marca, left(btrim(p_nombre), 80), left(btrim(p_apellido), 80), btrim(p_local), 'crew', 'Ingresante', true, 'Registro del manual', now())
    on conflict (dni) do nothing;
  end if;
  return manual_ingresar(p_marca, v_dni);
end;
$fn$;

-- estado_dni: igual que antes + si está registrado y con qué nombre y local rinde.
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
                 from perfil_registrado(p_marca, p_dni) r));
$fn$;

-- iniciar_examen: igual que antes + exige registro (Sabores y Extremas) y usa los datos del registro.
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
  v_local text := p_local;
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
    v_nombre := reg.nombre; v_apellido := reg.apellido; v_local := coalesce(nullif(btrim(reg.local), ''), p_local);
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

-- Citaciones y habilitaciones: igual que antes + en Sabores y Extremas solo DNIs registrados.
create or replace function public.citar_personas(p_clave text, p_marca text, p_fecha date, p_personas jsonb)
returns json language plpgsql security definer set search_path = public as $fn$
declare
  p jsonb;
  v_dni text;
  v_nivel text;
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
    if length(v_dni) not between 7 and 8 or v_nivel not in ('entrenador','encargado','gerente')
       or (p_marca in ('sabores','hex') and not persona_registrada(p_marca, v_dni)) then
      errores := errores || jsonb_build_array(p);
      continue;
    end if;
    update examen_citaciones
       set fecha = p_fecha, nombre = left(trim(p->>'nombre'), 80), apellido = left(trim(p->>'apellido'), 80),
           local = left(trim(p->>'local'), 80)
     where marca = p_marca and dni = v_dni and nivel = v_nivel and estado = 'citado';
    if not found then
      insert into examen_citaciones (marca, dni, nivel, nombre, apellido, local, fecha)
      values (p_marca, v_dni, v_nivel, left(trim(p->>'nombre'), 80), left(trim(p->>'apellido'), 80),
              left(trim(p->>'local'), 80), p_fecha);
    end if;
    ok := ok + 1;
  end loop;
  return json_build_object('cargados', ok, 'rechazados', errores);
end;
$fn$;

create or replace function public.habilitar_personas(p_clave text, p_marca text, p_personas jsonb)
returns json language plpgsql security definer set search_path = public as $fn$
declare
  p jsonb;
  v_dni text;
  v_nivel text;
  ok int := 0;
  errores jsonb := '[]'::jsonb;
begin
  if not clave_valida(p_clave) then raise exception 'clave incorrecta'; end if;
  if p_marca not in ('sabores','hex','mania') or jsonb_typeof(p_personas) <> 'array' then
    raise exception 'datos inválidos';
  end if;
  for p in select * from jsonb_array_elements(p_personas) loop
    v_dni := regexp_replace(coalesce(p->>'dni', ''), '[^0-9]', '', 'g');
    v_nivel := lower(trim(coalesce(p->>'nivel', '')));
    if length(v_dni) not between 7 and 8 or v_nivel not in ('entrenador','encargado','gerente')
       or (p_marca in ('sabores','hex') and not persona_registrada(p_marca, v_dni)) then
      errores := errores || jsonb_build_array(p);
      continue;
    end if;
    insert into examen_habilitaciones (marca, dni, nivel, nombre, apellido, motivo)
    values (p_marca, v_dni, v_nivel, left(trim(p->>'nombre'), 80), left(trim(p->>'apellido'), 80),
            left(trim(p->>'motivo'), 200))
    on conflict (marca, dni, nivel) do update
      set nombre = excluded.nombre, apellido = excluded.apellido, motivo = excluded.motivo;
    ok := ok + 1;
  end loop;
  return json_build_object('cargados', ok, 'rechazados', errores);
end;
$fn$;

revoke all on function public.locales_marca(text) from public;
revoke all on function public.persona_registrada(text,text) from public, anon, authenticated;
revoke all on function public.perfil_registrado(text,text) from public, anon, authenticated;
revoke all on function public.estado_dni(text,text) from public;
revoke all on function public.iniciar_examen(text,text,text,text,text,text,text) from public;
revoke all on function public.citar_personas(text,text,date,jsonb) from public;
revoke all on function public.habilitar_personas(text,text,jsonb) from public;
grant execute on function public.locales_marca(text) to anon, authenticated;
grant execute on function public.estado_dni(text,text) to anon;
grant execute on function public.iniciar_examen(text,text,text,text,text,text,text) to anon;
grant execute on function public.citar_personas(text,text,date,jsonb) to anon;
grant execute on function public.habilitar_personas(text,text,jsonb) to anon;
grant execute on function public.manual_crear_perfil(text,text,text,text,text) to anon, authenticated;

commit;
