-- Gas Engine Carb: Plätze einer Studio-Ansicht zeichnen (Lua-Studio-Format v1, Abschnitte 6.3, 6.4 und 7).
-- Darstellungsarten: zahl, ring, balken_w, balken_s, kurve, status, zylinder, tank. Zeichnet nur; die Werte kommen aus w (Lua-Werte),
-- aus w.studio.q (Sensoren, Kanäle), die Farben aus den Grenzen je Wert (w.studio.gr bzw. den Einstellungen).
local A = {}
local floor, max, min, abs = math.floor, math.max, math.min, math.abs

-- Lua-Wert nach Schlüssel (lua:<s>); Status-Werte geben die Nummer des Zustands zurück
local ZUSTAND = { ["KEINE DATEN"] = 0, ["WARMLAUF"] = 1, ["LÄUFT"] = 2, ["WARNUNG"] = 3, ["ALARM"] = 4 }
-- Empfang je Empfänger (Studio-Platz rx1_rssi/rx2_rssi) wie die Alarme im Kern: VFR zuerst; ist die Statusleiste RSSI
-- (w.nurRssi), RSSI zuerst und VFR nur, wo der Empfänger kein RSSI hat.
local function rxIstVfr(w, i)
  local v = w.v
  return v["rx" .. i .. "Vfr"] ~= nil and (not w.nurRssi or (v["rx" .. i .. "R24"] or v["rx" .. i .. "R900"]) == nil)
end
local function rxWert(w, i)
  local v = w.v
  if rxIstVfr(w, i) then return v["rx" .. i .. "Vfr"] end
  return v["rx" .. i .. "R24"] or v["rx" .. i .. "R900"]
end

local function luaWert(w, s)
  local v, tk = w.v, w.tk
  if s == "rpm" then return v.rpm
  elseif s == "cht_max" then
    local m
    for i = 1, w.nZyl or 2 do local x = v["cht" .. i]; if x and (m == nil or x > m) then m = x end end
    return m
  elseif s:match("^cht%d$") then return v[s]
  elseif s == "cht_diff" then return v.chtDiff
  elseif s == "druck" then return v.druck
  elseif s == "ecu_v" then return v.ecuV
  elseif s == "gas" then return v.gas
  elseif s == "tank_proz" then return tk.proz
  elseif s == "tank_ml" then return tk.rest
  elseif s == "restzeit" then return tk.restMin
  elseif s == "fluss" then return tk.fluss
  elseif s == "verbrauch" then return tk.verbr
  elseif s == "hoehe" then return v.hoehe
  elseif s == "vario" then return v.vario
  elseif s == "speed" then return v.speed
  elseif s == "rssi" then return v.rssi
  elseif s == "rx1_rssi" then return rxWert(w, 1)       -- wie die Alarme im Kern
  elseif s == "rx2_rssi" then return rxWert(w, 2)
  elseif s == "rx_batt" then return v.rxBatt
  elseif s == "akku_diff" then
    local m
    for i = 1, 3 do local d = w.akku[i].diff; if d and (m == nil or d > m) then m = d end end
    return m
  elseif s == "kanalstrom_max" then return w.rb and w.rb.max
  elseif s == "laufzeit" then return w.sl and w.sl.t
  elseif s == "zustand" then return ZUSTAND[w.zustandT]
  elseif s == "zuendung" then
    if v.zuend == nil then return nil end
    if v.choke then return 2 end
    return v.zuend and 1 or 0
  end
  local i, art = s:match("^akku(%d)_(%a+)$")
  if i then
    local a = w.akku[tonumber(i)]
    if art == "zelle" then return a.tief end
    if art == "v" then return a.summe end
  end
  return nil
end

-- Wert eines Schlüssels, angepasst nach 6.4 (faktor, versatz); dazu Einheit, Stellen, Name, Zustände
function A.wert(w, k)
  local st, WERTE = w.studio, w.studio.WERTE
  local art, s = k:match("^(%a+):(.+)$")
  local roh, einh, stellen, name, zust
  if art == "lua" then
    local d = WERTE[s]
    roh = luaWert(w, s)
    if d then
      if d.zustaende then zust = d.zustaende else einh, stellen = d[3], d[4] end
      name = d[(w.sp == 2) and 2 or 1]
    end
    -- Empfang: VFR in %, ohne VFR RSSI in dB (die Einheit der Liste gilt nur für VFR)
    if s == "rssi" then einh = (w.rssiArt == "VFR") and "%" or ((w.eh and w.eh.rssi ~= "" and w.eh.rssi ~= "%") and w.eh.rssi or "dB")
    elseif s == "rx1_rssi" then
      local vf = w.vfrFeld or {}
      einh = (rxIstVfr(w, 1) or (w.v.rx1R24 and vf.rx1R24) or (w.v.rx1R900 and vf.rx1R900)) and "%" or "dB"
    elseif s == "rx2_rssi" then
      local vf = w.vfrFeld or {}
      einh = (rxIstVfr(w, 2) or (w.v.rx2R24 and vf.rx2R24) or (w.v.rx2R900 and vf.rx2R900)) and "%" or "dB" end
  elseif art == "sensor" or art == "kanal" then
    local q = st.q[k]
    if q then
      local ok, x = pcall(q.value, q)
      if ok and type(x) == "number" and x == x then roh = x end
      if art == "kanal" and roh then roh = roh / 10.24 end           -- Kanal in % (−100 … 100)
      if art == "sensor" then
        local okE, e = pcall(q.stringUnit, q); if okE and type(e) == "string" then einh = e end
        local okD, dz = pcall(q.decimals, q); if okD and type(dz) == "number" then stellen = dz end
        local okN, n = pcall(q.name, q); if okN and type(n) == "string" then name = n end
        if roh == 0 and name == "---" then roh = nil end                -- gelöschter Sensor: kein Wert
      else
        einh, stellen, name = "%", 0, "CH" .. s
      end
    end
  end
  local a = st.st.werte[k]
  if a and roh and not zust then roh = roh * a.faktor + a.versatz end
  if a then einh = a.einheit or einh; stellen = a.stellen or stellen; name = a.name or name end
  return roh, einh or "", stellen or 0, name or k, zust
end

-- Grenzzustand eines Werts: 0 normal, 1 Warnung, 2 Alarm (in der angezeigten Einheit)
function A.stufe(w, k, x)
  if x == nil then return 0 end
  local g = w.studio.grenze[k]
  if not g then return 0 end
  local function ueber(gw) if gw == nil then return false end if g.richtung == "unter" then return x < gw end return x >= gw end
  if ueber(g.alarm) then return 2 end
  if ueber(g.warnung) then return 1 end
  return 0
end

-- Farben aus der Studio-Datei. Dunkel: wie angegeben. Hell (gemeinsame Regel aller Luas): fast weiss oder grau wird
-- Textfarbe, helle Farben werden im gleichen Farbton auf Helligkeit 0,45 abgedunkelt, dunkle bleiben. Hat ein Platz
-- eine eigene Hintergrundfarbe, bleiben sie und alle Schriftfarben des Platzes, wie sie sind; ist dieser Grund dunkel
-- (L < 0,5), zeichnet der Platz auch Titel, Nebentext und Rahmen mit der dunklen Tabelle (pl.dkh).
-- Gerechnet in A.farben (wakeup), gemerkt an der Farbe
-- selbst (Feld d bzw. h); im paint wird nur nachgeschlagen.
local FK = "d"
local function umrechnen(r, g, b, hell, roh)
  r, g, b = r or 0, g or 0, b or 0
  if roh or not hell then return lcd.RGB(r, g, b) end
  local l = (0.299 * r + 0.587 * g + 0.114 * b) / 255
  if l >= 0.85 and max(r, g, b) - min(r, g, b) <= 24 then return lcd.RGB(90, 85, 90) end
  if l >= 0.6 then local k = 0.45 / l; return lcd.RGB(floor(r * k + 0.5), floor(g * k + 0.5), floor(b * k + 0.5)) end
  return lcd.RGB(r, g, b)
end
local function rgb(f, sonst)
  if not f then return sonst end
  local c = f[FK]
  if c ~= nil then return c or sonst end
  if FK == "d" then return lcd.RGB(f[1], f[2], f[3]) end   -- noch nicht gerechnet: dunkel wie bisher
  return sonst
end

-- Studio-Farben für ein Design vorrechnen, höchstens 4 Farben je Aufruf (Befehlsgrenze im wakeup); ein Platz mit
-- mehr Farben wird im nächsten Aufruf fertig gerechnet (gerechnete Farben werden übersprungen).
-- pos = { a = 0, p = 1 } beim Start; gibt true zurück, wenn alles gerechnet ist.
function A.farben(w, hell, pos)
  local k, n = hell and "h" or "d", 0
  local function setze(f, roh)
    if n < 4 and type(f) == "table" and f[k] == nil then f[k] = umrechnen(f[1], f[2], f[3], hell, roh) or false; n = n + 1 end
  end
  if pos.a == 0 then
    local WE = w.studio and w.studio.WERTE
    if WE then
      for _, d in pairs(WE) do
        if type(d) == "table" and d.zustaende then
          for _, z in pairs(d.zustaende) do
            if z[k] == nil or z.d == nil then
              if n >= 4 then return false end
              z[k] = umrechnen(z[3], z[4], z[5], hell); z.d = z.d or umrechnen(z[3], z[4], z[5], false); n = n + 2
            end
          end
        end
      end
    end
    pos.a = 1
    return false
  end
  local st = w.studio and w.studio.st
  while true do
    local an = st and st.ansichten and st.ansichten[pos.a]
    if not an then return true end
    local pl = an.plaetze[pos.p]
    if not pl then pos.a, pos.p = pos.a + 1, 1
    else
      local hg = pl.hintergrund
      local eigen = type(hg) == "table"
      if eigen then pl.dkh = (0.299 * (hg[1] or 0) + 0.587 * (hg[2] or 0) + 0.114 * (hg[3] or 0)) / 255 < 0.5 end
      setze(pl.farbe, eigen); setze(pl.farbeWarn, eigen); setze(pl.farbeAlarm, eigen); setze(hg, true)
      if pl.stufen then for _, e in ipairs(pl.stufen) do setze(e.farbe, eigen) end end
      if n >= 4 then return false end
      pos.p = pos.p + 1
    end
  end
  return false
end

-- Text in die Box einpassen (Z.text verkleinert die Schrift bis zur kleinsten Stufe)
local function zahlText(Z, x, stellen, einh, zust, sp, roh)
  if zust then
    local z = x and zust[floor(x)]
    return z and z[(sp == 2) and 2 or 1] or "--", z and (z[roh and "d" or FK] or (FK == "d" and lcd.RGB(z[3], z[4], z[5])) or nil)
  end
  if x == nil then return nil end
  return Z.zahl(x, stellen) .. ((einh ~= "") and (" " .. einh) or "")
end

-- Zusatzzeile: min/max/mittel über den Flug (je Platz gemerkt)
local function zusatz(w, pl, x)
  if pl.zusatz == "keine" or x == nil then return nil end
  local m = pl.mem
  if m == nil then m = { n = 0, s = 0 }; pl.mem = m end
  if m.t ~= w.tB then                         -- einmal je Bild
    m.t = w.tB
    if m.min == nil or x < m.min then m.min = x end
    if m.max == nil or x > m.max then m.max = x end
    m.n, m.s = m.n + 1, m.s + x
  end
  if pl.zusatz == "min" then return "Min", m.min end
  if pl.zusatz == "max" then return "Max", m.max end
  return "Ø", m.s / m.n
end

-- Verlauf: höchstens 120 Punkte über kurveS Sekunden
local function kurvePunkt(pl, x, now)
  local k = pl.kurve
  if k == nil then k = { n = 0, i = 0, t = -1e9 }; pl.kurve = k end
  if now - k.t < pl.kurveS / 120 then return k end
  k.t = now
  k.i = k.i % 120 + 1
  k[k.i] = x or false
  if k.n < 120 then k.n = k.n + 1 end
  return k
end

-- Plätze «zylinder» und «tank»: Zeichenroutinen der eingebauten Seite 1 (S1) mit eigener Skalierung.
-- Bezugsgrösse = Spalte der eingebauten Seite im Entwurf 800 x 480; die Schrift wächst höchstens auf das 1,2-Fache.
local GRUPPE = { zylinder = { 247, 356, "ZYLINDER" }, tank = { 247, 316, "KRAFTSTOFF" } }
local function gruppe(w, L, Z, S1, pl, x, y, b, h)
  local r = GRUPPE[pl.darstellung]
  local sp = min(1.2 * L.s, b / r[1], h / r[2])
  local Lp = pl.L
  if Lp == nil or Lp.basis ~= L or Lp.s ~= sp then
    Lp = setmetatable({ s = sp, klein = sp < 0.7, fi = {}, basis = L }, { __index = L })
    pl.L = Lp
  end
  Z.kasten(Lp, x, y, b, h, pl.titel or r[3])
  if pl.darstellung == "zylinder" then S1.zylinder(w, Lp, Z, x, b, y, h)
  else S1.kraftstoff(w, Lp, Z, x, b, y, h, true) end
end

-- Ring nur in den zwei Grössen der Linie (Aussenradius 66 / Strich 12 oder 48 / 9). Rückgabe: Radius, Strich,
-- Raum oben und unten; nil = keine passt (der Platz zeigt den Wert dann als Zahl)
local function ringGroesse(L, b, h)
  local s = L.s
  if h - 60 * s >= 66 * s * 1.71 and b >= 144 * s then return 66 * s, 12 * s, 32 * s, 28 * s end
  if h - 46 * s >= 48 * s * 1.71 and b >= 108 * s then return 48 * s, 9 * s, 24 * s, 22 * s end
  return nil
end

function A.zeichne(w, L, Z, an, dy, S1)
  local C0, s = Z.C, L.s
  FK = Z.hell and "h" or "d"
  local DK = Z.CD or C0                     -- Plätze mit eigenem dunklem Grund: dunkle Tabelle
  local now = os.clock()
  for _, pl in ipairs(an.plaetze) do
    local C = pl.dkh and DK or C0
    local x, y, b, h = pl.x, pl.y + (dy or 0), pl.b, pl.h
    if pl.w == "leer" then goto weiter end
    if GRUPPE[pl.darstellung] then
      if S1 and S1.zylinder then gruppe(w, L, Z, S1, pl, x, y, b, h) end
      goto weiter
    end
    do
      local v, einh, stellen, name, zust = A.wert(w, pl.w)
      local st = A.stufe(w, pl.w, v)
      local fb = rgb(pl.farbe, C.hblau)
      if st == 0 and pl.stufen and v then
        for _, e in ipairs(pl.stufen) do if v >= e.ab then fb = rgb(e.farbe) end end
      end
      if st == 1 then fb = rgb(pl.farbeWarn, C.sWarn) elseif st == 2 then fb = rgb(pl.farbeAlarm, C.sAlarm) end
      local titel = pl.titel or name
      -- Linie: Kachel Radius 8, Rand 1 px, bei Alarm 3 px; Hintergrund aus der Studio-Datei
      Z.rund(x, y, b, h, floor(8 * s), st == 2 and fb or C.rand)
      Z.innen(x, y, b, h, st == 2 and max(2, floor(3 * s + 0.5)) or 1, rgb(pl.hintergrund, C.kachel))
      -- Linie, Entscheid 2 A: Balken links bzw. Streifen oben in der Zustandsfarbe, wenn der Wert überwacht wird
      -- (Grenze in der Studio-Datei), sonst in Akzent
      local bf = w.studio.grenze[pl.w] and Z.stufenFarbe(st, C.gruen) or C.akzent
      local th = max(15, 16 * s)
      local mi, ma = pl.min or 0, pl.max or 100
      if not pl.min and pl.w:match("^lua:") then
        local d = w.studio.WERTE[pl.w:sub(5)]
        if d and not d.zustaende then mi, ma = d[5], d[6] end
      end
      local anteil = v and min(1, max(0, (v - mi) / (ma - mi))) or 0
      local txt, zf = zahlText(Z, v, stellen, einh, zust, w.sp, pl.hintergrund)   -- eigener Grund: Zustandsfarbe roh
      -- Tankwerte ohne «Tankinhalt»: statt einer leeren Säule sagen, was fehlt (mit Studio-Datei kommt er aus deren Einstellungen)
      if v == nil and not (w.g and w.g.tank) and (pl.w == "lua:tank_proz" or pl.w == "lua:tank_ml" or pl.w == "lua:restzeit") then
        txt = "Tankinhalt fehlt"
      end
      local wf = (st > 0) and fb or (zf or C.text)
      local zt, zv = zusatz(w, pl, v)
      local zl = zt and (zt .. " " .. Z.zahl(zv, stellen)) or nil
      local d = pl.darstellung
      if zust then d = "status" end
      local ra, sw, rob, run
      if d == "ring" then
        ra, sw, rob, run = ringGroesse(L, b, h)
        if not ra then d = "zahl" end                  -- passt keine der zwei Ringgrössen: als Zahl
      end
      if d ~= "ring" and d ~= "balken_s" then
        if L.kompakt then Z.rechteck(x + 3 * s, y + 8 * s, max(2, floor(3 * s + 0.5)), h - 16 * s, bf)
        else Z.rechteck(x + 4 * s, y + 10 * s, max(2, floor(4 * s + 0.5)), h - 20 * s, bf) end
      end
      if d == "zahl" or d == "status" then
        Z.text(L, x + b / 2, y + th * 0.6 + 2 * s, titel, 13, C.dim, CENTERED, b - 8 * s)
        local ym = y + (h + th) / 2 - (zl and 6 * s or 0)
        Z.wert(L, x + b / 2, ym, txt, d == "status" and 20 or 24, d == "status" and (zf or wf) or wf, CENTERED, b - 8 * s)
        if zl then Z.text(L, x + b / 2, y + h - 9 * s, zl, 12, C.dim, CENTERED, b - 8 * s) end
      elseif d == "ring" then
        -- Linie: feste Ringgrösse, Streifen oben, Titel mittig oben, Zahl 42/34 (kleiner Ring 24/20), Einheit 9
        -- darunter, Zusatz mittig unten
        local gross = ra > 60 * s
        Z.rechteck(x + 10 * s, y + 3 * s, b - 20 * s, max(2, floor((gross and 4 or 3) * s + 0.5)), bf)
        Z.text(L, x + b / 2, y + (gross and 19 or 14) * s, titel, gross and 14 or 12, st == 2 and C.titelAlarm or C.titel, CENTERED, b - 16 * s)
        local cx = x + b / 2
        local cy = y + rob + ra + (h - rob - run - ra * 1.71) / 2
        Z.bogen(cx, cy, ra - sw, ra, 225, 495, C.spur)
        if anteil > 0 then Z.bogen(cx, cy, ra - sw, ra, 225, 225 + 270 * anteil, fb) end
        local zahl = (v ~= nil) and Z.zahl(v, stellen) or (txt ~= nil and txt or nil)
        local lang = zahl and #zahl > 3
        local zg = gross and (lang and 34 or 42) or (lang and 20 or 24)
        local vy = cy - 4 * s
        local _, hw = Z.wert(L, cx, vy, zahl, zg, st > 0 and wf or (zf or C.weiss), CENTERED, 2 * (ra - sw) - 6 * s, true)
        if v ~= nil and einh ~= "" then
          Z.text(L, cx, vy + max(hw or 0, 16 * s) / 2 + (gross and 9 or 7) * s, einh, 9, C.titel, CENTERED, 2 * (ra - sw) - 10 * s)
        end
        if zl then Z.text(L, cx, y + h - (gross and 16 or 12) * s, zl, gross and 12 or 10, C.titel, CENTERED, b - 16 * s) end
      elseif d == "balken_w" then
        Z.text(L, x + 16 * s, y + th * 0.6 + 2 * s, titel, 13, C.titel, LEFT, b * 0.5 - 12 * s)
        Z.wert(L, x + b - 8 * s, y + th * 0.6 + 2 * s, txt, 16, wf, RIGHT, b * 0.5)
        local by, bh = y + th + 6 * s, max(6, h - th - 12 * s - (zl and 12 * s or 0))
        Z.balken(L, x + 12 * s, by, b - 20 * s, bh, anteil, fb)
        if zl then Z.text(L, x + b / 2, y + h - 8 * s, zl, 12, C.dim, CENTERED, b - 8 * s) end
      elseif d == "balken_s" then
        Z.text(L, x + b / 2, y + th * 0.6 + 2 * s, titel, 13, C.dim, CENTERED, b - 6 * s)
        local unten = 18 * s + (zl and 12 * s or 0)
        local bw, by = min(b * 0.5, 40 * s), y + th + 6 * s
        local bh = max(6, h - th - 10 * s - unten)
        Z.rund(x + (b - bw) / 2, by, bw, bh, 3 * s, C.spur)
        if anteil > 0 then Z.rechteck(x + (b - bw) / 2 + 2, by + 2 + (bh - 4) * (1 - anteil), bw - 4, (bh - 4) * anteil, fb) end
        Z.wert(L, x + b / 2, by + bh + 9 * s, txt, 15, wf, CENTERED, b - 6 * s)
        if zl then Z.text(L, x + b / 2, y + h - 7 * s, zl, 12, C.dim, CENTERED, b - 6 * s) end
      elseif d == "kurve" then
        Z.text(L, x + 16 * s, y + th * 0.6 + 2 * s, titel, 13, C.titel, LEFT, b * 0.5 - 12 * s)
        Z.wert(L, x + b - 8 * s, y + th * 0.6 + 2 * s, txt, 16, wf, RIGHT, b * 0.5)
        local k = kurvePunkt(pl, v, now)
        local gx, gy, gb, gh = x + 14 * s, y + th + 6 * s, b - 22 * s, h - th - 12 * s
        lcd.color(fb)
        local vx, vy
        for j = 1, k.n do
          local idx = (k.i - k.n + j - 1) % 120 + 1
          local p = k[idx]
          if p then
            local px = gx + gb * (j - 1) / 119
            local py = gy + gh * (1 - min(1, max(0, (p - mi) / (ma - mi))))
            if vx then lcd.drawLine(floor(vx), floor(vy), floor(px), floor(py)) end
            vx, vy = px, py
          else
            vx = nil
          end
        end
      end
    end
    ::weiter::
  end
end

-- Hinweisband unten (8 s), danach ein kleines «!» oben rechts bis zum nächsten Modellwechsel
function A.hinweis(w, L, Z)
  local st = w.studio
  if not st or not st.text then return end
  local C, s = Z.C, L.s
  if os.clock() < st.textBis then
    return                                -- der Text selbst steht in der Kopf-/Meldezeile (kern: studioText)
  else
    Z.text(L, L.W - 6 * s, 10 * s, "!", 14, C.orange, RIGHT)
  end
end

-- Mindestgrössen je Darstellung (wie studio.lua, Entwurf 800 breit)
local MIN = { zahl = { 90, 50 }, ring = { 110, 110 }, balken_w = { 140, 40 }, balken_s = { 50, 110 },
  kurve = { 180, 90 }, status = { 120, 40 }, zylinder = { 160, 220 }, tank = { 160, 220 } }

-- Oberkante der freien Fläche (unter der eigenen Kopfzeile), wie «reserviert» in beschreibung.json
local function oben(Bw, Hh)
  if Hh < Bw * 0.5 then return max(23, floor(36 * min(Bw / 784, Hh / 316) + 0.5)) end
  return max(52, floor(80 * min(Bw / 800, Hh / 480)))
end

-- Ansicht für die Fenstergrösse W x H (R3), einmal je Grösse: genau passend, sonst das ähnlichste Seitenverhältnis
-- (bei Gleichstand die grössere Fläche), Plätze proportional in die freie Fläche umgerechnet. Zu kleine Plätze
-- werden Zahl, sind sie auch dafür zu klein, fallen sie weg. Rückgabe: Ansicht oder nil, angepasst, weggelassen, Quelle
function A.waehle(ansichten, W, H)
  local best, bd
  for _, a in ipairs(ansichten) do
    if a.breite == W and a.hoehe == H then return a, false, 0, a end
    local d = abs(math.log((a.breite / a.hoehe) / (W / H)))
    if best == nil or d < bd - 1e-6 or (abs(d - bd) <= 1e-6 and a.breite * a.hoehe > best.breite * best.hoehe) then best, bd = a, d end
  end
  if best == nil then return nil, false, 0 end
  local o1, o2 = oben(best.breite, best.hoehe), oben(W, H)
  local fx, fy = W / best.breite, (H - o2) / (best.hoehe - o1)
  local m = W / 800
  local neu = { breite = W, hoehe = H, plaetze = {}, kurven = best.kurven }
  local weg = 0
  for _, p in ipairs(best.plaetze) do
    local x, y = floor(p.x * fx), o2 + floor((max(p.y, o1) - o1) * fy)
    local b, h = floor(p.b * fx), floor(p.h * fy)
    if x + b > W then b = W - x end
    if y + h > H then h = H - y end
    local d = p.darstellung
    local mi = MIN[d] or MIN.zahl
    if b < floor(mi[1] * m) or h < floor(mi[2] * m) then d = "zahl"; mi = MIN.zahl end
    if b < floor(mi[1] * m) or h < floor(mi[2] * m) then
      weg = weg + 1
    else
      local q = setmetatable({ x = x, y = y, b = b, h = h, darstellung = d }, { __index = p })
      neu.plaetze[#neu.plaetze + 1] = q
    end
  end
  if #neu.plaetze == 0 then return nil, true, weg, best end
  return neu, true, weg, best
end

return A
