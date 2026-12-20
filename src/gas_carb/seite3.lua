-- Gas Engine Carb: Seite 3 «Flüge» nach der Linie (Entscheide 3 A und 7 A). Links die Werte des gewählten Flugs
-- (2 Spalten, bis 6 Zeilen; ist nichts gewählt: GESAMT seit dem letzten Zurücksetzen), rechts die Liste (neueste
-- oben, der laufende oder pausierte Flug zuerst, mit Akzentrand) und «Ø … ml pro Flug», unten die Knopfreihe GESAMT,
-- FLUG n LÖSCHEN und ÜBERSICHT ZURÜCKSETZEN (beide mit Rückfrage). Vollbild: zwei Felder 391 breit, y 82 bis 428,
-- Knopfreihe 40 hoch. Kompaktfenster: zwei Felder 384 und 385 breit, y 41 bis 274, Knopfreihe 32 hoch.
-- Werte ohne zugewiesenen Sensor entfallen, die anderen rücken nach.
local S = {}
local floor, max, min, abs = math.floor, math.max, math.min, math.abs

-- Feste, eindeutige Kurztexte für kleine Fenster (Beschriftung und Wert auf einer Zeile); passen sie nicht, wird die
-- Schrift kleiner, gekürzt wird nicht weiter (sonst zweimal «Max.»)
local KURZ = { ["Verbrauch"] = "Verbr.", ["Ø Durchfluss"] = "Ø Fluss", ["Max. Zylinder"] = "Max. Zyl.",
  ["Max. Drehzahl"] = "Drehzahl", ["Max. Durchfluss"] = "Max. Fluss", ["Max. Höhe"] = "Höhe", ["Max. Steigen"] = "Steigen",
  ["Max. Sinken"] = "Sinken", ["Min. ECU-Akku"] = "Min. ECU" }
-- Kürzeste Form, wenn auch der Kurztext in der kleinsten Schrift nicht neben den Wert passt (je Wert eindeutig)
local KURZ2 = { ["Ø Durchfluss"] = "Ø Fl.", ["Max. Zylinder"] = "Zyl.", ["Max. Drehzahl"] = "Drehz.",
  ["Max. Durchfluss"] = "Fluss", ["Max. Steigen"] = "Steig.", ["Max. Sinken"] = "Sink.", ["Min. Zelle"] = "Zelle",
  ["Min. ECU-Akku"] = "ECU" }

local function vz(Z, x, d)                                -- mit Vorzeichen
  local t = Z.zahl(abs(x), d)
  if x > 0 then return "+" .. t elseif x < 0 then return "-" .. t end
  return t
end

-- Werte eines Flugs bzw. GESAMT als Liste { Beschriftung, Wert }; nur Werte mit zugewiesenem Sensor.
-- d: t (Motorlaufzeit s), ml, fl, cht, rpm, h, steig, sink, zel, ecu. Reihenfolge der Linie: Dauer, Verbrauch,
-- eigene Werte, Höchstwerte, Tiefstwerte. GESAMT ohne Dauer.
function S.werte(Z, c, d, mitDauer)
  local E = {}
  local quelle = c.impulse or c.fluss
  local function add(bed, titel, wert) if bed then E[#E + 1] = { titel, wert } end end
  if mitDauer then E[1] = { "Dauer", Z.zeit(d.t or 0) } end
  add(quelle, "Verbrauch", d.ml and (Z.zahl(d.ml, 0) .. " ml"))
  add(quelle, "Ø Durchfluss", (d.ml and d.t and d.t >= 30) and (Z.zahl(d.ml / (d.t / 60), 0) .. " ml/min") or nil)
  add(c.cht1 or c.cht2 or c.cht3 or c.cht4 or c.cht5, "Max. Zylinder", d.cht and (Z.zahl(d.cht, 0) .. " °C"))
  add(c.rpm, "Max. Drehzahl", d.rpm and (Z.tausend(d.rpm) .. " U/min"))
  add(quelle, "Max. Durchfluss", d.fl and (Z.zahl(d.fl, 0) .. " ml/min"))
  add(c.hoehe, "Max. Höhe", d.h and (Z.zahl(d.h, 0) .. " m"))
  add(c.vario, "Max. Steigen", (d.steig and d.steig > 0) and (vz(Z, d.steig, 1) .. " m/s") or nil)
  add(c.vario, "Max. Sinken", (d.sink and d.sink < 0) and (vz(Z, d.sink, 1) .. " m/s") or nil)
  add(c.lipo1 or c.lipo2 or c.lipo3, "Min. Zelle", d.zel and (Z.zahl(d.zel, 2) .. " V"))
  add(c.ecuV, "Min. ECU-Akku", d.ecu and (Z.zahl(d.ecu, 1) .. " V"))
  return E
end

-- Eintrag k der Liste, neueste zuerst (der laufende oder pausierte Flug oben): nr, Daten, läuft. n = Zahl der Einträge
local function eintrag(w, k)
  local s, o = w.schlepps, w.sl and 1 or 0
  if o == 1 and k == 1 then return (w.nSchlepp or 0) + 1, w.sl, true end
  local d = s[#s - (k - o) + 1]
  if d then return d.nr or (#s - (k - o) + 1), d, false end
end
function S.anzahl(w) return (w.sl and 1 or 0) + #w.schlepps end
-- Stelle des Flugs mit der Nummer nr in der Liste (0 = keiner)
function S.stelle(w, nr)
  if nr == nil then return 0 end
  local o = w.sl and 1 or 0
  if o == 1 and nr == (w.nSchlepp or 0) + 1 then return 1 end
  local s = w.schlepps
  for i = #s, 1, -1 do if s[i].nr == nr then return #s - i + 1 + o end end
  return 0
end
S.eintrag = eintrag

-- Wert in Zahl und Einheit teilen (Zeichnen wie Z.wert der Linie: Einheit mit Abstand)
local function teile(t)
  if t == nil then return nil end
  local a, e = t:match("^(.-%S) (%S+)$")
  return a, e
end

-- Texte im wakeup vorbereiten (Bild-Takt, nur auf Seite 3): Titel, Werte links (übersetzt, Zahl und Einheit
-- getrennt) und die sichtbaren Zeilen der Liste. paint zeichnet sie direkt (Befehlsgrenze).
function S.vorbereiten(w, Z)
  local c = w.cfg
  local k = S.stelle(w, w.flugWahl)
  if k == 0 then w.flugWahl = nil end
  local e = { k = k }
  local D, titel
  if k > 0 then
    local nr, d, laeuft = eintrag(w, k)
    titel = "FLUG " .. string.format("%.0f", nr)
    if laeuft then titel = titel .. (w.sl.pause and " - PAUSE" or " - LÄUFT") end
    D = S.werte(Z, c, d, true)
    e.nr = nr
  else
    titel = "GESAMT"
    local ue = w.ue
    D = S.werte(Z, c, { t = ue.laufS, ml = ue.verbr, fl = ue.flussMax, cht = ue.chtMax, rpm = ue.rpmMax, h = ue.hMax,
      steig = ue.steigMax, sink = ue.sinkMax, zel = ue.zelleMin, ecu = ue.ecuMin }, false)
  end
  for _, d in ipairs(D) do
    d[5] = KURZ[d[1]] and Z.ue(KURZ[d[1]])           -- Kurztext für kleine Fenster (übersetzt)
    d[6] = KURZ2[d[1]] and Z.ue(KURZ2[d[1]])
    d[1] = Z.ue(d[1])
    if d[2] then d[2] = Z.ue(d[2]); d[3], d[4] = teile(d[2]) end
  end
  e.titel, e.D = titel, D
  -- sichtbare Zeilen (w.oben, w.sicht aus dem letzten Bild)
  local n = S.anzahl(w)
  local sicht = w.sicht or 6
  w.oben = max(0, min(w.oben or 0, max(0, n - sicht)))
  local Zl = {}
  for j = 1, sicht do
    local nr, d, laeuft = eintrag(w, j + w.oben)
    if nr == nil then break end
    local t = string.format("%.0f", nr)
    if laeuft then t = Z.ue(t .. (w.sl.pause and " PAUSE" or " LÄUFT")) end
    Zl[j] = { t, Z.zeit(d.t or 0), d.ml and (Z.zahl(d.ml, 0) .. " ml"), d.cht and (Z.zahl(d.cht, 0) .. " °C"), nr, laeuft }
  end
  e.z, e.n = Zl, n
  local ns = #w.schlepps
  e.ns = ns
  if ns > 0 then
    local summe = 0
    for _, sd in ipairs(w.schlepps) do summe = summe + (sd.ml or 0) end
    e.schnitt = Z.ue("Ø " .. Z.zahl(summe / ns, 0) .. " ml pro Flug")
  end
  e.fertig = Z.ue(tostring(ns) .. " fertig")
  if k > 0 then e.loeschen = Z.ue("FLUG " .. string.format("%.0f", e.nr) .. " LÖSCHEN") end
  e.titel = Z.ue(titel)
  if e.loeschen then Z.roh[e.loeschen] = true end    -- Knopf zeichnet über Z.text: schon übersetzt
  w.e3 = e
end

-- Beschriftung so weit kürzen (mit Punkt), bis sie in die Breite m passt (nur kleine Fenster, einzeilige Werte).
-- t ist schon übersetzt: messen ohne Übersetzung.
function S.zeichne(w, L, Z)
  local C, W, H, g, s = Z.C, L.W, L.H, L.gp, L.s
  local komp = L.kompakt
  local y0 = L.y0
  local kh = max(floor((komp and 32 or 40) * s), L.tipp)
  local h = H - y0 - kh - 2 * g
  local bl = (W - 3 * g) / 2
  local xl = 2 * g + bl
  local br = W - g - xl
  Z.kachel(L, g, y0, bl, h)
  Z.kachel(L, xl, y0, br, h)
  local e = w.e3
  -- Zeilen der Liste: nie niedriger als L.tipp (antippbar)
  local yl = y0 + (komp and 49 or 51) * s
  local fussH = (e and e.ns > 0) and (komp and 22 or 30) * s or 0   -- «Ø … ml pro Flug» unten
  local ys = yl + 4 * s
  local platz = y0 + h - 4 * s - fussH - ys
  local sicht = max(1, min(6, floor(platz / L.tipp)))
  local rh = platz / sicht
  if w.sicht ~= sicht then w.sicht = sicht; w.tB = 0 end
  local kb, ky = (W - 4 * g) / 3, H - g - kh
  local kg = komp and 13 or 15
  if not e then                                        -- erstes Bild: Texte kommen im nächsten wakeup
    Z.knopf(w, L, nil, g, ky, kb, kh, "GESAMT", C.titel, false, kg, C.weiss)
    return
  end
  local l = lcd
  local tg = komp and 14 or 17                         -- Feldtitel
  local ty = y0 + (komp and 17 or 18) * s
  -- links: Werte des gewählten Flugs bzw. GESAMT (Beschriftung 12 grau, Wert 22; Kompakt 10 und 17)
  Z.textR(L, g + 12 * s, ty, e.titel, tg, C.weiss, LEFT, bl - 24 * s, true)
  local D = e.D
  if #D == 0 then
    Z.text(L, g + bl / 2, y0 + h / 2, "Keine Sensoren gewählt", 16, C.titel, CENTERED, bl - 20 * s)
  else
    local oben = (komp and 32 or 36) * s
    local zh = (h - oben - 6 * s) / 6
    local bg, wg = komp and 10 or 12, komp and 17 or 22
    local hb, hw = Z.hoehe(L, bg), Z.hoehe(L, wg)
    local eine = zh < hb + hw + 2                      -- kleine Fenster: Beschriftung und Wert auf einer Zeile
    local sb = bl / 2 - 18 * s
    local pad = max(0, (zh - hb - hw - 2) / 2)
    local x1, x2 = floor(g + 12 * s), floor(g + 12 * s + bl / 2)
    if eine then
      -- Wert rechts (Schrift der Beschriftung), Beschriftung links, notfalls Kurztext bzw. gekürzt
      local k = rawget(L, "k3") or {}
      L.k3 = k
      for i, d in ipairs(D) do
        local cx = (i % 2 == 1) and x1 or x2
        local ym = y0 + oben + ((i - 1) // 2) * zh + zh / 2
        local lm = k[d[1]]                               -- kürzeste Beschriftung in der kleinsten Schrift
        if lm == nil then lm = Z.breiteR(L, d[6] or d[5] or d[1], 1); k[d[1]] = lm end
        local frei, v = sb - lm - 6 * s, d[2]
        if d[3] and Z.breiteR(L, v, 1) > frei then v = d[3] end -- passt auch die kleinste Schrift nicht: ohne Einheit
        local vm = min(sb * 0.6, frei)
        local vb = Z.wertR(L, cx + sb, ym, v, bg, C.weiss, RIGHT, vm, true) or 0
        local m = floor(sb - vb - 6 * s)
        local kk = d[1] .. "|" .. m
        local t = k[kk]
        if t == nil then
          t = d[1]
          if Z.breiteR(L, t, bg) > m then t = d[5] or t end
          if Z.breiteR(L, t, 1) > m then t = d[6] or t end      -- 1 = kleinste Schrift
          k[kk] = t
        end
        Z.textR(L, cx, ym, t, bg, C.titel, LEFT, m)
      end
    else
      -- direkt gezeichnet (Befehlsgrenze): erst alle Beschriftungen, dann alle Werte (Zahl und Einheit getrennt)
      Z.schrift(L, bg)
      l.color(C.titel)
      local text = l.drawText
      for i, d in ipairs(D) do
        text((i % 2 == 1) and x1 or x2, floor(y0 + oben + ((i - 1) // 2) * zh + pad), d[1], LEFT)
      end
      Z.schrift(L, wg)
      l.color(C.weiss)
      local lz, gts = floor(hw * 0.2), l.getTextSize
      for i, d in ipairs(D) do
        local x = (i % 2 == 1) and x1 or x2
        local y = floor(y0 + oben + ((i - 1) // 2) * zh + pad + hb + 2)
        if d[3] then
          local xe = x + gts(d[3]) + lz
          text(x, y, d[3], LEFT); text(x + 1, y, d[3], LEFT)
          text(xe, y, d[4], LEFT); text(xe + 1, y, d[4], LEFT)
        elseif d[2] then
          text(x, y, d[2], LEFT); text(x + 1, y, d[2], LEFT)
        else
          Z.strich(L, x, y + hw / 2, wg, C.grau, LEFT)
          l.color(C.weiss)
        end
      end
    end
  end

  -- rechts: Liste
  Z.text(L, xl + 12 * s, ty, "FLÜGE", tg, C.weiss, LEFT, br * 0.5, true)
  Z.textR(L, xl + br - 12 * s, ty, e.fertig, komp and 11 or 13, C.titel, RIGHT, br * 0.4)
  local sp = { floor(xl + 14 * s), floor(xl + br * 0.40), floor(xl + br * 0.70), floor(xl + br - 14 * s) }
  local yk = y0 + (komp and 40 or 42) * s
  local hg = komp and 10 or 12
  local kopf = rawget(L, "kopf3")
  if kopf == nil or kopf.tr ~= Z.tr then
    -- passen die langen Spaltennamen nicht nebeneinander (kleine Fenster): kurze («ml», «Max °C»)
    kopf = { "Nr", "Dauer", "Verbrauch", "Max. Zylinder", tr = Z.tr }
    if Z.breite(L, kopf[3], hg) > sp[3] - sp[2] - 6 * s or Z.breite(L, kopf[4], hg) > sp[4] - sp[3] - 6 * s then
      kopf[3], kopf[4] = "ml", "Max °C"
    end
    L.kopf3 = kopf
  end
  for i = 1, 4 do Z.text(L, sp[i], yk, kopf[i], hg, C.titel, i == 1 and LEFT or RIGHT) end
  Z.rechteck(xl + 10 * s, yl, br - 20 * s, 1, C.linie)
  if e.n == 0 then
    Z.text(L, xl + br / 2, (ys + y0 + h) / 2, "Noch kein Flug", 16, C.titel, CENTERED, br - 20 * s)
  end
  local zg = komp and 14 or 17
  local zhh = Z.hoehe(L, zg)
  local lk = rawget(L, "lauf3")                         -- passt «n LÄUFT»/«n PAUSE» nicht vor die Dauer: nur die Nummer
  if lk == nil or lk.tr ~= Z.tr then
    local frei = sp[2] - sp[1] - Z.breiteR(L, "00:00", zg) - 8 * s
    lk = { tr = Z.tr, kurz = max(Z.breite(L, "00 LÄUFT", zg), Z.breite(L, "00 PAUSE", zg)) > frei }
    L.lauf3 = lk
  end
  local rx, rb = xl + 6 * s, br - 12 * s
  local ziel = not w.dialog
  for k = 1, sicht do
    local r = e.z[k]
    if r == nil then break end
    local yy = ys + (k - 1) * rh
    local gewaehlt = r[5] == w.flugWahl
    if r[6] then                                       -- laufender Flug: Akzentrand 2 px
      Z.rund(rx, yy + 1, rb, rh - 2, 6 * s, C.akzent)
      Z.rund(rx + 2, yy + 3, rb - 4, rh - 6, 6 * s - 2, gewaehlt and C.wahl or C.kachel)
    elseif gewaehlt then
      Z.rund(rx, yy + 1, rb, rh - 2, 6 * s, C.wahl)
    end
    if ziel then Z.ziel(w, "wahl", xl, yy, br, rh, r[5]) end
  end
  -- Zeilentexte direkt (Befehlsgrenze): eine Schrift, eine Farbe
  Z.schrift(L, zg)
  l.color(C.weiss)
  local text = l.drawText
  for k = 1, sicht do
    local r = e.z[k]
    if r == nil then break end
    local y = floor(ys + (k - 1) * rh + rh / 2 - zhh / 2)
    local t1 = r[1]
    if r[6] and lk.kurz then t1 = string.format("%.0f", r[5]) end   -- der Akzentrand zeigt «läuft»
    text(sp[1], y, t1, LEFT)
    for i = 2, 4 do
      if r[i] then text(sp[i], y, r[i], RIGHT) end
    end
    if r[5] == w.flugWahl then                         -- gewählt: fett
      text(sp[1] + 1, y, t1, LEFT)
      for i = 2, 4 do if r[i] then text(sp[i] + 1, y, r[i], RIGHT) end end
    end
  end
  if e.schnitt then
    local fy = y0 + h - fussH
    Z.rechteck(xl + 10 * s, fy, br - 20 * s, 1, C.linie)
    Z.textR(L, xl + 14 * s, fy + fussH / 2, e.schnitt, komp and 11 or 14, C.titel, LEFT, br - 28 * s)
  end

  -- Knopfreihe: GESAMT (Nebenknopf), FLUG n LÖSCHEN und ÜBERSICHT ZURÜCKSETZEN (orange, ohne Ziel grau)
  Z.knopf(w, L, ziel and "gesamt" or nil, g, ky, kb, kh, "GESAMT", C.titel, false, kg, C.weiss)
  local da = e.k > 0 and w.flugWahl ~= nil
  Z.knopf(w, L, (ziel and da) and "loeschen" or nil, 2 * g + kb, ky, kb, kh, da and e.loeschen or "FLUG LÖSCHEN",
    da and C.orange or C.rand, false, kg, da and C.weiss or C.grau)
  local zt = "ÜBERSICHT ZURÜCKSETZEN"                  -- passt der Text in der Knopfschrift nicht, kurz
  if Z.breite(L, zt, kg) > kb - 10 * s then zt = "ZURÜCKSETZEN" end   -- in der Knopfschrift gemessen
  Z.knopf(w, L, ziel and "zuruecksetzen" or nil, 3 * g + 2 * kb, ky, kb, kh, zt, C.orange, false, kg, C.weiss)
end

return S
