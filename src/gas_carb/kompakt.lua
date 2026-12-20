-- Gas Engine Carb: Kompaktansicht nach der Linie für das Ethos-Layout «ein Widget mit Kopf- und Fussleiste» (gemessen
-- 784 x 316 bei X20/X18RS, 630 x 258 bei X14, 472 x 210 bei X18 und Twin X Lite). Modellname und Senderakku zeigt
-- Ethos in seiner Kopfzeile.
-- Leiste 36: Motorlaufzeit des Flugs (18), Zustand (OK, WARNUNG, ALARM, KEINE DATEN), Motor-Pille (ZÜND. AUS grüner
-- Rand, ZÜND. EIN oranger Rand, LÄUFT bzw. WARMLAUF Akzent gefüllt; Entscheid 8 A), CHOKE, rechts der Empfang (15).
-- Warnungen und Hinweise ersetzen die Pillen. Seite 1: 4 Ringe (Drehzahl, heissester Zylinder, Tank, Akku; 48 / 9)
-- und 8 Felder in zwei Reihen (die ersten 8 mit Sensor). Seiten 2 und 3 zeichnen seite2.lua und seite3.lua im
-- Kompaktraster unter derselben Leiste. Zeichnet nur. Texte deutsch, Englisch übersetzt Z.text (texte.lua).
-- Gleiche Datei bei Gas Engine ECU und Gas Engine Carb: Felder ohne Sensor (z. B. Druck beim Vergaser) entfallen.
local K = {}
local floor, max, min = math.floor, math.max, math.min

local function anteil(x, von, bis)
  if x == nil or bis == nil or von == nil or bis <= von then return 0 end
  return min(1, max(0, (x - von) / (bis - von)))
end

local ZUSTAND_FARBE = { ok = "gruen", warnung = "orange", alarm = "rot" }

-- Schmale Leiste oben (auch für Studio-Ansichten in der Kompaktgrösse)
local function leiste(w, L, Z, sb)
  local C, s, W, v, T = Z.C, L.s, L.W, w.v, w.T
  Z.rechteck(0, 0, W, sb, C.kachel)
  local x = 8 * s
  local zt = Z.zeit(w.sl and w.sl.t or 0)                -- Motorlaufzeit des laufenden Flugs
  Z.text(L, x, sb / 2, zt, 18, C.weiss, LEFT, nil, true)
  x = x + Z.breite(L, zt, 18) + 12 * s
  local rt = v.rssi and Z.empfang(w.rssiArt or "RSSI", v.rssi, w.eh.rssi) or nil
  local rb = 0
  if rt then
    rb = Z.breite(L, rt, 15)
    Z.text(L, W - 8 * s, sb / 2, rt, 15, C.weiss, RIGHT)
  end
  local rest = W - 8 * s - rb - 12 * s
  local ph = max(18, floor(26 * s))
  local py = floor((sb - ph) / 2)
  local gr = ph * 0.92 / (1.25 * s)
  -- Warnung oder Hinweis statt der Pillen
  local mt, mf, tf
  if (w.nAktiv or 0) > 0 and w.meldText and w.meldText ~= "" then
    mt, mf, tf = w.meldText, w.stufe == 2 and C.rot or C.orange, w.stufe == 2 and C.auf or C.dunkel
  elseif w.hinweis or w.studioT then
    mt, mf, tf = w.hinweis or w.studioT, w.hinweis and C.akzent or C.orange, C.dunkel
  end
  if mt and rest - x > 40 then
    -- zu lang: hintere Meldungen weglassen (wichtigste stehen vorne), sonst Zeichen kürzen
    local platz = rest - x - 14 * s
    while Z.breite(L, mt, 16) > platz and mt:find(" | ", 1, true) do
      mt = mt:gsub(" | [^|]*$", "")
    end
    Z.rund(x, py, rest - x, ph, ph / 2, mf)
    Z.text(L, x + (rest - x) / 2, sb / 2, mt, 16, tf, CENTERED, rest - x - 12 * s)
    return
  end
  local ab = max(4, floor(6 * s))
  local function pille(t, fb, voll, mind)
    local b = max(mind or 0, Z.breite(L, t, gr) + ph * 0.8)
    if x + b > rest then b = rest - x end
    if b < ph * 1.5 then return end
    Z.pille(L, x, py, b, ph, t, fb, voll, gr)
    x = x + b + ab
  end
  pille(T[w.zustand] or "", C[ZUSTAND_FARBE[w.zustand] or "grau"], not (w.stufe == 2 and w.blink), 90 * s)
  if v.motor == "laeuft" then pille(T.motorLaeuftK, C.akzent, true)
  elseif v.motor == "aus" then pille(T.motorAusK, C.gruen, false)
  elseif v.motor == "ein" then pille(T.motorEinK, C.orange, false) end
  if v.choke then
    pille(w.chokeWarn and "CHOKE AUS!" or "CHOKE", w.chokeWarn and C.orange or C.akzent, w.chokeWarn)
  end
end

-- Stufe aus Warn- und Alarmgrenze (unter = Grenze nach unten), 0 = gut
local function stufe(x, warn, alarm, unter)
  if x == nil then return 0 end
  local function jenseits(g) if g == nil then return false end if unter then return x < g end return x >= g end
  if jenseits(alarm) then return 2 end
  if jenseits(warn) then return 1 end
  return 0
end
local function an(m, k) return m[k] and m[k].an end

-- Akkuname der Seite 2 als Titel (Gross wie alle Titel)
function K.zeichne(w, L, Z)
  local C, W, H, s, v, g, c, tk = Z.C, L.W, L.H, L.s, w.v, w.g, w.cfg, w.tk
  local gp = L.gp
  local y1, hr, br = L.y0, L.ringH, L.spB
  local m = w.meld
  -- 1 Drehzahl
  local stR = stufe(v.rpm, g.rpmWarn, g.rpmAlarm, false)
  local gutR = g.rpmWarn or g.rpmAlarm
  Z.ring(L, Z.spalte(L, 1), y1, br, hr, { titel = "DREHZAHL", wert = v.rpm and Z.tausend(v.rpm), einheit = "U/min",
    anteil = anteil(v.rpm, 0, g.rpmSkala), farbe = Z.stufenFarbe(stR, gutR and C.gruen or C.akzent), st = stR,
    akzent = (gutR and v.rpm) and C.gruen or nil })
  -- 2 heissester Zylinder
  local zmax, zi
  for i = 1, w.nZyl or 2 do
    local x = v["cht" .. i]
    if x and (zmax == nil or x > zmax) then zmax, zi = x, i end
  end
  local gutZ = g.chtWarn or g.chtAlarm or g.chtKalt
  local stZ = stufe(zmax, g.chtWarn, g.chtAlarm, false)
  Z.ring(L, Z.spalte(L, 2), y1, br, hr, { titel = "ZYLINDER MAX", wert = zmax and Z.zahl(zmax, 0), einheit = "°C",
    anteil = anteil(zmax, g.chtVon, g.chtBis), farbe = Z.stufenFarbe(stZ, gutZ and C.gruen or C.grau),
    unten = zi and ("Z" .. zi), st = stZ, akzent = (gutZ and zmax) and C.gruen or nil })
  -- 3 Tank (ohne Tankinhalt: Verbrauch ohne Bogen; ohne Grenzen grau)
  if g.tank then
    local gutT = g.tankRes or g.tankLeer
    local stT = an(m, "tankLeer") and 2 or (an(m, "tankRes") and 1 or 0)
    Z.ring(L, Z.spalte(L, 3), y1, br, hr, { titel = "TANK", wert = tk.proz and Z.zahl(tk.proz, 0), einheit = "%",
      anteil = tk.proz and tk.proz / 100 or 0, farbe = Z.stufenFarbe(stT, gutT and C.gruen or C.grau),
      unten = tk.restMin and (Z.zahl(tk.restMin, 0) .. " min") or (tk.rest and (Z.zahl(tk.rest, 0) .. " ml")),
      st = stT, akzent = (gutT and tk.proz) and C.gruen or nil })
  else
    Z.ring(L, Z.spalte(L, 3), y1, br, hr, { titel = "VERBRAUCH", wert = Z.zahl(tk.verbr or 0, 0), einheit = "ml", anteil = 0 })
  end
  -- 4 erster Akku, der einen Wert liefert (tiefste Zelle bzw. Mittelwert je Zelle); sonst Empfängerspannung,
  -- sonst der erste zugewiesene Akku (zeigt dann einen Strich)
  local ai
  for i = 1, 3 do if c["lipo" .. i] ~= nil and ai == nil and w.akku[i].tief then ai = i end end
  if ai == nil and not v.rxBatt then
    for i = 1, 3 do if c["lipo" .. i] ~= nil and ai == nil then ai = i end end
  end
  if ai then
    local a = w.akku[ai]
    local stA = a.alarm and 2 or (a.warn and 1 or 0)
    local gutA = g.zWarn[ai] or g.zAlarm[ai]
    local lo, hi = g.zLeerA and g.zLeerA[ai] or g.zLeer, g.zVollA and g.zVollA[ai] or g.zVoll
    Z.ring(L, Z.spalte(L, 4), y1, br, hr, { titel = (g.aName and g.aName[ai]) or ("AKKU " .. ai),
      wert = a.tief and Z.zahl(a.tief, 2), einheit = "V", anteil = anteil(a.tief, lo, hi),
      farbe = Z.stufenFarbe(stA, C.gruen), unten = a.summe and (Z.zahl(a.summe, 1) .. " V"), st = stA,
      akzent = (gutA and a.tief) and C.gruen or nil })
  else
    Z.ring(L, Z.spalte(L, 4), y1, br, hr, { titel = "RXBATT", wert = v.rxBatt and Z.zahl(v.rxBatt, 2), einheit = "V",
      anteil = anteil(v.rxBatt, 4, 8.4) })
  end

  -- Streifen grün nur bei überwachtem Wert mit Messwert (ohne Wert Akzent). Felder: zwei Reihen zu vier, die ersten 8 mit Sensor; ohne Sensor entfällt das Feld, die anderen rücken nach
  local y2 = y1 + hr + gp
  local hf = floor((H - y2 - 2 * gp) / 2)
  local felder = {}
  local function add(t, wert, st, ueberwacht)
    if #felder < 8 then felder[#felder + 1] = { titel = t, wert = wert, st = st, akzent = (ueberwacht and wert) and C.gruen or nil } end
  end
  local quelle = c.impulse or c.fluss
  if c.druck then
    add("DRUCK", v.druck and (Z.zahl(v.druck, w.dz.druck or 1) .. " " .. (w.eh.druck or "")),
      an(m, "druckA") and 2 or (an(m, "druckW") and 1 or 0), g.druckVon or g.druckAlarm)
  end
  if c.ecuV then
    add("ECU", v.ecuV and (Z.zahl(v.ecuV, w.dz.ecuV or 1) .. " V"), an(m, "ecuA") and 2 or (an(m, "ecuW") and 1 or 0),
      g.ecuWarn or g.ecuAlarm)
  end
  local nz = 0
  for i = 1, w.nZyl or 2 do if c["cht" .. i] then nz = nz + 1 end end
  if nz >= 2 then add("ZYL.-DIFF", v.chtDiff and (Z.zahl(v.chtDiff, 0) .. " °C"), v.diffWarn and 1 or 0, g.chtDiff) end
  if quelle then
    add("DURCHFLUSS", tk.fluss and (Z.zahl(tk.fluss, 0) .. " ml/min"))
    add("VERBRAUCH", Z.zahl(tk.verbr or 0, 0) .. " ml")
  end
  if c.gas then add("GAS", v.gas and (Z.zahl(v.gas, 0) .. " %")) end
  if c.hoehe then add("HÖHE", v.hoehe and (Z.zahl(v.hoehe, 0) .. " " .. (w.eh.hoehe or ""))) end
  if c.vario then
    add("STEIGEN", v.vario and ((v.vario > 0 and "+" or "") .. Z.zahl(v.vario, w.dz.vario or 1) .. " " .. (w.eh.vario or "")))
  end
  if c.speed then add("SPEED", v.speed and (Z.zahl(v.speed, 0) .. " " .. (w.eh.speed or ""))) end
  if c.rxBatt then add("RXBATT", v.rxBatt and (Z.zahl(v.rxBatt, 2) .. " V")) end
  for i = 1, 8 do
    local sp, zl = (i - 1) % 4, floor((i - 1) / 4)
    local x, y = Z.spalte(L, sp + 1), y2 + zl * (hf + gp)
    if felder[i] then Z.feld(L, x, y, br, hf, felder[i]) else Z.kachel(L, x, y, br, hf) end
  end
end

K.leiste = leiste
return K
