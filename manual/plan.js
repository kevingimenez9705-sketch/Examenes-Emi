/* =====================================================================
   Manual operativo · Plan de carrera de la persona
   En la bienvenida: su nivel, lo que le falta y el aviso cuando completó
   el nivel (el examen se rinde en sala, cuando Capacitación la cita).
   Los datos salen de Supabase (plan_mio). El avance del manual se ve
   en vivo con lo que la persona va leyendo y tildando.
   ===================================================================== */
(function () {
  "use strict";
  var A = window.MANUAL_API;
  if (!A) return;
  var MARCA = A.MARCA, MX = A.MX, esc = A.esc, toast = A.toast;
  var NIVELES = ["Polivalente", "Entrenador", "Encargado de turno", "Gerente"];
  var EXAMEN = { entrenador: "Entrenador", encargado: "Encargado", gerente: "Gerente" };
  var PARTES = { 1: ["emp"], 2: ["emp", "ent"], 3: ["enc"], 4: ["ger"] };
  var NOMBRE_PARTE = { emp: "Empleado", ent: "Entrenador", enc: "Encargado", ger: "Gerente" };
  var COMO = {
    taller: "Se registra en el taller con tu DNI y el código del día",
    evaluacion: "La carga Capacitación",
    capacitacion: "La carga Capacitación",
    cronograma_aprendiz: "Se completa cuando tu entrenador termina los objetivos de tu cronograma",
    cronograma_entrenador: "Se completa cuando terminás los objetivos del cronograma de un aprendiz",
    examen: "Examen online"
  };
  var plan = null, avisado = false;

  function $(s, c) { return (c || document).querySelector(s); }

  function avanceManual(nivel) {
    var pm = A.partes ? A.partes() : {}, ps = PARTES[nivel] || [];
    return ps.map(function (p) {
      var x = pm[p] || { fichas: 0, fichasTot: 0, act: 0, actTot: 0 };
      return NOMBRE_PARTE[p] + ": " + x.fichas + "/" + x.fichasTot + " fichas" + (x.actTot ? " · " + x.act + "/" + x.actTot + " actividades" : "");
    }).join(" — ");
  }

  function pintar() {
    var box = $("#mxPlan");
    if (!box) return;
    if (!plan || !MX.perfil) { box.innerHTML = ""; return; }
    var nv = plan.nivel, ex = plan.examen ? EXAMEN[plan.examen] : null;
    var items = (plan.items || []).filter(function (i) { return i.nivel === nv && !i.gate; });
    var hechos = items.filter(function (i) { return i.ok; }).length;
    var aviso = "";
    if (plan.referente_zonal) {
      aviso = '<div class="pl-aviso ok"><b>★ ¡Nivel 4 completo!</b><p>Quedás como referente para subir a Gerente Zonal.</p></div>';
    } else if (!plan.sigue_plan) {
      aviso = '<div class="pl-aviso neutro"><b>Tu Nivel ' + nv + ' está aprobado por tu puesto.</b>' + (ex ? "<p>Podés rendir el examen de " + esc(ex) + " como hasta ahora.</p>" : "") + "</div>";
    } else if (plan.habilitado && ex) {
      aviso = '<div class="pl-aviso ok"><b>Capacitación te habilitó</b><p>Ya podés rendir el examen de ' + esc(ex) + ', sin citación. <a href="../index.html">Ir al examen</a></p></div>';
    } else if (plan.completo && ex) {
      aviso = plan.citado_hoy
        ? '<div class="pl-aviso ok"><b>Hoy estás citado/a a sala</b><p>Ya podés rendir el examen de ' + esc(ex) + '. <a href="../index.html">Ir al examen</a></p></div>'
        : '<div class="pl-aviso ok"><b>🎉 ¡Completaste el Nivel ' + nv + "!</b><p>Ya estás habilitado/a para el examen de " + esc(ex) + ". Capacitación te va a citar a sala para rendirlo.</p></div>";
    }
    var road = NIVELES.map(function (t, k) {
      var n = k + 1, c = n < nv ? "hecho" : n === nv ? "actual" : "";
      return '<span class="pl-n ' + c + '"><i>' + (n < nv ? "✓" : n) + "</i>" + esc(t) + "</span>";
    }).join("");
    var lista = items.map(function (i) {
      var det = i.ok ? (i.fuente === "puesto" ? "Aprobado por puesto" : i.fuente === "habilitado" ? "Habilitado por Capacitación" : i.fecha ? "Hecho el " + String(i.fecha).split("-").reverse().join("/") : "Hecho")
        : i.tipo === "manual" ? avanceManual(nv) : (COMO[i.tipo] || "");
      return '<div class="pl-it' + (i.ok ? " ok" : "") + '"><span class="pl-bx">' + (i.ok ? "✓" : "") + "</span><span><b>" + esc(i.nombre) + "</b><small>" + esc(det) + "</small></span></div>";
    }).join("");
    box.innerHTML =
      '<div class="blk pl"><div class="bh"><span class="nn">★</span><h3>Tu plan de carrera</h3></div>' +
      '<div class="pl-road">' + road + "</div>" + aviso +
      (plan.sigue_plan && !plan.referente_zonal
        ? '<p class="pl-sub">Nivel ' + nv + " · " + esc(NIVELES[nv - 1]) + (ex ? " · para rendir el examen de " + esc(ex) : "") + "</p>" +
          '<div class="pl-items">' + lista + "</div>" +
          '<div class="ready' + (hechos === items.length ? " full" : "") + '"><b>' + hechos + " de " + items.length + ' listos</b><div class="bar"><i style="width:' + (items.length ? Math.round(hechos / items.length * 100) : 0) + '%"></i></div></div>' +
          '<p class="pl-sub">¿Fuiste a un taller? <a href="../taller.html">Registrá tu asistencia con el código</a>.</p>'
        : "") +
      "</div>";
    if (plan.sigue_plan && plan.completo && !plan.habilitado && ex && !avisado) {
      avisado = true;
      toast("<b>🎉 Nivel " + nv + " completo</b> · Capacitación te va a citar a sala para el examen de " + esc(ex));
    }
  }

  function cargar() {
    if (!MX.dni || !MX.perfil) return;
    A.rpc("plan_mio", { p_marca: MARCA, p_dni: MX.dni }).then(function (p) { plan = p; pintar(); }).catch(function () { /* sin plan: no se muestra */ });
  }

  var refrescoT = null;
  document.addEventListener("manual:login", cargar);
  document.addEventListener("manual:sheet", function (e) { if (e.detail === "portada") cargar(); });
  // Al guardar progreso, el avance del manual se actualiza en vivo y el plan se vuelve a leer.
  document.addEventListener("manual:progreso", function () {
    pintar();
    clearTimeout(refrescoT);
    refrescoT = setTimeout(cargar, 2500);
  });
  if (MX.perfil) cargar();

  var css = [
    ".pl .pl-road{display:flex;flex-wrap:wrap;gap:8px;margin:4px 0 14px}",
    ".pl-n{display:inline-flex;align-items:center;gap:8px;border:1.5px solid #e1dbd2;border-radius:999px;padding:5px 14px 5px 5px;font-weight:700;font-size:13px;background:#fff;color:var(--muted)}",
    ".pl-n i{font-style:normal;width:26px;height:26px;border-radius:50%;display:grid;place-items:center;background:#ece7df;color:var(--ink);font-size:13px}",
    ".pl-n.hecho{color:var(--ink)}.pl-n.hecho i{background:#2E9E45;color:#fff}",
    ".pl-n.actual{border-color:var(--gold);color:var(--ink);box-shadow:0 0 0 3px var(--gold-soft)}.pl-n.actual i{background:var(--gold);color:#fff}",
    ".pl-aviso{border-radius:14px;padding:12px 16px;margin:0 0 12px;border:2px solid #2E9E45;background:#E8F6EA}",
    ".pl-aviso.neutro{border-color:#e1dbd2;background:#faf8f5}",
    ".pl-aviso b{display:block;font-size:16px}.pl-aviso p{margin:2px 0 0;font-size:14px}",
    ".pl-sub{font-size:13.5px;color:var(--muted);margin:8px 0}",
    ".pl-items{display:grid;grid-template-columns:1fr 1fr;gap:8px}",
    ".pl-it{display:flex;gap:10px;align-items:flex-start;border:1.5px solid #e1dbd2;border-radius:12px;padding:9px 12px;background:#fff;font-size:13.5px}",
    ".pl-it b{display:block;font-weight:700}.pl-it small{display:block;font-size:12px;color:var(--muted)}",
    ".pl-it .pl-bx{flex:none;width:22px;height:22px;border-radius:50%;border:2px solid var(--gold);display:grid;place-items:center;color:#fff;font-weight:900;font-size:12px}",
    ".pl-it.ok{border-color:#2E9E45;background:#E8F6EA}.pl-it.ok .pl-bx{background:#2E9E45;border-color:#2E9E45}",
    "@media screen and (max-width:900px){.pl-items{grid-template-columns:1fr}}",
    "@media print{#mxPlan{display:none}}"
  ].join("\n");
  var st = document.createElement("style"); st.textContent = css; document.head.appendChild(st);
})();
