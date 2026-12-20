-- Lasttest (Pflicht ab ECU 1.16.1 / Carb 0.16.1, Bauweise wie Glider 0.9.2): volle Flugliste (50 Flüge mit allen
-- Zusatzwerten), alle Einstellungen, Übersicht. Misst die Befehle jedes Aufrufs, der die Liste liest, schreibt oder
-- zeichnet, und endet mit Exit-Code 1, wenn ein Aufruf sein Ziel erreicht: alle Aufrufe 10'000 (Häppchen,
-- Datei schreiben), read/write (Ethos-Rückrufe) und paint 10'000 (Entscheid 30.11.2026).
-- Gezählt werden nur Befehle aus den Lua-Dateien des Widgets (debug.sethook).
-- Aufruf im Skriptordner: cd src/gas_ecu && /opt/homebrew/opt/lua@5.4/bin/lua ../../test/last-test.lua
--                         (ebenso src/gas_carb)
local TMP = os.tmpname()
os.remove(TMP)
os.execute('mkdir -p "' .. TMP .. '/daten"')
local function nichts() end
local HOEHE = { 12, 14, 16, 20, 26, 34, 46 }
FONT_XXS, FONT_XS, FONT_S, FONT_STD, FONT_L, FONT_XL, FONT_XXL = 1, 2, 3, 4, 5, 6, 7
local schrift = 4
lcd = setmetatable({
  RGB = function(r, g, b) return r * 65536 + g * 256 + b end,
  font = function(f) schrift = f end,
  getTextSize = function(t) return #tostring(t) * HOEHE[schrift] * 0.55, HOEHE[schrift] end,
  darkMode = function() return true end,
}, { __index = function() return nichts end })
CENTERED, LEFT, RIGHT = 1, 0, 2
model = { name = function() return "Last" end, path = function() return TMP .. "/Last.bin" end }
system = { getSource = function() return nil end, getSources = function() return {} end, getVersion = function() return {} end }
os.mkdir = function() return true end

local F = assert(loadfile("felder.lua"))()
local ALT = F.datei
F.datei = function() return TMP .. "/daten/Last.txt" end

local fehler = 0
local function zaehle(name, grenze, f, ...)
  local n = 0
  debug.sethook(function()
    local i = debug.getinfo(2, "S")
    if i and i.source and i.source:sub(1, 1) == "@" and not i.source:find("last%-test") then n = n + 1 end
  end, "", 1)
  local r = table.pack(pcall(f, ...))
  debug.sethook()
  if not r[1] then print("FEHLER  " .. name .. ": " .. tostring(r[2])) fehler = fehler + 1 end
  local ok = n < grenze
  if not ok then fehler = fehler + 1 end
  print(string.format("%-7s %-46s %6d Befehle (Ziel < %d)", ok and "ok" or "FEHLER", name, n, grenze))
  return table.unpack(r, 2, r.n)
end

local function neu() return { cfg = F.standard(), tk = { verbr = 0 }, ue = {}, schlepps = {}, nSchlepp = 0, ziele = {} } end
-- Ausgangsdatei: alle Einstellungen, Übersicht, 50 Flüge mit allen Zusatzwerten, laufender Flug, alle Kanal- und
-- Schalterfelder belegt (ab ECU 1.18.0 / Carb 0.18.0 als Zeile «q_<feld>=category,member,options» in der Datei, beim
-- Lesen über system.getSource gesucht) und Studio-Wahl
local function kq(m) return { value = function() return 0 end, name = function() return "SW" .. m end,
  category = function() return 3 end, member = function() return m end, options = function() return 0 end } end
local w = neu()
for name in pairs(F.KANAL) do w.cfg[name] = kq(15) end
w.wahl = "2:Mein_Layout_mit_langem_Namen"
system.getSource = function(t) return kq(type(t) == "table" and t.member or 0) end
for _, k in ipairs({ "t", "n", "ml", "cht", "zel", "rpm", "ecu", "fl", "sink", "h", "steig" }) do w.ue[k] = 123.45 end
w.tk.verbr, w.nSchlepp = 1234.5, 50
for i = 1, 50 do
  w.schlepps[i] = { nr = i, ml = 345.6, h = 120.5, steig = 3.4, sink = -2.1, fl = 85.2, t = 1234, cht = 215, zel = 3.71, rpm = 8450, ecu = 7.4 }
end
w.sl = { ml = 100, h = 50, steig = 1, pause = false, sink = -1, fl = 50, t = 300, cht = 180, zel = 3.9, rpm = 7000, ecu = 7.5 }
assert(F.schreibeDatei(w), "Ausgangsdatei nicht geschrieben")

-- 1 Lesen (Ethos read): Einstellungen und Übersicht sofort, Flüge nur als Rohtext
local r = neu()
zaehle("read (F.lies)", 10000, F.lies, r)
assert(#(r.listeRoh or {}) == 50, "Rohliste nicht 50")
for name in pairs(F.KANAL) do assert(r.cfg[name] ~= nil, "Kanal/Schalter " .. name .. " nicht gelesen") end
assert(r.wahl == w.wahl, "Studio-Wahl nicht gelesen")
-- 2 Häppchen je wakeup (Kern: FLUG_HAPPEN = 10)
local schritte = 0
repeat
  schritte = schritte + 1
  local fertig = zaehle("Flüge zerlegen, Häppchen " .. schritte, 10000, F.flugHappen, r, 10)
until fertig or schritte > 20
assert(#r.schlepps == 50 and r.listeRoh == nil, "Flugliste nach dem Zerlegen nicht vollständig")
-- 3 Datei schreiben im wakeup (eigener Aufruf), ein neuer Flug ohne gemerkten Text
table.remove(r.schlepps, 1)
r.schlepps[50] = { nr = 51, ml = 1, h = 2, steig = 1 }
local ok = zaehle("wakeup: Datei schreiben (sicher, 50 Flüge)", 10000, F.schreibeDatei, r)
assert(ok, "sicheres Speichern fehlgeschlagen")
-- 4 Ethos speichert das Modell (write): Widget-Speicher (alle Sensoren belegt), dann read wie beim Einschalten:
-- Widget-Speicher und Datei zusammen (ab ECU 1.18.0 / Carb 0.18.0)
local band, lesePos = {}, 0
storage = { write = function(_, v) band[#band + 1] = v end, read = function() lesePos = lesePos + 1 return band[lesePos] end }
local rw = { cfg = {} }                        -- Kopie: r bleibt für die Schritte danach unverändert
for k, v in pairs(r.cfg) do rw.cfg[k] = v end
for _, g in ipairs(F.gruppen) do for _, f in ipairs(g[2]) do
  if f[2] == "q" and not F.KANAL[f[1]] then rw.cfg[f[1]] = { value = function() return 1 end } end
end end
zaehle("write (F.schreibe)", 10000, F.schreibe, rw)
local rs = neu()
zaehle("read (F.lies) mit Widget-Speicher (" .. #band .. " Werte) und Datei", 10000, F.lies, rs)
assert(rs.cfg.rpm ~= nil and rs.cfg.gas ~= nil and rs.wahl == w.wahl, "read mit Widget-Speicher unvollständig")
storage = { write = nichts }
-- 5 Rundlauf: wieder lesen, alles gleich, keine .neu
local r2 = neu()
F.lies(r2)
repeat until F.flugHappen(r2, 50)
assert(#r2.schlepps == 50 and r2.schlepps[50].nr == 51 and r2.schlepps[1].rpm == 8450, "Rundlauf: Liste anders")
assert(io.open(TMP .. "/daten/Last.txt.neu", "r") == nil, ".neu bleibt liegen")
-- 6 paint der Seite Flüge mit voller Liste (Vollbild 800 x 480, beide Designs)
local Z = assert(loadfile("zeichnen.lua"))()
local S3 = assert(loadfile("seite3.lua"))()
for _, hell in ipairs({ false, true }) do
  Z.farben(hell)
  local L = Z.layout(800, 480)
  r.flugWahl, r.cfg.impulse, r.cfg.cht1, r.cfg.rpm, r.cfg.hoehe, r.cfg.vario, r.cfg.lipo1, r.cfg.ecuV = nil, 1, 1, 1, 1, 1, 1, 1
  r.L, r.sicht = L, 6
  zaehle("wakeup: Seite Flüge vorbereiten GESAMT", 10000, S3.vorbereiten, r, Z)
  zaehle("paint Seite Flüge GESAMT " .. (hell and "hell" or "dunkel"), 10000, S3.zeichne, r, L, Z)
  r.flugWahl = 50                                 -- Linie (ab ECU 1.18.0): gewählter Flug links statt Detailfenster
  zaehle("wakeup: Seite Flüge vorbereiten Flug 50", 10000, S3.vorbereiten, r, Z)
  zaehle("paint Seite Flüge Flug 50 " .. (hell and "hell" or "dunkel"), 10000, S3.zeichne, r, L, Z)
end

-- 7 configure (Menü bauen) mit allen Sensoren belegt: Deutsch und Englisch; Englisch mit den im wakeup vorab
-- übersetzten Texten (kern.lua menueTexte, eine Gruppe je wakeup, hier je Gruppe gemessen)
local feld = setmetatable({}, { __index = function() return nichts end })
form = setmetatable({ addLine = function() return feld end, addExpansionPanel = function() return feld end },
  { __index = function() return function() return feld end end })
CATEGORY_TELEMETRY_SENSOR, CATEGORY_NONE = 5, 0
local menue = assert(loadfile("menue.lua"))()
local Q = { category = function() return 5 end, appId = function() return 0x0F30 end, physId = function() return 0x1B end }
local m = neu()
for _, g in ipairs(F.gruppen) do for _, f in ipairs(g[2]) do if f[2] == "q" then m.cfg[f[1]] = Q end end end
m.studioListe = {}
zaehle("configure Deutsch", 10000, menue, m, F, nichts, nichts, nichts, nichts)
m.uebers = assert(loadfile("texte.lua"))()
m.menueT = {}
for i, g in ipairs(F.gruppen) do
  zaehle("wakeup: Menütexte übersetzen, Gruppe " .. i, 10000, function()
    local tr, mt = m.uebers, m.menueT
    mt[g[1]] = tr(g[1])
    for _, f in ipairs(g[2]) do
      mt[f[3]] = tr(f[3])
      if f[2] == "w" then for _, x in ipairs(f[5]) do mt[x[1]] = tr(x[1]) end end
    end
  end)
end
m.menueTi = "ok"
zaehle("configure Englisch (vorab übersetzt)", 10000, menue, m, F, nichts, nichts, nichts, nichts)

-- 8 Ganzes Widget (ab ECU 1.17.0 / Carb 0.17.0): paint jeder Seite MIT Kopfleiste (kopf.lua) und Meldezeile, beide
-- Designs, vier Kopfleisten-Einstellungen (Werk und alle eigenen Pillen und Felder), alle Sensoren belegt, Alarm aktiv.
form = nil
local uhr = 100
local echteUhr = os.clock
os.clock = function() return uhr end
rawset(lcd, "getWindowSize", function() return 800, 480 end)
rawset(lcd, "isVisible", function() return true end)
CATEGORY_SYSTEM, MAIN_VOLTAGE = 5, 1
local function q(x) return { value = function() return x end, physId = function() return 7 end, appId = function() return 256 end,
  subId = function() return 0 end, name = function() return "S" end, unit = function() return 1 end,
  decimals = function() return 1 end, category = function() return 2 end, state = function() return true end } end
system.getSource = function() return q(7.9) end
system.listFiles = function() return {} end
system.playFile, system.playNumber, system.playHaptic = nichts, nichts, nichts
local K = assert(loadfile("kern.lua"))()
K.VERSION, K.NAME = "x", "Last"
local KOPF_FALL = {
  { "Werk", { 1, 3, 0 }, { 1, 7, 0 } },
  { "Zustand Choke Schalter 1 | RSSI VFR RX-Akku", { 1, 10, 11 }, { 2, 1, 4 } },
  { "Motor Schalter 2 ECU | Senderakku Balken Modell", { 3, 12, 13 }, { 5, 6, 9 } },
  { "ECU Zustand Motor | Uhrzeit Flugnr. Flugzeit", { 13, 1, 3 }, { 8, 10, 7 } },
}
for _, fall in ipairs(KOPF_FALL) do
  local k = K.neu()
  local c = k.cfg
  for _, g in ipairs(F.gruppen) do for _, f in ipairs(g[2]) do if f[2] == "q" then c[f[1]] = q(88) end end end
  c.sw1Name, c.sw2Name = "Rauch Pumpe", "Schlepp-Kupplung"
  for i = 1, 3 do c["kp" .. i], c["kf" .. i] = fall[2][i], fall[3][i] end
  for i = 1, 50 do k.schlepps[i] = r.schlepps[i] end
  k.nSchlepp, k.sl = 51, { ml = 10, t = 3725 }
  for _, hell in ipairs({ false, true }) do
    c.design = hell and 1 or 2
    for s = 1, 3 do
      k.seite = s
      -- wakeup beim Seitenwechsel: lädt die Seite und übersetzt ihre festen Texte vorab (Englisch, ab 1.17.0)
      uhr = uhr + 0.21
      zaehle("wakeup Seitenwechsel " .. s .. " " .. (hell and "hell " or "dunkel ") .. fall[1], 10000, K.wecke, k)
      -- ab 1.18.0: der Aufruf danach bereitet die Seite vor (Seiten 2 und 3)
      uhr = uhr + 0.21
      zaehle("wakeup danach " .. s .. " " .. (hell and "hell " or "dunkel ") .. fall[1], 10000, K.wecke, k)
      for _ = 1, 10 do uhr = uhr + 0.21 K.wecke(k) end
      k.v.zuend, k.v.choke, k.chokeWarn, k.v.winde, k.v.bremse, k.lauf = true, true, true, true, true, true
      k.laufSeit = k.laufSeit or uhr
      k.meld.ecuA = { an = true }
      k.nAktiv, k.meldText, k.stufe = 1, "ECU-SPANNUNG TIEF  |  ZYL 2 HEISS", 2
      -- erstes Bild: Übersetzungen und gekürzte Pillentexte noch nicht gemerkt (zählt mit, wie Glider 0.10.1)
      zaehle("paint Seite " .. s .. " + Kopf erstes Bild " .. (hell and "hell " or "dunkel ") .. fall[1], 10000, K.zeichne, k)
      uhr = uhr + 0.21 K.wecke(k)
      k.v.zuend, k.v.choke, k.chokeWarn, k.v.winde, k.v.bremse, k.lauf = true, true, true, true, true, true
      k.laufSeit = k.laufSeit or uhr
      k.nAktiv, k.meldText, k.stufe, k.zustand, k.hinweis = 1, "ECU-SPANNUNG TIEF  |  ZYL 2 HEISS", 2, "alarm", nil
      zaehle("paint Seite " .. s .. " + Kopf " .. (hell and "hell " or "dunkel ") .. fall[1], 10000, K.zeichne, k)
    end
  end
end
-- 9 Linie (ab ECU 1.18.0 / Carb 0.18.0): alle sieben Fenster (Vollbild 800 x 480, 640 x 360, 480 x 320, 480 x 272,
-- Kompakt 784 x 316, 630 x 258, 472 x 210), alle drei Seiten, Deutsch und
-- Englisch, 5 Zylinder, drei Akkus mit Zellensensor zu 8 Zellen, alle Empfänger und Spezialkästen, Rückfrage offen.
OPTION_CELL_COUNT, OPTION_CELL_INDEX = 1000, function(i) return 1000 + i end
local function qz(x) local s = q(x)
  s.value = function(_, o) if o and o.options == 1000 then return 8 elseif o and o.options then return 3.71 + (o.options % 3) * 0.1 end return x end
  return s end
for _, gr in ipairs({ { 800, 480 }, { 640, 360 }, { 480, 320 }, { 480, 272 }, { 784, 316 }, { 630, 258 }, { 472, 210 } }) do
  rawset(lcd, "getWindowSize", function() return gr[1], gr[2] end)
  for _, sp in ipairs({ 1, 2 }) do
    local k = K.neu()
    local c = k.cfg
    for _, g in ipairs(F.gruppen) do for _, f in ipairs(g[2]) do if f[2] == "q" then c[f[1]] = q(88) end end end
    for i = 1, 3 do c["lipo" .. i] = qz(29.7) end
    c.zylAnz, c.sprache, c.design, c.tank, c.chtKalt, c.chtWarn, c.rpmWarn = 5, sp, 2, 2500, 100, 200, 8000
    for i = 1, 50 do k.schlepps[i] = r.schlepps[i] end
    k.nSchlepp, k.sl = 51, { ml = 10, t = 3725 }
    K.grenzen(k)
    K.zeichne(k)                                  -- Fenstergrösse bekannt machen (lädt im Kompaktfenster kompakt.lua)
    for s = 1, 3 do
      k.seite = s
      uhr = uhr + 0.21
      local was = gr[1] .. "x" .. gr[2] .. " Seite " .. s .. (sp == 2 and " Englisch" or " Deutsch")
      zaehle("wakeup Seitenwechsel " .. was, 10000, K.wecke, k)
      uhr = uhr + 0.21
      zaehle("wakeup danach " .. was, 10000, K.wecke, k)
      for _ = 1, 10 do uhr = uhr + 0.21 K.wecke(k) end
      k.v.zuend, k.lauf, k.flugWahl = true, true, (s == 3) and 50 or nil
      k.laufSeit = k.laufSeit or uhr
      k.nAktiv, k.meldText, k.stufe = 1, "ECU-SPANNUNG TIEF  |  ZYL 2 HEISS", 2
      uhr = uhr + 0.21
      zaehle("wakeup mit Flug " .. was, 10000, K.wecke, k)
      zaehle("paint " .. was .. " erstes Bild", 10000, K.zeichne, k)
      k.dialog = "loeschen"
      zaehle("paint " .. was .. " mit Rückfrage", 10000, K.zeichne, k)
      k.dialog = nil
      -- Suchschritt im selben Aufruf wie der Bild-Takt: Seite wird dann nicht vorbereitet (ab 1.18.0)
      k.suchLaeuft, k.suchZ = true, nil
      uhr = uhr + 0.21
      zaehle("wakeup mit Suchschritt " .. was, 10000, K.wecke, k)
      k.suchLaeuft, k.suchZ = false, nil
    end
  end
end
-- 10 Ethos speichert das Modell (write) bei offener Datei (ab ECU 1.18.0 / Carb 0.18.0): K.schreibe lädt felder.lua neu,
-- schreibt zuerst die ganze Datei (50 Flüge, Kanal- und Schalterfelder, Studio-Wahl), dann den Widget-Speicher, alles in
-- einem Aufruf. Die neu geladene felder.lua schreibt nach «daten/…», hier in den Temp-Ordner umgeleitet.
do
  local echtOpen, echtRemove, echtRename = io.open, os.remove, os.rename
  local function um(p) if type(p) == "string" and p:sub(1, 6) == "daten/" then return TMP .. "/" .. p end return p end
  io.open = function(p, m) return echtOpen(um(p), m) end
  os.remove = function(p) return echtRemove(um(p)) end
  os.rename = function(a, b) return echtRename(um(a), um(b)) end
  os.execute('mkdir -p "' .. TMP .. '/daten"')
  local band2 = {}
  storage = { write = function(_, v) band2[#band2 + 1] = v end }
  local k = K.neu()
  for kk, v in pairs(rw.cfg) do k.cfg[kk] = v end
  for name in pairs(F.KANAL) do k.cfg[name] = kq(15) end
  for i = 1, 50 do k.schlepps[i] = r.schlepps[i] end
  k.nSchlepp, k.sl, k.wahl = 51, { ml = 10, t = 3725 }, w.wahl
  k.tk.verbr = 1234.5
  for _, x in ipairs({ "t", "n", "ml", "cht", "zel", "rpm", "ecu", "fl", "sink", "h", "steig" }) do k.ue[x] = 123.45 end
  k.dateiOffen = true
  zaehle("write (K.schreibe) mit offener Datei, 50 Flüge", 10000, K.schreibe, k)
  local g = echtOpen(TMP .. "/" .. F.datei():gsub("^.*/daten/", "daten/"), "r")
  local d = g and g:read("a") or ""
  if g then g:close() end
  assert(not k.dateiOffen and #band2 > 1 and band2[1] == F.FORMAT and d:find("q_gas=3,15,0", 1, true),
    "write mit offener Datei: Datei oder Widget-Speicher fehlt")
  -- dasselbe gleich nach dem Update von einer Vorversion: Widget-Speicher noch im vorigen FORMAT (mit Studio-Wahl)
  band2 = {}
  k.dateiOffen, k.speicherAlt = true, true
  k.cfg.sw1Name, k.cfg.sw2Name = "Rauch Pumpe", "Schlepp-Kupplung"
  zaehle("write (K.schreibe) nach Update, offene Datei", 10000, K.schreibe, k)
  assert(not k.speicherAlt and band2[1] == F.FORMAT, "write nach Update: speicherAlt nicht zurückgesetzt")
  -- gleich nach dem Update und Datei nicht schreibbar: ganze Datei aufgebaut, Öffnen scheitert, Widget-Speicher im vorigen
  -- FORMAT (mehr Werte, mit Studio-Wahl): der teuerste Weg
  band2 = {}
  io.open = function(p, m) if type(p) == "string" and p:sub(1, 6) == "daten/" and m == "w" then return nil end return echtOpen(um(p), m) end
  k.dateiOffen, k.speicherAlt = true, true
  zaehle("write (K.schreibe) nach Update, Datei gesperrt", 10000, K.schreibe, k)
  assert(k.speicherAlt and band2[1] ~= F.FORMAT, "write nach Update, Datei gesperrt: Widget-Speicher nicht im vorigen FORMAT")
  io.open, os.remove, os.rename = echtOpen, echtRemove, echtRename
  storage = { write = nichts }
end
os.clock = echteUhr

F.datei = ALT
os.execute('rm -rf "' .. TMP .. '"')
print(fehler == 0 and "ERGEBNIS: kein Fehler" or ("ERGEBNIS: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
