-- Update-Test: Widget-Speicher und Datei des Modells mit einer Vorversion schreiben und mit der aktuellen Fassung lesen.
-- Ethos liest den Widget-Speicher nach Reihenfolge der Aufrufe (nicht nach Namen); das bildet der Test nach.
-- Aufruf aus dem Projektordner: lua test/update_test.lua <felder.lua der Vorversion> <felder.lua aktuell>
-- Prüft (Speicher-Aufbau ab ECU 1.18.0 / Carb 0.18.0: Widget-Speicher nur Telemetrie-Sensoren, Kanäle, Schalter und
-- Studio-Wahl in der Datei des Modells):
-- 1. Update: Vorversion schreibt (alle Quellen belegt, Kanal, Schalter, Schalterstellung SF↑ = member 15, alle Zahlen
--    ungleich Werk, Studio-Wahl); die aktuelle Fassung liest alles gleich und will die Datei gleich neu schreiben.
-- 2. Erstes Speichern im neuen Format (Datei und Widget-Speicher), neu lesen: alles gleich; Anzahl Werte im Speicher.
-- 3. Kanalfeld mit Telemetrie-Sensor («n:<Name>»), Fehlgriffe («---», leerer Name, kaputte Zeile) = nicht gewählt.
-- 4. Neues Widget ohne Widget-Speicher (nur Datei): Kanäle, Schalter und Studio-Wahl aus der Datei.
-- 5. Rückweg: Vorversion liest den neuen Stand (darf nicht abstürzen); gemeldet wird, was sie behält und was fehlt.
local alt, neu = arg[1], arg[2]
local fehler, faelle = 0, 0
local function pruefe(name, ok)
  faelle = faelle + 1
  if not ok then fehler = fehler + 1; print("FEHLER: " .. name) end
end

-- Widget-Speicher: Schreiben hängt an, Lesen holt den nächsten Wert in Aufruf-Reihenfolge (Name egal), höchstens 51
local band, pos, zuViel = {}, 0, false
storage = {
  write = function(_, v) if #band >= 51 then zuViel = true return end band[#band + 1] = v end,
  read = function(_) pos = pos + 1; return band[pos] end,
}
local function neuerSpeicher() band, pos, zuViel = {}, 0, false end
-- Dateien im Arbeitsspeicher (sicheres Speichern: .neu, Ziel löschen, umbenennen)
local DATEI = {}
io = { open = function(p, m)
  if m == "w" then
    local t = {}
    return { write = function(_, s) t[#t + 1] = s end, close = function() DATEI[p] = table.concat(t) end }
  end
  local s, i = DATEI[p], 1
  if not s then return nil end
  return { read = function(_, n) if i > #s then return nil end local r = s:sub(i, i + n - 1); i = i + n; return r end,
    close = function() end }
end, write = io.write }
os.remove = function(p) DATEI[p] = nil return true end
os.rename = function(a, b) DATEI[b] = DATEI[a]; DATEI[a] = nil return true end
os.mkdir = function() return true end
model = { path = function() return "MOTOR/test.bin" end, name = function() return "test" end }

-- Quellen wie Ethos: category, member, options, name. Ein Fehlgriff liefert nie nil, sondern ein Objekt mit Name «---»
-- (Kanal: leerer Name).
CATEGORY_NONE, CATEGORY_CHANNEL, CATEGORY_SWITCH, CATEGORY_SWITCH_POSITION, CATEGORY_LOGIC_SWITCH = 0, 2, 3, 4, 6
CATEGORY_TELEMETRY_SENSOR = 7
local REG, NAMEN = {}, {}
local function src(cat, mem, name, opt)
  local q = { value = function() return 0 end, name = function() return name end, category = function() return cat end,
    member = function() return mem end, options = function() return opt or 0 end }
  REG[cat .. "," .. mem .. "," .. (opt or 0)] = q
  if NAMEN[name] == nil then NAMEN[name] = q end
  return q
end
local GEIST = { value = function() return 0 end, name = function() return "---" end, category = function() return 0 end,
  member = function() return 0 end, options = function() return 0 end }
local LEERKANAL = { value = function() return 0 end, name = function() return "" end,
  category = function() return CATEGORY_CHANNEL end, member = function() return 99 end, options = function() return 0 end }
system = { getSource = function(a)
  if type(a) == "string" then return NAMEN[a] or GEIST end
  if type(a) == "table" then
    return REG[tostring(a.category) .. "," .. tostring(a.member) .. "," .. tostring(a.options or 0)]
      or (a.category == CATEGORY_CHANNEL and LEERKANAL or GEIST)
  end
  return GEIST
end }
-- Kanal- und Schalterfelder mit echten Kategorien; alle übrigen Quellen sind Telemetrie-Sensoren
local KANAL_Q = {
  gas = src(CATEGORY_CHANNEL, 2, "CH3"),
  motorSw = src(CATEGORY_SWITCH, 5, "SF"),
  stumm = src(CATEGORY_SWITCH_POSITION, 15, "SF↑"),           -- Schalterstellung nur über member (SF↑ = 15)
  winde = src(CATEGORY_LOGIC_SWITCH, 0, "LS1"),
  bremse = src(CATEGORY_SWITCH_POSITION, 20, "SG↓"),
}
local nSensor = 0
local function sensor() nSensor = nSensor + 1; return src(CATEGORY_TELEMETRY_SENSOR, nSensor, "S" .. nSensor) end

-- jede Einstellung ungleich Werk, jede Quelle belegt
local function belege(F, cfg)
  local erwartet = {}
  for _, g in ipairs(F.gruppen) do for _, f in ipairs(g[2]) do
    local v
    if f[2] == "q" then v = KANAL_Q[f[1]] or sensor()
    elseif f[2] == "b" then v = not f[4]
    elseif f[2] == "z" then v = (f[4] == f[6]) and f[5] or f[6]
    elseif f[2] == "w" then v = f[5][#f[5]][2]; if v == f[4] then v = f[5][1][2] end
    elseif f[2] == "t" then v = "Test" end
    if v ~= nil and not f.alle then cfg[f[1]] = v; erwartet[f[1]] = v end
  end end
  return erwartet
end
local function vergleiche(w, erwartet)
  local falsch, nq, n = {}, 0, 0
  for k, v in pairs(erwartet) do
    n = n + 1
    if type(v) == "table" then nq = nq + 1 end
    if w.cfg[k] ~= v then falsch[#falsch + 1] = k end
  end
  table.sort(falsch)
  return falsch, n, nq
end
local function leer() return { tk = { verbr = 0 }, ue = {}, schlepps = {}, nSchlepp = 0 } end
local WAHL = "2:Mein_Layout"

local MA = dofile(alt)
local MN = dofile(neu)
local nameAlt, nameNeu = alt:match("[^/]+$"), neu:match("[^/]+$")

-- 1. Update: Vorversion schreibt Widget-Speicher und Datei
neuerSpeicher(); DATEI = {}
local wa = leer()
wa.cfg, wa.wahl, wa.tk.verbr = MA.standard(), WAHL, 77.5
local erwartet = belege(MA, wa.cfg)
MA.schreibe(wa)
local nAlt = #band
local wahlAlt = false                    -- Studio-Wahl gibt es im Widget-Speicher erst ab ECU 1.12.0 / Carb 0.12.0
for _, v in ipairs(band) do if v == WAHL then wahlAlt = true end end
pruefe("Vorversion schreibt Datei", MA.schreibeDatei(wa))
-- Vorrang (Nachtrag 1 B): Datei mit anderem Schalter und anderer Studio-Wahl (z. B. von vor einem Rückweg), alter
-- Widget-Speicher mit den eigentlichen Werten: es gilt der Widget-Speicher
local schalterA = src(CATEGORY_SWITCH, 6, "SG")
DATEI["daten/MOTOR_test.txt"] = DATEI["daten/MOTOR_test.txt"] .. "q_motorSw=" .. CATEGORY_SWITCH .. ",6,0\nstudio=1:Veraltet\n"
pos = 0
local w1 = leer()
pruefe("Update: gelesen", MN.lies(w1))
pruefe("Vorrang: alter Widget-Speicher vor Datei (Schalter)", w1.cfg.motorSw == KANAL_Q.motorSw and w1.cfg.motorSw ~= schalterA)
pruefe("Vorrang: alter Widget-Speicher vor Datei (Studio-Wahl)", w1.wahl ~= "1:Veraltet")
local falsch, n, nq = vergleiche(w1, erwartet)
print(string.format("Update %s -> %s: %d Werte (davon %d Quellen), %d anders%s", nameAlt, nameNeu, n, nq, #falsch,
  #falsch > 0 and (": " .. table.concat(falsch, ", ")) or ""))
pruefe("Update: alle Werte und Quellen gleich", #falsch == 0 and nq > 30)
pruefe("Update: Studio-Wahl bleibt", w1.wahl == (wahlAlt and WAHL or nil))
w1.wahl = WAHL                           -- für die weiteren Schritte immer mit Studio-Wahl
pruefe("Update: Tankstand bleibt", w1.tk.verbr == 77.5)
pruefe("Update: Datei wird gleich neu geschrieben (Kanäle, Schalter, Studio-Wahl)", w1.dateiOffen == true)
for k, q in pairs(KANAL_Q) do pruefe("Update: " .. k .. " = " .. q:name(), w1.cfg[k] == q) end

-- 1b. Ethos speichert das Modell, bevor die Datei geschrieben ist, und das Schreiben der Datei schlägt fehl: der
--     Widget-Speicher bleibt im vorigen FORMAT (alle Quellen, Studio-Wahl), nichts geht verloren
local function nochmal(name)
  pos = 0
  local wx = leer()
  MN.lies(wx)
  local fx = vergleiche(wx, erwartet)
  pruefe(name .. ": alle Werte und Quellen gleich (" .. table.concat(fx, ",") .. ")", #fx == 0)
  pruefe(name .. ": Studio-Wahl", wx.wahl == WAHL)
  return wx
end
local echtOpen = io.open
neuerSpeicher()
MN.schreibe(w1)
local nVorher = #band
print(string.format("Speichern vor der Datei: %d Werte (voriges FORMAT %s)", nVorher, tostring(band[1])))
pruefe("Speichern vor der Datei: voriges FORMAT, nicht zu voll", band[1] ~= MN.FORMAT and not zuViel)
nochmal("Speichern vor der Datei")
io.open = function(p, m) if m == "w" then return nil end return echtOpen(p, m) end
pruefe("Datei schreiben schlägt fehl", not MN.schreibeDatei(w1))
io.open = echtOpen
neuerSpeicher()
MN.schreibe(w1)
pruefe("Datei fehlgeschlagen: Widget-Speicher bleibt im vorigen FORMAT", band[1] ~= MN.FORMAT)
local w1b = nochmal("Datei fehlgeschlagen")
w1.dateiOffen = w1b.dateiOffen

-- 2. Erstes Speichern im neuen Format (wie der Kern: Datei im wakeup, Widget-Speicher beim Speichern des Modells)
pruefe("Neu schreibt Datei", MN.schreibeDatei(w1))
neuerSpeicher()
MN.schreibe(w1)
local nNeu, nByte = #band, 0
for _, v in ipairs(band) do nByte = nByte + (type(v) == "string" and #v or 4) end
pos = 0
local w2 = leer()
pruefe("Rundlauf: gelesen", MN.lies(w2))
falsch = vergleiche(w2, erwartet)
print(string.format("Rundlauf aktuell: %d anders%s; Studio-Wahl %s", #falsch,
  #falsch > 0 and (": " .. table.concat(falsch, ", ")) or "", tostring(w2.wahl)))
pruefe("Rundlauf: alle Werte und Quellen gleich", #falsch == 0)
pruefe("Rundlauf: Studio-Wahl", w2.wahl == WAHL)
pruefe("Rundlauf: keine Datei-Neuschreibung nötig", not w2.dateiOffen)
pruefe("Rundlauf: Widget-Speicher im neuen FORMAT", nNeu > 0 and band[1] == MN.FORMAT)
pruefe("Widget-Speicher nicht zu voll", not zuViel)
local zeilen = {}
for z in (DATEI["daten/MOTOR_test.txt"] or ""):gmatch("[^\n]+") do if z:find("^q_") or z:find("^studio=") then zeilen[#zeilen + 1] = z end end
print("Datei: " .. table.concat(zeilen, "  "))
print(string.format("Widget-Speicher: Vorversion %d Werte, aktuell %d Werte (rund %d Byte), Grenze 51", nAlt, nNeu, nByte))
local nSens = 0
for _, g in ipairs(MN.gruppen) do for _, f in ipairs(g[2]) do if f[2] == "q" and not MN.KANAL[f[1]] then nSens = nSens + 1 end end end
pruefe("aktuell: fmt + " .. nSens .. " Sensoren + ende", nNeu == nSens + 2)

-- 3. Kanalfeld mit Telemetrie-Sensor, Fehlgriffe
local tele = src(CATEGORY_TELEMETRY_SENSOR, 77, "RSSI 2.4G")
w2.cfg.bremse = tele
pruefe("Sensor im Kanalfeld: Datei", MN.schreibeDatei(w2))
pruefe("Sensor im Kanalfeld: Zeile n:<Name>", (DATEI["daten/MOTOR_test.txt"] or ""):find("\nq_bremse=n:RSSI 2.4G\n", 1, true) ~= nil)
pos = 0
local w3 = leer()
MN.lies(w3)
pruefe("Sensor im Kanalfeld: gelesen", w3.cfg.bremse == tele)
local d = DATEI["daten/MOTOR_test.txt"]
d = d:gsub("\nq_gas=[^\n]*", "\nq_gas=2,42,0"):gsub("\nq_motorSw=[^\n]*", "\nq_motorSw=3,77,0")
  :gsub("\nq_stumm=[^\n]*", "\nq_stumm=x,y"):gsub("\nq_bremse=[^\n]*", "\nq_bremse=n:Gibt es nicht")
  :gsub("\nq_winde=[^\n]*", "\nq_winde=")
DATEI["daten/MOTOR_test.txt"] = d
pos = 0
local w4 = leer()
local okF = pcall(MN.lies, w4)
pruefe("Fehlgriffe: kein Absturz", okF)
pruefe("Fehlgriffe: Kanal mit leerem Namen, «---», kaputte Zeile, unbekannter Name, leer = nicht gewählt",
  okF and w4.cfg.gas == nil and w4.cfg.motorSw == nil and w4.cfg.stumm == nil and w4.cfg.bremse == nil and w4.cfg.winde == nil)
pruefe("Fehlgriffe: Sensoren aus dem Widget-Speicher bleiben", okF and w4.cfg.rpm == erwartet.rpm)

-- 4. Neues Widget ohne Widget-Speicher (Ethos ruft kein read): nur die Datei
DATEI = {}
w2.cfg.bremse = KANAL_Q.bremse
pruefe("Nur Datei: schreiben", MN.schreibeDatei(w2))
local w5 = leer()
w5.cfg = MN.standard()
pruefe("Nur Datei: gelesen", MN.lies(w5, true))
local fk = {}
for k, q in pairs(KANAL_Q) do if w5.cfg[k] ~= q then fk[#fk + 1] = k end end
pruefe("Nur Datei: Kanäle und Schalter (" .. table.concat(fk, ",") .. ")", #fk == 0)
pruefe("Nur Datei: Studio-Wahl", w5.wahl == WAHL)
pruefe("Nur Datei: Sensoren leer", w5.cfg.rpm == nil)

-- 5. Rückweg: Vorversion liest Widget-Speicher und Datei der aktuellen Fassung
neuerSpeicher(); DATEI = {}
MN.schreibeDatei(w2)
MN.schreibe(w2)
pos = 0
local w6 = leer()
local okR, eR = pcall(MA.lies, w6)
pruefe("Rückweg: Vorversion stürzt nicht ab (" .. tostring(eR) .. ")", okR)
local zahlenWeg, quellenWeg, quellenDa = {}, 0, 0
if okR then
  for k, v in pairs(erwartet) do
    if type(v) == "table" then
      if w6.cfg[k] == v then quellenDa = quellenDa + 1 else quellenWeg = quellenWeg + 1 end
    elseif w6.cfg[k] ~= v then zahlenWeg[#zahlenWeg + 1] = k end
  end
end
table.sort(zahlenWeg)
print(string.format("Rückweg %s -> %s: Zahlen/Auswahlen behalten bis auf %d%s; Quellen behalten %d, leer %d; Studio-Wahl %s",
  nameNeu, nameAlt, #zahlenWeg, #zahlenWeg > 0 and (" (" .. table.concat(zahlenWeg, ", ") .. ")") or "", quellenDa, quellenWeg,
  tostring(w6.wahl)))
pruefe("Rückweg: Zahlen und Auswahlen bleiben", okR and #zahlenWeg == 0)

print(string.format("update_test: %d Fälle, %d Fehler", faelle, fehler))
print(fehler == 0 and "ERGEBNIS: kein Fehler" or "ERGEBNIS: FEHLER")
os.exit(fehler == 0 and 0 or 1)
