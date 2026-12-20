[🇬🇧 English](../en/Display.md) · 🇩🇪 Deutsch

# Anzeige

Drei Seiten: 1 Motor, 2 Elektrik, 3 Flüge. Weiter: nach links wischen, Drehrad nach rechts oder den Seitenzähler oben rechts (n/3, nur im Vollbild) antippen; zurück: nach rechts wischen oder Drehrad nach links. Auf Seite 3 wählt das Drehrad die Flüge. Alle Seiten haben dieselben Kacheln wie die anderen Widgets (Radius 8, links ein Streifen: bei überwachten Werten in der Zustandsfarbe, grün = OK, sonst in der Akzentfarbe).

## Seite 1 Motor
| Teil | Was es zeigt |
|---|---|
| Kopfleiste | Links bis drei Pillen, ab Werk Zustand (OK, KEINE DATEN, WARNUNG, ALARM) und Motor (ZÜNDUNG AUS, ZÜNDUNG EIN, MOTOR LÄUFT; solange ein Zylinder unter «Zylinder kalt unter» ist WARMLAUF in derselben Farbe; ohne Zündschalter MOTOR LÄUFT bzw. WARMLAUF aus der Drehzahl, sonst keine Pille); rechts bis drei Felder, ab Werk VFR und Flugzeit; ganz rechts immer die Seite. Wählbar im Widget-Menü › Anzeige › «Kopfleiste Pille 1–3» und «Kopfleiste Feld 1–3» (ab ECU 1.17.0 / Carb 0.17.0) |
| Meldezeile | Alle aktiven Warnungen (orange) und Alarme (rot) als Text |
| Zylinder | 1 bis 5 Säulen mit Temperatur und Höchstwert-Marke, darunter «Diff \| Max» |
| Drehzahl | Grosser Bogen mit Farbzonen, Höchstwert-Marke und MAX, darunter der Gasbalken in Prozent |
| Kraftstoff | Druckbalken (nur ECU, nur mit Sensor), Tank-Säule mit Reservemarke, Tank in % und ml, Verbrauch, Durchfluss, Restzeit, Knopf VOLLGETANKT |
| Fussleiste | Höhe (mit MAX), Steigen, Geschwindigkeit; nur Werte mit Sensor, ohne alle drei entfällt sie |

## Seite 2 Elektrik
![Seite 2 Elektrik mit drei Akkus (Simulator)](../../docs/bilder-simulator/Gas%20Engine%20ECU%20-%20Sim%20800x480%2007%20Seite%202%20Elektrik%203%20Akkus.png)

Oben bis zu drei Akkus nebeneinander: mit Zellensensor je Zelle ein Balken mit Wert (ab 7 Zellen in zwei Reihen), Gesamtspannung, Δ = Differenz und MIN; mit reinem Spannungssensor ein Balken der mittleren Zelle («Ø … V je Zelle»). Unten der Empfang je Empfänger (VFR, 2,4 GHz, 900 MHz, je nur mit Sensor, dazu MIN) und als eigene Kästen Stromweiche (nur wenn Sensoren zugewiesen sind: Status, Akkuspannungen und -ströme, Kanalströme), RXBATT und Zündakku. Auch im Kompaktfenster.

## Seite 3 Flüge
![Seite 3 Flüge (Simulator)](../../docs/bilder-simulator/Gas%20Engine%20ECU%20-%20Sim%20800x480%2008%20Seite%203%20Flugliste.png)

Links die Werte, rechts die Flüge (neuester oben, ein laufender oder pausierter Flug zuerst mit Akzentrand, «FLUG n · LÄUFT» bzw. «FLUG n · PAUSE»), darunter «Ø … ml pro Flug». Ohne Wahl steht links **GESAMT** (Höchst- und Mittelwerte seit dem letzten Zurücksetzen). Ein angetippter Flug (oder mit dem Drehrad gewählt) zeigt links seine Werte: Dauer (Motorlaufzeit), Verbrauch, Ø Durchfluss, Max. Zylinder, Max. Drehzahl, Max. Durchfluss, Max. Höhe, Max. Steigen, Max. Sinken, Min. Zelle, Min. ECU-Akku (ECU); Werte ohne Sensor entfallen. Ein Detailfenster gibt es nicht mehr. Nach dem Flug ist der beendete Flug gewählt.

Knöpfe unten: **GESAMT** zeigt wieder die Gesamtwerte, **FLUG n LÖSCHEN** löscht den gewählten Flug nach Rückfrage (die Nummern rücken nach), **ÜBERSICHT ZURÜCKSETZEN** löscht nach Rückfrage die Höchstwerte und die Flugliste; der Tank bleibt. Auch im Kompaktfenster.

## Kompaktansicht
![Kompaktansicht (Simulator)](../../docs/bilder-simulator/Gas%20Engine%20ECU%20-%20Sim%20784x316%2014%20Kompakt%20Alarm.png)
![Kompaktansicht Seite 2 Elektrik (Simulator)](../../docs/bilder-simulator/Gas%20Engine%20ECU%20-%20Sim%20784x316%2024%20Kompakt%20Seite%202%20Elektrik.png)
![Kompaktansicht Seite 3 Flüge (Simulator)](../../docs/bilder-simulator/Gas%20Engine%20ECU%20-%20Sim%20784x316%2025%20Kompakt%20Seite%203%20Fluege.png)

Oben Motorlaufzeit, Zustand, Motor-Pille (ZÜND. AUS, ZÜND. EIN, WARMLAUF, LÄUFT; dazu CHOKE, wenn gewählt) und Empfang. Seite 1: vier Ringe (Drehzahl, heissester Zylinder, Tank mit Restzeit bzw. ohne Tankinhalt Verbrauch, erster Akku mit tiefster Zelle bzw. ohne Akku RXBATT) und acht Felder, die ersten acht mit Sensor (ECU: Druck, ECU, Zyl.-Diff, Durchfluss, Verbrauch, Gas, Höhe, Steigen, Speed, RXBATT; Carb ohne Druck und ECU). Die Seiten 2 und 3 gibt es auch hier (wischen oder Drehrad, kein Seitenzähler). Rückfragen erscheinen auch im Kompaktfenster.

## Design hell oder dunkel

Ab ECU 1.15.0 / Carb 0.15.0 folgt das Widget dem Design der Funke (System › Allgemein › Design: Hell / Dunkel), nach dem Umstellen innerhalb von etwa einer Sekunde. Unter **Anzeige › Design** lässt es sich fest einstellen: **Wie Funke** (ab Werk), **Hell** oder **Dunkel**. Die Farben sind ab ECU 1.16.0 / Carb 0.16.0 die von Ethos 26.2 und bedeuten in beiden Designs dasselbe: grün gut, orange Warnung, rot Alarm, Akzentfarbe (dunkel gelb-orange, hell orange) Markierung und Hinweis, grau kein Wert.

## Bedienung
| | |
|---|---|
| Flug beginnen | Motorschalter Aus → Zündung. Ein pausierter Flug läuft weiter. |
| Flug beenden | Motorschalter → Aus, Rückfrage «Flug beendet?»: JA speichert, NEIN lässt ihn als Pause offen. |
| Vollgetankt | VOLLGETANKT auf Seite 1, dann JA: Verbrauch 0, Tank 100 %. |
| Ohne Berührung | Das Drehrad blättert die Seiten und wählt auf Seite 3 die Flüge. Rückfragen, VOLLGETANKT und die Knöpfe auf Seite 3 brauchen Berührung. |

---
[← Start](../Home.md) | [Zurück](Einrichten.md) | [Weiter →](Alarme.md)
