-- Empfang (VFR zuerst): Merker «von der Suche gesetzt» (Speichern, Menü) und Anzeige (Statusleiste, Kompaktansicht,
-- Seite 2) für beide Widgets, ohne Simulator.
-- Aufruf aus dem Projektordner:  /opt/homebrew/opt/lua@5.4/bin/lua test/empfang_test.lua
local fehler, faelle = 0, 0
local function pruefe(o, name, ok)
  faelle = faelle + 1
  if not ok then fehler = fehler + 1; io.write("FEHLER: ", o, ": ", name, "\n") end
end
local echt = loadfile
local function quelle(id, wert)
  return { appId = function() return id end, value = function() return wert end, name = function() return "S" .. id end,
    stringUnit = function() return id == 0xF101 and "dB" or "%" end, category = function() return 4 end }
end
CATEGORY_TELEMETRY_SENSOR, CATEGORY_NONE = 4, 0
local r24, vfr = quelle(0xF101, 80), quelle(0xF010, 97)
-- Zeichenstift: sammelt alle Texte
local texte, ZK
local function stift()
  texte = {}
  local Z = setmetatable({ C = setmetatable({}, { __index = function() return 1 end }), punkt = true }, { __index = function(t, k)
    return function(...) return 0 end end })
  Z.text = function(L, x, y, t) texte[#texte + 1] = tostring(t); return 10 end
  Z.wert = function(L, x, y, t) texte[#texte + 1] = t == nil and "--" or tostring(t); return 10 end
  Z.breite = function() return 40 end
  Z.zahl = function(x, d) return x == nil and "--" or string.format("%." .. (d or 0) .. "f", x) end
  Z.empfang = function(...) return ZK.empfang(...) end   -- echte Funktion aus zeichnen.lua
  Z.strich = function() texte[#texte + 1] = "--"; return 10 end
  return Z
end
local function hat(t) for _, x in ipairs(texte) do if x:find(t, 1, true) then return true end end return false end
local L = { s = 1, W = 784, H = 316, top = 40, gp = 8, sb = 40, mh = 20, klein = false, fi = setmetatable({}, { __index = function() return 1 end }) }
-- Kompaktraster (ab ECU 1.18.0 / Carb 0.18.0, Linie): Leiste 36 hoch, Inhalt ab y 41
local LK = { s = 1, W = 784, H = 316, top = 0, gp = 5, sb = 36, kh = 36, y0 = 41, tipp = 32, mh = 20, klein = false, kompakt = true,
  fi = L.fi }

for _, o in ipairs({ "gas_ecu", "gas_carb" }) do
  local dir = "src/" .. o .. "/"
  loadfile = function(n) return echt(dir .. n) end
  -- 1. Merker steht in der Datei (nach Namen) und kommt zurück; FORMAT bleibt, keine neue Quelle
  local F = dofile(dir .. "felder.lua")
  local f = F.feld("rssiAuto")
  pruefe(o, "Merker ist ein Ja/Nein-Feld ohne Menüzeile", f and f[2] == "b" and f.still == true)
  pruefe(o, "Merker steht am Ende der Speicherfolge", F.folge[#F.folge] == "rssiAuto")
  pruefe(o, "Merker ab Werk aus", F.standard().rssiAuto == false)
  local tmp = os.tmpname()
  model = { path = function() return "empfang_test" end, name = function() return "t" end }
  local dateien, offen = {}, io.open
  io.open = function(p, m) if p:find("empfang_test") then
      if m == "w" then local buf = {}; return { write = function(_, s) buf[#buf + 1] = s; dateien[p] = buf; return true end, close = function() return true end } end
      local buf = dateien[p]
      if not buf then return nil end
      local gelesen = false
      return { read = function() if gelesen then return nil end gelesen = true return table.concat(buf) end, close = function() end }
    end return offen(p, m) end
  os.remove = function(p) dateien[p] = nil end
  os.rename = function(a, b) dateien[b] = dateien[a]; dateien[a] = nil end
  os.mkdir = function() end
  storage = nil
  local w = { cfg = F.standard(), tk = { verbr = 0 } }
  w.cfg.rssiAuto = true
  pruefe(o, "Datei geschrieben", F.schreibeDatei(w) == true)
  local w2 = { tk = { verbr = 0 } }
  F.lies(w2)
  pruefe(o, "Merker an nach dem Lesen", w2.cfg.rssiAuto == true)
  w.cfg.rssiAuto = false
  F.schreibeDatei(w)
  local w3 = { tk = { verbr = 0 } }
  F.lies(w3)
  pruefe(o, "Merker aus nach dem Lesen", w3.cfg.rssiAuto == false)

  -- 2. Menü: Quelle von Hand wählen löscht den Merker; die Zeile des Merkers fehlt im Menü
  local gesetzt, zeilen = {}, {}
  local function leerf() return {} end
  form = setmetatable({
    addLine = function(t) local z = { text = tostring(t) }; zeilen[#zeilen + 1] = z.text; return z end,
    addSourceField = function(line, _, get, set) gesetzt[line.text:match("^[^%[]*"):gsub("%s+$", "")] = set end,
    addExpansionPanel = function() return { open = function() end } end,
  }, { __index = function() return function() return {} end end })
  local wm = { cfg = F.standard(), uebers = nil, sp = 1 }
  wm.cfg.rssiAuto = true
  dofile(dir .. "menue.lua")(wm, F, function() end, function() end, function() end, function() end)
  pruefe(o, "Menü hat die Quelle «Empfang»", gesetzt["Empfang VFR (Statusleiste)"] ~= nil)
  local nm = false
  for _, z in ipairs(zeilen) do if z:find("von der Suche gesetzt", 1, true) then nm = true end end
  pruefe(o, "Merker erscheint nicht im Menü", not nm)
  if gesetzt["Empfang VFR (Statusleiste)"] then
    gesetzt["Empfang VFR (Statusleiste)"](r24)
    pruefe(o, "Wahl von Hand löscht den Merker", wm.cfg.rssiAuto == false and wm.cfg.rssi == r24)
  end

  -- Menüzeile mit Kennung: zu lang (X18RS deckt das Auswahlfeld ab ca. 31 Zeichen ab), darum entfällt die Klammer der Bezeichnung
  zeilen = {}
  local wl = { cfg = F.standard(), uebers = nil, sp = 1 }
  wl.cfg.rssi = vfr
  dofile(dir .. "menue.lua")(wl, F, function() end, function() end, function() end, function() end)
  local zl
  for _, z in ipairs(zeilen) do if z:find("Empfang VFR", 1, true) then zl = z end end
  pruefe(o, "Menüzeile «Empfang VFR» mit Kennung bleibt unter 32 Zeichen: " .. tostring(zl), zl ~= nil and #zl <= 31 and zl:find("%[") ~= nil)
  -- Ethos hat keine utf8-Bibliothek (gemessen 26.2.0, Nachprüfung 11.12.): Menü muss auch ohne sie vollständig aufgebaut werden
  zeilen = {}
  local u8 = utf8
  utf8 = nil
  local okU, eU = pcall(dofile(dir .. "menue.lua"), wl, F, function() end, function() end, function() end, function() end)
  utf8 = u8
  local zl2
  for _, z in ipairs(zeilen) do if z:find("Empfang VFR", 1, true) then zl2 = z end end
  pruefe(o, "Menü ohne utf8 (wie Ethos) ohne Fehler, Zeile gekürzt wie mit utf8: " .. tostring(okU and zl2 or eU), okU and zl2 == zl)

  -- 3. Anzeige
  lcd = setmetatable({}, { __index = function() return function() return 0 end end })
  ZK = dofile(dir .. "zeichnen.lua")
  local function sicht(art, rssi, eh, vfrWert)
    return { rssiArt = art, eh = { rssi = eh }, v = { rssi = rssi, vfr = vfrWert, rx1Vfr = vfrWert }, cfg = { rssi = 1 }, g = {}, T = {},
      sl = nil, seite = 1, seiten = 3, zustand = "ok", nAktiv = 0, stufe = 0, qSender = nil, kopfZeit = 0 }
  end
  local K = dofile(dir .. "kopf.lua")
  local Z = stift()
  local ws = sicht("RSSI", 80, "dB", nil); ws.cfg.kf1, ws.cfg.kf2, ws.cfg.kf3 = 1, 0, 0
  K.zeichne(ws, L, Z)
  pruefe(o, "Kopfleiste ohne VFR: «80 dB» mit Beschriftung RSSI", hat("80 dB") and hat("RSSI") and not hat("VFR") and not hat("%"))
  Z = stift()
  local wv = sicht("VFR", 97, "%", 97); wv.cfg.kf1, wv.cfg.kf2, wv.cfg.kf3 = 1, 0, 0
  K.zeichne(wv, L, Z)
  pruefe(o, "Kopfleiste mit VFR: «97 %» mit Beschriftung VFR", hat("97 %") and hat("VFR") and not hat("dB"))
  Z = stift()
  local wr = sicht("RSSI", 80, "dB", 97); wr.cfg.kf1, wr.cfg.kf2, wr.cfg.kf3 = 2, 0, 0
  K.zeichne(wr, L, Z)
  pruefe(o, "Kopfleiste Feld RSSI zeigt die Quelle der Statusleiste in dB", hat("80 dB") and hat("RSSI"))
  Z = stift()
  local ws0 = sicht("RSSI", nil, "dB", nil); ws0.cfg.kf1, ws0.cfg.kf2, ws0.cfg.kf3 = 1, 0, 0
  K.zeichne(ws0, L, Z)
  pruefe(o, "Kopfleiste ganz ohne Empfang: Strich statt Wert", hat("--") and not hat("dB") and not hat("%"))

  -- Kompaktansicht (Leiste oben, ab 1.18.0 kompakt.lua K.leiste) und Seite 2 (Empfangskachel; ab 1.18.0 bereitet
  -- S.vorbereiten im wakeup die Texte vor, Name «VFR» und Wert «97 %» stehen getrennt)
  local KO, S2 = dofile(dir .. "kompakt.lua"), dofile(dir .. "seite2.lua")
  local function voll(art, rssi, eh)
    local x = sicht(art, rssi, eh, nil)
    x.v.rx1R24, x.v.rx1R900, x.v.rx2R24, x.v.rx2R900, x.v.rx1Vfr, x.v.rx2Vfr = nil, nil, nil, nil, nil, nil
    x.w = nil
    x.akku = { {}, {}, {} }; x.tk = {}; x.rb = { k = {} }; x.dz = {}; x.nZyl = 2; x.g.aName = {}
    return x
  end
  local function seite2(x)
    local ok, e = pcall(S2.vorbereiten, x, Z)
    if not ok then return ok, e end
    return pcall(S2.zeichne, x, L, Z)
  end
  Z = stift()
  local wk = voll("RSSI", 80, "dB")
  local okK, eK = pcall(KO.leiste, wk, LK, Z, LK.kh)
  pruefe(o, "Kompaktansicht ohne VFR: «RSSI 80 dB» " .. tostring(not okK and eK or ""), okK and hat("RSSI 80 dB"))
  Z = stift()
  wk = voll("VFR", 97, "%")
  okK, eK = pcall(KO.leiste, wk, LK, Z, LK.kh)
  pruefe(o, "Kompaktansicht mit VFR: «VFR 97 %» " .. tostring(not okK and eK or ""), okK and hat("VFR 97 %"))
  -- Seite 2: Kachel EMPFANG je Empfänger: mit VFR-Sensor Zeile «VFR» mit «97 %», dazu RSSI je Band mit dB
  L.y0, L.tipp, L.kh = 82, 40, 40
  Z = stift()
  local w2s = voll("RSSI", 80, "dB")
  w2s.cfg = { rx1R24 = r24, rx1Vfr = vfr }; w2s.v.rx1R24, w2s.v.rx1Vfr = 80, 97
  local okS, eS = seite2(w2s)
  pruefe(o, "Seite 2 mit VFR: «VFR» «97 %» und RSSI «80 dB» " .. tostring(not okS and eS or ""), okS and hat("VFR") and hat("97 %") and hat("80 dB"))
  -- Alarmzeile: VFR zuerst (Stufe aus VFR), mit Statusleiste RSSI die RSSI-Zeile
  w2s.g.rssiWarn, w2s.g.rssiAlarm = 90, 85
  pcall(S2.vorbereiten, w2s, Z)
  local z = w2s.e2 and w2s.e2.rx[1] and w2s.e2.rx[1].z or {}
  pruefe(o, "Seite 2: Grenzwerte färben die VFR-Zeile (97 % gut), nicht RSSI (80 dB unter Alarm)",
    z[1] and z[1][1] == "VFR" and z[1][6] == 0 and z[2] and z[2][6] == 0)
  -- Statusleiste RSSI (w.nurRssi, Befund B4): Alarm schaut auf RSSI
  w2s.nurRssi = true
  pcall(S2.vorbereiten, w2s, Z)
  z = w2s.e2 and w2s.e2.rx[1] and w2s.e2.rx[1].z or {}
  pruefe(o, "Seite 2 bei Statusleiste RSSI: RSSI-Zeile «80 dB» trägt die Alarmstufe", z[2] and z[2][2] == "80 dB" and z[2][6] == 2 and z[1][6] == 0)
  Z = stift()
  okS, eS = seite2(w2s)
  pruefe(o, "Seite 2 bei Statusleiste RSSI: «80 dB» sichtbar " .. tostring(not okS and eS or ""), okS and hat("80 dB"))
  -- RSSI-Sensor gewählt, aber ohne Wert: VFR als Ersatz wie Alarm und Studio-Wert
  w2s.v.rx1R24 = nil
  pcall(S2.vorbereiten, w2s, Z)
  z = w2s.e2 and w2s.e2.rx[1] and w2s.e2.rx[1].z or {}
  pruefe(o, "Seite 2 bei Statusleiste RSSI, RSSI ohne Wert: VFR-Zeile «97 %» zählt als Ersatz", z[1] and z[1][2] == "97 %" and z[1][6] == 0 and z[2] and z[2][2] == nil)
  w2s.g.rssiWarn, w2s.g.rssiAlarm = nil, nil
  w2s.v.rx1R24 = 80
  w2s.nurRssi = nil
  Z = stift()
  w2s.cfg = { rx1R24 = r24 }; w2s.v.rx1Vfr = nil
  okS, eS = seite2(w2s)
  pruefe(o, "Seite 2 ohne VFR: «80 dB» " .. tostring(not okS and eS or ""), okS and hat("80 dB") and not hat("VFR") and not hat("97 %"))
  -- VFR erkennt man an der AppID: VFR-Sensor mit Einheit dB im Feld «RSSI 2,4 GHz» wird mit «55 %» gezeigt
  Z = stift()
  local vfrDb = quelle(0xF010, 55); vfrDb.stringUnit = function() return "dB" end
  w2s.cfg = { rx1R24 = vfrDb }; w2s.v.rx1R24 = 55; w2s.vfrFeld = { rx1R24 = true }
  okS, eS = seite2(w2s)
  pruefe(o, "Seite 2: VFR-AppID im RSSI-Feld: Beschriftung VFR und «55 %» statt «55 dB» " .. tostring(not okS and eS or ""), okS and hat("55 %") and hat("VFR") and not hat("dB"))
  -- Ungültiger VFR-Wert (-1): Kopfleiste zeigt Strich, nicht «-1 %»
  Z = stift()
  local wn = sicht("VFR", nil, "%", nil); wn.cfg.kf1, wn.cfg.kf2, wn.cfg.kf3 = 1, 0, 0
  K.zeichne(wn, L, Z)
  pruefe(o, "Kopfleiste VFR ohne gültigen Wert: Strich, nicht «-1 %»", hat("--") and not hat("-1") and not hat("%"))
  local Zk = ZK
  pruefe(o, "Z.empfang: «VFR 97 %» und «RSSI 80 dB»", Zk.empfang("VFR", 97, "%") == "VFR 97 %" and Zk.empfang("RSSI", 80, "dB") == "RSSI 80 dB")
end
print(string.format("%d Fälle, %d Fehler", faelle, fehler))
print(fehler == 0 and "ERGEBNIS: kein Fehler" or "ERGEBNIS: FEHLER")
os.exit(fehler == 0 and 0 or 1)
