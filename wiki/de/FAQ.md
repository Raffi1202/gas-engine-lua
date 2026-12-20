[🇬🇧 English](../en/FAQ.md) · 🇩🇪 Deutsch

# FAQ

**ECU oder Carb?** Gas Engine ECU für Einspritzmotoren mit ECU (Spritdruck, ECU-Spannung), Gas Engine Carb für Vergasermotoren (z. B. FrSky AES). Beide lassen sich gleichzeitig installieren.

**Schaltet der Motorschalter Alarme stumm?** Nein. Standardmässig kommt jede Warnung und jeder Alarm auch mit Motorschalter auf Aus. Einzelne Grenzen lassen sich unter «Alarm auch bei Motor aus» still stellen; die Anzeige behält ihre Farbe.

**Geht es ohne Berührung?** Ja, das Drehrad blättert die Seiten und wählt auf Seite 3 die Flüge. Rückfragen, VOLLGETANKT und die Knöpfe auf Seite 3 brauchen Berührung.

**Wo sind meine Einstellungen?** Die Sensoren im Modell; Kanäle, Schalter, die Wahl «Studio-Layout» und alle übrigen Werte in `daten/<Modelldatei>.txt` im Skriptordner (benannt nach der Modelldatei, z. B. `model01.txt`). Sie bleiben beim Aktualisieren erhalten. Wird ein Modell in Ethos kopiert, kommen die Sensoren mit, Zahlen, Kanäle und Schalter nicht (die Modelldatei gehört zum Original).

**Welche Sprache?** Einstellung «Sprache / Language»: wie Sender, Deutsch oder English. Anzeige, Menü und Ansagen folgen ihr.

**Hell oder dunkel?** Ab ECU 1.15.0 / Carb 0.15.0 folgt das Widget dem Design der Funke (System › Allgemein › Design: Hell / Dunkel), nach dem Umstellen innerhalb von etwa einer Sekunde. Einstellung «Design» unter Anzeige: Wie Funke (ab Werk), Hell oder Dunkel.

**Warum keine Restzeit bei stehendem Motor?** Ein stehender Motor verbraucht nichts. Die Prozent-Grenze des Tanks gilt immer.

**Welche Sender?** 800×480: X20-Familie (Skripte können im internen Speicher `SCRIPTS:` liegen), X18R, X18RS; 640×360: X14; 480×320: X18, X18S, Twin X Lite; 480×272: X10, X12S.

---
[← Start](../Home.md) | [Zurück](Lua-Studio.md) | [Weiter →](Fehlerbehebung.md)
