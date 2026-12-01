/* =====================================================================
   Manual operativo · Sección Entrenador
   Cronograma de entrenamiento – Primera etapa (Sabores Express y Extremas)
   · Cronograma: puntos que se tildan una vez, con fecha y quién lo tildó.
   · Registro diario: calendario; cada día se completan los controles diarios.
   Todo se guarda en Supabase como registros nuevos: nunca se pisa ni se
   borra lo anterior (el estado de cada punto es su último registro).
   ===================================================================== */
(function () {
  "use strict";
  var A = window.MANUAL_API;
  if (!A) return;

  /* ------------------------------------------------------------------
     Contenido de los cronogramas (PDF "Cronograma Primera etapa").
     Cada sección: id, título, subtítulo opcional y grupos de puntos
     [clave, texto, detalle]. Las claves no se cambian: son las que quedan
     guardadas en el historial.
     ------------------------------------------------------------------ */
  function S(id, t, g, sub) { return { id: id, t: t, sub: sub || "", g: g }; }
  function G(t, items) { return [t, items]; }

  var C = {
    bienv: S("bienv", "Bienvenida al local", [G(null, [["cocina", "Cocina"], ["mostrador", "Mostrador"], ["deposito", "Depósito"], ["bano", "Baño"]])], "Recorrida por todas las áreas"),
    sist: S("sist", "Fichadas, presentismo e imagen corporativa", [G(null, [["fichada", "Fichada"], ["presentismo", "Presentismo"], ["vestimenta", "Código de vestimenta"]])], "Se le explica el sistema"),
    obj: S("obj", "Objetivos de la primera etapa", [G(null, [
      ["local", "Conocer el local y todas sus áreas"],
      ["vestimenta", "Cumplir con el código de vestimenta y la higiene personal"],
      ["seguridad", "Aplicar las normas de seguridad e higiene"],
      ["equipos", "Conocer los equipos y su funcionamiento"],
      ["productos", "Producir y presentar los productos correctamente"],
      ["pedidos", "Armar pedidos y atender en mostrador"]])]),
    cel: S("cel", "Uso de celular", [G(null, [
      ["prohibido", "Prohibido durante el turno"],
      ["emergencia", "Excepción", "Emergencia comprobada"],
      ["autorizacion", "Excepción", "Autorización del encargado o responsable de turno"],
      ["urgencia", "Urgencia", "Avisar al encargado y usar el celular fuera de cocina y salón"]])], "Reglas"),
    peps: S("peps", "Método PEPS · carteles USE / NO USE", [G(null, [
      ["fecha", "Indican fecha de vencimiento"],
      ["orden", "Orden de salida", "Izquierda a derecha"],
      ["use", "USE", "Vence primero"],
      ["nouse", "NO USE", "Vencimiento posterior"]])]),
    // Registro diario
    dAsis: S("asis", "Asistencia", [G(null, [["fichada", "Fichada"], ["presentismo", "Presentismo"]])]),
    dVest: S("vest", "Vestimenta correcta", [G(null, [
      ["presentacion", "Presentación", "Cabello recogido y prolijo, sin barba ni vello facial"],
      ["pantalon", "Pantalón", "Jean o negro liso"],
      ["calzado", "Calzado", "Zapatillas o zapatos oscuros antideslizantes"],
      ["unas", "Uñas", "Sin esmalte y cortas"],
      ["uniforme", "Uniforme", "Sano y limpio"],
      ["remera", "Remera", "Negra lisa (hasta tener la del local)"]])]),
    dInc: S("incorrecta", "Sin vestimenta incorrecta", [G(null, [
      ["aros", "Aros", "Piercing y expansores"],
      ["unas", "Uñas", "Acrílicas, largas y pintadas"],
      ["accesorios", "Accesorios", "Collares, pulseras, reloj y pestañas postizas"],
      ["ropa", "Ropa", "Deportiva y mini short"],
      ["calzado", "Calzado", "Crocs, sandalias, ojotas y botines"],
      ["sucio", "Uniforme sucio", "Con restos de alimentos o manchas"]])], "✓ = no lo tiene"),
    dCel: S("cel", "Uso de celular", [G(null, [["turno", "No usó el celular durante el turno", "Salvo emergencia comprobada o autorización del encargado"]])]),
    dHig: S("hig", "Seguridad e higiene", [
      G("Lavado de manos", [["lm_hora", "Cada 1 hora"], ["lm_proc", "Procedimiento"], ["lm_sit", "Situaciones", "Momentos en los que aplicamos"]]),
      G("Cofias", [["co_sol", "Solicitud de la cofia"], ["co_col", "Forma de colocación"], ["co_ret", "Retirar y desechar la cofia"]]),
      G("Guantes", [["gu_tam", "Tamaño de guantes"], ["gu_excl", "Exclusivo manipulación de alimentos"], ["gu_ret", "Retirar y desechar el guante"]])])
  };

  var DATOS = {
    sabores: {
      unico: [
        C.bienv, C.sist, C.obj, C.cel,
        S("equip", "Equipamiento · funcionamiento de todos los equipos", [
          G("Horno Pauna", [["pauna_uso", "Uso", "Solo para medialunas. Perilla naranja: enciende y elige la temperatura; perilla verde: el tiempo"], ["pauna_per", "Perillas"], ["pauna_tc", "Tiempo de cocción"], ["pauna_temp", "Temperatura"]]),
          G("Horno Burner", [["burner_uso", "Horno a gas", "Para la cocción de todos los productos; el display verde muestra su funcionamiento"], ["burner_tc", "Tiempo de cocción"], ["burner_temp", "Temperatura"]]),
          G("Horno Power Hot", [["ph_uso", "Horno eléctrico", "Para la cocción de todos los productos; el display rojo muestra su funcionamiento"], ["ph_tc", "Tiempo de cocción"], ["ph_temp", "Temperatura"]]),
          G("Cámara", [["cam_uso", "Uso", "Empanadas, pastelitos y chipa cuando se descongela; sectorizada por productos y gustos con etiquetas"], ["cam_sect", "Sectorizado"], ["cam_alm", "Almacenamiento"], ["cam_temp", "Temperatura"]]),
          G("Heladera", [["hel_uso", "Uso", "Pizzas y bebidas, de 0 °C a 5 °C. Pizzas distribuidas por gusto, 5 por estante"], ["hel_sect", "Sectorizado"], ["hel_alm", "Almacenamiento"], ["hel_temp", "Temperatura"]]),
          G("Freezer", [["frz_uso", "Uso", "Chipa y medialunas, de -18 °C a -24 °C. Medialunas a la izquierda y chipa a la derecha"], ["frz_sect", "Sectorizado"], ["frz_alm", "Almacenamiento"], ["frz_temp", "Temperatura"]]),
          G("Batea", [["bat_uso", "Uso", "Productos calientes, mantenidos hasta su entrega"], ["bat_enc", "Encendida"], ["bat_focos", "Focos funcionando"], ["bat_temp", "Temperatura"]])]),
        S("chipa", "Producción · Chipa", [
          G("Utensilios", [["u_bandeja", "Bandeja negra"], ["u_papel", "Papel manteca"]]),
          G(null, [["bolsa", "Bolsa", "120 unidades"], ["vto", "Vencimiento", "3 meses"], ["bandeja", "Bandeja", "6 filas de 10 unidades"], ["congelado", "Congelado", "-15° / -20°"], ["reposo", "Reposo", "30 / 40 min en cámara"], ["coccion", "Cocción correcta"], ["proc", "Procedimiento"], ["calidad", "Calidad"]])]),
        S("medialunas", "Producción · Medialunas", [
          G("Utensilios", [["u_carro", "Carro"], ["u_poncho", "Poncho"], ["u_inox", "Bandeja inox"], ["u_papel", "Papel manteca"]]),
          G(null, [["bolsa", "Bolsa", "180 unidades"], ["vto", "Vencimiento", "3 meses"], ["bandeja", "Bandeja", "28 unidades"], ["leudado", "Leudado en carro con poncho", "8 horas"], ["coccion", "Cocción correcta"], ["proc", "Procedimiento"], ["calidad", "Calidad"]]),
          G("Cocción · Horno Pauna", [["pauna_temp", "Temperatura", "220°"], ["pauna_rotar", "Rotar bandeja", "6 / 7 min"], ["pauna_cocc", "Cocción correcta"]]),
          G("Cocción · Burner / Power Hot", [["cinta_temp", "Temperatura", "200° / 220°"], ["cinta_power", "Tiempo de cinta Power", "6 / 8 min"], ["cinta_burner", "Tiempo de cinta Burner", "5 / 7 min"]]),
          G("Presentación", [["almibar", "Pintarlas con almíbar"], ["batea", "Batea", "Mirando hacia adelante"], ["pres_calidad", "Calidad"]])]),
        S("pastelitos", "Producción · Pastelitos", [
          G("Utensilios", [["u_bandeja", "Bandeja"], ["u_pincel", "Pincel"], ["u_almibar", "Almíbar"]]),
          G(null, [["sabores", "Sabores", "Membrillo · Batata"], ["bandeja", "Bandeja", "35 unidades"], ["vto", "Vencimiento", "7 días"], ["horneado", "Bandeja horneado", "8 unidades"], ["temp", "Temperatura", "0° / 5°"], ["coccion", "Cocción correcta"], ["proc", "Procedimiento"], ["calidad", "Calidad"]])]),
        S("empanadas", "Producción · Empanadas", [
          G("Utensilios", [["u_bandeja", "Bandeja"]]),
          G(null, [["temp_camara", "Temperatura cámara", "0° a 5°"], ["vto", "Vencimiento", "JyQ - RyJ: 7 días / CS - PO - CP - CQ - HU - CB - CH - QC - ES: 5 días"], ["bandeja", "Bandeja", "8 unidades"], ["peps", "Método PEPS", "Primero entra, primero sale"], ["coccion", "Cocción correcta"], ["proc", "Procedimiento"], ["calidad", "Calidad"], ["temp_interna", "Temperatura interna", "55 °C a 65 °C"]]),
          G("Cocción · Burner / Power Hot", [["cinta_temp", "Temperatura", "265° / 280°"], ["cinta_power", "Tiempo de cinta Power", "6 / 8 min"], ["cinta_burner", "Tiempo de cinta Burner", "5 / 7 min"]]),
          G("Cebolla y queso / Roquefort y jamón / Calabaza y queso", [["verticales", "Empanadas verticales"]])]),
        S("pizza", "Producción · Pizza", [
          G("Utensilios", [["u_pinza", "Pinza plateada"], ["u_pala", "Pala redonda"], ["u_cortador", "Cortador de pizza"], ["u_oregano", "Orégano"], ["u_tripode", "Trípode"]]),
          G(null, [["gustos", "Gustos", "Muzzarella · Muzzarella y jamón · Pepperoni"], ["heladera", "Almacenamiento heladera", "0° a 5°"], ["vto", "Vencimiento", "6 días"], ["cajon", "Cajón", "5 unidades"], ["coccion", "Cocción correcta"], ["proc", "Procedimiento"], ["calidad", "Calidad"]]),
          G("Cocción · Burner / Power Hot", [["cinta_temp", "Temperatura", "260° / 280°"], ["cinta_power", "Tiempo de cinta Power", "7 / 8 min"], ["cinta_burner", "Tiempo de cinta Burner", "7 / 8 min"]]),
          G("Presentación", [["oregano", "Orégano"], ["tripode", "Trípode"], ["cortador", "Cortador de pizza"]])]),
        C.peps,
        S("venc", "Vencimientos", [G(null, [
          ["merma", "Merma"], ["desperdicio", "Desperdicio"],
          ["emp_7", "Empanadas JyQ - RyJ", "7 días"],
          ["emp_5", "Empanadas CS - PO - CP - CQ - HU - CB - CH - QC - ES", "5 días"],
          ["medialunas", "Medialunas", "3 meses"], ["pizzas", "Pizzas", "6 días"],
          ["pastelitos", "Pastelitos", "7 días"], ["chipa", "Chipa", "3 meses"]])]),
        S("pack", "Servicio · Packaging", [
          G("Bolsa chica", [["bc_unidad", "Unidad de producto"], ["bc_chipa", "Chipa", "5 unidades"], ["bc_emp", "Empanadas", "5 unidades"], ["bc_pas", "Pastelitos", "5 unidades"], ["bc_med", "Medialunas", "5 unidades"], ["bc_serv", "Servilletas", "2 unidades"]]),
          G("Bolsa grande", [["bg_emp", "Empanadas", "9 unidades"], ["bg_med", "Medialunas", "9 unidades"], ["bg_pas", "Pastelitos", "9 unidades"], ["bg_serv", "Servilletas", "3 unidades"]]),
          G("Caja chica", [["cc_emp", "Empanadas", "Máximo 6 unidades / Delivery"], ["cc_pas", "Pastelitos", "Máximo 6 unidades / Delivery"], ["cc_med", "Medialunas", "Máximo 6 unidades / Delivery"], ["cc_serv", "Servilletas", "3 unidades"]]),
          G("Caja mediana", [["cm_emp", "Empanadas", "10 a 12 unidades / Local - Delivery"], ["cm_pas", "Pastelitos", "10 a 12 unidades / Local - Delivery"], ["cm_med", "Medialunas", "12 unidades / Solo delivery"], ["cm_serv", "Servilletas", "4 unidades"]]),
          G("Caja grande", [["cg_emp", "Empanadas", "24 unidades / Local - Delivery"], ["cg_pas", "Pastelitos", "24 unidades / Local - Delivery"], ["cg_med", "Medialunas", "24 unidades / Solo delivery"], ["cg_serv", "Servilletas", "6 unidades"]]),
          G("Caja pizza", [["cp_solo", "Únicamente para pizza"], ["cp_unidad", "1 unidad por caja"], ["cp_serv", "Servilletas", "6 unidades"]])]),
        S("curado", "Curado de bandejas", [G(null, [["limpia", "Bandeja limpia y seca"], ["lubricacion", "Lubricación"], ["horneado", "Horneado", "6 ciclos de 8 minutos a 270 °C"], ["retiro", "Retiro y control"]])])
      ],
      diario: [
        C.dAsis, C.dVest, C.dInc, C.dCel, C.dHig,
        S("comidas", "Seguridad de las comidas", [G(null, [["temp", "Temperatura"], ["planillas", "Planillas"], ["pirometros", "Pirómetros"], ["laser", "Láser"], ["pinche", "Pinche"], ["merma", "Merma"]])]),
        S("trapos", "Limpieza · política de trapos", [
          G("Trapo verde", [["verde_cocina", "Sector cocina"], ["verde_alim", "Contacto con alimentos"]]),
          G("Trapo azul", [["azul", "Equipos sin contacto con alimentos"]]),
          G("Trapo amarillo", [["amarillo", "Limpieza de baño"]]),
          G("Agua sanitizada", [["agua_prep", "Preparación"], ["agua_proc", "Procedimiento"]])]),
        S("limp", "Limpieza de equipos", [
          G("Horno Pauna", [["pauna_apag", "Equipo apagado y desenchufado"], ["pauna_deseng", "Desengrasante"], ["pauna_esp", "Esponja"], ["pauna_azul", "Trapo azul"]]),
          G("Burner y Power Hot", [["cinta_100", "Equipo prendido a 100° y cinta apagada"], ["cinta_deseng", "Desengrasante"], ["cinta_esp", "Esponja 3M"], ["cinta_verde", "Trapo verde"]]),
          G("Cámara", [["cam_dentro", "Dentro de cámara"], ["cam_det", "Detergente"], ["cam_burl", "Burletes"], ["cam_verde", "Trapo verde"]]),
          G("Freezer", [["frz_apag", "Apagado"], ["frz_det", "Detergente"], ["frz_desc", "Descongelado"], ["frz_azul", "Trapo azul"]]),
          G("Batea", [["bat_apag", "Equipo apagado"], ["bat_det", "Detergente"], ["bat_azul", "Trapo azul"]]),
          G("Heladera", [["hel_apag", "Equipo apagado"], ["hel_det", "Detergente"], ["hel_azul", "Trapo azul"]])]),
        S("salon", "Mostrador, delivery y caja", [
          G("Mostrador", [["marcadores", "Marcadores / lapiceras"], ["carteleria", "Cartelería general"], ["vinilos", "Vinilos"], ["frentes", "Frentes de caja"], ["pantallas", "Pantallas"]]),
          G("Delivery", [["portales", "Todos los portales abiertos, previo a la apertura del local"], ["productos", "Todos los productos vigentes y activos"]]),
          G("Caja", [["rollos_comanda", "Rollos de comanda"], ["rollos_postnet", "Rollos PostNet"], ["lapiz", "Lápiz billetes falsos"], ["sistema", "Sistema de caja"], ["toma", "Toma de pedidos"], ["venta", "Venta sugestiva"]])])
      ]
    },
    hex: {
      unico: [
        C.bienv, C.sist, C.obj, C.cel,
        S("equip", "Equipamiento · funcionamiento de todos los equipos", [
          G("Cámara de frío", [["cam_uso", "Uso", "Conserva los productos refrigerados a la temperatura adecuada"], ["cam_alm", "Almacenamiento"], ["cam_temp", "Temperatura"]]),
          G("Freezer", [["frz_uso", "Uso", "Almacena carnes grandes, carnes chicas, papas y bacon"], ["frz_sect", "Sectorizado"], ["frz_alm", "Almacenamiento"], ["frz_temp", "Temperatura"]]),
          G("Heladera", [["hel_uso", "Uso", "Stock de verduras procesadas y sin procesar, queso cheddar y aderezos"], ["hel_sect", "Sectorizado"], ["hel_alm", "Almacenamiento"], ["hel_temp", "Temperatura"]]),
          G("Tostadora (pan)", [["tos_uso", "Uso", "Para una buena caramelización del pan debe estar calibrada: temperatura 290 °C y compresión correcta"], ["tos_sect", "Sectorizado"], ["tos_alm", "Almacenamiento"], ["tos_temp", "Temperatura"]]),
          G("Parrilla", [["par_uso", "Uso", "Sector donde realizamos la cocción, de 180 °C a 220 °C"], ["par_tc", "Tiempo de cocción"], ["par_temp", "Temperatura"]]),
          G("Broiler", [["bro_uso", "Uso", "Cocción a 570 °F, con un tiempo de 2 minutos en la cadena"], ["bro_temp", "Temperatura"], ["bro_cadena", "Tiempo de cadena"], ["bro_cocc", "Cocción"]]),
          G("PHU", [["phu_uso", "Uso", "Las carnes vencen a los 30 minutos en el PHU. Temperatura: 100 °C a 110 °C"], ["phu_sect", "Sectorizado"], ["phu_alm", "Almacenamiento"], ["phu_temp", "Temperatura"]]),
          G("Microondas", [["mic_uso", "Uso", "Para calentar algunos productos antes de ser entregados"], ["mic_temp", "Temperatura"], ["mic_tiempos", "Tiempos"]]),
          G("Transfer", [["tra_uso", "Uso", "Retención de productos finales: las hamburguesas aguardan a ser retiradas"], ["tra_sect", "Sectorizado"], ["tra_alm", "Almacenamiento"], ["tra_temp", "Temperatura"]]),
          G("Freidora", [["fre_uso", "Uso", "Cocción de nuggets y papas"], ["fre_per", "Perillas"], ["fre_cocc", "Cocción"], ["fre_temp", "Temperatura"]]),
          G("Bin de papas", [["bin_uso", "Uso", "Retención de papas"], ["bin_temp", "Temperatura"], ["bin_ret", "Tiempo de retención"]]),
          G("Carro", [["car_uso", "Uso", "Leudado de medialunas y su retención"], ["car_sect", "Sectorizado"]]),
          G("Horno Pauna", [["pau_uso", "Uso", "Cocción de las medialunas. Se precalienta 10 minutos a 180 °C"], ["pau_prec", "Precalentado"], ["pau_tc", "Tiempo de cocción"], ["pau_temp", "Temperatura"]]),
          G("Tostadora (tostados)", [["tt_uso", "Uso", "Para cocinar tostados rellenos de fiambre y queso"], ["tt_tc", "Tiempo de cocción"], ["tt_alm", "Almacenamiento"], ["tt_temp", "Temperatura"]]),
          G("Cafetera", [["caf_uso", "Uso", "Para preparar café de manera rápida y uniforme"], ["caf_enc", "Encendido"], ["caf_prep", "Preparación"], ["caf_limp", "Limpieza"]]),
          G("Máquina de helados", [["hela_uso", "Uso", "Para elaborar y servir helado"], ["hela_enc", "Encendido"], ["hela_temp", "Temperatura"], ["hela_limp", "Limpieza"]])]),
        S("tomates", "Producción · Tomates", [G(null, [["sanitizacion", "Sanitización"], ["guantes", "Guantes", "Anticorte - Descartable"], ["descorazonador", "Descorazonador"], ["mandolina", "Mandolina"], ["alm", "Almacenamiento"], ["rodajas", "Tamaño rodajas"], ["proc", "Procedimiento"], ["calidad", "Calidad"]])]),
        S("lechuga", "Producción · Lechuga", [G(null, [["bolsa", "Bolsa"], ["alm", "Almacenamiento"], ["venc", "Vencimientos", "Primario - Secundario - Una vez abierto"], ["ingreso", "Ingreso del producto"], ["peps", "Método PEPS"], ["calidad", "Calidad"]])]),
        S("cebolla", "Producción · Cebolla", [G(null, [["alm", "Almacenamiento"], ["proc", "Procedimiento"], ["calidad", "Calidad"], ["mesa", "Mesa de armado"]])]),
        S("panceta", "Producción · Panceta", [G(null, [["refrigerado", "Refrigerado"], ["alm", "Almacenamiento"], ["proc", "Procedimiento"], ["calidad", "Calidad"], ["mesa", "Mesa de armado"]])]),
        S("armado", "Producción · Armado", [G(null, [
          ["prep", "Preparación", "Simple - Doble - Triple"], ["tostado", "Tostado de pan"],
          ["armado", "Armado", "Junior - Doble - Bacon - Clásica - Pollo"], ["condimentacion", "Condimentación", "Mayonesa - Ketchup"],
          ["envoltorios", "Envoltorios", "Negro - Rojo - Clásica - Pollo"], ["prep_ok", "Preparación correcta"],
          ["proc", "Procedimiento"], ["calidad", "Calidad"], ["venc", "Vencimiento"]])]),
        S("micro", "Microondas", [G(null, [["botonera", "Botonera"], ["unidades", "Unidades"], ["calentado", "Calentado"]])]),
        S("picos", "Picos", [G(null, [["colores", "Colores", "Ketchup - Mayonesa"], ["cantidad", "Cantidad", "1 vuelta y media"], ["alm", "Almacenamiento"], ["limpieza", "Limpieza"]])]),
        S("condimentos", "Condimentos individuales", [G(null, [["como", "¿Cómo?"], ["cuando", "¿Cuándo?"], ["donde", "¿Dónde?"], ["zona", "Zona de entrega"], ["atencion", "Atención al cliente"]])]),
        S("carnes", "Producción · Carnes", [
          G(null, [["tecnica_3v", "Técnica de las 3V"], ["corte", "Corte de seguridad"], ["prep_turno", "Preparación del turno"], ["tamanio", "Tamaño de carnes", "Grandes - Junior"], ["bordes", "Cocción de los bordes"], ["retencion", "Retención de las carnes"], ["peps", "Método PEPS"], ["estibamiento", "Estibamiento"], ["proc", "Procedimiento"], ["calidad", "Calidad"]]),
          G("Cocción · Parrilla", [["par_temp", "Temperatura", "180 °C a 220 °C"], ["par_tc", "Tiempo de cocción"], ["par_crudo", "Procedimiento crudo - cocido"], ["par_cambros", "Capacidad de cambros"]]),
          G("Cocción · Broiler", [["bro_temp", "Temperatura", "570 °F"], ["bro_tc", "Tiempo de cocción"], ["bro_crudo", "Procedimiento crudo - cocido"], ["bro_cambros", "Capacidad de cambros"]])]),
        S("papas", "Producción · Papas fritas", [
          G(null, [["alm", "Almacenamiento"], ["tiempos", "Tiempos"], ["timers", "Timers"], ["temp_aceite", "Temperatura del aceite"], ["activacion", "Activación de las papas"], ["coccion", "Cocción correcta"], ["proc", "Procedimiento"], ["calidad", "Calidad"]]),
          G("Cocción · Freidora", [["fre_temp", "Temperatura", "170° a 185°"], ["fre_enemigos", "Enemigos del aceite"], ["fre_cocc", "Cocción correcta", "3 minutos"]]),
          G("Presentación", [["reposo", "Reposo", "7 minutos"], ["sal", "Sal"], ["transfer", "Transfer"], ["pres_calidad", "Calidad"]])]),
        S("pollo", "Producción · Pollo", [G(null, [["alm", "Almacenamiento"], ["timer", "Timer"], ["venc", "Vencimientos"], ["phu", "Retención PHU"], ["proc", "Procedimiento"], ["medallon", "Procedimiento medallón de pollo"], ["calidad", "Calidad"]])]),
        S("cheddar", "Producción · Cheddar y bacon", [G(null, [["tecnica_6x6", "Técnica 6 x 6"], ["lluvia", "Lluvia de bacon"], ["templado", "Templado de cheddar"], ["pomos", "Preparación de pomos"], ["venc", "Vencimientos"], ["proc", "Procedimientos"], ["calidad", "Calidad"]])]),
        S("aceite", "Producción · Aceite", [G(null, [["enemigos", "Enemigos del aceite"], ["uso", "Uso del aceite"], ["temp", "Temperatura"], ["nivel", "Nivel de aceite"], ["limpieza", "Métodos de limpieza", "Boil out - Filtrado - Cambio"], ["rba", "RBA ambiental"], ["proc", "Procedimientos"], ["calidad", "Calidad"]])]),
        S("medialunas", "Producción · Medialunas", [
          G(null, [["alm", "Almacenamiento"], ["placa", "Placa negra"], ["papel", "Papel manteca"], ["bandeja", "Bandeja", "28 unidades en 4 filas de 7"]]),
          G("Leudado · Carro", [["poncho", "Poncho"], ["leudado", "Leudado", "8 horas exactas"]]),
          G("Cocción · Horno Pauna", [["precal", "Precalentamiento", "180° por 10 minutos"], ["coccion", "Cocción", "Según programa (1B a 4B)"], ["tiempo", "Tiempo de cocción", "12 a 18 min según bandejas"], ["rotacion", "Rotación", "A mitad de la cocción"]]),
          G("Presentación", [["reposo", "Reposo", "5 minutos"], ["almibar", "Almíbar"], ["exhibicion", "Exhibición"], ["rotulo", "Rótulo", "Vencimiento 6 horas"]])]),
        S("servicio", "Servicio", [
          G("Cafetera", [["caf_leche", "Leche: vencimiento"], ["caf_limp", "Limpieza"], ["caf_tipos", "Tipos de café"]]),
          G("Tostadora", [["tos_temp", "Temperatura"], ["tos_limp", "Limpieza"], ["tos_tc", "Tiempo de cocción"], ["tos_cal", "Calidad"]]),
          G("Tostado", [["tost_venc", "Vencimiento"], ["tost_tc", "Tiempo de cocción"], ["tost_cal", "Calidad"]]),
          G("Medialunas", [["med_pres", "Presentación"], ["med_venc", "Vencimiento"], ["med_tc", "Tiempo de cocción"], ["med_proc", "Procedimiento"], ["med_cal", "Calidad"]]),
          G("Medialunas lomito y cheddar", [["mlc_pres", "Presentación"], ["mlc_venc", "Vencimiento"], ["mlc_tc", "Tiempo de cocción"], ["mlc_proc", "Procedimiento"], ["mlc_cal", "Calidad"]]),
          G("Helados", [["hel_sabores", "Sabores"], ["hel_salsas", "Salsas"], ["hel_venc", "Vencimiento"], ["hel_limp", "Limpieza"], ["hel_conos", "Vencimiento conos"], ["hel_v_cono", "Vueltas cono"], ["hel_v_sundae", "Vueltas sundae"], ["hel_v_swing", "Vueltas swing"], ["hel_toppings", "Toppings"], ["hel_cal", "Calidad"]])]),
        S("pack", "Servicio · Packaging", [G(null, [["sobre_papas", "Sobre de papas"], ["caja_nuggets", "Caja de nuggets"], ["caja_nuggets_10", "Caja de nuggets", "10 unidades"], ["sobre_tostados", "Sobre de tostados"], ["sobre_nuggets", "Sobre de nuggets"], ["kraft", "Bolsa kraft"], ["servilletas", "Servilletas"]])]),
        C.peps,
        S("venc", "Vencimientos", [G(null, [["merma", "Merma"], ["desperdicio", "Desperdicio"], ["venc", "Vencimientos"], ["politica", "Política de vencimientos"]])])
      ],
      diario: [
        C.dAsis, C.dVest, C.dInc, C.dCel, C.dHig,
        S("comidas", "Seguridad de las comidas", [G(null, [["temp", "Temperatura"], ["planillas", "Planillas"], ["pirometros", "Pirómetros"], ["laser", "Láser"], ["pinche", "Pinche"]])]),
        S("atencion", "Vocación de servicio · pasos de atención", [G(null, [
          ["saludo", "Saludo y bienvenida", "«Buenos días, bienvenido, ¿cómo estás? / ¡tanto tiempo! / ¿qué tal? / ¡qué gusto verte!»"],
          ["toma", "Toma de pedido", "«¿Qué te gustaría llevar hoy?» «¿Hoy nos llevamos una doble o triple?» Siempre ofrecemos promociones, llevamos al cliente al siguiente nivel y preguntamos si quieren agregar papas; si se llevan el combo solo papas, ofrecemos la gaseosa"],
          ["venta", "Venta sugestiva", "Siempre ofrecer producto adicional. Evitar decir «¿Algo más?» o «¿Quién sigue?». Llamamos al cliente por su nombre"],
          ["cobro", "Cobro de pedido"],
          ["agradecimiento", "Agradecimiento de pedido"],
          ["entrega", "Entrega y despedida", "«¡Hasta pronto! ¡Gracias por tu compra! ¡Hasta luego! ¡Te esperamos! ¡Que tengas buen día!»"]])]),
        S("trapos", "Limpieza · política de trapos", [
          G("Trapo verde", [["verde_cocina", "Sector cocina"], ["verde_alim", "Contacto con alimentos"]]),
          G("Trapo azul", [["azul", "Todos los equipos"]]),
          G("Trapo amarillo", [["amarillo", "Limpieza de baño"]]),
          G("Agua sanitizada", [["agua_prep", "Preparación"], ["agua_proc", "Procedimiento"]])]),
        S("limp", "Limpieza de equipos", [
          G("Cámara", [["cam_dentro", "Dentro de cámara"], ["cam_det", "Detergente"], ["cam_burl", "Burletes"], ["cam_verde", "Trapo verde"]]),
          G("Freezer", [["frz_apag", "Apagado"], ["frz_det", "Detergente"], ["frz_desc", "Descongelado"], ["frz_azul", "Trapo azul"]]),
          G("Bin transfer", [["bin_apag", "Equipo apagado"], ["bin_termo", "Termostato 0°"], ["bin_det", "Detergente"], ["bin_blanco", "Trapo blanco"]]),
          G("Heladera", [["hel_apag", "Equipo apagado"], ["hel_det", "Detergente"], ["hel_azul", "Trapo azul"]]),
          G("Tostadora", [["tos_desarm", "Desarmado"], ["tos_teflon", "Teflón"], ["tos_det", "Detergente"], ["tos_blanco", "Trapo blanco"]]),
          G("Parrilla", [["par_cont", "Contenedores"]]),
          G("Horno Pauna", [["pau_esp", "Esponja 3M"], ["pau_deseng", "Desengrasado"]])])
      ]
    }
  };

  /* ------------------------------------------------------------------ */
  var MARCA = A.MARCA, MX = A.MX, esc = A.esc, toast = A.toast;
  var D = DATOS[MARCA] || DATOS.sabores;
  var LBL = {}, UN = [], DI = [];
  function indexar(lista, pre, todas) {
    lista.forEach(function (s) {
      s.keys = [];
      s.g.forEach(function (g) {
        g[1].forEach(function (it) {
          var k = pre + "." + s.id + "." + it[0];
          s.keys.push(k); todas.push(k);
          LBL[k] = { s: s.t, g: g[0], l: it[1], d: it[2] || "" };
        });
      });
    });
  }
  indexar(D.unico, "u", UN);
  indexar(D.diario, "d", DI);
  LBL["u.obs"] = { s: "Observaciones", l: "Observación general" };
  LBL["d.obs"] = { s: "Registro diario", l: "Observación del día" };
  var FICHA_LBL = { "ficha.posicion": "Posición", "ficha.duracion": "Duración", "ficha.inicio": "Fecha de inicio", "ficha.fin": "Finalización" };
  var OBJ = UN.filter(function (k) { return k.indexOf("u.obj.") === 0; });

  var ST = { lista: null, ficha: null, regs: [], U: {}, DD: {}, obsU: [], obsD: {}, dia: null, mes: null, open: {}, chain: Promise.resolve(), tmp: 0, sheet: null, cargando: false };
  var MESES = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"];
  var DIAS = ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"];

  function $(s, c) { return (c || document).querySelector(s); }
  function $$(s, c) { return Array.prototype.slice.call((c || document).querySelectorAll(s)); }
  function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
  function hoy() { return iso(new Date()); }
  function deIso(s) { var p = String(s).split("-"); return new Date(+p[0], +p[1] - 1, +p[2]); }
  function fFecha(s) { if (!s) return "—"; var p = String(s).slice(0, 10).split("-"); return p[2] + "/" + p[1] + "/" + p[0]; }
  function fCorta(s) { var p = String(s).slice(0, 10).split("-"); return p[2] + "/" + p[1]; }
  function fHora(t) { var d = new Date(t); return isNaN(d) ? "" : ("0" + d.getHours()).slice(-2) + ":" + ("0" + d.getMinutes()).slice(-2); }
  function fLarga(s) { var d = deIso(s); return DIAS[d.getDay()].replace(/^./, function (c) { return c.toUpperCase(); }) + " " + d.getDate() + " de " + MESES[d.getMonth()]; }
  function pct(a, b) { return b ? Math.round(a / b * 100) : 0; }
  function guardarSel(id) { try { if (id) localStorage.setItem("ent_sel_" + MARCA, id); else localStorage.removeItem("ent_sel_" + MARCA); } catch (e) { } }
  function leerSel() { try { return localStorage.getItem("ent_sel_" + MARCA); } catch (e) { return null; } }
  function saveDot(c) { var s = $("#mxSave"); if (s) s.className = "mxs " + c; }
  function rpc(fn, args) { return A.rpc(fn, args); }

  function msgError(e) {
    var m = (e && e.message) || "";
    if (!e || !e.server) return "Sin conexión con el campus. Probá de nuevo.";
    if (/aprendiz no registrado/.test(m)) return "Ese DNI no está registrado. Pedile que primero entre al manual con su DNI y cree su perfil.";
    if (/propio aprendiz/.test(m)) return "No podés abrir tu propio cronograma: lo completa tu entrenador.";
    if (/dni del aprendiz/.test(m)) return "Ingresá un DNI válido (7 u 8 números, sin puntos).";
    if (/permiso de entrenador/.test(m)) return "Tu DNI no tiene habilitada la sección Entrenador.";
    if (/sin acceso/.test(m)) return "Ese cronograma es de otro local. Abrilo con el DNI del aprendiz.";
    if (/fecha invalida/.test(m)) return "La fecha no es válida (no se puede registrar a futuro).";
    return "No se pudo guardar. Probá de nuevo.";
  }

  /* ---------- Estado derivado del historial ---------- */
  function recalcular() {
    var U = {}, DD = {}, obsU = [], obsD = {};
    ST.regs.forEach(function (r) {
      if (r.i === "u.obs") obsU.push(r);
      else if (r.i === "d.obs") (obsD[r.f] = obsD[r.f] || []).push(r);
      else if (r.i.indexOf("u.") === 0) U[r.i] = r;
      else if (r.i.indexOf("d.") === 0) (DD[r.f] = DD[r.f] || {})[r.i] = r;
    });
    ST.U = U; ST.DD = DD; ST.obsU = obsU; ST.obsD = obsD;
  }
  function hechoU(k) { var r = ST.U[k]; return !!(r && r.v === "si"); }
  function cuentaU(keys) { return keys.filter(hechoU).length; }
  function diaEstado(f) {
    var m = ST.DD[f] || {}, si = 0, no = 0;
    DI.forEach(function (k) { var r = m[k]; if (r && r.v === "si") si++; else if (r && r.v === "no") no++; });
    return { si: si, no: no, n: DI.length, obs: (ST.obsD[f] || []).length };
  }
  function resumen() {
    var dias = 0, si = 0, no = 0, ult = null;
    Object.keys(ST.DD).forEach(function (f) { var e = diaEstado(f); if (e.si + e.no) { dias++; si += e.si; no += e.no; if (!ult || f > ult) ult = f; } });
    return { hechos: cuentaU(UN), total: UN.length, obj: cuentaU(OBJ), objT: OBJ.length, dias: dias, cumpl: si + no ? pct(si, si + no) : null, ult: ult };
  }

  /* ---------- Guardado (siempre agrega, nunca pisa) ---------- */
  function registrar(fecha, items) {
    if (!ST.ficha || !items.length) return;
    var id = ST.ficha.id, yo = (MX.perfil && MX.perfil.nombre) ? MX.perfil.nombre + (MX.perfil.apellido_inicial && MX.perfil.apellido_inicial !== "-" ? " " + MX.perfil.apellido_inicial + "." : "") : "Vos";
    var temps = items.map(function (it) {
      var esFicha = it.i.indexOf("ficha.") === 0;
      return { id: "t" + (++ST.tmp), f: esFicha ? hoy() : fecha, i: it.i, v: it.v || null, n: it.n || null, p: yo, t: new Date().toISOString(), tmp: true };
    });
    ST.regs = ST.regs.concat(temps);
    recalcular(); pintarDinamico();
    saveDot("saving");
    ST.chain = ST.chain.then(function () {
      return rpc("entrenamiento_registrar", { p_marca: MARCA, p_dni: MX.dni, p_id: id, p_fecha: fecha, p_items: items }).then(function (rows) {
        if (!ST.ficha || ST.ficha.id !== id) return;
        var pos = ST.regs.indexOf(temps[0]);
        if (pos >= 0) { ST.regs.splice.apply(ST.regs, [pos, temps.length].concat(rows || [])); }
        recalcular(); pintarDinamico(); saveDot("ok");
        actualizarLista(id);
      }).catch(function (e) {
        ST.regs = ST.regs.filter(function (r) { return temps.indexOf(r) < 0; });
        recalcular(); pintarDinamico(); saveDot("err");
        toast("<b>No se guardó</b> · " + esc(msgError(e)));
      });
    });
  }

  /* ---------- Carga ---------- */
  function cargarLista() {
    if (!MX.dni || !MX.can("ent")) return Promise.resolve();
    return rpc("entrenamiento_lista", { p_marca: MARCA, p_dni: MX.dni }).then(function (l) {
      ST.lista = l || []; pintarLista();
    }).catch(function (e) { ST.lista = ST.lista || []; pintarLista(msgError(e)); });
  }
  function actualizarLista(id) {
    if (!ST.lista || !ST.ficha) return;
    var r = resumen(), it = ST.lista.filter(function (x) { return x.id === id; })[0];
    if (!it) { it = { id: id }; ST.lista.unshift(it); }
    it.nombre = ST.ficha.nombre; it.apellido = ST.ficha.apellido; it.local = ST.ficha.local; it.posicion = ST.ficha.posicion;
    it.inicio = ST.ficha.inicio; it.fin = ST.ficha.fin; it.hechos = r.hechos; it.dias = r.dias; it.ultimo = new Date().toISOString();
    pintarLista();
  }
  function aplicarDetalle(det) {
    ST.ficha = det.ficha; ST.regs = det.registros || []; ST.open = {};
    ST.dia = hoy(); ST.mes = deIso(ST.dia); ST.mes.setDate(1);
    guardarSel(ST.ficha.id);
    recalcular(); pintarFicha(); pintarDinamico();
    actualizarLista(ST.ficha.id);
  }
  function abrirDni(dni) {
    dni = String(dni || "").replace(/\D/g, "");
    var err = $("#entErr");
    if (!/^\d{7,8}$/.test(dni)) { err.textContent = "Ingresá un DNI válido (7 u 8 números, sin puntos)."; return; }
    err.textContent = ""; $("#entAbrir").disabled = true;
    rpc("entrenamiento_abrir", { p_marca: MARCA, p_dni: MX.dni, p_aprendiz: dni }).then(function (det) {
      $("#entAbrir").disabled = false; $("#entDni").value = "";
      aplicarDetalle(det);
      toast("<b>" + esc(det.ficha.nombre + " " + det.ficha.apellido) + "</b> · cronograma abierto");
      var f = $("#entFicha"); if (f && f.scrollIntoView) f.scrollIntoView({ behavior: "smooth", block: "start" });
    }).catch(function (e) { $("#entAbrir").disabled = false; err.textContent = msgError(e); });
  }
  function abrirId(id, silencioso) {
    return rpc("entrenamiento_ver", { p_marca: MARCA, p_dni: MX.dni, p_id: +id }).then(aplicarDetalle).catch(function (e) {
      if (silencioso) { guardarSel(null); return; }
      toast("<b>No se pudo abrir</b> · " + esc(msgError(e)));
    });
  }

  /* ---------- Pintado ---------- */
  function barra(a, b) { return '<div class="ebar"><i style="width:' + pct(a, b) + '%"></i></div>'; }
  function vacio(txt) {
    return '<div class="eempty"><b>Elegí un aprendiz</b><p>' + txt + '</p><button class="btn gold" data-ego="ent-aprendices">Ir a Aprendices</button></div>';
  }
  function bandaAprendiz() {
    var f = ST.ficha;
    if (!f) return "";
    var r = resumen();
    return '<div class="eband"><div><small>Aprendiz</small><b>' + esc(f.nombre + " " + f.apellido) + '</b><span>' + esc([f.local, f.posicion].filter(Boolean).join(" · ")) +
      (f.inicio ? " · Inicio " + fFecha(f.inicio) : "") + '</span></div><div class="eband-k"><b>' + pct(r.hechos, r.total) + '%</b><small>cronograma</small></div>' +
      '<div class="eband-k"><b>' + r.dias + '</b><small>días</small></div><button class="ebtn" data-ego="ent-aprendices">Cambiar</button></div>';
  }

  function pintarLista(err) {
    var box = $("#entList"); if (!box) return;
    if (err) { box.innerHTML = '<p class="eerr">' + esc(err) + '</p>'; return; }
    if (!ST.lista) { box.innerHTML = '<p class="emut">Cargando aprendices…</p>'; return; }
    if (!ST.lista.length) { box.innerHTML = '<p class="emut">Todavía no hay aprendices en tu local. Agregá el primero con su DNI.</p>'; return; }
    box.innerHTML = ST.lista.map(function (x) {
      var on = ST.ficha && ST.ficha.id === x.id;
      return '<button class="eap' + (on ? " on" : "") + '" data-eid="' + x.id + '"><span class="eap-n">' + esc(x.nombre + " " + x.apellido) + (x.mio ? ' <em>mío</em>' : "") + '</span>' +
        '<span class="eap-m">' + esc([x.local, x.posicion].filter(Boolean).join(" · ")) + (x.inicio ? " · desde " + fCorta(x.inicio) : "") + '</span>' +
        barra(x.hechos || 0, UN.length) + '<span class="eap-m">' + pct(x.hechos || 0, UN.length) + '% del cronograma · ' + (x.dias || 0) + ' día' + (x.dias === 1 ? "" : "s") + ' registrados</span></button>';
    }).join("");
  }

  function pintarFicha() {
    var f = ST.ficha, box = $("#entFicha"); if (!box) return;
    box.style.display = f ? "" : "none";
    if (!f) return;
    $("#efNom").textContent = f.nombre + " " + f.apellido;
    $("#efDni").textContent = "DNI " + (f.dni || "");
    $("#efEnt").textContent = f.entrenador || "—";
    $("#efLoc").textContent = f.local || "—";
    $("#efPos").value = f.posicion || "";
    $("#efDur").value = f.duracion || "";
    $("#efIni").value = f.inicio || "";
    $("#efFin").value = f.fin || "";
  }

  function pintarResumen() {
    var box = $("#entRes"); if (!box || !ST.ficha) return;
    var r = resumen();
    box.innerHTML =
      '<div class="ekpi"><b>' + pct(r.hechos, r.total) + '%</b><small>Cronograma</small><span>' + r.hechos + ' de ' + r.total + ' puntos</span>' + barra(r.hechos, r.total) + '</div>' +
      '<div class="ekpi"><b>' + r.obj + '/' + r.objT + '</b><small>Objetivos</small><span>de la primera etapa</span>' + barra(r.obj, r.objT) + '</div>' +
      '<div class="ekpi"><b>' + r.dias + '</b><small>Días registrados</small><span>' + (r.ult ? "último: " + fFecha(r.ult) : "sin registros todavía") + '</span></div>' +
      '<div class="ekpi"><b>' + (r.cumpl == null ? "—" : r.cumpl + "%") + '</b><small>Cumplimiento diario</small><span>controles en ✓</span>' + (r.cumpl == null ? "" : barra(r.cumpl, 100)) + '</div>';
    var ob = $("#entObsU");
    ob.innerHTML = ST.obsU.length ? ST.obsU.slice().reverse().map(function (o) {
      return '<div class="eobs"><small>' + fFecha(o.f) + " " + fHora(o.t) + " · " + esc(o.p) + '</small><p>' + esc(o.n) + '</p></div>';
    }).join("") : '<p class="emut">Sin observaciones todavía.</p>';
    $("#entHist").innerHTML = historial(ST.regs.slice().reverse().slice(0, 500), true);
  }

  function valTxt(r) {
    if (r.i.indexOf("ficha.") === 0) return '<span class="hv f">' + esc(r.n || "(vacío)") + '</span>';
    if (r.i === "u.obs" || r.i === "d.obs") return '<span class="hv f">📝 ' + esc(r.n || "") + '</span>';
    return r.v === "si" ? '<span class="hv si">✓ Cumple</span>' : r.v === "no" ? '<span class="hv no">✕ No cumple</span>' : '<span class="hv cl">Desmarcado</span>';
  }
  function etiqueta(r) {
    if (FICHA_LBL[r.i]) return "Ficha · " + FICHA_LBL[r.i];
    var l = LBL[r.i]; if (!l) return r.i;
    return l.s + " · " + (l.g ? l.g + " · " : "") + l.l + (l.d && l.d.length < 40 ? " (" + l.d + ")" : "");
  }
  function historial(regs, conFecha) {
    if (!regs.length) return '<p class="emut">Sin registros.</p>';
    return '<div class="ehist">' + regs.map(function (r) {
      var nota = r.n && r.i.indexOf("ficha.") !== 0 && r.i.slice(2) !== "obs" ? '<em>' + esc(r.n) + '</em>' : "";
      return '<div class="eh' + (r.tmp ? " tmp" : "") + '"><small>' + (conFecha ? fFecha(r.f) + " " : "") + fHora(r.t) + " · " + esc(r.p) + '</small><span>' + esc(etiqueta(r)) + '</span>' + valTxt(r) + nota + '</div>';
    }).join("") + '</div>';
  }

  function pintarCrono() {
    var box = $("#entCro"); if (!box) return;
    $("#entBandC").innerHTML = bandaAprendiz();
    if (!ST.ficha) { box.innerHTML = vacio("Para tildar el cronograma primero elegí o agregá al aprendiz."); return; }
    var r = resumen(), primera = null;
    var html = '<div class="ready' + (r.hechos === r.total ? " full" : "") + '"><b>' + (r.hechos === r.total ? "✓ Primera etapa completa" : r.hechos + " de " + r.total + " puntos") + '</b><div class="bar"><i style="width:' + pct(r.hechos, r.total) + '%"></i></div></div>' +
      '<p class="hint screen-only">Tocá un punto cuando el aprendiz lo aprendió: queda la fecha y quién lo marcó. Si lo destildás, el registro anterior queda en el historial.</p>';
    html += D.unico.map(function (s) {
      var n = cuentaU(s.keys), tot = s.keys.length, done = n === tot;
      if (!done && primera === null) primera = s.id;
      var abierto = ST.open[s.id] != null ? ST.open[s.id] : (s.id === primera);
      return '<details class="esec' + (done ? " done" : "") + '" data-sec="' + s.id + '"' + (abierto ? " open" : "") + '><summary><span class="es-t"><b>' + esc(s.t) + '</b>' + (s.sub ? '<small>' + esc(s.sub) + '</small>' : "") + '</span>' +
        '<span class="es-n">' + n + '/' + tot + '</span>' + barra(n, tot) + '</summary><div class="es-b">' +
        s.g.map(function (g) {
          return (g[0] ? '<h5>' + esc(g[0]) + '</h5>' : "") + '<div class="eitems">' + g[1].map(function (it) {
            var k = "u." + s.id + "." + it[0], reg = ST.U[k], ok = reg && reg.v === "si";
            return '<button class="eit' + (ok ? " ok" : "") + (reg && reg.tmp ? " tmp" : "") + '" data-uk="' + k + '"><span class="ebx">✓</span><span class="eit-t"><b>' + esc(it[1]) + '</b>' + (it[2] ? '<small>' + esc(it[2]) + '</small>' : "") +
              (ok ? '<em>✓ ' + fFecha(reg.f) + ' · ' + esc(reg.p) + '</em>' : "") + '</span></button>';
          }).join("") + '</div>';
        }).join("") + '</div></details>';
    }).join("");
    box.innerHTML = html;
  }

  function pintarDiario() {
    var box = $("#entDia"); if (!box) return;
    $("#entBandD").innerHTML = bandaAprendiz();
    var wrap = $("#entDWrap"), vac = $("#entDiaVacio");
    if (!ST.ficha) { wrap.style.display = "none"; vac.innerHTML = vacio("Para llevar el registro diario primero elegí o agregá al aprendiz."); return; }
    vac.innerHTML = ""; wrap.style.display = "";
    pintarCal();
    var f = ST.dia, e = diaEstado(f), m = ST.DD[f] || {};
    var html = '<div class="edh"><div><small>Registro del día</small><h4>' + fLarga(f) + '</h4></div><div class="edh-k"><b>' + (e.si + e.no) + '/' + e.n + '</b><small>controles</small></div></div>' +
      barra(e.si + e.no, e.n) +
      '<div class="edh-a"><button class="ebtn gold" id="entTodo">✓ Marcar lo pendiente como cumplido</button><span class="emut">✓ cumple · ✕ no cumple · tocá de nuevo para desmarcar</span></div>';
    html += D.diario.map(function (s) {
      var n = s.keys.filter(function (k) { return m[k] && m[k].v; }).length;
      return '<div class="edsec"><div class="eds-h"><b>' + esc(s.t) + '</b>' + (s.sub ? '<small>' + esc(s.sub) + '</small>' : "") + '<span>' + n + '/' + s.keys.length + '</span></div>' +
        s.g.map(function (g) {
          return (g[0] ? '<h5>' + esc(g[0]) + '</h5>' : "") + g[1].map(function (it) {
            var k = "d." + s.id + "." + it[0], reg = m[k], v = reg && reg.v;
            return '<div class="erow' + (v ? " " + v : "") + '"><div class="er-t"><b>' + esc(it[1]) + '</b>' + (it[2] ? '<small>' + esc(it[2]) + '</small>' : "") +
              (reg && v ? '<em>' + (v === "si" ? "✓" : "✕") + " " + fHora(reg.t) + " · " + esc(reg.p) + '</em>' : "") + '</div>' +
              '<div class="eseg"><button data-dk="' + k + '" data-v="si" aria-label="Cumple">✓</button><button data-dk="' + k + '" data-v="no" aria-label="No cumple">✕</button></div></div>';
          }).join("");
        }).join("") + '</div>';
    }).join("");
    box.innerHTML = html;
    var obs = ST.obsD[f] || [];
    $("#entObsD").innerHTML = obs.length ? obs.slice().reverse().map(function (o) {
      return '<div class="eobs"><small>' + fHora(o.t) + " · " + esc(o.p) + '</small><p>' + esc(o.n) + '</p></div>';
    }).join("") : '<p class="emut">Sin observaciones este día.</p>';
    $("#entHistD").innerHTML = historial(ST.regs.filter(function (r) { return r.f === f && r.i.indexOf("d.") === 0; }).reverse(), false);
    $("#entObsDia").textContent = fLarga(f).toLowerCase();
  }

  function pintarCal() {
    var g = $("#entCal"); if (!g) return;
    var y = ST.mes.getFullYear(), mo = ST.mes.getMonth(), h = hoy();
    var ini = ST.ficha && ST.ficha.inicio, fin = ST.ficha && ST.ficha.fin;
    $("#entCalT").textContent = MESES[mo] + " " + y;
    var html = ["L", "M", "M", "J", "V", "S", "D"].map(function (d) { return '<span class="dh">' + d + '</span>'; }).join("");
    var off = (new Date(y, mo, 1).getDay() + 6) % 7, nd = new Date(y, mo + 1, 0).getDate();
    for (var i = 0; i < off; i++) html += "<span></span>";
    for (var d = 1; d <= nd; d++) {
      var f = iso(new Date(y, mo, d)), e = diaEstado(f), c = [];
      if (f > h) c.push("fut");
      if (e.no) c.push("no"); else if (e.si && e.si === e.n) c.push("ok"); else if (e.si) c.push("part");
      if (f === h) c.push("hoy");
      if (f === ST.dia) c.push("sel");
      if ((ini && f < ini) || (fin && f > fin)) c.push("fuera");
      html += '<button class="' + c.join(" ") + '" data-df="' + f + '"' + (f > h ? " disabled" : "") + '>' + d + (e.obs ? '<i class="eo"></i>' : "") + '</button>';
    }
    g.innerHTML = html;
    var nx = new Date(y, mo + 1, 1);
    $("#entCalN").disabled = iso(nx) > h;
  }

  function pintarDinamico() {
    pintarResumen(); pintarCrono(); pintarDiario(); pintarLista();
  }

  /* ---------- Estructura (una sola vez) ---------- */
  function montar() {
    var a = $("#entA"), c = $("#entC"), d = $("#entD");
    if (!a || !c || !d) return false;
    a.innerHTML =
      '<div class="blk"><div class="bh"><span class="nn">1</span><h3>Mis aprendices</h3></div>' +
      '<p class="hint">Ves a tus aprendices y a los de tu local. El aprendiz tiene que estar registrado: si es nuevo, que primero entre al manual con su DNI y cree su perfil.</p>' +
      '<div class="eadd"><input id="entDni" inputmode="numeric" maxlength="10" placeholder="DNI del aprendiz" aria-label="DNI del aprendiz"><button class="btn gold" id="entAbrir">Abrir cronograma</button></div>' +
      '<div class="eerr" id="entErr"></div><div class="eaps" id="entList"></div></div>' +
      '<div id="entFicha" style="display:none">' +
      '<div class="blk"><div class="bh"><span class="nn">2</span><h3>Ficha del aprendiz</h3></div>' +
      '<div class="eficha"><label><span>Nombre y apellido</span><b id="efNom"></b><small id="efDni"></small></label>' +
      '<label><span>Entrenador</span><b id="efEnt"></b></label>' +
      '<label><span>Posición</span><input id="efPos" maxlength="60" placeholder="Ej.: Cocina, Mostrador, Polivalente"></label>' +
      '<label><span>Duración</span><input id="efDur" maxlength="60" placeholder="Ej.: 15 días"></label>' +
      '<label><span>Fecha de inicio</span><input id="efIni" type="date"></label>' +
      '<label><span>Finalización</span><input id="efFin" type="date"></label>' +
      '<label><span>Local</span><b id="efLoc"></b></label></div>' +
      '<div class="eacts"><button class="btn gold" id="entGuardarFicha">Guardar ficha</button><button class="ebtn" data-ego="ent-crono">Cronograma →</button><button class="ebtn" data-ego="ent-diario">Registro diario →</button></div>' +
      '<div class="ekpis" id="entRes"></div></div>' +
      '<div class="blk"><div class="bh"><span class="nn">3</span><h3>Observaciones</h3></div>' +
      '<div class="eobsadd"><textarea id="entObsUTx" maxlength="1000" rows="2" placeholder="Observación general del entrenamiento"></textarea><button class="btn gold" id="entObsUBtn">Agregar</button></div>' +
      '<div id="entObsU"></div>' +
      '<details class="ehd"><summary>Historial completo de cambios</summary><div id="entHist"></div></details></div></div>';
    c.innerHTML = '<div id="entBandC"></div><div id="entCro"></div>';
    d.innerHTML = '<div id="entBandD"></div><div id="entDiaVacio"></div><div class="cal-wrap" id="entDWrap" style="display:none"><div>' +
      '<div class="cal"><div class="cal-h"><button id="entCalP" aria-label="Mes anterior">‹</button><b id="entCalT"></b><button id="entCalN" aria-label="Mes siguiente">›</button></div><div class="cal-g ecal" id="entCal"></div>' +
      '<div class="cal-leg"><span><i class="lok"></i>Completo</span><span><i class="lpa"></i>Parcial</span><span><i class="lno"></i>Con ✕</span></div></div>' +
      '<div class="eobsbox"><b>Observación del <span id="entObsDia"></span></b><div class="eobsadd"><textarea id="entObsDTx" maxlength="1000" rows="2" placeholder="¿Cómo le fue hoy?"></textarea><button class="btn gold" id="entObsDBtn">Agregar</button></div><div id="entObsD"></div></div>' +
      '<details class="ehd"><summary>Historial del día</summary><div id="entHistD"></div></details></div>' +
      '<div id="entDia"></div></div>';
    eventos();
    return true;
  }

  function eventos() {
    document.addEventListener("click", function (e) {
      var t = e.target.closest ? e.target.closest("[data-ego],[data-eid],[data-uk],[data-dk],[data-df]") : null;
      if (!t) return;
      if (t.dataset.ego) { A.go(t.dataset.ego); return; }
      if (t.dataset.eid) { abrirId(t.dataset.eid); var f = $("#entFicha"); setTimeout(function () { if (f && f.scrollIntoView) f.scrollIntoView({ behavior: "smooth", block: "start" }); }, 250); return; }
      if (t.dataset.uk) { registrar(hoy(), [{ i: t.dataset.uk, v: hechoU(t.dataset.uk) ? null : "si" }]); return; }
      if (t.dataset.dk) {
        var cur = ST.DD[ST.dia] && ST.DD[ST.dia][t.dataset.dk], v = t.dataset.v;
        registrar(ST.dia, [{ i: t.dataset.dk, v: cur && cur.v === v ? null : v }]); return;
      }
      if (t.dataset.df) { ST.dia = t.dataset.df; pintarDiario(); var p = $("#entDia"); if (window.innerWidth < 900 && p && p.scrollIntoView) p.scrollIntoView({ behavior: "smooth", block: "start" }); }
    });
    document.addEventListener("toggle", function (e) {
      var d = e.target; if (d && d.classList && d.classList.contains("esec")) ST.open[d.dataset.sec] = d.open;
    }, true);
    $("#entAbrir").onclick = function () { abrirDni($("#entDni").value); };
    $("#entDni").addEventListener("keydown", function (e) { if (e.key === "Enter") abrirDni(this.value); });
    $("#entDni").addEventListener("input", function () { this.value = this.value.replace(/\D/g, "").slice(0, 8); });
    $("#entGuardarFicha").onclick = function () {
      var f = ST.ficha; if (!f) return;
      var campos = [["ficha.posicion", "posicion", $("#efPos").value.trim()], ["ficha.duracion", "duracion", $("#efDur").value.trim()], ["ficha.inicio", "inicio", $("#efIni").value], ["ficha.fin", "fin", $("#efFin").value]];
      if ($("#efIni").value && $("#efFin").value && $("#efFin").value < $("#efIni").value) { toast("La <b>finalización</b> no puede ser antes del inicio."); return; }
      var items = [];
      campos.forEach(function (c) { if ((f[c[1]] || "") !== c[2]) { items.push({ i: c[0], n: c[2] }); f[c[1]] = c[2] || null; } });
      if (!items.length) { toast("La ficha no tiene cambios."); return; }
      registrar(hoy(), items); toast("<b>Ficha guardada</b> · el cambio queda en el historial");
    };
    $("#entObsUBtn").onclick = function () {
      var tx = $("#entObsUTx"), v = tx.value.trim(); if (!v) return;
      registrar(hoy(), [{ i: "u.obs", n: v }]); tx.value = "";
    };
    $("#entObsDBtn").onclick = function () {
      var tx = $("#entObsDTx"), v = tx.value.trim(); if (!v) return;
      registrar(ST.dia, [{ i: "d.obs", n: v }]); tx.value = "";
    };
    document.addEventListener("click", function (e) {
      if (!e.target.closest || !e.target.closest("#entTodo")) return;
      var m = ST.DD[ST.dia] || {}, items = DI.filter(function (k) { return !(m[k] && m[k].v); }).map(function (k) { return { i: k, v: "si" }; });
      if (!items.length) { toast("No hay controles pendientes este día."); return; }
      registrar(ST.dia, items);
    });
    $("#entCalP").onclick = function () { ST.mes.setMonth(ST.mes.getMonth() - 1); pintarCal(); };
    $("#entCalN").onclick = function () { ST.mes.setMonth(ST.mes.getMonth() + 1); pintarCal(); };
    window.addEventListener("beforeprint", function () { $$("details.esec").forEach(function (d) { d.open = true; }); });
  }

  /* ---------- Integración con el manual ---------- */
  var montado = false, iniciado = false;
  function iniciar() {
    if (!montado) montado = montar();
    if (!montado || !MX.dni || !MX.can("ent")) return;
    if (iniciado) return;
    iniciado = true;
    pintarLista(); pintarDinamico();
    cargarLista().then(function () {
      var sel = leerSel();
      if (sel && !ST.ficha) abrirId(sel, true);
    });
  }
  document.addEventListener("manual:login", iniciar);
  document.addEventListener("manual:sheet", function (e) {
    ST.sheet = e.detail;
    if (String(e.detail).indexOf("ent-") === 0) { iniciar(); if (iniciado && e.detail === "ent-aprendices") cargarLista(); }
  });
  if (MX.perfil) iniciar();

  /* ---------- Estilos ---------- */
  var css = [
    ".ent{--ok:#2E9E45;--okS:#E8F6EA;--ko:#C62828;--koS:#FDECEA}",
    ".ent .hint{font-size:12.5px;color:var(--muted);margin:0 0 12px}",
    ".ebtn{border:1.5px solid var(--ink);background:#fff;color:var(--ink);border-radius:999px;padding:8px 14px;font:700 13px Poppins,system-ui;cursor:pointer}",
    ".ebtn.gold{background:var(--gold);border-color:var(--gold);color:#fff}",
    ".emut{color:var(--muted);font-size:13px}.eerr{color:var(--ko);font-weight:700;font-size:13px;min-height:4px;margin-top:6px}",
    ".eadd{display:flex;gap:10px;flex-wrap:wrap}.eadd input{flex:1;min-width:180px;font:700 16px Poppins,system-ui;padding:10px 14px;border:2px solid #d5d6d3;border-radius:12px;outline:none}.eadd input:focus{border-color:var(--gold)}",
    ".eaps{display:grid;grid-template-columns:repeat(auto-fill,minmax(230px,1fr));gap:10px;margin-top:14px}",
    ".eap{text-align:left;background:#fff;border:1.5px solid #e1dbd2;border-radius:14px;padding:12px 14px;display:flex;flex-direction:column;gap:5px;cursor:pointer;font-family:inherit;color:var(--ink)}",
    ".eap:hover{border-color:var(--gold)}.eap.on{border-color:var(--gold);box-shadow:0 0 0 3px var(--gold-soft)}",
    ".eap-n{font-weight:800;font-size:14.5px}.eap-n em{font-style:normal;background:var(--ink);color:#fff;border-radius:999px;font-size:10px;padding:1px 8px;margin-left:4px;vertical-align:2px}.eap-m{font-size:12px;color:var(--muted)}",
    ".ebar{height:7px;background:#ece7df;border-radius:9px;overflow:hidden}.ebar i{display:block;height:100%;background:var(--gold);border-radius:9px;transition:width .3s}",
    ".eficha{display:grid;grid-template-columns:repeat(2,1fr);gap:10px}",
    ".eficha label{display:flex;flex-direction:column;gap:3px;border:1.5px solid #e1dbd2;border-radius:999px;padding:8px 18px;background:#fff}",
    ".eficha label span{font-size:10.5px;font-weight:800;letter-spacing:1px;text-transform:uppercase;color:var(--gold)}",
    ".eficha label b{font-size:14.5px}.eficha label small{font-size:11px;color:var(--muted)}",
    ".eficha input{border:none;outline:none;font:600 14px Poppins,system-ui;color:var(--ink);background:transparent;padding:0}",
    ".eacts{display:flex;gap:10px;flex-wrap:wrap;margin:14px 0}",
    ".ekpis{display:grid;grid-template-columns:repeat(4,1fr);gap:10px}",
    ".ekpi{background:var(--ink);color:#fff;border-radius:14px;padding:12px 14px;display:flex;flex-direction:column;gap:3px}",
    ".ekpi b{font-size:24px;font-weight:900;color:var(--gold2);line-height:1}.ekpi small{font-size:11px;font-weight:800;letter-spacing:1px;text-transform:uppercase}.ekpi span{font-size:11.5px;color:#cfc9c4}.ekpi .ebar{background:#4c4748;margin-top:4px}",
    ".eobsadd{display:flex;gap:10px;align-items:flex-start;margin-bottom:10px}.eobsadd textarea{flex:1;font:500 14px Poppins,system-ui;padding:10px 12px;border:2px solid #d5d6d3;border-radius:12px;resize:vertical;outline:none;min-width:0}.eobsadd textarea:focus{border-color:var(--gold)}",
    ".eobs{border-left:3px solid var(--gold);background:#faf8f5;border-radius:0 10px 10px 0;padding:6px 12px;margin-bottom:6px}.eobs small{font-size:11px;color:var(--muted);font-weight:700}.eobs p{font-size:13.5px;white-space:pre-wrap}",
    ".ehd{margin-top:12px}.ehd summary{cursor:pointer;font-weight:800;font-size:13px;color:var(--ink)}",
    ".ehist{display:flex;flex-direction:column;gap:4px;margin-top:8px;max-height:420px;overflow:auto}",
    ".eh{display:grid;grid-template-columns:150px 1fr auto;gap:8px;align-items:baseline;font-size:12.5px;border-bottom:1px dashed #e1dbd2;padding:4px 0}.eh small{color:var(--muted);font-weight:700}.eh em{grid-column:2/4;font-size:12px;color:var(--muted)}.eh.tmp{opacity:.55}",
    ".hv{font-weight:800;font-size:11.5px;white-space:nowrap}.hv.si{color:var(--ok)}.hv.no{color:var(--ko)}.hv.cl{color:var(--muted)}.hv.f{color:var(--ink);font-weight:600;white-space:normal}",
    ".eband{display:flex;align-items:center;gap:14px;flex-wrap:wrap;background:var(--ink);color:#fff;border-radius:16px;padding:12px 16px;margin-bottom:16px;border-left:6px solid var(--gold)}",
    ".eband>div:first-child{flex:1;min-width:180px;display:flex;flex-direction:column}.eband small{font-size:10.5px;font-weight:800;letter-spacing:1.5px;text-transform:uppercase;color:var(--gold2)}.eband b{font-size:17px;font-weight:900}.eband span{font-size:12.5px;color:#d9dbde}",
    ".eband-k{text-align:center}.eband-k b{display:block;font-size:20px;color:var(--gold2)}.eband .ebtn{background:transparent;color:#fff;border-color:rgba(255,255,255,.5)}",
    ".eempty{background:#fff;border:1.5px dashed var(--gold);border-radius:16px;padding:22px;text-align:center}.eempty b{font-size:17px}.eempty p{color:var(--muted);font-size:13.5px;margin:4px 0 12px}",
    ".esec{background:#fff;border:1.5px solid #e1dbd2;border-radius:14px;margin-top:10px;overflow:hidden}.esec.done{border-color:var(--ok)}",
    ".esec summary{display:grid;grid-template-columns:1fr auto 90px;gap:12px;align-items:center;padding:12px 16px;cursor:pointer;list-style:none}.esec summary::-webkit-details-marker{display:none}",
    ".es-t{display:flex;flex-direction:column}.es-t b{font-size:14.5px;font-weight:800;text-transform:uppercase}.es-t small{font-size:12px;color:var(--muted)}.es-n{font-weight:900;font-size:13px}.esec.done .es-n{color:var(--ok)}.esec.done .ebar i{background:var(--ok)}",
    ".es-b{padding:0 16px 14px}.es-b h5,.edsec h5{font-size:11.5px;font-weight:800;letter-spacing:1px;text-transform:uppercase;color:var(--gold);margin:12px 0 6px}",
    ".eitems{display:grid;grid-template-columns:1fr 1fr;gap:8px}",
    ".eit{display:flex;gap:10px;align-items:flex-start;text-align:left;border:1.5px solid #e1dbd2;border-radius:12px;padding:9px 12px;background:#fff;font-family:inherit;color:var(--ink);cursor:pointer;transition:.15s}",
    ".eit:hover{border-color:var(--gold)}.eit .ebx{flex:none;width:24px;height:24px;border-radius:50%;border:2px solid var(--gold);display:flex;align-items:center;justify-content:center;color:transparent;font-weight:900;font-size:13px}",
    ".eit.ok{border-color:var(--ok);background:var(--okS)}.eit.ok .ebx{background:var(--ok);border-color:var(--ok);color:#fff}.eit.tmp{opacity:.6}",
    ".eit-t{display:flex;flex-direction:column;font-size:13.5px}.eit-t b{font-weight:700}.eit-t small{font-size:12px;color:var(--muted)}.eit-t em{font-style:normal;font-size:11px;font-weight:700;color:var(--ok);margin-top:2px}",
    ".ecal button{font-family:inherit}.ecal button.ok{background:var(--ok);color:#fff}.ecal button.part{background:var(--gold-soft);box-shadow:inset 0 0 0 2px var(--gold)}.ecal button.no{background:var(--ko);color:#fff}",
    ".ecal button.fut{opacity:.35;cursor:default}.ecal button.fuera:not(.ok):not(.no):not(.part){opacity:.6}.ecal button.hoy{outline:2.5px solid var(--ink);outline-offset:-2px}.ecal button.sel{transform:scale(1.12);box-shadow:0 4px 10px rgba(0,0,0,.25);z-index:1}",
    ".ecal .eo{position:absolute;top:4px;right:4px;width:6px;height:6px;border-radius:50%;background:var(--ink)}.ecal button.ok .eo,.ecal button.no .eo{background:#fff}",
    ".cal-leg .lok{background:#2E9E45}.cal-leg .lpa{background:var(--gold-soft);box-shadow:inset 0 0 0 2px var(--gold)}.cal-leg .lno{background:#C62828}",
    ".eobsbox{background:#fff;border:1.5px solid #e1dbd2;border-radius:16px;padding:12px;margin-top:12px}.eobsbox>b{display:block;font-size:13px;margin-bottom:8px}",
    "#entDWrap>*{min-width:0}",
    "#entDia{background:#fff;border:1.5px solid #e1dbd2;border-radius:16px;padding:16px;min-width:0}",
    ".edh{display:flex;justify-content:space-between;align-items:flex-end;gap:10px;margin-bottom:8px}.edh small{font-size:10.5px;font-weight:800;letter-spacing:1.5px;text-transform:uppercase;color:var(--gold)}.edh h4{font-size:19px;font-weight:900}.edh-k{text-align:right}.edh-k b{font-size:20px;font-weight:900}.edh-k small{display:block}",
    ".edh-a{display:flex;gap:10px;align-items:center;flex-wrap:wrap;margin:12px 0 4px}",
    ".edsec{margin-top:14px}.eds-h{display:flex;align-items:baseline;gap:8px;background:var(--ink);color:#fff;border-radius:10px;padding:7px 12px}.eds-h b{font-size:13px;text-transform:uppercase;flex:1}.eds-h small{font-size:11.5px;color:var(--gold2)}.eds-h span{font-weight:900;font-size:12.5px}",
    ".erow{display:flex;align-items:center;gap:10px;border-bottom:1px solid #efeae3;padding:7px 4px}.er-t{flex:1;display:flex;flex-direction:column;font-size:13.5px;min-width:0}.er-t b{font-weight:700}.er-t small{font-size:12px;color:var(--muted)}.er-t em{font-style:normal;font-size:11px;font-weight:700;color:var(--muted)}",
    ".eseg{display:flex;gap:6px;flex:none}.eseg button{width:40px;height:36px;border-radius:10px;border:1.5px solid #d5d6d3;background:#fff;font-weight:900;font-size:16px;color:var(--muted);cursor:pointer}",
    ".erow.si .eseg button[data-v=si]{background:var(--ok);border-color:var(--ok);color:#fff}.erow.no .eseg button[data-v=no]{background:var(--ko);border-color:var(--ko);color:#fff}.erow.si .er-t em{color:var(--ok)}.erow.no .er-t em{color:var(--ko)}.erow.no{background:var(--koS)}",
    "@media screen and (max-width:900px){.eficha,.eitems{grid-template-columns:1fr}.ekpis{grid-template-columns:1fr 1fr}.esec summary{grid-template-columns:1fr auto}.esec summary .ebar{grid-column:1/3}.eh{grid-template-columns:1fr auto}.eh span{grid-column:1/3;grid-row:2}.eh em{grid-column:1/3}.eband-k{display:none}}",
    "@media print{.ent .eadd,.ent #entErr,.eacts,.eobsadd,.edh-a,.eseg,.eband .ebtn,.ehd,.cal-h button{display:none!important}.esec{break-inside:avoid}.esec summary .ebar{display:none}.eit{padding:4px 8px}.eit-t{font-size:10.5px}}"
  ].join("\n");
  var st = document.createElement("style"); st.textContent = css; document.head.appendChild(st);
})();
