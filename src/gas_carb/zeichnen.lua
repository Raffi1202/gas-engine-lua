-- Gas Engine Carb: Zeichen-Baukasten. Die gemeinsamen Bausteine der Linie (Raster, Farben, Schrift, Kachel, Ring,
-- Feld, Balken, Pille, Knopf, Rückfrage, «Kein Wert», Zahl und Zeit) kommen aus linie.lua (wörtliche Kopie, nie
-- ändern). Hier steht nur, was Gas Engine allein braucht: Übersetzung beim Zeichnen (die Anzeige ist deutsch
-- geschrieben, Englisch übersetzt texte.lua), die Gas-Farbnamen, Rahmen, Pfeil, Empfangstext, Rückfragen und das
-- Fehlerzeichen. Zeichnet nur, rechnet nichts aus.
local f, e = loadfile("linie.lua")
if not f then error(e, 0) end
local Z = f()
local floor, max, min = math.floor, math.max, math.min

-- Gas-eigene Farbnamen zur Tabelle der Linie (nach jedem Designwechsel neu, auch in der dunklen Tabelle Z.CD):
-- neutral = Wert ohne Grenzen, leer = leere Balkenfläche, mark = Höchstwert-Marke, dgruen/dorange/drot = getönte
-- Zonen (Drehzahlbogen, Druckbalken: 25 % der Farbe auf der Kachel), sWarn/sAlarm = Ersatzfarben der Studio-Plätze,
-- sf = Flächenfarbe -> Schriftfarbe (hell dunklere Töne), aufF = Schrift auf einer so gefüllten Fläche.
local function extra(C, hell)
  local R = lcd.RGB
  C.neutral, C.leer = C.grau, C.spur
  C.mark = hell and R(90, 85, 90) or R(255, 255, 255)
  if hell then
    C.dgruen, C.drot, C.dorange = R(195, 209, 166), R(217, 169, 166), R(219, 184, 160)
  else
    C.dgruen, C.drot, C.dorange = R(53, 73, 37), R(76, 32, 37), R(77, 47, 31)
  end
  C.sWarn, C.sAlarm = R(238, 93, 0), R(230, 32, 24)
  C.sf = { [C.gruen] = C.sGruen, [C.orange] = C.sOrange, [C.rot] = C.sRot }
  local d = C.dunkel
  C.aufF = { [C.gruen] = d, [C.orange] = d, [C.akzent] = d, [C.grau] = d, [C.dim] = d, [C.rot] = C.auf, [C.text] = C.bg }
  C.gasGen = Z.gen
end

local SF = {}   -- Flächenfarbe -> Schriftfarbe (Z.text, Z.wert)
-- Design setzen (true = hell): Tabelle der Linie, danach die Gas-Farben. Mehrere Widgets mit anderem Design rufen
-- das je Bild auf (kern.lua K.zeichne).
function Z.farben(hell)
  Z.design(hell == true)
  local C = Z.C
  if C.gasGen ~= Z.gen then extra(C, Z.hell) end
  if Z.CD and Z.CD.gasGen == nil then extra(Z.CD, false) end
  SF = C.sf
end

-- Übersetzung beim Zeichnen: Texte, die der User selbst eingibt (Modellname, Schalternamen), nie übersetzen.
Z.roh = {}
-- Übersetzte Texte hier merken (ein Tabellenzugriff statt Aufruf von Z.tr; Befehlsgrenze). Neu bei anderer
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
-- Übersetzten Text liefern (für Texte, die eine Seite selbst zusammensetzt)
function Z.ue(t)
  if Z.tr and t ~= nil and not Z.roh[t] then return TRC[t] or uebersetze(t) end
  return t
end

-- Z.text, Z.wert und Z.breite der Linie übersetzen vorher (bei Englisch) und setzen farbige Schrift im hellen
-- Design dunkler (SF). Die Bausteine der Linie rufen Z.text über die Tabelle, die Übersetzung greift also überall.
local text0, wert0, breite0 = Z.text, Z.wert, Z.breite
function Z.text(L, x, ym, t, gr, farbe, ausr, maxB, fett)
  if t == nil then return 0, 0 end
  if Z.tr and not Z.roh[t] then t = TRC[t] or uebersetze(t) end
  return text0(L, x, ym, t, gr, SF[farbe] or farbe, ausr, maxB, fett)
end
-- Wert: übersetzen VOR dem Teilen in Zahl und Einheit (ab Grösse 20 zeichnet die Linie beide Teile selbst)
function Z.wert(L, x, ym, t, gr, farbe, ausr, maxB, fett)
  if t == nil then return Z.strich(L, x, ym, gr, Z.C.grau, ausr) end
  if Z.tr and not Z.roh[t] then t = TRC[t] or uebersetze(t) end
  farbe = SF[farbe] or farbe
  if gr >= 20 and t:find(" ", 1, true) then return wert0(L, x, ym, t, gr, farbe, ausr, maxB, fett) end
  return text0(L, x, ym, t, gr, farbe, ausr, maxB, fett)
end
function Z.breite(L, t, gr)
  if Z.tr and t ~= nil and not Z.roh[t] then t = TRC[t] or uebersetze(t) end
  return breite0(L, t, gr)
end
-- Dieselben drei ohne Übersetzung: für Texte, die eine Seite schon im wakeup übersetzt hat (Seite 3). Ein schon
-- englischer Text würde sonst beim ersten Bild noch einmal durch texte.lua laufen (Befehlsgrenze).
function Z.textR(L, x, ym, t, gr, farbe, ausr, maxB, fett)
  if t == nil then return 0, 0 end
  return text0(L, x, ym, t, gr, SF[farbe] or farbe, ausr, maxB, fett)
end
function Z.wertR(L, x, ym, t, gr, farbe, ausr, maxB, fett)
  if t == nil then return Z.strich(L, x, ym, gr, Z.C.grau, ausr) end
  farbe = SF[farbe] or farbe
  if gr >= 20 and t:find(" ", 1, true) then return wert0(L, x, ym, t, gr, farbe, ausr, maxB, fett) end
  return text0(L, x, ym, t, gr, farbe, ausr, maxB, fett)
end
Z.breiteR = breite0

-- Rahmen: gefülltes Feld mit Rand (d = Randstärke), r = Eckenradius
function Z.rahmen(x, y, b, h, r, rand, fuell, d)
  d = d or 1
  Z.rund(x, y, b, h, r, rand)
  Z.rund(x + d, y + d, b - 2 * d, h - 2 * d, r - d, fuell)
end

-- Kasten der Seite 1 (ZYLINDER, DREHZAHL, KRAFTSTOFF): Kachel der Linie (Radius 8, Rand 1), Titel 14 mittig oben
function Z.kasten(L, x, y, b, h, titel, farbe)
  Z.kachel(L, x, y, b, h)
  if titel then Z.text(L, x + b / 2, y + 19 * L.s, titel, 14, farbe or Z.C.titel, CENTERED, b - 12 * L.s) end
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

-- Empfang als Text: «VFR 97 %» oder «RSSI 80 dB» (art «VFR» oder «RSSI», eh = Einheit)
function Z.empfang(art, x, eh)
  return art .. " " .. Z.zahl(x, 0) .. " " .. (eh or "")
end

-- Ganze Zahl, ab 10 000 deutsch mit Tausender-Hochkomma: 12500 -> 12'500, 6850 -> 6850. nil bleibt nil.
function Z.tausend(x)
  if x == nil then return nil end
  local n = floor(x + 0.5)
  local v = n < 0 and "-" or ""
  if n < 0 then n = -n end
  if n < 10000 or Z.punkt then return v .. n end   -- Trennung erst ab 10 000, nur deutsch
  return v .. floor(n / 1000) .. "'" .. string.format("%03d", n % 1000)
end

-- Hinweis, wenn das Feld für die Anzeige zu klein ist.
function Z.zuKlein(L, name)
  local C = Z.C
  Z.text(L, L.W / 2, L.H / 2 - 12, name or "-", 26, C.text, CENTERED, L.W - 8)
  Z.text(L, L.W / 2, L.H / 2 + 12, "nur im Vollbild", 20, C.dim, CENTERED, L.W - 8)
end

-- Farbe der Zustandspille (Schlüssel wie kopf.lua: ok, warnung, alarm, keine)
local ZUSTAND_FARBE = { ok = "gruen", warnung = "orange", alarm = "rot" }
function Z.zustandFarbe(z) return Z.C[ZUSTAND_FARBE[z] or "grau"] end

-- Rückfragen nach der Linie (Z.rueckfrage): { Titel, Zeile, Text Ja, Ziel Ja, Text links, Ziel links }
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
  local titel = d[1]
  if w.dialog == "loeschen" then titel = "Flug " .. tostring(w.flugWahl or "") .. " löschen?" end
  local zeile = d[2]
  if w.dialog == "tank" then
    local g = w.g
    zeile = g.tank and ("Der Tank wird auf 100 % (" .. floor(g.tank) .. " ml) gesetzt.") or "Der Verbrauch wird auf 0 gesetzt."
  elseif w.dialog == "schlepp" and w.sl then
    zeile = "Dieser Flug: " .. Z.zahl(w.sl.ml or 0, 0) .. " ml Sprit"
  end
  Z.rueckfrage(w, L, titel, zeile, d[5], d[6], d[3], d[4])
end

-- Kleines Fehlerzeichen oben rechts (Vollbild in der Meldezeile, Kompaktfenster in der Leiste), wenn ein Teil des
-- Skripts einen Fehler hatte.
function Z.fehlerZeichen(L)
  local C, s = Z.C, L.s
  local g = floor(9 * s)
  local x, y = L.W - 3 * g, (L.kompakt and 0 or L.top) + floor(3 * s)
  lcd.color(C.rot)
  lcd.drawFilledTriangle(x, y + 2 * g, x + 2 * g, y + 2 * g, x + g, y)
  Z.rechteck(x + g - 1, y + floor(0.7 * g), 2, floor(0.8 * g), C.auf)
  Z.rechteck(x + g - 1, y + floor(1.65 * g), 2, 2, C.auf)
end

Z.farben(false)
return Z
