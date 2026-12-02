-- ============================================================
-- Sabores y Extremas: correcciones de evaluaciones (pedido de Capacitación, 02/12/2026)
--
-- SABORES
--  · Encargado (25):
--      se retiran la 4 (pedido a fábrica en Data Live), la 5 (empanadas en múltiplos
--      de 50), la 6 (pedido en Coca-Cola a un Click) y la 9 (control de empanadas
--      por traslado);
--      la 10 pasa a ser el procedimiento de los matafuegos (id nuevo);
--      en lugar de las retiradas: tiempo de cinta POWER HOT y BURNER, agua sanitizada
--      y pizzas por estante (copias de Entrenador);
--      papel manteca: la correcta pasa a "2 a 3 veces".
--  · Gerente (30): papel manteca, igual que en Encargado.
--
-- MANIA
--  · Entrenador (21): papel manteca, igual que en Sabores.
--
-- EXTREMAS
--  · Gerente (30): la 21 (matafuegos) cambia el texto; la 24 (parrilla) pasa a
--    "200° a 220°"; la 26 (cámara) cambia una opción incorrecta.
--  · Encargado (25): se retira la 10 (mercadería de Coca-Cola en Datalive) y entra
--    vueltas de helado del sundae (copia de Entrenador).
--  · Entrenador (20): la 4 pasa a "carne apta para cocinar"; la 11 pasa a
--    "hamburguesa armada" (entre 50 °C y 60 °C); la 18 (parrilla) y la 20 (cámara)
--    igual que en Gerente.
--
-- Las preguntas nuevas o reemplazadas llevan id nuevo, así el % de error del Campus
-- arranca de cero. La opción correcta va primera (el examen las mezcla).
-- Los resultados ya guardados no cambian (guardan su corrección del momento).
-- Se puede volver a correr sin romper nada.
-- Correr completo en Supabase > SQL Editor.
-- (Sin signos pesos ni barras invertidas dentro de textos: el SQL Editor de Supabase los interpreta mal.)
-- ============================================================

begin;

-- ================= SABORES =================
delete from public.preguntas where marca = 'sabores' and nivel = 'encargado' and id in (107, 108, 109, 115, 116);

insert into public.preguntas (marca, nivel, id, orden, tipo, texto, opciones, filas, columnas, correcta)
values ('sabores', 'encargado', 138, 10, 'opciones',
        'Según seguridad e higiene, ¿cuál es el procedimiento de los matafuegos?',
        '["Tienen vigencia de 1 año; cuando los retiran para su recarga, el proveedor debe dejarnos el reemplazo con sus obleas correspondientes","Tienen vigencia de 2 años; cuando los retiran para su recarga, se devuelven en el día y no hace falta reemplazo","Tienen vigencia de 6 meses; el local queda sin matafuegos hasta que el proveedor los devuelve","Tienen vigencia de 1 año; solo se recargan si se usaron, sin necesidad de dejar reemplazo"]'::jsonb,
        null, null, '0'::jsonb)
on conflict (marca, nivel, id) do update set
  orden = excluded.orden, tipo = excluded.tipo, texto = excluded.texto, opciones = excluded.opciones,
  filas = excluded.filas, columnas = excluded.columnas, correcta = excluded.correcta;

insert into public.preguntas (marca, nivel, id, orden, tipo, texto, opciones, filas, columnas, correcta)
select 'sabores', 'encargado', c.nuevo, c.orden, p.tipo, p.texto, p.opciones, p.filas, p.columnas, p.correcta
  from (values
    (21, 134, 4),   -- tiempo de cinta POWER HOT
    (1,  135, 5),   -- tiempo de cinta BURNER
    (15, 136, 6),   -- agua sanitizada
    (10, 137, 9)    -- pizzas por estante
  ) as c(origen, nuevo, orden)
  join public.preguntas p on p.marca = 'sabores' and p.nivel = 'entrenador' and p.id = c.origen
on conflict (marca, nivel, id) do update set
  orden = excluded.orden, tipo = excluded.tipo, texto = excluded.texto, opciones = excluded.opciones,
  filas = excluded.filas, columnas = excluded.columnas, correcta = excluded.correcta;

update public.preguntas
   set opciones = '["2 a 3 veces","1 vez","5 veces","8 horas"]'::jsonb, correcta = '0'::jsonb
 where marca = 'sabores' and ((nivel = 'encargado' and id = 133) or (nivel = 'gerente' and id = 230));

-- ================= MANIA =================
update public.preguntas
   set opciones = '["2 a 3 veces","1 vez","5 veces","8 horas"]'::jsonb, correcta = '0'::jsonb
 where marca = 'mania' and nivel = 'entrenador' and id = 623;

-- ================= EXTREMAS =================
update public.preguntas
   set texto = 'Según seguridad e higiene, ¿cuál es el procedimiento de los matafuegos?'
 where marca = 'hex' and nivel = 'gerente' and id = 529;

update public.preguntas
   set opciones = '["200° a 220°","150° a 180°","220° a 250°","180° a 200°"]'::jsonb, correcta = '0'::jsonb
 where marca = 'hex' and ((nivel = 'gerente' and id = 531) or (nivel = 'entrenador' and id = 322));

update public.preguntas
   set opciones = '["-18° a -24°","18° a 23°","0° a 5°","0° a -5°"]'::jsonb, correcta = '0'::jsonb
 where marca = 'hex' and nivel = 'gerente' and id = 533;

update public.preguntas
   set opciones = '["-18° a -24°","18° a 24°","0° a 5°","0° a -5°"]'::jsonb, correcta = '0'::jsonb
 where marca = 'hex' and nivel = 'entrenador' and id = 324;

delete from public.preguntas where marca = 'hex' and nivel = 'encargado' and id = 418;

insert into public.preguntas (marca, nivel, id, orden, tipo, texto, opciones, filas, columnas, correcta)
select 'hex', 'encargado', 435, 10, p.tipo, p.texto, p.opciones, p.filas, p.columnas, p.correcta
  from public.preguntas p where p.marca = 'hex' and p.nivel = 'entrenador' and p.id = 319
on conflict (marca, nivel, id) do update set
  orden = excluded.orden, tipo = excluded.tipo, texto = excluded.texto, opciones = excluded.opciones,
  filas = excluded.filas, columnas = excluded.columnas, correcta = excluded.correcta;

update public.preguntas
   set texto = '¿Cuáles son las características de una carne apta para cocinar?'
 where marca = 'hex' and nivel = 'entrenador' and id = 305;

-- Hamburguesa armada: cambia la pregunta y la correcta, va con id nuevo.
delete from public.preguntas where marca = 'hex' and nivel = 'entrenador' and id = 312;
insert into public.preguntas (marca, nivel, id, orden, tipo, texto, opciones, filas, columnas, correcta)
values ('hex', 'entrenador', 436, 11, 'opciones',
        '¿Qué temperatura interna debe tener una hamburguesa armada?',
        '["Entre 50 °C y 60 °C","Más de 71 °C","Entre 180 °C y 200 °C","Entre 80 °C y 90 °C"]'::jsonb,
        null, null, '0'::jsonb)
on conflict (marca, nivel, id) do update set
  orden = excluded.orden, tipo = excluded.tipo, texto = excluded.texto, opciones = excluded.opciones,
  filas = excluded.filas, columnas = excluded.columnas, correcta = excluded.correcta;

commit;
