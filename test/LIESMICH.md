# Tests für Gas Engine Lua

Hier liegen nur Skripte, Ablaufdateien und der Simulator-Treiber. Ergebnisse und Bilder entstehen ausserhalb (Scratchpad oder `docs/bilder-simulator/`).

**Arbeitsordner für alle Aufrufe: die Wurzel des Repos** (der Ordner mit `src/` und `test/`), ausser wo anders angegeben.
Lua 5.4 heisst unten `lua` (macOS Homebrew: `/opt/homebrew/opt/lua@5.4/bin/lua`).

## Übersicht

| Datei | Zweck | Braucht |
|---|---|---|
| `simulator/` | Test-Baukasten: `sim.cjs` (fensterloser Ethos-Simulator X18RS), `telemetrie.lua` (Telemetrie einspielen), `grundstand-X18RS/` (leere Funke), `LIESMICH.md` | Node.js 18+, Ethos-Simulator im Cache (siehe `simulator/LIESMICH.md`) |
| `lauf.py` | Ein Simulator-Ablauf für ein Widget: Vollbild öffnen, auf die gewünschte Seite wischen, warten, optional ein Bild speichern | Python 3, Node.js, Simulator, Testmodell (unten) |
| `haken_einspritzer.lua`, `haken_vergaser.lua` | Testhaken: werden nur im Simulator an `kern.lua` angehängt, liefern künstliche Sensorwerte je Szenario und schreiben `TEST`-Zeilen | nur über `lauf.py` |
| `zufallstest.lua` | Zufallstest ohne Simulator (Unsinn-Werte, Berührungen, Neustarts, kaputter Speicher) | Lua 5.4 |
| `suche_test.lua`, `standard_test.lua`, `motor_aus_test.lua`, `empfang_test.lua`, `empfang_hand_test.lua`, `geloescht_test.lua` | Sensorsuche, Standard-Layout, Alarme bei Motor aus, Empfang (VFR zuerst, Merker, Anzeige, Handwahl RSSI) | Lua 5.4 |
| `korrektur_live_test.lua` | Korrekturen aus dem Live-Test: gelöschte Quelle gilt sofort als «kein Wert» (kein «Motor aus», keine Ansage), kein Nachlauf-Ton nach Alarm-Ende, englische Sammelzeile, VFR an der AppID und Bereich 0–100, Rundung der Ansage, vorhandene Einstellungsdatei bei neuem Widget | Lua 5.4 |
| `update_test.lua` | Update-Test von Widget-Speicher und Datei: Vorversion schreibt, aktuelle Fassung liest, schreibt und liest wieder; Rückweg | Lua 5.4, `felder.lua` der Vorversion als Argument |
| `design_test.lua`, `gas_umkehr_test.lua`, `zyl5_test.lua`, `kopf_test.lua` | Update-Tests je Funktion (Vorversion siehe unten) | Lua 5.4, **voller Git-Clone mit Tags** (`git fetch --tags`) und `git` im Pfad, oder die `felder.lua` der Vorversionen als Argumente |
| `vorversion.lua` | Hilfsdatei der vier Tests oben: holt die `felder.lua` einer Vorversion per `git show <Tag>:src/<Widget>/felder.lua` | `git` |
| `suche_ablauf.json` + `makro-suche/suche_makro.lua` | Sensorsuche auf echter Ethos-Firmware mit per Lua angelegten Sensoren, dazu «VFR erscheint später» | Node.js, Simulator |
| `kern_speicher_test.lua` | Speicher über den echten Kern-Weg (`main.lua`): Schalter im Menü ändern und speichern ohne wakeup, Update von der letzten Veröffentlichung (auch Datei gesperrt), Vorrang des alten Widget-Speichers, je mit Gegenprobe | Lua 5.4, `git` und die Tags `gas-ecu-v1.17.0` / `gas-carb-v0.17.0`, oder die Ordner der Vorversion als Argumente |
| `last-test.lua` | Lasttest: Befehle je Aufruf (Grenze 10 000 in Ethos) | Lua 5.4 |
| `zuschnitt.py` | Vergrössert einen Ausschnitt eines Simulatorbildes zur Kontrolle von Schrift und Umlauten | Python 3 |

## Testmodell für `lauf.py`

`lauf.py` braucht einen gespeicherten Simulator-Stand mit eingerichtetem Vollbild-Widget (Schlüssel `gasecu`). Er gehört nicht ins Repo
(er kann Daten einer echten Funke enthalten) und wird so angelegt: Simulator mit dem Grundstand starten (`test/simulator/grundstand-X18RS`,
siehe `simulator/LIESMICH.md`), Modell › DISP › Bildschirm im Layout «Full screen» › Widget «Gas Engine ECU» wählen, dann den Stand mit dem
Schritt `{"t": ..., "sichern": "/pfad/stand.json"}` aus `sim.cjs` sichern. Pfad in `MOTOREN_TESTMODELL` setzen. `lauf.py` arbeitet mit einer Kopie.

## Vorversionen der Update-Tests

Jeder Update-Test liest die `felder.lua` der Version **vor** dem Feature. Ohne Argumente holt er sie selbst aus dem Git-Verlauf (voller Clone mit Tags):

| Test | Vorversion ECU | Vorversion Carb |
|---|---|---|
| `design_test.lua` | Tag `gas-ecu-v1.14.0` | Tag `gas-carb-v0.14.0` |
| `zyl5_test.lua` | Tag `gas-ecu-v1.13.1` | Tag `gas-carb-v0.13.1` |
| `gas_umkehr_test.lua` | `gas-ecu-v1.13.1^` (Eltern des Commits von Tag 1.13.1, ECU 1.13.0) | `gas-carb-v0.13.1^` |
| `kopf_test.lua` | Tag `gas-ecu-v1.16.1` | Tag `gas-carb-v0.16.1` |

Mit einer neueren Vorversion meldet ein Test Scheinfehler. Fehlt ein Tag (flacher Clone), bricht der Test mit einem Hinweis ab (Exit-Code 2).
Aufruf: `lua test/design_test.lua` oder mit Pfaden: `lua test/design_test.lua <felder.lua ECU> <felder.lua Carb>`.

## Zufallstest (ohne Simulator)

```sh
for w in gas_ecu gas_carb; do lua test/zufallstest.lua src/$w 5000 1; done
```

Erwartet wird je Widget die Zeile `ERGEBNIS: kein Fehler`. (Die Zeilen «gespeicherte Sensoren unlesbar» gehören zum Test mit kaputtem Speicher.)

## Update-Test (Widget-Speicher und Datei, ohne Simulator)

Ethos liest den Widget-Speicher nach Reihenfolge, nicht nach Namen. Speicher-Aufbau ab ECU 1.18.0 / Carb 0.18.0 (FORMAT 9 / 8,
gleich in allen Luas): im Widget-Speicher nur `fmt`, die Telemetrie-Sensoren und `ende` (ECU 41, Carb 39 von rund 51 Werten);
Kanäle und Schalter (`KANAL` in `felder.lua`: gas, motorSw, stumm, winde, bremse) als Zeile `q_<feld>=<category>,<member>,<options>`
und die Wahl «Studio-Layout» als `studio=` in der Datei des Modells, mit allen Zahlen. Vor jeder Version, die am Speicher etwas
ändert, prüfen, dass die zuletzt veröffentlichte Version (Branch `main` oder Tag, voller Clone mit Tags) ohne Verlust gelesen wird:

```sh
git show main:src/gas_ecu/felder.lua > /tmp/felder_alt.lua
lua test/update_test.lua /tmp/felder_alt.lua src/gas_ecu/felder.lua
```

Erwartet: «0 anders» und «ERGEBNIS: kein Fehler». Der Test belegt alle Quellen (Kanal, Schalter, Schalterstellung SF↑ = member 15,
logischer Schalter) und jede Zahl ungleich Werk, liest mit der aktuellen Fassung (speichert Ethos vor der Datei oder schlägt die Datei fehl, bleibt der Widget-Speicher im vorigen Format), schreibt im neuen Format und liest wieder; dazu
Sensor im Kanalfeld (`n:<Name>`), Fehlgriffe («---», leerer Name, kaputte Zeile = nicht gewählt), Widget ohne Widget-Speicher und
den Rückweg (Vorversion liest den neuen Stand: kein Absturz, Zahlen bleiben, Sensoren fehlen). Ein neuer Telemetrie-Sensor kommt
ans Ende von `M.folge` und erhöht `M.FORMAT` (altes Format im Lesen weiter unterstützen, `ENDE` nennt je Format die letzte Quelle);
ein neuer Kanal oder Schalter kommt in `KANAL` und braucht kein neues FORMAT. Einstellungen ohne Quelle (Ja/Nein, Zahlen, Auswahl)
stehen nach Namen in der Datei, am Ende von `M.folge`; `M.FORMAT` bleibt dann.

## Empfang (VFR zuerst, ohne Simulator)

`lua test/empfang_test.lua`: Merker `rssiAuto` (Datei, Menü löscht ihn bei Handwahl, keine Menüzeile), Anzeige «VFR 97 %» bzw. «RSSI 80 dB»
in Kopfleiste, Kompaktansicht und Seite 2 (Zeichenstift-Attrappe). Die Suche selbst prüft `suche_test.lua` (Fälle (h) und (i)).
Seite 2 zusätzlich mit Statusleiste RSSI (`w.nurRssi`): RSSI statt VFR. Ab 1.18.0 bereitet `S.vorbereiten` Seite 2 im wakeup vor; der Test prüft die vorbereiteten Zeilen (Name, Wert, Alarmstufe) und die gezeichneten Texte.

`lua test/empfang_hand_test.lua`: Statusleiste von Hand auf RSSI und «RX1 VFR» belegt (Befund B4): Kopfleistenfeld «VFR» ohne
VFR-Wert (zeigt RSSI), Alarm «RX1 SCHWACH» nach RSSI, Lua-Studio-Wert «RX1 Empfang» in dB; Empfänger nur mit VFR: VFR bleibt
Ersatz; Statusleiste VFR oder leer: VFR zuerst wie bisher. Beide Widgets, ganzer Kern (`K.neu`, `K.wecke`), ohne Simulator.

Erwartet «ERGEBNIS: kein Fehler». Auf echter Firmware: Fall (i) im Simulator-Makro (`suche_ablauf.json`, siehe unten).

## Simulator

```sh
python3 test/lauf.py <einspritzer|vergaser> <szenario> <bild.png|-> [sekunden=8] [gross=1|2] [seite=1]
```

Umgebungsvariablen: `MOTOREN_TESTMODELL` (Pflicht, siehe oben), optional `ABBILD=<Ordner>` (Funken-Abbild, z. B. für Speicherbedarf), `STUDIO_ORDNER`.

- Szenarien Einspritzer: `normal`, `alarm`, `motoraus`, `chokewarn`, `kalt`, `tank`, `teil`, `unsinn`, `schleppx`, `schleppy`, `schleppz`, `teleweg`, `dreh`, `akkus`, `alt`, `altvoll`, `spannung`, `zyl3`, `zyl4`
- Szenarien Vergaser: `ein1` (Einzylinder), `aes2`, `aes4` (FrSky AES mit 2 bzw. 4 Zylindern), `fluege`, `flugdetail` (ab 0.18.0: Seite Flüge mit gewähltem Flug 2), `teleweg`, `dreh`, ab 0.3.0 `akkus` (3×6S mit Rollen, Schalternamen), `alt` (separater Zündakku wird übernommen), `spannung` (6S nur Gesamtspannung), `zyl3`, `langname` (langer Modellname in der Statusleiste), `m3`, `m4` (3 Akkus je 3S/4S), `rbfs` (Stromweiche: Kanal gestört und Failsafe), `rbok` (nur verlorene Pakete, kein Alarm), `arten` (LiPo, LiFe, NiMH), `gesamt` (nur Gesamtspannung, mit und ohne Zellenzahl), `rbtext`/`rbtextok` (Zustand der Stromweiche als Text wie unter Ethos 26.2). Jedes Szenario mit angehängtem `_en` (z. B. `akkus_en`) zeigt die Anzeige auf Englisch
- `akkus` (ECU): 3 Akkus à 6S mit Rollen, Schalternamen, RxBatt; `alt`: früherer Zündakku wird in Akku 3 übernommen; `altvoll`: alle Akkus belegt, Zündakku bleibt als Karte, Stromweiche ohne Empfang; `spannung`: reiner Spannungssensor mit 6S; `zyl3`/`zyl4`: 3 bzw. 4 Zylinder
- `dreh` (beide): Drehrad rechts/links, prüft Seitenwechsel und Rückgabe
- `teleweg` (beide): Telemetrie 3 s da, 4 s weg, dann wieder da; «Telemetrie da» muss genau einmal kommen
- `echt` startet das Widget ohne Testhaken (keine künstlichen Werte).
- `-` statt eines Bildnamens: nur die Textausgabe (`TEST`- und Fehlerzeilen).
- `seite` 1 bis 3 wählt die Seite (Motor, Elektrik, Flüge).
- Mit `ABBILD=<Ordner>` davor läuft der Simulator mit dem Speicherabbild einer Funke (Speicherbedarf).

Beispiel: `python3 test/lauf.py einspritzer alarm /tmp/alarm.png 8 1 1`

## Alarme bei Motor aus (ab ECU 1.8.1 / Vergaser 0.8.1)

- `lua test/motor_aus_test.lua`: ZYL UNGLEICH, Spritdruck (ECU), Tank-Restzeit/Prozent, CHOKE AUS! je mit Motor ein und Motor aus (Kill über den Motorschalter), dazu: der Motorschalter schaltet keinen Grenzwert-Alarm stumm. Beide Widgets, ohne Simulator. Erwartet «ERGEBNIS: kein Fehler».
- `python3 test/lauf.py einspritzer motoraus - 16`: dasselbe im Simulator. Erwartet bei «Motor ein» `zyl_ungleich`, `spritdruck_alarm`, `tank_leer`, `choke_aus`, bei «Motor aus» `zyl_ungleich` und `tank_reserve`.

## Sensorzuordnung (ab ECU 1.6.0 / Vergaser 0.6.0)

- `lua test/suche_test.lua`: feste Fälle (a)–(g) der Vorgaben Sensorzuordnung für beide Widgets, ohne Simulator; misst dazu die Lua-Befehle je Aufruf (Ziel deutlich unter 10 000).
- `lua test/standard_test.lua`: Standard-Layout für alle Modelle (Menüwahl vor Standard, .funke.lua pro Modell, Menüeintrag).
- `lua test/gas_umkehr_test.lua [<felder.lua Vorversion ECU> <felder.lua Vorversion Carb>]`: «Gas umkehren»: Update von der Vorversion ohne Verlust (Feld danach aus), Rundlauf, Platz im Menü und am Ende der Speicherfolge. Die Rechnung (Knüppel hinten = 100 %) und die Choke-Warnung prüft der Simulatorlauf. **Vorversion = die Version vor dem Feature:** `gas-ecu-v1.13.1^` / `gas-carb-v0.13.1^` (ECU 1.13.0 / Carb 0.13.0); der Test holt sie selbst (siehe «Vorversionen»).
- `lua test/zyl5_test.lua [<felder.lua Vorversion ECU> <felder.lua Vorversion Carb>]`: Zylinder 5 (ab ECU 1.14.0 / Carb 0.14.0). Widget-Speicher nachgebildet wie Ethos (Lesen nach Reihenfolge der Aufrufe): Update von der Vorversion ohne Verlust (alle Quellen, Werte, Studio-Wahl, «Anzahl Zylinder» bleibt), Rundlauf mit 5 Zylindern, Platz im Menü, Platz in der Speicherfolge, FORMAT erhöht. **Vorversion:** Tags `gas-ecu-v1.13.1` / `gas-carb-v0.13.1`; der Test holt sie selbst.
- `lua test/design_test.lua [<felder.lua Vorversion ECU> <felder.lua Vorversion Carb>]`: «Design» (ab ECU 1.15.0 / Carb 0.15.0). Update von der Vorversion ohne Verlust (alle Quellen, Werte, Studio-Wahl; «Design» steht danach auf «Wie Funke»), Rundlauf Hell/Dunkel/Wie Funke, Platz im Menü und am Ende der Speicherfolge, «Design» ist keine Quelle (kein Platz im Widget-Speicher; das FORMAT selbst ist ab ECU 1.18.0 / Carb 0.18.0 wegen des neuen Speicher-Aufbaus erhöht). **Vorversion:** Tags `gas-ecu-v1.14.0` / `gas-carb-v0.14.0`; der Test holt sie selbst.
- Szenarien `zyl1` … `zyl5` und `zyl5heiss` in beiden Testhaken (Zylinderzahl 1–5; Zylinder 5 erst über «Warnung», nach 6 s über «Alarm»), Grösse 6 = 640 × 360 und 7 = 480 × 272 zusätzlich zu 1–5.
- `node test/simulator/sim.cjs test/suche_ablauf.json` (aus der Repo-Wurzel, kein Port nötig): dieselbe Suche auf Ethos 26.2 mit per Lua angelegten Sensoren (`makro-suche/suche_makro.lua`), dazu Fall (i): erst nur RSSI, später VFR (Hintergrundsuche lässt RSSI, «Suchen» nimmt VFR). Erwartet `SIMTEST: kein Fehler`. Fall (c) mischt der Simulator, er steht nur im Mac-Test.
- `lua test/korrektur_live_test.lua`: Korrekturen aus dem Live-Test beider Widgets (Gelöschte Quelle mit Wert 0 und Name «---» gilt sofort als kein Wert, auch wenn das Feld noch nicht geleert ist; «MOTOR AUS» nur mit Drehzahlwert; keine Ansage/Vibration im 3-s-Nachlauf nach Alarm-Ende; Sammelzeile je Meldung übersetzt; VFR an der AppID 0xF010/0xF011, Werte ausserhalb 0–100 als kein Wert; Ansage auf die Stellen gerundet; neues Widget liest die vorhandene Datei). Ohne die Korrekturen schlägt er fehl. Erwartet «ERGEBNIS: kein Fehler».
- `lua test/geloescht_test.lua`: gelöschte Telemetriesensoren (Quelle meldet «---», `appId()` nil, Wert 0): Feld wird leer und gespeichert, Merker `rssiAuto` weg, Schalter und Geber bleiben, Telemetrieverlust (Name bleibt) leert nie ein Feld, «Suchen» füllt wieder; misst die Befehle der Prüfung. Lua 5.4, kein Simulator.
- `node test/simulator/sim.cjs test/geloescht_ablauf.json` (Makro `makro-geloescht/geloescht_makro.lua`, kein Port nötig): dieselbe Prüfung auf Ethos 26.2 mit `model.createSensor` und `sensor:drop()`, dazu die Messung der Firmware (`name()` «---», `appId()` nil, `value()` 0, auch nach neu angelegtem gleichnamigem Sensor). Erwartet `SIMTEST: kein Fehler`.
- `lua test/kern_speicher_test.lua [<Ordner Vorversion ECU> <Ordner Vorversion Carb>]` (aus der Repo-Wurzel): Speicher über `main.lua` (create, read, configure, wakeup, write). a) Schalter im Menü ändern, Ethos speichert ohne wakeup danach, Neustart: die neuen Schalter gelten. b) Update von der Vorversion: write ohne wakeup; Datei nicht schreibbar (Widget-Speicher bleibt im vorigen FORMAT); danach normal (einmal `model.dirty`, dann neues FORMAT). c) Alter Widget-Speicher gilt vor den Zeilen der Datei. Gegenprobe: dieselben Fälle mit absichtlich entfernter Absicherung müssen fehlschlagen. **Vorversion:** Tags `gas-ecu-v1.17.0` / `gas-carb-v0.17.0`, der Test holt sie selbst (`git archive`). Erwartet «ERGEBNIS: kein Fehler».
- **Lasttest (Pflicht vor jedem Release):** `cd src/gas_ecu && lua ../../test/last-test.lua` (ebenso `src/gas_carb`). Volle Datei (50 Flüge, alle Einstellungen), misst read, Häppchen, Datei schreiben, write, (ab 1.18.0) read mit Widget-Speicher und Datei samt allen Kanal- und Schalterfeldern, paint Seite Flüge (GESAMT und gewählter Flug, hell, dunkel), configure Deutsch/Englisch, die Übersetzungsschritte, (ab 1.17.0) jede Seite mit Kopfleiste (4 Einstellungen, hell und dunkel, dazu der wakeup nach dem Seitenwechsel) und (ab 1.18.0) jede Seite in allen sieben Fenstern (800 × 480, 640 × 360, 480 × 320, 480 × 272, Kompakt 784 × 316, 630 × 258, 472 × 210), Deutsch und Englisch, 5 Zylinder, 3 Akkus zu 8 Zellen, mit offener Rückfrage und mit Suchschritt, (ab 1.18.0) write über `K.schreibe` mit offener Datei (felder.lua neu geladen, ganze Datei, dann Widget-Speicher), auch gleich nach einem Update und mit gesperrter Datei; Exit-Code 1 ab 10 000 Befehlen.

## English summary

Tests for the Gas Engine ECU and Carb widgets. Run everything from the repository root. Pure Lua tests (`suche_test`, `standard_test`, `motor_aus_test`,
`empfang_test`, `empfang_hand_test`, `zufallstest`, `last-test`, `update_test`) need only Lua 5.4. The update tests `design_test`, `gas_umkehr_test`, `zyl5_test` and
`kopf_test` fetch the previous `felder.lua` themselves with `git show <tag>` and therefore need a full clone with tags (`git fetch --tags`), or you pass
the two files as arguments. `kern_speicher_test` fetches the previous release folders with `git archive <tag>` (same need), or you pass the two folders. Simulator tests (`lauf.py`, `suche_ablauf.json`) use the headless driver `test/simulator/sim.cjs` (Node.js 18+ and the Ethos 26.2
simulator, see `test/simulator/LIESMICH.md`); `lauf.py` also needs a saved simulator state with the widget set up (`MOTOREN_TESTMODELL`).
