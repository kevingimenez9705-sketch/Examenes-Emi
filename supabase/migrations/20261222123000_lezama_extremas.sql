-- Lezama vuelve a la lista de locales de Hamburguesas Extremas (pedido del 22/12/2026).
-- Callao ya estaba. Se puede volver a correr sin romper nada.
insert into public.locales (marca, local)
select 'hex', 'Lezama'
 where not exists (select 1 from public.locales where marca = 'hex' and local = 'Lezama');
