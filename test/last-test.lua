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
-- Ausgangsdatei: alle Einstellungen, Übersicht, 50 Flüge mit allen Zusatzwerten, laufender Flug
local w = neu()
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
-- 4 Ethos speichert das Modell (write): Widget-Speicher
storage = { write = nichts }
zaehle("write (F.schreibe)", 10000, F.schreibe, r)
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
  r.detail = nil
  zaehle("paint Seite Flüge " .. (hell and "hell" or "dunkel"), 10000, S3.zeichne, r, L, Z)
  r.detail = 50
  zaehle("paint Detail Flug 50 " .. (hell and "hell" or "dunkel"), 10000, S3.detail, r, L, Z)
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

F.datei = ALT
os.execute('rm -rf "' .. TMP .. '"')
print(fehler == 0 and "ERGEBNIS: kein Fehler" or ("ERGEBNIS: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
