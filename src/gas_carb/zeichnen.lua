-- Gas Engine Carb: Zeichen-Baukasten (Farben, Schriften, Grundformen, Statusleiste). Zeichnet nur, rechnet nichts aus.
local Z = {}
local floor, max, min = math.floor, math.max, math.min
-- lcd-Aufrufe einmal merken: spart je Aufruf einen Befehl (Befehlsgrenze im paint, ab 1.17.0)
local FARBE, RECHTECK, KREIS = lcd.color, lcd.drawFilledRectangle, lcd.drawFilledCircle
local FONT, GROESSE, TEXT = lcd.font, lcd.getTextSize, lcd.drawText

Z.C = nil       -- Farben
local SF = {}   -- Flächenfarbe -> Schriftfarbe (Z.text)
local SCHRIFT   -- vorhandene Schriften mit gemessener Höhe, klein nach gross

-- Farben nach Rolle. Dunkel = bisherige Tabelle (unverändert), Hell = gemeinsame helle Tabelle aller Luas.
-- mark: Markierung auf Balken und Drehzahlbogen; leer: leere Balkenfläche; weiss: Schrift auf blauer Fläche;
-- auf[Farbe]: Schrift auf einer so gefüllten Fläche (Pillen, Knöpfe, Meldung); abdunkeln: hinter Rückfragen;
-- sWarn, sAlarm: Ersatzfarben der Lua-Studio-Plätze. Z.CD ist immer die dunkle Tabelle (Studio-Plätze mit eigenem
-- dunklem Hintergrund). Aufgerufen beim Wechsel des Designs (kern.lua, wakeup).
local function tabelle(hell)
  local R = lcd.RGB
  local C
  -- Feste Farben nach Ethos 26.2 (gemessen 30.11.2026), gleich in allen Luas. blau/hblau = Akzent (Ethos hat kein
  -- Info-Blau), neutral = inaktiv. dgruen/dorange/drot = getönte Zonen (Drehzahlbogen, Druckbalken): 25 % der
  -- Flächenfarbe auf der Kachel, damit sie zur neuen Kachelfarbe passen und nicht herausstechen.
  -- sGruen/sOrange/sRot = farbige SCHRIFT (hell dunklere Töne, 4,9 / 5,0 / 5,7:1 auf der Kachel), Z.text setzt sie ein.
  local gruen, orange, rot = R(139, 194, 24), R(238, 93, 0), R(230, 32, 24)
  if hell then
    local akz = R(238, 93, 0)
    C = {
      bg = R(238, 238, 246), panel = R(213, 214, 213), rand = R(164, 161, 164), text = R(90, 85, 90), dim = R(115, 117, 115),
      grau = R(148, 145, 148), blau = akz, gruen = gruen, orange = orange, rot = rot,
      dunkel = R(0, 0, 0), dgruen = R(195, 209, 166), drot = R(217, 169, 166), dorange = R(219, 184, 160), hblau = akz, weiss = R(255, 255, 255),
      neutral = R(148, 145, 148), mark = R(90, 85, 90), leer = R(205, 202, 205), abdunkeln = R(90, 85, 90, 0.35),
      sWarn = R(238, 93, 0), sAlarm = R(230, 32, 24),
      sGruen = R(22, 101, 52), sOrange = R(154, 52, 18), sRot = R(153, 27, 27),
    }
  else
    local akz = R(255, 178, 57)
    C = {
      bg = R(16, 16, 16), panel = R(24, 32, 41), rand = R(65, 76, 82), text = R(255, 255, 255), dim = R(180, 178, 180),
      grau = R(148, 145, 148), blau = akz, gruen = gruen, orange = orange, rot = rot,
      dunkel = R(0, 0, 0), dgruen = R(53, 73, 37), drot = R(76, 32, 37), dorange = R(77, 47, 31), hblau = akz, weiss = R(255, 255, 255),
      neutral = R(148, 145, 148), mark = R(255, 255, 255), leer = R(41, 48, 57), abdunkeln = R(0, 0, 0, 0.6),
      sWarn = R(238, 93, 0), sAlarm = R(230, 32, 24),
      sGruen = gruen, sOrange = orange, sRot = rot,
    }
  end
  -- Schrift auf gefüllter Fläche: Grün, Orange, Akzent, Grau schwarz; Rot dunkel schwarz, hell weiss
  local d = C.dunkel
  C.auf = { [C.gruen] = d, [C.orange] = d, [C.blau] = d, [C.grau] = d, [C.dim] = d,
    [C.rot] = hell and C.weiss or d, [C.text] = C.bg }
  C.aufRot = C.auf[C.rot]                           -- Schrift auf Rot (kopf.lua)
  C.sf = { [C.gruen] = C.sGruen, [C.orange] = C.sOrange, [C.rot] = C.sRot }
  return C
end
local T = {}
function Z.farben(hell)
  hell = hell == true
  local C = T[hell]
  if not C then C = tabelle(hell); T[hell] = C end
  Z.C, Z.hell = C, hell
  SF = C.sf
  Z.CD = T[false] or tabelle(false)
  T[false] = Z.CD
end

local function schriften()
  SCHRIFT = {}
  local kand = { FONT_XXS, FONT_XS, FONT_S, FONT_STD, FONT_L, FONT_XL, FONT_XXL }
  for i = 1, 7 do
    local f = kand[i]
    if f ~= nil then
      lcd.font(f)
      local _, h = lcd.getTextSize("0")
      local n = #SCHRIFT
      if n == 0 or h > SCHRIFT[n][2] then SCHRIFT[n + 1] = { f, h } end
    end
  end
end

-- Aufteilung für eine Fenstergrösse. Alle Masse gehen vom Entwurf 800 x 480 aus und werden mit s verkleinert.
function Z.layout(W, H)
  if not Z.C then Z.farben(false) end
  if not SCHRIFT then schriften() end
  -- Kompaktansicht: Ethos-Layout mit Kopf- und Fussleiste (X18RS gemessen 784 x 316). Erkannt am Seitenverhältnis:
  -- Vollbild hat bei allen Sendern mindestens 0,56 (480 x 272), mit Leisten ist das Fenster flacher als 0,5.
  local kompakt = H < W * 0.5
  local s = kompakt and min(W / 784, H / 316) or min(W / 800, H / 480)
  local L = { W = W, H = H, s = s, klein = W < 600, kompakt = kompakt }
  L.klasse = W >= 700 and "L" or (W >= 560 and "M" or "S")   -- Displayklasse (kopf.lua)
  L.sb = floor(44 * s)             -- Statusleiste
  L.top = L.sb + floor(6 * s)      -- Oberkante der Felder
  L.fuss = floor(62 * s)           -- Fussleiste
  L.unten = H - L.fuss - floor(6 * s)
  L.gp = floor(6 * s)
  L.mh = floor(26 * s)             -- Höhe der Meldezeile (kopf.lua)
  L.fi = {}                        -- Schriftwahl je Entwurfsgrösse
  return L
end

-- Schrift für eine Entwurfsgrösse (Schriftgrad im Entwurf 800 x 480) wählen; gibt die Stufe zurück.
local function stufe(L, gr)
  local i = L.fi[gr]
  if i then return i end
  local ziel = gr * 1.25 * L.s + 0.5
  i = 1
  for k = 2, #SCHRIFT do
    if SCHRIFT[k][2] <= ziel then i = k end
  end
  L.fi[gr] = i
  return i
end

-- Text mit senkrechter Mitte ym. ausr: LEFT / RIGHT / CENTERED. maxB: passt der Text nicht, wird die Schrift kleiner.
-- Rückgabe: Textbreite.
-- Texte, die der User selbst eingibt (Modellname, Schalternamen), werden nie übersetzt.
Z.roh = {}
-- Übersetzte Texte hier merken (ein Tabellenzugriff statt Aufruf von Z.tr; Befehlsgrenze, ab 1.17.0). Neu bei anderer
-- Übersetzung, höchstens 300 Texte (wechselnde Zahlen).
local TRC, TRN, TRF = {}, 0, nil
local function uebersetze(t)
  local tr = Z.tr
  if TRF ~= tr then TRC, TRN, TRF = {}, 0, tr end
  local e = TRC[t]
  if e == nil then
    e = tr(t)
    if TRN >= 300 then TRC, TRN = {}, 0 end
    TRC[t], TRN = e, TRN + 1
  end
  return e
end
-- Text vorab übersetzen und merken (kern.lua beim Seitenwechsel im wakeup)
function Z.vorab(t) if Z.tr and t ~= nil and not Z.roh[t] then uebersetze(t) end end
function Z.text(L, x, ym, t, gr, farbe, ausr, maxB)
  if Z.tr and t ~= nil and not Z.roh[t] then t = TRC[t] or uebersetze(t) end
  local i = L.fi[gr] or stufe(L, gr)
  local sch = SCHRIFT[i]
  FONT(sch[1])
  local b = GROESSE(t)
  if maxB and b > maxB then
    while b > maxB and i > 1 do
      i = i - 1
      sch = SCHRIFT[i]
      FONT(sch[1])
      b = GROESSE(t)
    end
  end
  FARBE(SF[farbe] or farbe)
  TEXT(x // 1, (ym - sch[2] / 2) // 1, t, ausr or LEFT)
  return b
end

-- Textbreite in der Schrift einer Entwurfsgrösse.
function Z.breite(L, t, gr)
  if Z.tr and t ~= nil and not Z.roh[t] then t = TRC[t] or uebersetze(t) end
  lcd.font(SCHRIFT[stufe(L, gr)][1])
  return (lcd.getTextSize(t))
end

function Z.rechteck(x, y, b, h, farbe)
  if b < 1 or h < 1 then return end
  FARBE(farbe)
  RECHTECK(x // 1, y // 1, (b + 0.5) // 1, (h + 0.5) // 1)
end

-- Rechteck mit runden Ecken (Ethos kennt keines: zwei Rechtecke und vier Kreise).
function Z.rund(x, y, b, h, r, farbe)
  -- // 1 statt floor(): ein Befehl statt drei, Ethos nimmt ganzzahlige Kommazahlen (Befehlsgrenze, ab 1.17.0)
  x, y, b, h, r = x // 1, y // 1, b // 1, h // 1, r // 1
  if b < 1 or h < 1 then return end
  FARBE(farbe)
  if r * 2 + 1 > h then r = floor((h - 1) / 2) end
  if r * 2 + 1 > b then r = floor((b - 1) / 2) end
  if r < 2 then
    RECHTECK(x, y, b, h)
    return
  end
  local x1, y1 = x + b - r - 1, y + h - r - 1
  RECHTECK(x + r, y, b - 2 * r, h)
  RECHTECK(x, y + r, b, h - 2 * r)
  KREIS(x + r, y + r, r)
  KREIS(x1, y + r, r)
  KREIS(x + r, y1, r)
  KREIS(x1, y1, r)
end

-- Gefülltes Feld mit Rand. d = Randstärke.
function Z.feld(x, y, b, h, r, rand, fuell, d)
  d = d or 1
  Z.rund(x, y, b, h, r, rand)
  Z.rund(x + d, y + d, b - 2 * d, h - 2 * d, r - d, fuell)
end

-- Pille mit Text; voll = gefüllt, sonst nur Rand. tf = Schriftfarbe der ungefüllten Pille (sonst wie bisher).
function Z.pille(L, x, y, b, h, t, farbe, voll, gr, tf)
  local C = Z.C
  if voll then
    Z.rund(x, y, b, h, h / 2, farbe)
  else
    Z.feld(x, y, b, h, h / 2, farbe, C.panel, max(1, floor(2 * L.s)))
  end
  Z.text(L, x + b / 2, y + h / 2, t, gr, voll and (C.auf[farbe] or C.dunkel) or tf or ((farbe == C.blau or farbe == C.rot) and C.text or farbe), CENTERED, b - h * 0.3)
end

-- Kreisbogen; Winkel in Grad, 0 = oben, im Uhrzeigersinn. Geht auch über 360 hinaus.
function Z.bogen(cx, cy, r1, r2, a0, a1, farbe)
  if a1 <= a0 then return end
  lcd.color(farbe)
  cx, cy, r1, r2 = floor(cx), floor(cy), floor(r1), floor(r2)
  if a0 >= 360 then a0, a1 = a0 - 360, a1 - 360 end
  if a1 > 360 then
    lcd.drawAnnulusSector(cx, cy, r1, r2, a0, 360)
    lcd.drawAnnulusSector(cx, cy, r1, r2, 0, a1 - 360)
  else
    lcd.drawAnnulusSector(cx, cy, r1, r2, a0, a1)
  end
end

-- Pfeil nach oben (r > 0) oder unten (r < 0), sonst waagrechter Strich. g = Grösse.
function Z.pfeil(x, ym, g, r, farbe)
  lcd.color(farbe)
  x, ym, g = floor(x), floor(ym), floor(g)
  if r > 0 then
    lcd.drawFilledTriangle(x, ym + g, x + 2 * g, ym + g, x + g, ym - g)
  elseif r < 0 then
    lcd.drawFilledTriangle(x, ym - g, x + 2 * g, ym - g, x + g, ym + g)
  else
    lcd.drawFilledRectangle(x, ym - 1, 2 * g, max(2, floor(g / 3)))
  end
end

-- Zahl mit Komma, dez Stellen.
function Z.zahl(x, dez)
  if x == nil then return "--" end
  local t = string.format("%." .. (dez or 0) .. "f", x)
  if dez and dez > 0 then
    local a, b = t:match("^(-?%d+)%.(%d+)$")
    if a and not Z.punkt then t = a .. "," .. b end
  end
  return t
end

-- Empfang als Text: «VFR 97 %» oder «RSSI 80 dB» (art «VFR» oder «RSSI», eh = Einheit)
function Z.empfang(art, x, eh)
  return art .. " " .. Z.zahl(x, 0) .. " " .. (eh or "")
end

-- Ganze Zahl, ab 10 000 deutsch mit Tausender-Hochkomma: 12500 -> 12'500, 6850 -> 6850.
function Z.tausend(x)
  if x == nil then return "--" end
  local n = floor(x + 0.5)
  local v = n < 0 and "-" or ""
  if n < 0 then n = -n end
  if n < 10000 or Z.punkt then return v .. n end   -- Trennung erst ab 10 000, nur deutsch
  return v .. floor(n / 1000) .. "'" .. string.format("%03d", n % 1000)
end

-- Sekunden als m:ss oder h:mm:ss.
function Z.zeit(sek)
  if sek == nil then return "--" end
  local n = floor(sek)
  if n < 0 then n = 0 end
  if n >= 3600 then return string.format("%d:%02d:%02d", n // 3600, (n % 3600) // 60, n % 60) end
  return string.format("%d:%02d", n // 60, n % 60)
end

function Z.grund(L)
  lcd.color(Z.C.bg)
  lcd.drawFilledRectangle(0, 0, L.W, L.H)
end

-- Hinweis, wenn das Feld für die Anzeige zu klein ist.
function Z.zuKlein(L, name)
  local C = Z.C
  Z.text(L, L.W / 2, L.H / 2 - 12, name or "-", 26, C.text, CENTERED, L.W - 8)
  Z.text(L, L.W / 2, L.H / 2 + 12, "nur im Vollbild", 20, C.dim, CENTERED, L.W - 8)
end

-- Feld mit Titel.
function Z.kasten(L, x, y, b, h, titel, farbe)
  local C = Z.C
  Z.feld(x, y, b, h, 10 * L.s, C.rand, C.panel)
  if titel then Z.text(L, x + b / 2, y + 16 * L.s, titel, 14, farbe or C.dim, CENTERED, b - 12 * L.s) end
end

local ZUSTAND_FARBE = { ["WARMLAUF"] = "gruen", ["LÄUFT"] = "gruen", ["WARNUNG"] = "orange", ["ALARM"] = "rot" }
function Z.zustandFarbe(z) return Z.C[ZUSTAND_FARBE[z] or "grau"] end

-- Kurzer waagrechter Strich für «kein Wert» (Ethos-Schrift hat keinen Gedankenstrich). gr = Entwurfsgrösse.
function Z.strich(L, x, ym, gr, farbe, ausr)
  local b = floor(gr * 0.7 * L.s + 0.5)
  local d = max(2, floor(gr * 0.09 * L.s + 0.5))
  if ausr == CENTERED then x = x - b / 2 elseif ausr == RIGHT then x = x - b end
  Z.rechteck(x, ym - d / 2, b, d, farbe or Z.C.grau)
  return b
end

-- Text oder, wenn t nil ist, ein Strich.
function Z.wert(L, x, ym, t, gr, farbe, ausr, maxB)
  if t == nil then return Z.strich(L, x, ym, gr, Z.C.grau, ausr) end
  return Z.text(L, x, ym, t, gr, farbe, ausr, maxB)
end

-- Statusleiste und Meldezeile: kopf.lua (gemeinsam für alle Luas, ab ECU 1.17.0)

-- Text auf n Bytes kürzen (nie mitten in einem Umlaut), mit Punkt (kopf.lua, Flugphase)
function Z.kurz(t, n)
  if type(t) ~= "string" or #t <= n then return t end
  local i = n
  while i > 0 and t:byte(i + 1) and t:byte(i + 1) >= 128 and t:byte(i + 1) < 192 do i = i - 1 end
  local k = t:sub(1, i):gsub("[%s%-]+$", "")
  return k .. "."
end

-- Antippbare Fläche merken (beim Zeichnen); der Kern prüft damit die Berührungen.
function Z.ziel(w, id, x, y, b, h)
  local n = (w.nZiele or 0) + 1
  w.nZiele = n
  local z = w.ziele[n] or {}
  z.id, z.x, z.y, z.b, z.h = id, x, y, b, h
  w.ziele[n] = z
end

-- Knopf mit Rand oder gefüllt; meldet seine Fläche als Ziel.
function Z.knopf(w, L, id, x, y, b, h, t, farbe, voll, gr)
  local C = Z.C
  if voll then
    Z.rund(x, y, b, h, 8 * L.s, farbe)
  else
    Z.feld(x, y, b, h, 8 * L.s, farbe, C.panel, max(1, floor(2 * L.s)))
  end
  Z.text(L, x + b / 2, y + h / 2, t, gr, voll and (C.auf[farbe] or C.dunkel) or ((farbe == C.blau or farbe == C.rot) and C.text or farbe), CENTERED, b - 12 * L.s)
  Z.ziel(w, id, x, y, b, h)
end

-- Rückfrage über der Seite. Nur «JA, …» ändert etwas.
-- { Titel, Zeile, Text Ja, Ziel Ja, Text links, Ziel links }
local DIALOG = {
  tank = { "Wirklich vollgetankt?", nil, "JA, VOLLGETANKT", "ja_tank", "ABBRECHEN", "abbrechen" },
  reset = { "Übersicht zurücksetzen?", "Max-Werte und Flugliste werden gelöscht. Der Tank bleibt.",
    "JA, ZURÜCKSETZEN", "ja_reset", "ABBRECHEN", "abbrechen" },
  schlepp = { "Flug beendet?", nil, "JA, BEENDET", "ja_schlepp", "NEIN, NUR PAUSE", "nein_schlepp" },
  loeschen = { "Eintrag löschen?", "Tank und Gesamtwerte bleiben.", "JA, LÖSCHEN", "ja_loeschen", "NEIN", "abbrechen" },
}

function Z.dialog(w, L)
  local d = DIALOG[w.dialog]
  if d == nil then return end
  local C, s, W, H = Z.C, L.s, L.W, L.H
  -- Seite abdunkeln
  lcd.color(C.abdunkeln)
  lcd.drawFilledRectangle(0, 0, W, H)
  local b, h = min(W - 40 * s, 460 * s), 200 * s
  local x, y = (W - b) / 2, (H - h) / 2
  Z.feld(x, y, b, h, 14 * s, C.hblau, C.bg, max(2, floor(2 * s)))
  local titel = d[1]
  if w.dialog == "loeschen" then
    local e = type(w.detail) == "number" and w.schlepps[w.detail]
    local nr = w.detail == "sl" and ((w.nSchlepp or 0) + 1) or (e and e.nr or "")
    titel = "Flug " .. tostring(nr) .. " löschen?"
  end
  Z.text(L, W / 2, y + 42 * s, titel, 26, C.text, CENTERED, b - 30 * s)
  local zeile = d[2]
  if w.dialog == "tank" then
    local g = w.g
    zeile = g.tank and ("Der Tank wird auf 100 % (" .. floor(g.tank) .. " ml) gesetzt.") or "Der Verbrauch wird auf 0 gesetzt."
  elseif w.dialog == "schlepp" and w.sl then
    zeile = "Dieser Flug: " .. Z.zahl(w.sl.ml or 0, 0) .. " ml Sprit"
  end
  if zeile then Z.text(L, W / 2, y + 82 * s, zeile, 15, C.dim, CENTERED, b - 30 * s) end
  local kb, kh = (b - 3 * 22 * s) / 2, 46 * s
  local ky = y + h - kh - 22 * s
  Z.knopf(w, L, d[6], x + 22 * s, ky, kb, kh, d[5], C.dim, false, 15)
  Z.knopf(w, L, d[4], x + 44 * s + kb, ky, kb, kh, d[3], C.gruen, true, 15)
end

-- Kleines Fehlerzeichen oben rechts in der Meldezeile, wenn ein Teil des Skripts einen Fehler hatte.
function Z.fehlerZeichen(L)
  local s = L.s
  local g = floor(9 * s)
  local x, y = L.W - 3 * g, L.sb + floor(3 * s)
  lcd.color(Z.C.rot)
  lcd.drawFilledTriangle(x, y + 2 * g, x + 2 * g, y + 2 * g, x + g, y)
  Z.rechteck(x + g - 1, y + floor(0.7 * g), 2, floor(0.8 * g), Z.C.auf[Z.C.rot])
  Z.rechteck(x + g - 1, y + floor(1.65 * g), 2, 2, Z.C.auf[Z.C.rot])
end

return Z
