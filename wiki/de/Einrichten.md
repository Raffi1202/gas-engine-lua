[🇬🇧 English](../en/Setup.md) · 🇩🇪 Deutsch

# Einrichten

## Bildschirm
1. Modell wählen, **DISP** drücken und einen neuen Bildschirm im Layout **Vollbild** anlegen (die Kachel mit der Beschriftung «Full screen»; die einzelne unbeschriftete Fläche zeigt Ethos' eigene Kopf- und Fussleiste und damit die Kompaktansicht).
2. Die leere Fläche antippen und **Gas Engine ECU** oder **Gas Engine Carb** wählen. Ohne Sensoren stehen überall Striche, das ist richtig.
3. Im Layout mit Kopf- und Fussleiste (ein Widget) zeigt das Widget von selbst die **Kompaktansicht**. In einem noch kleineren Feld steht «nur im Vollbild».

## Sensoren
1. Zuerst Ethos die Sensoren finden lassen: Modell › Telemetrie › **Sensoren suchen**.
2. Widget antippen bzw. lange drücken (je nach Bildschirm; im Vollbild öffnet langes Drücken oder die lange ENTER-Taste das Ethos-Menü, dann DISP › Bildschirm › Widget-Fläche antippen) › **Widget konfigurieren** › **Suchen** neben «Sensoren automatisch suchen». Die Suche läuft einige Sekunden und füllt nur leere Felder.
3. Menü schliessen. Das Widget zeigt kurz «n Sensoren neu zugewiesen».
4. Passen mehrere Sensoren auf ein Feld, steht oben im Menü «Mehrere Sensoren passen, bitte prüfen:». Diese Felder prüfen und bei Bedarf von Hand wählen.

Die Suche erkennt Sensoren an ihrer FrSky-ID (Application-ID) und an bekannten Namen. Wird ein Sensor gelöscht («---»), leert das Lua das zugehörige Feld (Telemetriesensoren, nicht Schalter oder Kanäle); «Suchen» füllt es wieder, denn die Suche füllt nur leere Felder. Ein Telemetrieverlust im Flug leert nie ein Feld. Eine gelöschte Quelle gilt sofort als «kein Wert» (Strich), auch bevor das Feld geleert wird: keine Ansage, kein Alarm, kein «MOTOR AUS». Ein neues Widget auf einem Modell mit vorhandener Einstellungsdatei liest diese Datei und überschreibt sie nicht.

## Empfang
**Empfangsregel:** Die Suche nimmt zuerst VFR (0xF010), dann RX VFR (0xF011), sonst RSSI. Die Anzeige ist VFR in %, ohne VFR der RSSI in dB. Beim Einrichten und bei «Suchen» nimmt das Lua VFR statt eines von der Suche gesetzten RSSI; im Betrieb wechselt die Quelle nie. Von Hand im Menü gewählte Quellen bleiben. Ist die Quelle der Statusleiste RSSI (von Hand oder von der Suche, keine VFR-AppID), zeigen auch das Kopfleistenfeld «VFR», die Empfängerseite und die Empfangsalarme RSSI; das VFR der Empfänger gilt dann nur, wo ein Empfänger kein RSSI hat. Ein Empfangssensor mit der AppID 0xF010/0xF011 gilt immer als VFR (Anzeige «VFR … %»), auch wenn seine Einheit nicht «%» ist. VFR-Werte ausserhalb 0 bis 100 erscheinen als Strich. Die Alarmgrenzen gelten für den angezeigten Wert (VFR in %, RSSI in dB).

## Von Hand
- **Motorschalter (3 Stufen)** mit «Stellung Aus (Kill)» und «Stellung Choke»: Aus → Zündung beginnt einen Flug, Zündung → Aus fragt «Flug beendet?».
- **Gas (Kanal)**, **Stumm (Schalter)** und die zwei Schalter der Statusleiste (Name höchstens 12 Zeichen, «umkehren», wenn die Pille verkehrt leuchtet).
- **Gas umkehren** (direkt unter «Gas (Kanal)»): einschalten, wenn du Gas Reverse fliegst (Vollgas = Knüppel hinten). Ab Werk aus.
- **Kraftstoffdruck** (nur ECU): die Suche weist ihn nie zu (kein Sensor mit bekannter ID), den Sensor von Hand wählen.
- **Anzahl Zylinder**, **Tankinhalt**, **ml pro Impuls** des Durchflusssensors (0,100 ml für das FrSky-Flowmeter).
- Je Akku: **Rolle** (Empfänger, Zündung, Anlasser, ECU, Akku), **Zellen** (nötig bei reinem Spannungssensor) und **Art** (LiPo, LiFe, NiMH; ein Wechsel setzt die zwei Zellgrenzen).

## Menügruppen
Motor · Kraftstoff · Flug und Empfang · Akkus (Zellen- oder Spannungssensor) · Stromweiche (RB, falls vorhanden) · Empfänger · Motor: Grenzwerte (0 = aus) · Warnungen · Alarm auch bei Motor aus · Schalter · Felder und Skalen · Anzeige (Sprache, Design, Kopfleiste). Ab ECU 1.18.0 / Carb 0.18.0 heisst «Schalter in der Statusleiste» nur noch «Schalter» und «Motor: Skalen der Anzeige» heisst «Felder und Skalen»; die Einstellungen und ihre Werte bleiben.

Die Sensoren speichert das Modell, Kanäle, Schalter, die Wahl «Studio-Layout» und alle übrigen Werte die Datei `daten/<Modelldatei>.txt` im Skriptordner (benannt nach der Modelldatei, z. B. `daten/model01.txt`, nicht nach dem Modellnamen). Wird ein Modell in Ethos kopiert, kommen die Sensoren mit, Zahlen, Kanäle und Schalter nicht (die Modelldatei gehört zum Original). Jede Einstellung mit Standard und Bereich steht in Kapitel 8 der Anleitung.

---
[← Start](../Home.md) | [Zurück](Installation.md) | [Weiter →](Anzeige.md)
