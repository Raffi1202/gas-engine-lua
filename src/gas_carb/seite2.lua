-- Gas Engine Carb: Seite 2 «Elektrik» nach der Linie. Oben die Akkus (1 bis 3 Spalten), unten der Empfang je
-- Empfänger (RX1, RX2) und die Spezialkästen von Gas Engine: Stromweiche, RXBATT und Zündakku. Keine neuen
-- Sensorfelder. Vollbild: Akku-Zone y 82 bis 322, untere Reihe y 328 bis 474. Kompaktfenster: Akku-Zone y 41 bis
-- 191, untere Reihe y 196 bis 311. Ohne Spezialkasten hat der Empfang die ganze Breite (je Empfänger eine Spalte),
-- mit Spezialkasten die halbe (RX1 und RX2 untereinander, die Bänder nebeneinander).
-- Texte und Farben werden im wakeup vorbereitet (S.vorbereiten), paint zeichnet nur (Befehlsgrenze).
local S = {}
local floor, max, min = math.floor, math.max, math.min
local RBK = { "rbK1", "rbK2", "rbK3", "rbK4", "rbK5", "rbK6", "rbK7", "rbK8" }

local function zellFarbe(C, g, i, z)
  local wa, al = g.zWarn[i], g.zAlarm[i]
  if al and z < al then return C.rot end
  if wa and z < wa then return C.orange end
  return C.gruen
end

local function st(x, wa, al)
  if x == nil then return 0 end
  if al and x < al then return 2 end
  if wa and x < wa then return 1 end
  return 0
end

-- Empfangszeile: { Name, Wert, Anteil, Füllfarbe, MIN-Text, Stufe }
local function zeile(Z, name, x, e, stufe, mn)
  return { name, x and (string.format("%.0f", x) .. " " .. e), x and max(0, min(1, x / 100)),
    Z.stufenFarbe(stufe, Z.C.gruen), mn and ("MIN " .. string.format("%.0f", mn)), stufe }
end

local function vorab(Z, t) if t then Z.vorab(t) end end

-- Balken wie Z.balken der Linie (Spur, Füllung 2 px eingezogen), Ecken nur abgeschrägt statt Radius 3: zwei
-- Rechtecke statt vier Kreisen (Befehlsgrenze, bis 14 Balken je Bild). senk = senkrecht (Füllung von unten).
local function balken(x, y, b, h, anteil, farbe, spur, senk)
  x, y, b, h = floor(x), floor(y), floor(b), floor(h)
  if b < 4 or h < 4 then return end
  local l = lcd
  local rect = l.drawFilledRectangle
  l.color(spur)
  rect(x + 1, y, b - 2, h)
  rect(x, y + 1, b, h - 2)
  if anteil and anteil > 0 then
    l.color(farbe)
    if senk then
      local f = max(2, floor((h - 4) * min(1, anteil)))
      rect(x + 2, y + h - 2 - f, b - 4, f)
    else
      rect(x + 2, y + 2, max(2, floor((b - 4) * min(1, anteil))), h - 4)
    end
  end
end

-- Lage der Zellen einer Akku-Spalte, je Spalte und Fenster gemerkt (L ist je Fenstergrösse neu). Wird schon im
-- wakeup (S.vorbereiten) gebaut, damit das erste Bild nach dem Seitenwechsel nicht mehr kostet (Befehlsgrenze).
local function zellLage(L, Z, x, y, b, h, n)
  local lc = L.zc2
  if lc == nil then lc = {}; L.zc2 = lc end
  local p = lc[x]
  if p and p.n == n and p.y == y and p.b == b and p.h == h then return p end
  local s, komp = L.s, L.kompakt
  local fy = y + h - (komp and 11 or 18) * s
  local oben = y + (komp and 30 or 44) * s
  local unten = fy - (komp and 10 or 16) * s
  local reihen = n >= 7 and 2 or 1
  local je = (n + reihen - 1) // reihen
  local fb = (b - 24 * s) / je
  local vg = komp and 12 or 15                             -- Schrift der Zellwerte; schmale Spalten eine Stufe kleiner
  if fb < 40 * s then vg = komp and 10 or 12 end
  if reihen == 1 and n >= 2 and Z.breiteR(L, "4,44", vg) + 4 * s > fb then   -- Wert passt nicht (480 × 320): zwei Reihen
    reihen = 2
    je = (n + 1) // 2
    fb = (b - 24 * s) / je
    vg = fb < 40 * s and (komp and 10 or 12) or (komp and 12 or 15)
  end
  local vh = Z.hoehe(L, vg)
  local rh = (unten - oben) / reihen
  local bh = floor(min(rh - vh - 6 * s, ((reihen == 2) and (komp and 30 or 40) or (komp and 70 or 120)) * s))
  local bb = floor(min(44 * s, fb * 0.62))
  local x0 = x + 12 * s + fb / 2 - bb / 2
  local dy = (rh - bh - vh - 4 * s) / 2
  local tyy = floor(bh + 3 * s)
  local X, Y, TX, TY = {}, {}, {}, {}
  for i = 1, n do
    local r = (i - 1) // je
    local j = i - 1 - r * je
    X[i] = floor(x0 + fb * j)
    Y[i] = floor(oben + r * rh + dy)
    TX[i], TY[i] = X[i] + bb // 2, Y[i] + tyy
  end
  p = { n = n, y = y, b = b, h = h, vg = vg, bh = bh, bb = bb, X = X, Y = Y, TX = TX, TY = TY }
  lc[x] = p
  return p
end

-- Spalten der Akku-Zone: Breite und linker Rand der Spalte i von n
local function akkuSpalte(L, i, n)
  local gp = L.gp
  local b = (L.W - (n + 1) * gp) / n
  return gp + (i - 1) * (b + gp), b
end

local function akkuHoehe(L) return floor((L.kompakt and 150 or 240) * L.s) end

-- Texte und Farben für paint vorbereiten (im wakeup, Bild-Takt, nur auf Seite 2)
function S.vorbereiten(w, Z)
  local C, v, c, g = Z.C, w.v, w.cfg, w.g
  local mA, mE = w.minA or {}, w.minE or {}
  -- Akkus
  local sp = {}
  for i = 1, 3 do
    if c["lipo" .. i] then
      local a = w.akku[i]
      local n = (a.n and a.n > 0) and a.n or (g.aS and g.aS[i] or 0)
      local stufe = a.alarm and 2 or (a.warn and 1 or 0)
      local nm = (g.aName and g.aName[i]) or ("AKKU " .. i)
      local k = { titel = nm .. (n > 0 and (" " .. n .. "S") or ""), kurz = n > 0 and nm or nil,
        u = a.summe and (Z.zahl(a.summe, 1) .. " V"), st = stufe,
        rechts = mA[i] and ("MIN " .. Z.zahl(mA[i], 2) .. " V") }
      local lo, hi = g.zLeerA and g.zLeerA[i] or g.zLeer, g.zVollA and g.zVollA[i] or g.zVoll
      if a.n and a.n > 0 then
        local z = {}
        for j = 1, a.n do
          local x = a[j]
          if x then
            local f = zellFarbe(C, g, i, x)
            z[j] = { Z.zahl(x, 2), max(0, min(1, (x - lo) / (hi - lo))), f, f == C.gruen and C.weiss or C.sf[f] }
          else
            z[j] = { "-", 0, C.grau, C.grau }
          end
        end
        k.zellen = z
        if a.diff then
          k.links = "Δ " .. Z.zahl(a.diff, 2) .. " V"
          k.linksF = a.warnDiff and C.orange or C.titel
        end
      elseif a.summe then
        -- nur Spannung (kein Zellensensor): ein waagrechter Balken mit der mittleren Zelle (Gesamt / Zellenzahl)
        if a.mittel then
          k.anteil = max(0, min(1, (a.mittel - lo) / (hi - lo)))
          k.farbe = zellFarbe(C, g, i, a.mittel)
          k.proz = string.format("%.0f", k.anteil * 100) .. " %   Ø " .. Z.zahl(a.mittel, 2) .. " V je Zelle"
        else
          k.proz = "Zellenzahl im Menü wählen"
        end
      end
      vorab(Z, k.titel); vorab(Z, k.u); vorab(Z, k.rechts); vorab(Z, k.links); vorab(Z, k.proz)
      sp[#sp + 1] = k
    end
  end
  -- Empfang je Empfänger: gesamt (VFR), 2,4 GHz, 900 MHz; nur Zeilen mit zugeordnetem Sensor. Die Grenzwerte
  -- färben die Zeile, auf die der Alarm schaut (VFR zuerst; Statusleiste RSSI: RSSI zuerst, wie kern.lua).
  local rx, se = {}, 0
  local eh = (w.eh.rssi ~= "%" and w.eh.rssi) or "dB"
  for i = 1, 2 do
    local p = "rx" .. i
    local da24, da9, daV = c[p .. "R24"], c[p .. "R900"], c[p .. "Vfr"]
    if da24 or da9 or daV then
      local r24, r9, vf = v[p .. "R24"], v[p .. "R900"], v[p .. "Vfr"]
      local vfZaehlt = vf and (not w.nurRssi or (r24 == nil and r9 == nil))
      local z = {}
      local vF = w.vfrFeld or {}
      if daV then
        local s0 = vfZaehlt and st(vf, g.rssiWarn, g.rssiAlarm) or 0
        z[#z + 1] = zeile(Z, "VFR", vf, "%", s0, mE[p .. "Vfr"])
      end
      for _, b in ipairs({ { "R24", "2,4 GHz", r24 }, { "R900", "900 MHz", r9 } }) do
        if c[p .. b[1]] then
          local s0 = (not vfZaehlt) and st(b[3], g.rssiWarn, g.rssiAlarm) or 0
          local istV = vF[p .. b[1]]                   -- VFR-Sensor im RSSI-Feld (AppID): Beschriftung VFR, Wert in %
          z[#z + 1] = zeile(Z, istV and "VFR" or b[2], b[3], istV and "%" or eh, s0, mE[p .. b[1]])
        end
      end
      local ss = 0
      for _, r in ipairs(z) do if r[6] > ss then ss = r[6] end; vorab(Z, r[1]); vorab(Z, r[2]); vorab(Z, r[5]) end
      if ss > se then se = ss end
      rx[#rx + 1] = { name = "RX" .. i, z = z }
    end
  end
  -- Spezialkästen
  local rb = c.bat1V or c.bat1A or c.bat2V or c.bat2A or c.rbState or c.rbChState
  for k = 1, 8 do rb = rb or c["rbK" .. k] end
  local karten = {}
  if c.rxBatt then karten[#karten + 1] = { "RXBATT", v.rxBatt and (Z.zahl(v.rxBatt, 2) .. " V") } end
  if c.zuendAkku then karten[#karten + 1] = { "ZÜNDAKKU", v.zuendAkku and (Z.zahl(v.zuendAkku, 2) .. " V") } end
  for _, k in ipairs(karten) do vorab(Z, k[2]) end
  -- Stromweiche: Zeile rechts oben (Zustand, Bat1, Bat2)
  local rbT
  if rb then
    local teile = {}
    if c.rbState or c.rbChState then
      teile[1] = "Zustand " .. ((v.rbState == nil and v.rbCh == nil) and "--" or (w.rbFehler and "FEHLER" or "OK"))
    end
    for k = 1, 2 do
      local u, i = v["bat" .. k .. "V"], v["bat" .. k .. "A"]
      if c["bat" .. k .. "V"] or c["bat" .. k .. "A"] then
        teile[#teile + 1] = "Bat" .. k .. " " .. (u and (Z.zahl(u, 2) .. " V") or "--") .. (i and (" " .. Z.zahl(i, 1) .. " A") or "")
      end
    end
    rbT = teile
    for _, t in ipairs(teile) do vorab(Z, t) end
  end
  w.e2 = { sp = sp, rx = rx, st = se, rb = rb and true or false, rbT = rbT, karten = karten }
  local L = w.L
  if L and L.y0 then                                 -- Zellenlage schon im wakeup bauen (erstes Bild)
    local n, hA = #sp, akkuHoehe(L)
    for i = 1, n do
      if sp[i].zellen then
        local x, b = akkuSpalte(L, i, n)
        zellLage(L, Z, x, L.y0, b, hA, #sp[i].zellen)
      end
    end
  end
end

-- eine Akku-Spalte: Name und Zellenzahl links oben, Gesamtspannung rechts oben (34, 1 Nachkommastelle), Zellen
-- als senkrechte Balken (120 hoch, höchstens 44 breit, Wert 15 darunter; ab 7 Zellen zwei Reihen zu 40), unten
-- «Δ» links und «MIN» rechts. Ohne Zellensensor ein waagrechter Balken (34 hoch) mit % und mittlerer Zelle.
local function spalte(w, L, Z, x, y, b, h, k)
  local C, s = Z.C, L.s
  local komp = L.kompakt
  Z.kachel(L, x, y, b, h, k.st == 2 and C.rot or nil)
  local ty = y + (komp and 15 or 20) * s
  local tg = komp and 12 or 14                              -- Titel hat Vorrang: der grosse Wert nimmt nur den Rest (480 × 320)
  local vb, titel = b * 0.55, k.titel                       -- nur schmale Spalten messen (Befehlsgrenze im grossen Fenster)
  if b < 200 and titel then
    local tw = Z.breite(L, titel, tg)
    if k.kurz and tw > b * 0.5 then titel = k.kurz; tw = Z.breite(L, titel, tg) end   -- ohne Zellenzahl («6S»)
    vb = min(vb, b - 30 * s - tw)
  end
  local ub = Z.wert(L, x + b - 12 * s, ty, k.u, komp and 22 or 34, Z.stufenSchrift(k.st, C.weiss), RIGHT, vb, true) or 0
  Z.text(L, x + 12 * s, ty, titel, tg, k.st == 2 and C.titelAlarm or C.titel, LEFT, b - 30 * s - ub)
  local fy = y + h - (komp and 11 or 18) * s
  if k.links then Z.text(L, x + 12 * s, fy, k.links, komp and 10 or 13, k.linksF, LEFT, b * 0.48) end
  if k.rechts then Z.text(L, x + b - 12 * s, fy, k.rechts, komp and 10 or 13, C.titel, RIGHT, b * 0.48) end
  local oben = y + (komp and 30 or 44) * s
  local unten = fy - (komp and 10 or 16) * s
  local z = k.zellen
  if z then
    -- Lage der Zellen je Spalte und Fenster merken (L ist je Fenstergrösse neu); paint zeichnet nur noch direkt
    -- (Befehlsgrenze, 3 Akkus zu 8 Zellen): erst alle Spuren, dann die Füllungen, dann die Werte
    local n = #z
    local p = zellLage(L, Z, x, y, b, h, n)
    local l = lcd
    local rect, text, color = l.drawFilledRectangle, l.drawText, l.color
    local X, Y, bb, bh = p.X, p.Y, p.bb, p.bh
    color(C.spur)
    for i = 1, n do rect(X[i], Y[i], bb, bh) end
    local f4, b4, u2, fa = bh - 4, bb - 4, bh - 2, nil
    for i = 1, n do
      local e = z[i]
      local fh = floor(f4 * e[2])
      if fh > 0 then
        if e[3] ~= fa then fa = e[3]; color(fa) end
        rect(X[i] + 2, Y[i] + u2 - fh, b4, fh)
      end
    end
    Z.schrift(L, p.vg)
    local TX, TY = p.TX, p.TY
    fa = nil
    for i = 1, n do
      local e = z[i]
      if e[4] ~= fa then fa = e[4]; color(fa) end
      text(TX[i], TY[i], e[1], CENTERED)
    end
  elseif k.proz then
    local bh = (komp and 22 or 34) * s
    local my = (oben + unten) / 2
    local py = (komp and 10 or 14) * s
    if k.anteil then Z.balken(L, x + 12 * s, my - bh / 2 - py, b - 24 * s, bh, k.anteil, k.farbe) end
    Z.text(L, x + b / 2, my + bh / 2 + 4 * s, k.proz, komp and 12 or 15, k.anteil and C.weiss or C.titel, CENTERED, b - 24 * s,
      k.anteil ~= nil)
  end
end

-- Empfang, ganze Breite: je Empfänger eine Spalte mit bis zu drei Zeilen (Name 13, Balken 14 hoch, Wert 16 fett,
-- MIN 12 grau; Kompakt 10 / 10 / 13 / 10)
local function empfangBreit(w, L, Z, e, x, y, b, h)
  local C, s = Z.C, L.s
  local komp = L.kompakt
  local nr = #e.rx
  local lg, vg, kg = komp and 10 or 13, komp and 13 or 16, komp and 10 or 12
  local bh = max(6, floor((komp and 10 or 14) * s))
  local sb = (b - 24 * s - (nr - 1) * 16 * s) / nr
  local r0 = y + (komp and 40 or 56) * s                    -- RX-Namen unter dem Kastentitel, nicht daran
  for k = 1, nr do
    local q = e.rx[k]
    local sx = x + 12 * s + (k - 1) * (sb + 16 * s)
    if nr > 1 then
      Z.text(L, sx, r0 - (komp and 12 or 16) * s, q.name, komp and 10 or 12, C.weiss, LEFT, sb * 0.3, true)
    end
    if k > 1 then Z.rechteck(sx - 8 * s, y + 10 * s, 1, h - 20 * s, C.rand) end
    local z = q.z
    local rs = min((komp and 24 or 32) * s, (y + h - 12 * s - r0) / max(1, #z))
    local bn = L.bandB                                        -- Breite «2,4 GHz», einmal je Fenster gemessen
    if bn == nil then bn = Z.breite(L, "2,4 GHz", lg); L.bandB = bn end
    local nb = max((komp and 46 or 62) * s, bn + 8 * s)       -- Spalte der Namen (Bandname passt)
    local mb = (z[1] and Z.breite(L, "MIN 100", kg) or 0)      -- Spalte MIN
    local vb = Z.breite(L, "100 dB", vg) + 4
    local bx = sx + nb
    local bl = min(190 * s, sb - nb - vb - mb - 20 * s)
    local wx = bx + max(bl, 0) + 8 * s + vb
    for i, r in ipairs(z) do
      local ym = r0 + (i - 0.5) * rs
      Z.text(L, sx, ym, r[1], lg, C.titel, LEFT, nb - 4 * s)
      if bl > 8 then balken(bx, ym - bh / 2, bl, bh, r[3], r[4], C.spur) end
      Z.wert(L, wx, ym, r[2], vg, Z.stufenSchrift(r[6], C.weiss), RIGHT, vb, true)
      if r[5] then Z.text(L, sx + sb, ym, r[5], kg, C.titel, RIGHT, sx + sb - wx - 4 * s) end
    end
  end
end

-- Empfang, halbe Breite (neben Spezialkästen): RX1 und RX2 untereinander, die Bänder nebeneinander
local function empfangHalb(w, L, Z, e, x, y, b, h)
  local C, s = Z.C, L.s
  local komp = L.kompakt
  local nr = #e.rx
  local r0 = y + (komp and 26 or 36) * s
  local rh = (y + h - 6 * s - r0) / max(1, nr)
  local bh = max(6, floor((komp and 10 or 14) * s))
  local lx = x + 12 * s
  local nb = (komp and 36 or 50) * s
  for k = 1, nr do
    local q = e.rx[k]
    local ym = r0 + rh * (k - 0.5)
    local tw = Z.text(L, lx, ym, q.name, komp and 14 or 20, C.weiss, LEFT, nb, true) or 0
    local nn = max(nb, tw + 6 * s)                           -- «RX1» breiter als der Platz (472 × 210): Zeilen rücken nach rechts
    local z = q.z
    local n = #z
    local fb = (b - 24 * s - nn) / max(1, n)
    for i, r in ipairs(z) do
      local fx = lx + nn + (i - 1) * fb
      local fw = fb - 8 * s
      local vw = Z.wert(L, fx + fw, ym - (komp and 7 or 9) * s, r[2], komp and 12 or 15, Z.stufenSchrift(r[6], C.weiss), RIGHT, fw * 0.6, true) or 0
      Z.text(L, fx, ym - (komp and 7 or 9) * s, r[1], komp and 10 or 12, C.titel, LEFT, fw - vw - 4 * s)
      balken(fx, ym + (komp and 4 or 5) * s, fw, bh, r[3], r[4], C.spur)
    end
  end
end

-- Stromweiche (Kanalströme als senkrechte Balken, oben rechts Zustand und Akkus)
local function kanaele(w, L, Z, e, x0, y0, b, h)
  local C, s, g, rb, c = Z.C, L.s, w.g, w.rb, w.cfg
  local komp = L.kompakt
  Z.kachel(L, x0, y0, b, h, w.rbFehler and C.rot or nil)
  local ty = y0 + (komp and 13 or 17) * s
  local tb = Z.text(L, x0 + 12 * s, ty, (L.klein or komp) and "STROMWEICHE" or "STROMWEICHE (KANALSTRÖME)", komp and 12 or 14,
    w.rbFehler and C.titelAlarm or C.titel, LEFT, b * 0.5)
  local teile = e.rbT or {}
  -- wie viele Teile passen: einmal je Fenster und Anzahl messen (die Zahlen ändern die Breite kaum)
  local n = #teile
  local t = table.concat(teile, "  ")
  local fit = L.rbFit
  if fit == nil or fit.b ~= b or fit.tb ~= tb then fit = { b = b, tb = tb }; L.rbFit = fit end
  local m = fit[#t]                                  -- Schlüssel: Länge des ganzen Texts
  if m == nil then
    local platz = b - tb - 36 * s
    m = n
    while m > 0 and Z.breite(L, table.concat(teile, "  ", 1, m), komp and 12 or 14) > platz do m = m - 1 end
    fit[#t] = m
  end
  if m > 0 then
    Z.text(L, x0 + b - 12 * s, ty, m == n and t or table.concat(teile, "  ", 1, m), komp and 12 or 14, w.rbFehler and C.rot or C.weiss, RIGHT)
  end
  local da = false
  for k = 1, 8 do if c[RBK[k]] then da = true; break end end
  if not da then return end
  local skala = g.kAlarm or (g.kWarn and g.kWarn * 1.5) or max(2, rb.spitze or 0)
  local sp = (b - 20 * s) / 8
  local bw = floor(min(sp * 0.5, 40 * s))
  local by, bh = y0 + (komp and 28 or 38) * s, h - (komp and 52 or 72) * s
  for k = 1, 8 do
    local cx = x0 + 10 * s + sp * (k - 0.5)
    if c[RBK[k]] then
      local x = rb.k[k]
      local f = C.akzent
      if x and g.kAlarm and x > g.kAlarm then f = C.rot elseif x and g.kWarn and x > g.kWarn then f = C.orange end
      balken(cx - bw / 2, by, bw, bh, x and max(0, x / skala) or nil, f, C.spur, true)
    end
  end
  local kh = Z.schrift(L, komp and 10 or 13)          -- Kanalnamen direkt (eine Schrift, eine Farbe)
  local l = lcd
  l.color(C.titel)
  local ky = floor(by + bh + (komp and 10 or 14) * s - kh / 2)
  local nurZahl = l.getTextSize("K8") > sp - 3        -- schmale Kanäle (480 × 272): nur die Nummer, sonst stossen sie an
  for k = 1, 8 do
    if c[RBK[k]] then l.drawText(floor(x0 + 10 * s + sp * (k - 0.5)), ky, nurZahl and tostring(k) or "K" .. k, CENTERED) end
  end
end

-- kleiner Spezialkasten (RXBATT, ZÜNDAKKU): Titel links oben, Wert rechts unten, Balken links in Akzent
local function karte(L, Z, k, x, y, b, h)
  local C, s = Z.C, L.s
  local komp = L.kompakt
  Z.kachel(L, x, y, b, h)
  if komp then
    Z.rechteck(x + 3 * s, y + 8 * s, max(2, floor(3 * s + 0.5)), h - 16 * s, C.akzent)
  else
    Z.rechteck(x + 4 * s, y + 10 * s, max(2, floor(4 * s + 0.5)), h - 20 * s, C.akzent)
  end
  Z.text(L, x + (komp and 12 or 16) * s, y + (komp and 13 or 19) * s, k[1], komp and 12 or 14, C.titel, LEFT, b - 24 * s)
  local gr = (h < 90 * s) and (komp and 17 or 22) or (komp and 22 or 28)
  Z.wert(L, x + b - 12 * s, y + max(h * 0.62, (komp and 34 or 46) * s), k[2], gr, C.weiss, RIGHT, b - 24 * s, true)
end

function S.zeichne(w, L, Z)
  local C, W, H, gp, s = Z.C, L.W, L.H, L.gp, L.s
  local komp = L.kompakt
  local e = w.e2
  local y0 = L.y0
  local hA = akkuHoehe(L)
  local yU = y0 + hA + gp
  local hU = H - gp - yU
  if not e then
    Z.kachel(L, gp, y0, W - 2 * gp, hA)
    Z.kachel(L, gp, yU, W - 2 * gp, hU)
    return
  end
  -- Akkus
  local n = #e.sp
  if n == 0 then
    Z.kachel(L, gp, y0, W - 2 * gp, hA)
    Z.text(L, W / 2, y0 + hA / 2, "Keine Akkus gewählt", komp and 14 or 18, C.titel, CENTERED, W - 40 * s)
  else
    for i = 1, n do
      local x, b = akkuSpalte(L, i, n)
      spalte(w, L, Z, x, y0, b, hA, e.sp[i])
    end
  end
  -- untere Reihe
  local nk = #e.karten
  local spez = e.rb or nk > 0
  local rx = #e.rx > 0
  local x, rest = gp, W - 2 * gp
  if rx or not spez then
    local bE = spez and floor((W - 3 * gp) / 2) or rest
    Z.kachel(L, x, yU, bE, hU, e.st == 2 and C.rot or nil)
    Z.text(L, x + 12 * s, yU + (komp and 13 or 17) * s, "EMPFANG", komp and 12 or 14, e.st == 2 and C.titelAlarm or C.titel, LEFT, bE * 0.5)
    if not rx then
      Z.strich(L, x + bE / 2, yU + hU / 2, 22, C.grau, CENTERED)
    elseif spez then
      empfangHalb(w, L, Z, e, x, yU, bE, hU)
    else
      empfangBreit(w, L, Z, e, x, yU, bE, hU)
    end
    x = x + bE + gp
    rest = W - gp - x
  end
  if not spez then return end
  if e.rb then
    -- Stromweiche mit Karten: Karten in einer eigenen Spalte untereinander
    local bZ = nk > 0 and min(floor(150 * s), floor(rest * 0.4)) or 0
    local bK = rest - (nk > 0 and (bZ + gp) or 0)
    kanaele(w, L, Z, e, x, yU, bK, hU)
    x = x + bK + gp
    local hk = (hU - (nk - 1) * gp) / max(1, nk)
    for i, k in ipairs(e.karten) do karte(L, Z, k, x, yU + (i - 1) * (hk + gp), bZ, hk) end
  else
    -- nur Karten: nebeneinander über den Rest
    local bZ = (rest - (nk - 1) * gp) / nk
    for i, k in ipairs(e.karten) do karte(L, Z, k, x + (i - 1) * (bZ + gp), yU, bZ, hU) end
  end
end

return S
