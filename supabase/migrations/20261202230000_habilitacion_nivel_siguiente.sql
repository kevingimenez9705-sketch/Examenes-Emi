-- ============================================================
-- Habilitaciones: si se habilita un nivel que la persona ya aprobó, vale para el
-- examen que le toca ahora (pedido del 02/12/2026).
--  · Ejemplo: aprobó Entrenador y Capacitación la habilita para "Entrenador":
--    queda habilitada para Encargado (su nivel actual del plan).
--  · Solo cuenta si la habilitación es posterior a la aprobación de ese nivel; las
--    habilitaciones viejas (anteriores a aprobar) no se arrastran.
-- Se puede volver a correr sin romper nada.
-- Correr completo en Supabase > SQL Editor.
-- (Sin signos pesos ni barras invertidas dentro de textos: el SQL Editor de Supabase los interpreta mal.)
-- ============================================================

begin;

create or replace function public.plan_nivel(p_marca text, p_dni text)
returns table (nivel int, aprobado_hasta int, nivel_puesto int, habilitado_hasta int)
language sql stable security definer set search_path = public as $fn$
  with np as (select case nivel_manual(p_marca, p_dni) when 'entrenador' then 2 when 'encargado' then 3
                                                       when 'gerente' then 4 else 1 end as n),
       ex as (select niveles_aprobados(p_marca, p_dni) as a),
       base as (select greatest(np.n,
                  case when 'gerente' = any(ex.a) then 4 when 'encargado' = any(ex.a) then 3
                       when 'entrenador' = any(ex.a) then 2 else 1 end) as n
                  from np, ex),
       hb as (select coalesce(max(
                case when h.nivel = any(ex.a)
                       and h.creado > (select max(r.creado) from examen_resultados r
                                        where r.marca = p_marca and r.dni = p_dni and r.nivel = h.nivel and r.condicion = 'Aprobado')
                     then least(base.n, 3)
                     else array_position(array['entrenador','encargado','gerente'], h.nivel) end), 0) as n
                from examen_habilitaciones h, ex, base
               where h.marca = p_marca and h.dni = p_dni)
  select greatest(base.n, hb.n),
         case np.n when 2 then 2 when 3 then 3 when 4 then 3 else 0 end,
         np.n,
         hb.n
    from np, base, hb;
$fn$;

revoke all on function public.plan_nivel(text,text) from public, anon, authenticated;

commit;
