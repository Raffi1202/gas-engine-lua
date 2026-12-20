-- Gas Engine Carb: Seite 1 «Motor» nach der Linie: drei Kästen ZYLINDER (1 bis 5 Säulen), DREHZAHL (Grossinstrument,
-- Aussenradius 118, Strich 21) und KRAFTSTOFF (Tank-Säule), darunter die Fusszeile mit Höhe, Steigen und Speed.
-- Nicht zugewiesene Sensoren werden ausgeblendet; zugewiesene ohne Wert zeigen einen Strich.
-- Raster (Entwurf 800 × 480): Kästen ab y 82, 247 / 282 / 247 breit, 330 hoch; Fusszeile y 418, 56 hoch.
-- Ohne Höhe, Steigen und Speed entfällt die Fusszeile, die Kästen reichen bis 474.
local S = {}
local floor, max, min, sin, cos, rad = math.floor, math.max, math.min, math.sin, math.cos, math.rad

-- Farbe einer Zylindertemperatur. Ohne eingetragene Grenzwerte bleibt sie neutral.
local function zone(C, g, t)
  if t == nil then return C.grau end
  if not (g.chtKalt or g.chtWarn or g.chtAlarm) then return C.neutral end
  if g.chtAlarm and t >= g.chtAlarm then return C.rot end
  if g.chtWarn and t >= g.chtWarn then return C.orange end
  if g.chtKalt and t < g.chtKalt then return C.akzent end
  return C.gruen
end

local function anteil(x, von, bis)
  return min(1, max(0, (x - von) / (bis - von)))
end

-- ZYLINDER: je Zylinder eine Säule mit Deckel, Kühlrippen, Füllung in der Zonenfarbe und Max-Marke, darunter die
-- Temperatur (28 fett, mit Trendpfeil); Fusszeile «Diff … | Max …» 13.
local function zylinder(w, L, Z, x0, b, top, h)
  local C, s, v, g, hoch, c = Z.C, L.s, w.v, w.g, w.hoch, w.cfg
  local n = w.nZyl or 2
  local cw, bt, bh = b * (n == 5 and 0.12 or n == 4 and 0.15 or n == 3 and 0.19 or n == 1 and 0.30 or 0.24), top + 64 * s, h * 0.46
  local tg = n == 5 and 17 or n == 4 and 20 or n == 3 and 24 or 28            -- Schriftgrösse der Temperatur
  local rp = (n == 5 and 6 or 9) * s                              -- Kühlrippen: Überstand je Seite
  local re = n >= 4 and 0 or 1                                     -- runde Ecken nur bis 3 Säulen (Befehle je Bild)
  -- Schrift für Zahl + Pfeil und Einheit «°C» (nur wenn sie mit Abstand passt): je Fenster, Säulenzahl und Breite
  -- einmal ausmessen. rawget: Studio-Plätze erben sonst über __index die Werte der Vollbild-Seite.
  local zc = rawget(L, "zylC")
  if not zc then zc = {}; L.zylC = zc end
  local k = n * 4096 + floor(b)
  local zo, grad, zg = zc[k], zc[-k], zc[k + 0.5]                 -- Schrift ohne / mit Trendpfeil
  if not zo then
    zo = tg
    while zo > 12 and Z.breite(L, "888 °C", zo) + 4 * s > b / n do zo = zo - 2 end
    grad = Z.breite(L, "888 °C", zo) + 4 * s <= b / n and " °C" or ""
    zg = zo
    while zg > 12 and Z.breite(L, "888" .. grad, zg) + 16 * s > b / n - 2 * s do zg = zg - 2 end
    zc[k], zc[-k], zc[k + 0.5] = zo, grad, zg
  end
  local fh = max(1, floor(3 * s + 0.5))
  local rd = max(1, floor(1.5 * s))
  -- Lage der Kühlrippen je Fenster und Kastengrösse einmal rechnen (Befehlsgrenze, bis 5 × 8 Rippen)
  local rk = k * 8192 + floor(top) * 4 + floor(h)
  local ry = zc[rk]
  if not ry then
    ry = {}
    for j = 1, 8 do ry[j] = floor(bt + 4 * s + bh * j / 9 - 1.5 * s) end
    zc[rk] = ry
  end
  -- Namen Z1 … Z5 direkt (eine Schrift, eine Farbe)
  local nh = Z.schrift(L, 15)
  lcd.color(C.titel)
  local ny = floor(top + 41 * s - nh / 2)
  for i = 1, n do
    lcd.drawText(floor(x0 + b * (n == 2 and (i == 1 and 0.27 or 0.73) or (i - 0.5) / n)), ny, Z.ue("Z" .. i), CENTERED)
  end
  local rect = lcd.drawFilledRectangle
  for i = 1, n do
    local cx = x0 + b * (n == 2 and (i == 1 and 0.27 or 0.73) or (i - 0.5) / n)
    local da = c["cht" .. i]
    local temp = v["cht" .. i]
    local zm = hoch["cht" .. i]
    local farbe = zone(C, g, temp)
    Z.rechteck(cx - 4 * s, bt - 14 * s, 8 * s, 10 * s, C.grau)
    local fx, fb = floor(cx - cw / 2 - rp), floor(cw + 2 * rp + 0.5)
    if re == 1 then Z.rund(cx - cw * 0.42, bt - 5 * s, cw * 0.84, 8 * s, 3 * s, C.grau) end
    lcd.color(C.grau)
    if re == 0 then lcd.drawFilledRectangle(floor(cx - cw * 0.42), floor(bt - 5 * s), floor(cw * 0.84), floor(8 * s)) end   -- Deckel
    for j = 1, 8 do rect(fx, ry[j], fb, fh) end   -- Kühlrippen
    if re == 1 then
      Z.rahmen(cx - cw / 2, bt + 4 * s, cw, bh, 4 * s, C.grau, C.leer, rd)
    else                                                           -- Rohr mit Rand, eckig: direkt zwei Rechtecke
      local rx, ry, rb, rh = floor(cx - cw / 2), floor(bt + 4 * s), floor(cw), floor(bh)
      lcd.drawFilledRectangle(rx, ry, rb, rh)
      lcd.color(C.leer)
      lcd.drawFilledRectangle(rx + rd, ry + rd, rb - 2 * rd, rh - 2 * rd)
    end
    if temp then
      local fhh = (bh - 4) * anteil(temp, g.chtVon, g.chtBis)
      Z.rechteck(cx - cw / 2 + 2, bt + 4 * s + 2 + (bh - 4) - fhh, cw - 4, fhh, farbe)
    end
    if zm then
      local ym = bt + 4 * s + bh * (1 - anteil(zm, g.chtVon, g.chtBis))
      Z.rechteck(cx - cw / 2 - 3 * s, ym - 1, cw + 6 * s, 2, C.mark)
    end
    local ty = bt + bh + 30 * s
    if temp then
      local tr = v["trend" .. i] or 0
      local t = Z.zahl(temp, 0) .. grad
      if tr == 0 then
        Z.text(L, cx, ty, t, zo, farbe, CENTERED, b / n - 4 * s, true)   -- Abstand zur Nachbarspalte
      else
        local tb = Z.breite(L, t, zg)
        local x = cx - (tb + 16 * s) / 2
        Z.text(L, x, ty, t, zg, farbe, LEFT, nil, true)
        Z.pfeil(x + tb + 3 * s, ty, 6 * s, tr, farbe)
      end
    elseif da then
      Z.strich(L, cx, ty, tg, C.grau, CENTERED)
    end
  end
  local teil = {}
  if v.chtDiff then teil[#teil + 1] = "Diff " .. Z.zahl(v.chtDiff, 0) .. " °C" end
  local hm
  for i = 1, n do local x = hoch["cht" .. i]; if x and (hm == nil or x > hm) then hm = x end end
  if hm and not L.klein then teil[#teil + 1] = "Max " .. Z.zahl(hm, 0) .. " °C" end
  if #teil > 0 then
    Z.text(L, x0 + b / 2, top + h - 19 * s, table.concat(teil, " | "), 13, v.diffWarn and C.orange or C.grau, CENTERED,
      b - 12 * s)
  end
end

-- DREHZAHL: Grossinstrument (Bogen 270°, Aussenradius 118, Strich 21, Wertbogen 13 schmaler), Wert 42 fett, «U/min»
-- 12, «MAX …» 12; unten GAS mit Wert und Balken (Akzent).
local function drehzahl(w, L, Z, x0, b, top, h)
  local C, s, v, g, hoch = Z.C, L.s, w.v, w.g, w.hoch
  local mitGas = w.cfg.gas ~= nil
  local cx = x0 + b / 2
  local cy = mitGas and (top + 150 * s + (h - 330 * s) * 0.3) or (top + h * 0.5 + 10 * s)
  local r2 = min(118 * s, b * 0.44)
  local r1 = r2 - 21 * s
  local skala = g.rpmSkala
  local function a(x) return 225 + 270 * min(1, max(0, x / skala)) end
  local warn = g.rpmWarn and min(g.rpmWarn, skala) or nil
  local alarm = g.rpmAlarm and min(g.rpmAlarm, skala) or nil
  local gut = warn or alarm
  local leer = (g.laeuftAb > 0) and min(g.laeuftAb, gut or skala) or 0
  Z.bogen(cx, cy, r1, r2, a(0), a(skala), C.spur)
  if gut then Z.bogen(cx, cy, r1, r2, a(leer), a(gut), C.dgruen) end
  if warn then Z.bogen(cx, cy, r1, r2, a(warn), a(alarm or skala), C.dorange) end
  if alarm then Z.bogen(cx, cy, r1, r2, a(alarm), a(skala), C.drot) end
  local rpm = v.rpm
  local farbe = gut and C.gruen or C.akzent
  if rpm and alarm and rpm >= alarm then farbe = C.rot elseif rpm and warn and rpm >= warn then farbe = C.orange end
  if rpm and rpm > 0 then Z.bogen(cx, cy, r1 + 4 * s, r2 - 4 * s, a(0), a(rpm), farbe) end
  if hoch.rpm then
    local wi = rad(a(hoch.rpm))
    local sx, sy = sin(wi), -cos(wi)
    local ra, rb = r1 - 4 * s, r2 + 5 * s
    lcd.color(C.mark)
    for d = -1, 1 do
      lcd.drawLine(floor(cx + ra * sx + d * sy), floor(cy + ra * sy - d * sx), floor(cx + rb * sx + d * sy),
        floor(cy + rb * sy - d * sx))
    end
  end
  if rpm then
    Z.text(L, cx, cy - 3 * s, Z.tausend(rpm), 42, (farbe == C.gruen or farbe == C.akzent) and C.weiss or farbe, CENTERED,
      r1 * 2 - 8 * s, true)
  elseif w.cfg.rpm then
    Z.strich(L, cx, cy - 3 * s, 42, C.grau, CENTERED)
  end
  Z.text(L, cx, cy + 30 * s, "U/min", 12, C.titel, CENTERED)
  if hoch.rpm then
    Z.text(L, cx, cy + 92 * s, "MAX " .. Z.tausend(hoch.rpm), 12, C.titel, CENTERED, b - 24 * s)
  end
  if mitGas then
    local by, bx, bw, bh = top + h - 34 * s, x0 + 16 * s, b - 30 * s, max(6, floor(14 * s))
    Z.text(L, bx, by - 14 * s, "GAS", 14, C.titel, LEFT)
    Z.wert(L, x0 + b - 14 * s, by - 14 * s, v.gas and (Z.zahl(v.gas, 0) .. " %"), 15, C.weiss, RIGHT, b * 0.5, true)
    Z.balken(L, bx, by, bw, bh, v.gas and v.gas / 100 or 0, C.akzent)
  end
end

-- KRAFTSTOFF: Druck mit Sollbereich (nur mit Drucksensor), Tank-Säule mit Reservelinie, daneben Prozent, Rest,
-- Verbrauch, Fluss und Restzeit, unten der Knopf VOLLGETANKT. nurTank: ohne Druck (Studio-Platz «tank»).
local function kraftstoff(w, L, Z, x0, b, top, h, nurTank)
  local C, s, v, g, tk, c = Z.C, L.s, w.v, w.g, w.tk, w.cfg
  local unten = top + h
  local y = top + 34 * s
  if c.druck and not nurTank then
    Z.text(L, x0 + 14 * s, y + 11 * s, "Druck", 14, C.titel, LEFT)
    local dx, dw, dy, dh = x0 + 14 * s, b * 0.58, y + 24 * s, max(6, floor(14 * s))
    Z.balken(L, dx, dy, dw, dh, 0, C.akzent)
    local sk = g.druckSkala
    if g.druckVon then
      local a0 = min(1, g.druckVon / sk)
      local a1 = g.druckBis and min(1, g.druckBis / sk) or 1
      if a1 > a0 then Z.rechteck(dx + 1 + (dw - 2) * a0, dy + 1, (dw - 2) * (a1 - a0), dh - 2, C.dgruen) end
    end
    local druck = v.druck
    local df = g.druckVon and C.gruen or C.akzent
    local m = w.meld
    if (m.druckA and m.druckA.an) then df = C.rot elseif (m.druckW and m.druckW.an) then df = C.orange end
    if druck then
      Z.rechteck(dx + 2, dy + 2, (dw - 4) * min(1, max(0, druck / sk)), dh - 4, df)
      Z.text(L, x0 + b - 12 * s, dy + dh / 2, Z.zahl(druck, w.dz.druck or 1) .. " " .. (w.eh.druck or ""), 17,
        df == C.akzent and C.weiss or df, RIGHT, b - dw - 30 * s, true)
    else
      Z.strich(L, x0 + b - 12 * s, dy + dh / 2, 17, C.grau, RIGHT)
    end
    y = dy + dh + 24 * s
  end
  -- Tank-Säule
  local tx, tw = x0 + 14 * s, 46 * s
  local th = unten - y - 14 * s
  local proz = tk.proz
  local tf = C.neutral
  if proz and (g.tankRes or g.tankLeer) then
    local m = w.meld
    tf = (m.tankLeer and m.tankLeer.an) and C.rot or ((m.tankRes and m.tankRes.an) and C.orange or C.gruen)
  end
  Z.rahmen(tx, y, tw, th, 6 * s, C.grau, C.leer, max(1, floor(1.5 * s)))
  if proz then
    local fh = (th - 6) * proz / 100
    Z.rechteck(tx + 3, y + 3 + (th - 6) - fh, tw - 6, fh, tf)
  end
  if g.tankRes then
    local ry = floor(y + th * (1 - g.tankRes / 100))
    local x, xe = floor(tx - 4 * s), floor(tx + tw + 4 * s)
    lcd.color(C.orange)
    while x < xe do
      lcd.drawFilledRectangle(x, ry, min(4, xe - x), max(1, floor(1.5 * s)))
      x = x + 7
    end
  end
  -- Texte rechts der Säule (Abstände nach der Skizze, ab der Säulenoberkante)
  local lx = x0 + 76 * s
  local lb = x0 + b - lx - 10 * s
  if g.tank then
    Z.wert(L, lx, y + 17 * s, proz and (Z.zahl(proz, 0) .. " %"), 26, tf, LEFT, lb, true)
    Z.wert(L, lx, y + 44 * s, tk.rest and (Z.zahl(tk.rest, 0) .. " ml"), 16, C.weiss, LEFT, lb)
  else
    Z.text(L, lx, y + 17 * s, "Tankinhalt", 14, C.titel, LEFT, lb)
    Z.text(L, lx, y + 38 * s, "im Menü setzen", 14, C.titel, LEFT, lb)
  end
  local quelle = c.impulse or c.fluss
  if quelle then
    Z.text(L, lx, y + 75 * s, "Verbr. " .. Z.zahl(tk.verbr or 0, 0) .. " ml", 15, C.titel, LEFT, lb)
    if not L.klein then
      local fb = Z.text(L, lx, y + 99 * s, "Fluss ", 15, C.titel, LEFT)
      if tk.fluss then
        Z.text(L, lx + fb, y + 99 * s, Z.zahl(tk.fluss, 0) .. " ml/min", 15, C.titel, LEFT, lb - fb)
      else
        Z.strich(L, lx + fb + 2 * s, y + 99 * s, 15, C.grau, LEFT)
      end
    end
    local ky = unten - 51 * s                         -- Restzeit nur, wenn sie über dem Knopf Platz hat
    if y + 155 * s + 12 * s < ky then
      Z.text(L, lx, y + 133 * s, "Restzeit", 14, C.titel, LEFT, lb)
      Z.wert(L, lx, y + 155 * s, tk.restMin and ("ca. " .. Z.zahl(tk.restMin, 0) .. " min"), 19, C.weiss, LEFT, lb, true)
    end
  end
  -- Knopf (Rückfrage folgt; ein einzelnes Antippen ändert nichts); mindestens 32 Pixel hoch
  local kh = max(38 * s, L.tipp)
  Z.knopf(w, L, "vollgetankt", lx + 1 * s, unten - 13 * s - kh, x0 + b - lx - 14 * s, kh, "VOLLGETANKT", C.grau, false, 14)
end

-- Fusszeile: eine Kachel, bis drei Teile (Höhe, Steigen, Speed; nur mit Sensor), 1-px-Trenner.
-- Je Teil: Titel 14 links oben, Wert 22 fett links, «MAX …» 12 rechts oben (nur Höhe).
local FUSS = { "hoehe", "vario", "speed" }
local TITEL = { hoehe = "HÖHE", vario = "STEIGEN", speed = "SPEED" }

local function fuss(w, L, Z, fy, fh)
  local C, s, v, hoch, gp, c = Z.C, L.s, w.v, w.hoch, L.gp, w.cfg
  local teile = {}
  for _, k in ipairs(FUSS) do
    if c[k] then teile[#teile + 1] = k end
  end
  local n = #teile
  if n == 0 then return end
  local fb = L.W - 2 * gp
  Z.kachel(L, gp, fy, fb, fh)
  local tb = fb / n
  for i = 1, n do
    local k = teile[i]
    local x = gp + tb * (i - 1)
    if i > 1 then Z.rechteck(x, fy + 10 * s, 1, fh - 20 * s, C.rand) end
    local mb = 0
    if k == "hoehe" and hoch.hoehe then
      mb = Z.text(L, x + tb - 13 * s, fy + 15 * s, "MAX " .. Z.zahl(hoch.hoehe, 0) .. " " .. (w.eh.hoehe or ""), 12, C.titel,
        RIGHT, tb * 0.5)
    end
    Z.text(L, x + 14 * s, fy + 15 * s, TITEL[k], 14, C.titel, LEFT, tb - 30 * s - mb)
    local ym = fy + 39 * s
    if k == "hoehe" then
      Z.wert(L, x + 14 * s, ym, v.hoehe and (Z.zahl(v.hoehe, 0) .. " " .. (w.eh.hoehe or "")), 22, C.weiss, LEFT, tb - 28 * s, true)
    elseif k == "vario" then
      if v.vario then
        local t = Z.zahl(v.vario, w.dz.vario or 1)
        if v.vario > 0 then t = "+" .. t end
        t = t .. " " .. (w.eh.vario or "")
        local r = (v.vario > 0.05) and 1 or ((v.vario < -0.05) and -1 or 0)
        local px = x + 14 * s
        if r ~= 0 then
          Z.pfeil(px, ym, 6 * s, r, C.weiss)
          px = px + 18 * s
        end
        Z.wert(L, px, ym, t, 22, C.weiss, LEFT, x + tb - 14 * s - px, true)
      else
        Z.strich(L, x + 14 * s, ym, 22, C.grau, LEFT)
      end
    else
      Z.wert(L, x + 14 * s, ym, v.speed and (Z.zahl(v.speed, 0) .. " " .. (w.eh.speed or "")), 22, C.weiss, LEFT, tb - 28 * s, true)
    end
  end
end

function S.zeichne(w, L, Z)
  local W, top, gp, c, s = L.W, L.y0, L.gp, w.cfg, L.s
  local mitFuss = c.hoehe or c.vario or c.speed
  local fh = floor(56 * s)
  local fy = L.H - gp - fh
  local unten = mitFuss and (fy - gp) or (L.H - gp)
  local h = unten - top
  local frei = W - 4 * gp                              -- Spalten 247 / 282 / 247 (Entwurf)
  local b1 = floor(frei * 247 / 776)
  local b3 = b1
  local b2 = frei - b1 - b3
  local x1, x2 = gp, gp + b1 + gp
  local x3 = x2 + b2 + gp
  Z.kasten(L, x1, top, b1, h, "ZYLINDER")
  Z.kasten(L, x2, top, b2, h, "DREHZAHL")
  Z.kasten(L, x3, top, b3, h, "KRAFTSTOFF")
  zylinder(w, L, Z, x1, b1, top, h)
  drehzahl(w, L, Z, x2, b2, top, h)
  kraftstoff(w, L, Z, x3, b3, top, h)
  if mitFuss then fuss(w, L, Z, fy, fh) end
end

-- Für Studio-Plätze «zylinder» und «tank» (ansicht.lua)
S.zylinder, S.kraftstoff = zylinder, kraftstoff

return S
