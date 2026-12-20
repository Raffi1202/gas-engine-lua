[🇬🇧 English](../en/Changelog.md) · 🇩🇪 Deutsch

# Versionen

Vollständige Liste: [CHANGELOG.md](../../CHANGELOG.md) (ab ECU 1.9.0 / Vergaser 0.9.0 auf Englisch, ältere Einträge deutsch).

| Version | Datum | Wichtigste Punkte |
|---|---|---|
| Gas Engine ECU 1.18.0 / Carb 0.18.0 | 20.12.2026 | Einheitliche Linie aller Widgets: drei Seiten Motor, Elektrik, Flüge (blättern auch per Antippen des Seitenzählers, Drehrad wählt auf Seite 3 die Flüge), Flüge-Seite ohne Detailfenster (angetippter Flug links an Stelle von GESAMT, Knöpfe GESAMT, FLUG n LÖSCHEN, ÜBERSICHT ZURÜCKSETZEN; nach dem Flug ist der beendete Flug gewählt), Zustandspille OK und WARMLAUF in der Motor-Pille, Kompaktfenster mit 4 Ringen, 8 Feldern und den Seiten 2 und 3, Menü «Schalter» und «Felder und Skalen». Dazu: Empfang VFR zuerst (beim Einrichten und bei «Suchen» VFR statt RSSI, im Betrieb wechselt die Quelle nie, Handwahl bleibt; Statusleiste RSSI gilt auch für Kopfleiste, Empfängerseite und Alarme), gelöschte Telemetriesensoren leeren ihr Feld, überall «VFR 97 %» bzw. «RSSI 80 dB», Kopffeld fällt ohne VFR-Sensor auf RSSI zurück, Doku und Tests. Speicher wie alle Widgets: im Widget-Speicher nur noch die Telemetrie-Sensoren (ECU 41, Carb 39 von rund 51 Werten), Kanäle, Schalter und die Wahl «Studio-Layout» in der Modelldatei; zurück auf eine ältere Version: die Suche weist die Sensoren neu zu, Kanäle, Schalter und Studio-Layout neu einstellen. Siehe CHANGELOG.md. |
| Gas Engine ECU 1.17.0 / Carb 0.17.0 | 30.11.2026 | Kopfleiste wählbar: Widget-Menü › Anzeige › «Kopfleiste Pille 1–3» und «Kopfleiste Feld 1–3»; Werk: Zustand · Motor \| VFR · Flugzeit, die Seite steht immer rechts. Stabile Version seit 05.12.2026. |
| Gas Engine ECU 1.16.1 / Carb 0.16.1 | 30.11.2026 | Weniger Rechenlast (Flugliste in Häppchen, Menü auf Englisch vorab übersetzt), sicheres Speichern, «HIGH» übersetzt, Lua-Studio «Min»/«Max». |
| Gas Engine ECU 1.16.0 / Carb 0.16.0 | 30.11.2026 | Einheitliches Erscheinungsbild: Farben wie Ethos 26.2 (Akzent statt Blau), Max/Min, Einheiten mit Leerzeichen, Tausender ab 10 000, neue Menüfolge (Speicher unverändert). |
| Gas Engine ECU 1.15.1 / Carb 0.15.1 | 29.11.2026 | Zylinder 5: bei Alarm erscheint nur noch «ZYL 5 HEISS», nicht zusätzlich «ZYL 5 WARM» (wie Zylinder 1–4). |
| Gas Engine ECU 1.15.0 / Carb 0.15.0 | 29.11.2026 | Design hell und dunkel: folgt der Funke (System › Allgemein › Design), neue Einstellung «Design» (Wie Funke / Hell / Dunkel); dunkles Design unverändert |
| Gas Engine ECU 1.14.0 / Carb 0.14.0 | 27.11.2026 | Bis 5 Zylinder (Sensorfeld «Zylinder 5 Temp.», Warnung, Alarm, Ansagen), weniger Lua-Befehle auf Seite 1, Ansagen Zylinder 1 und 2 einheitlich ausgesprochen, Absturz auf Seite 2 vor der ersten Messung behoben. |
| Gas Engine ECU 1.13.1 / Carb 0.13.1 | 24.11.2026 | «Gas umkehren» für Gas Reverse (Vollgas = Knüppel hinten), ab Werk aus. |
| Gas Engine ECU 1.13.0 / Carb 0.13.0 | 22.11.2026 | Ein Layout für alle Modelle: `Standard.gas_ecu.lua` / `Standard.gas_carb.lua`; Änderungen am Sender bleiben pro Modell. |
| Gas Engine ECU 1.12.0 / Carb 0.12.0 | 22.11.2026 | Studio-Layout wird immer gefunden: drei Orte, Menü «Studio-Layout», Umrechnen auf andere Fenstergrössen, Hinweiszeile; Menü-Fehlerzeichen behoben |
| Gas Engine ECU 1.11.0 / Carb 0.11.0 | 21.11.2026 | Lua-Studio-Darstellungen `zylinder` und `tank` für das eigene Layout |
| Gas Engine ECU 1.10.0 / Carb 0.10.0 | 21.11.2026 | **Neuer Name, bisher Motoren ECU / Vergaser (Umstieg siehe Installation)**. Alarm auch bei Motor aus (je Grenze, Menü und Lua-Studio), Lua-Studio-Grenze ohne Zahl behält die Werkgrenze, enthält 1.8.1 / 0.8.1 |
| ECU 1.8.1 / Vergaser 0.8.1 | 21.11.2026 | Nicht einzeln veröffentlicht: Zylinderdifferenz auch nach dem Abstellen, Restzeit nur bei laufendem Motor, Speicher wird beim Modellwechsel frei |
| ECU 1.8.0 / Vergaser 0.8.0 | 20.11.2026 | Lua-Studio-Einstellungsdatei |

---
[← Start](../Home.md) | [Zurück](Fehlerbehebung.md) | Weiter →
