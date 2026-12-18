-- ============================================================
-- Examen sin plan de carrera (pedido del 18/12/2026)
--  · Para rendir no hace falta el manual, los talleres ni la citación: solo el examen.
--    iniciar_examen ya no pide el nivel del plan completo ni estar citado.
--  · Se mantienen: registro (listado de RR.HH., perfil o habilitación de Capacitación),
--    orden de niveles (o habilitación) y espera de 48 hs tras desaprobar.
--  · Capacitación puede borrar cualquier citación (también las ya cerradas como
--    presente o ausente).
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

-- Borrar cualquier citación (citada, presente o ausente).
create or replace function public.borrar_citacion(p_clave text, p_id bigint)
returns void language plpgsql security definer set search_path = public as $fn$
begin
  if not clave_valida(p_clave) then raise exception 'clave incorrecta'; end if;
  delete from examen_citaciones where id = p_id;
end;
$fn$;

revoke all on function public.iniciar_examen(text,text,text,text,text,text,text) from public;
grant execute on function public.iniciar_examen(text,text,text,text,text,text,text) to anon;
revoke all on function public.borrar_citacion(text,bigint) from public;
grant execute on function public.borrar_citacion(text,bigint) to anon;

commit;
