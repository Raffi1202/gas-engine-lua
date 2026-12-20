# Gas Engine ECU / Carb – Telemetrie für Verbrennungsmotoren (FrSky Ethos)

[English](README.md) · **Deutsch** · Dokumentation: [Wiki (English)](wiki/en/ECU.md) · [Wiki (Deutsch)](wiki/de/ECU.md)

Dieses Projekt ist Open Source und kostenlos. Wenn es dir gefällt, kannst du es mit einer Spende unterstützen:

<a href="https://paypal.me/RaphaelHunziker"><img src=".github/paypal-spenden.png" alt="Spenden mit PayPal" width="200"></a>

> **Am PC einrichten mit [Lua-Studio](https://github.com/Raffi1202/lua-studio)**: Bildschirm einteilen, Werte, Alarme und Farben wählen, auf die Funke übertragen.

Zwei Vollbild-Widgets für FrSky-Sender mit **Ethos 26.1 oder neuer**. Sie zeigen die Telemetrie eines
Verbrennungsmotors auf drei Seiten (Motor, Elektrik, Flüge) oder in der Kompaktansicht und warnen mit
Farbe, Ansage und Vibration. Anzeige, Menü und Ansagen deutsch und englisch.

| Widget | Für | Version | Ordner auf der SD-Karte |
|---|---|---|---|
| **Gas Engine ECU** | Einspritzmotoren mit ECU (Drehzahl, Zylinder, Kraftstoffdruck, ECU-Spannung) | 1.18.0 | `SD:/scripts/gas_ecu/` |
| **Gas Engine Carb** | Vergasermotoren, z. B. mit FrSky AES / AES II | 0.18.0 | `SD:/scripts/gas_carb/` |

|  | Dunkel | Hell | Alarm |
|---|---|---|---|
| **Gas Engine ECU** | ![Gas Engine ECU, Seite 1, dunkles Design](docs/bilder-simulator/Gas%20Engine%20ECU%20-%20Sim%20800x480%2001%20Seite%201%20Normal.png) | ![Gas Engine ECU, Seite 1, helles Design](docs/bilder-simulator/Gas%20Engine%20ECU%20-%20Sim%20800x480%2018%20Seite%201%20Design%20hell.png) | ![Gas Engine ECU, Seite 1 mit Alarm](docs/bilder-simulator/Gas%20Engine%20ECU%20-%20Sim%20800x480%2002%20Seite%201%20Alarm.png) |
| **Gas Engine Carb** | ![Gas Engine Carb, Seite 1, dunkles Design](docs/bilder-simulator/Gas%20Engine%20Carb%20-%20Sim%20800x480%2001%20Seite%201%20Motor%20AES%202%20Zylinder.png) | ![Gas Engine Carb, Seite 1, helles Design](docs/bilder-simulator/Gas%20Engine%20Carb%20-%20Sim%20800x480%2017%20Seite%201%20Design%20hell.png) | ![Gas Engine Carb, Seite 1 mit Alarm](docs/bilder-simulator/Gas%20Engine%20Carb%20-%20Sim%20800x480%2018%20Seite%201%20Alarm.png) |

Bilder aus dem Ethos-Simulator (X18RS, 800 × 480), Stand ECU 1.18.0 / Carb 0.18.0.

**Stand:** stabile Version. Lizenz: GPL-3.0, siehe unten.

**Neu in Gas Engine ECU 1.18.0 / Carb 0.18.0:** **einheitliche Linie** aller unserer Widgets (gleiche Kacheln mit Streifen links, Ringe, Knöpfe und Rückfragen, gleiches Raster im Vollbild und im Kompaktfenster). Drei Seiten: 1 Motor (Zylinder-Säulen, grosser Drehzahl-Bogen mit Gas-Balken, Kraftstoff mit Tank und VOLLGETANKT), 2 Elektrik (Akkus mit Balken je Zelle, Empfang je Empfänger und Band, Stromweiche, RXBATT, Zündakku), 3 Flüge. Blättern mit Wischen, Drehrad oder Antippen des Seitenzählers «n/3»; das Kompaktfenster hat jetzt auch die Seiten 2 und 3. Flüge-Seite ohne Detailfenster: ein angetippter Flug zeigt seine Werte links an Stelle von GESAMT, Knöpfe GESAMT, FLUG n LÖSCHEN und ÜBERSICHT ZURÜCKSETZEN; nach dem Flug ist der beendete Flug gewählt. Die Zustandspille zeigt OK, WARMLAUF steht in der Motor-Pille. Menü: «Schalter» (bisher «Schalter in der Statusleiste»), «Felder und Skalen» (bisher «Motor: Skalen der Anzeige») vor «Anzeige»; alle Einstellungen bleiben erhalten.

**Neu in Gas Engine ECU 1.17.0 / Carb 0.17.0:** **Kopfleiste wählbar** im Widget-Menü › Anzeige › «Kopfleiste Pille 1–3» und «Kopfleiste Feld 1–3» (Pillen: Zustand, Motor (Zündung), Choke, Schalter 1/2, ECU-Spannung; Felder: VFR, RSSI, Empfängerakku, Senderakku, Empfangsbalken, Flugzeit, Uhrzeit, Modellname, Flugnummer). Werk: Zustand · Motor | VFR · Flugzeit; der Seitenzähler steht immer rechts.

**Neu in Gas Engine ECU 1.16.0 / Carb 0.16.0:** einheitliches Erscheinungsbild wie Ethos 26.2 (Farben, «Max»/«Min», Einheiten mit Leerzeichen, Tausender erst ab 10 000, gleiche Menüfolge wie die anderen Widgets).

**Neu in Gas Engine ECU 1.15.0 / Carb 0.15.0:** die Widgets folgen dem **hellen oder dunklen Design** der Funke; neue Einstellung «Design»: wie Funke / hell / dunkel.

**Neu in Gas Engine ECU 1.13.0 / Carb 0.13.0:** die Lua-Studio-Datei als `Standard.gas_ecu.lua` / `Standard.gas_carb.lua` speichern. Reihenfolge: Wahl im Widget-Menü › Datei des Modells (`<Modell>.gas_ecu.lua`) › `Standard`-Datei › eingebaute Anzeige. Im Menü steht «Standard (alle Modelle)»; Änderungen am Sender bleiben pro Modell (`<Modell>.gas_ecu.funke.lua`). Heisst ein Modell «Standard», gilt die Datei als seine Modelldatei.

**Neu in Gas Engine ECU 1.12.0 / Carb 0.12.0:** das Studio-Layout wird immer gefunden: Suche in `SCRIPTS:/studio/`, `SD:/scripts/studio/` und `RADIO:/scripts/studio/`, Menüeintrag **«Studio-Layout»** für eine Datei, deren Name nicht zum Modell passt, Umrechnen auf andere Fenstergrössen und eine Hinweiszeile, wenn die Standardanzeige erscheint. Siehe [Studio-Layout erscheint nicht?](#studio-layout-erscheint-nicht).

**Neu in Gas Engine ECU 1.11.0 / Carb 0.11.0:** zwei neue Lua-Studio-Darstellungen: **`zylinder`** (alle Zylinder-Säulen wie Seite 1, `w = "lua:cht_max"`) und **`tank`** (Tank-Säule mit %, ml, Verbrauch, Fluss, Restzeit und Knopf VOLLGETANKT, `w = "lua:tank_proz"`); Zylinder und Tank lassen sich damit im eigenen Layout frei platzieren. Braucht eine Lua-Studio-Version, die sie anbietet; ältere Lua-Studio-Versionen bieten sie einfach nicht an.

**Neu in Gas Engine ECU 1.10.0 / Carb 0.10.0 (bisher Motoren ECU / Vergaser):** «Alarm auch bei Motor aus» je Grenze (Menü und Lua-Studio, ab Werk an); eine
Lua-Studio-Grenze ohne Zahl behält die Werkgrenze; Speicher wird beim Modellwechsel frei.

## Schnellstart

1. Aus dem neusten **Release** `Gas-Engine-ECU-1.18.0.zip` oder `Gas-Engine-Carb-0.18.0.zip` laden.
2. Sender per USB anschliessen, am Sender **Ethos Suite** wählen, am Computer die **FrSky Suite** öffnen.
3. Suite › **Lua-Bibliothek** › **Von lokaler ZIP installieren** › die ZIP wählen (nicht entpacken). Sender neu starten.
4. Modell › **DISP** › neuer Bildschirm im Layout **Vollbild** (die Kachel mit der Beschriftung «Full screen») › Widget wählen.
5. Widget antippen bzw. lange drücken (je nach Bildschirm; im Vollbild öffnet langes Drücken oder die lange ENTER-Taste das Ethos-Menü, dann DISP › Bildschirm › Widget-Fläche antippen) › **Widget konfigurieren** › **Suchen**. Dann Motorschalter, Gaskanal, Zylinder, Tank und Akkus einstellen.

Ohne Suite: den Ordner aus der ZIP nach `SD:/scripts/` kopieren. Aus dem Quellcode (Repository): Ordner `src/gas_ecu` (bzw. `src/gas_carb`) auf der SD-Karte nach `scripts/gas_ecu` (bzw. `scripts/gas_carb`) kopieren, Sender neu starten und das Widget in der Bildschirmeinrichtung wählen. Die X18RS mit Ethos 26.2 lädt Skripte nur von der
SD-Karte. Beim Aktualisieren bleiben Einstellungen, Tank, Flüge und Zuweisungen erhalten. Umstieg von Motoren ECU / Vergaser: siehe [Wiki › Installation](wiki/de/Installation.md#umstieg-von-motoren-ecu--vergaser).

## Empfang (VFR zuerst)

**Empfangsregel:** Die Suche nimmt zuerst VFR (0xF010), dann RX VFR (0xF011), sonst RSSI. Die Anzeige ist VFR in %, ohne VFR der RSSI in dB. Beim Einrichten und bei «Suchen» nimmt das Lua VFR statt eines von der Suche gesetzten RSSI; im Betrieb wechselt die Quelle nie. Von Hand im Menü gewählte Quellen bleiben. Ist die Quelle der Statusleiste RSSI (von Hand oder von der Suche, keine VFR-AppID), zeigen auch das Kopfleistenfeld «VFR», die Empfängerseite und die Empfangsalarme RSSI; das VFR der Empfänger gilt dann nur, wo ein Empfänger kein RSSI hat. Die Alarmgrenzen gelten für den angezeigten Wert (VFR in %, RSSI in dB).
Der Kraftstoffdruck wird von der Suche nicht zugewiesen (kein Sensor mit bekannter ID); von Hand wählen.

## Anleitungen

| Was | Datei |
|---|---|
| Wiki | [English](wiki/en/ECU.md) · [Deutsch](wiki/de/ECU.md) |
| Anleitung ECU (PDF) | [Deutsch](docs/Gas%20Engine%20ECU%20-%20Anleitung.pdf) · [Englisch](docs/Gas%20Engine%20ECU%20-%20Manual.pdf) |
| Anleitung Carb (PDF) | [Deutsch](docs/Gas%20Engine%20Carb%20-%20Anleitung.pdf) · [Englisch](docs/Gas%20Engine%20Carb%20-%20Manual.pdf) |
| Ansagetexte (DE/EN) | [docs/Sprachansagen.md](docs/Sprachansagen.md) |
| Fehler und Wünsche | GitHub › Issues › New issue |
| Versionen | [CHANGELOG.md](CHANGELOG.md) |

## Sender

| Sender | Display |
|---|---|
| X20 / X20S / X20RS / X20 Pro | 800×480 |
| X18R / X18RS | 800×480 |
| X14 / X14S | 640×360 |
| X18 / X18S / Twin X Lite | 480×320 |
| X10 / X12S | 480×272 |

**X20 / X20 Pro:** Die Skripte können dort im internen Speicher liegen (`SCRIPTS:/gas_ecu/`, `SCRIPTS:/gas_carb/`) statt auf der SD-Karte. Widgets und Studio-Dateien funktionieren an beiden Orten (`SCRIPTS:/studio/` wird zuerst durchsucht).

Rückfragen, «Vollgetankt» und die Knöpfe der Flüge-Seite brauchen Berührung; das Drehrad blättert die Seiten und wählt auf Seite 3 die Flüge.

## Lua-Studio

Mit dem PC-Programm Lua-Studio gestaltest du jedes Kästchen selbst (Wert, Zahl, Ring, Balken, Verlauf, Status, Farben,
Grenzen). Lua-Studio legt je Modell eine Datei nach `SCRIPTS:/studio/`; das Widget liest sie beim Modellwechsel.
Ohne Datei bleibt alles wie bisher. Was die Widgets anbieten, steht in
[studio/gas_ecu/beschreibung.json](studio/gas_ecu/beschreibung.json) und
[studio/gas_carb/beschreibung.json](studio/gas_carb/beschreibung.json).


### Studio-Layout erscheint nicht?
1. Datei nach `scripts/studio/` auf der SD-Karte oder im Funkenspeicher kopieren (gesucht wird in `SCRIPTS:/studio/`, `SD:/scripts/studio/` und `RADIO:/scripts/studio/`).
2. **Ein Layout für alle Modelle:** die Lua-Studio-Datei als `Standard.gas_ecu.lua` / `Standard.gas_carb.lua` speichern. Reihenfolge: Wahl im Widget-Menü › Datei des Modells (`<Modell>.gas_ecu.lua`) › `Standard`-Datei › eingebaute Anzeige. Im Menü steht «Standard (alle Modelle)»; Änderungen am Sender bleiben pro Modell (`<Modell>.gas_ecu.funke.lua`). Heisst ein Modell «Standard», gilt die Datei als seine Modelldatei.
3. Passt der Dateiname nicht zum Modellnamen: Widget-Menü › **Studio-Layout** › Datei wählen (Ort in Klammern). «automatisch (Modellname)» nimmt `<Modell>.gas_ecu.lua` / `<Modell>.gas_carb.lua`.
4. Andere Fenstergrösse (z. B. mit Kopf- und Fussleiste 784 × 316 oder kleinere Funke): Das Widget rechnet die ähnlichste Ansicht um und zeigt 5 s lang «Studio: Ansicht 800x480 angepasst». Zu kleine Plätze werden Zahl oder fallen weg.
5. Eine Zeile unten «Studio: Datei fehlerhaft (…)» oder «Studio: keine passende Ansicht» nennt den Grund für die Standardanzeige. Datei im Lua-Studio neu exportieren.
6. Die Info-Datei `SCRIPTS:/studio/<Modell>.<lua>.info.json` zeigt `studioQuelle`, `studioWahl`, `ansichtGenutzt`, `angepasst` und `hinweis`; Lua-Studio liest sie.

## Tests

Alle Tests mit genauem Aufruf, Argumenten und Voraussetzungen: [test/LIESMICH.md](test/LIESMICH.md) (Deutsch, kurzer englischer Absatz am Ende).

## Wo liegt was

| Inhalt | Ort |
|---|---|
| Widget ECU (so auf die SD-Karte, Ansagen in `audio/de` und `audio/en`) | `src/gas_ecu/` |
| Widget Carb | `src/gas_carb/` |
| Anleitungen (Quelle HTML, PDF daneben) | `docs/anleitung/`, `docs/*.pdf` |
| Bildschirmfotos aus dem Simulator | `docs/bilder-simulator/` |
| Tests, Erklärung in [test/LIESMICH.md](test/LIESMICH.md) | `test/` |

## Weitere Projekte

| Projekt | Wozu |
|---|---|
| [Electric](https://github.com/Raffi1202/electric-lua) | Ethos-Widget für Elektromodelle |
| [Heli](https://github.com/Raffi1202/heli-lua) | Ethos-Widget für Helis mit Telemetrie (jedes Flybarless-System) |
| [Jet](https://github.com/Raffi1202/jet-lua) | Ethos-Widget für Turbinen (mehrere ECU-Hersteller) |
| [Glider](https://github.com/Raffi1202/glider-lua) | Ethos-Widget für Segler (Vario, Thermik) |
| [Lua-Studio](https://github.com/Raffi1202/lua-studio) | PC-Programm zum Einrichten der Widgets (Mac/Windows) |

## Lizenz

GPL-3.0, siehe [LICENSE](LICENSE).
