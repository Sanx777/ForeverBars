# ForeverBars (WoW: Forever AddOn)

Erweitert die Namensplaketten (`V` / `Shift+V`) in **World of Warcraft: Forever** (`Interface: 16001`) um HP-Zahlen, League-of-Legends-Staffelung, hellblaue Gruppenbalken, animierte Wellen-Kante, Armor-Shred-Risse und Crit-Wackeln — 100 % Taint-frei und kompatibel mit Blizzards *Secret Values*.

## Features

- **HP-Zahlen direkt in der Nameplate-HP-Bar:** Frei wählbares Format (*Zahl + Prozent*, *Nur Zahl*, *Aktuell / Max*, *Nur Prozent*) und einstellbare Schriftgröße.
- **League-of-Legends-Staffelung:** Trennstriche mit hervorgehobenen Hauptstrichen — einstellbar auf **Auto (Smart)**, **10 %-Schritte**, **100er**, **500er**, **1000er** oder **Aus**.
- **Hellblaue Gruppenmitglieder-Balken:** Färbt Gruppen- und Raidmitglieder (`Shift+V`) automatisch in Hellblau.
- **Schwimmendes Ende & Schadens-Nachlauf:** 6-Frame-Flüssigkeitswelle am rechten Rand der HP-Bar (Position & Breite manuell justierbar, bei 100 % HP automatisch deaktiviert) + weich nachgleitender Schadens-Balken — passt sich automatisch der Einheitenfarbe an (**Rot** feindlich, **Gelb** neutral, **Hellblau** Gruppe, **Grün** freundlich, **Grau** getapped).
- **Armor-Shred-Effekt:** Zerrissene/rissige HP-Bar + zersplittertes Schild-Icon bei Rüstungs-Debuffs (*Rüstung zerreißen / Sunder Armor*, *Rüstung schwächen / Expose Armor*, *Feenfeuer / Faerie Fire*, *Fluch der Tollkühnheit* u. a.).
- **Crit-Wackeln & Tod-Zerspringen:** Bei kritischen Treffern wackelt die Anzeige kurz und blitzt golden auf; beim Tod eines Gegners zerspringt die HP-Bar in 12 fliegende Splitter mit Schwerkraft-Animation.
- **Satisfying Floating Combat-Text (3D direkt am Gegner):** Wuchtige Schadenszahlen (skalierbar bis `400 %`) direkt an der 3D-Namensplakette des Gegners verankert (umschaltbar zwischen *Direkt am Gegner* und *Bildschirmmitte*), mit 7 Schriftarten (inkl. *Friz Quadrata*, *Russo One*, *Anton*, *Bangers*), 3D-Schatten-Extrusion, **`CRIT!`**-Header, 4 Flugbahnen, **Mitspieler-Filter & Klassen-Namens-Tag** (*Nur eigene Zahlen* / *Mitspieler markiert mit `[Name]`* / *Alle gleich*), **Auto-Attack- vs. Skill-Erkennung** sowie universeller **Elementar-Farbpalette**.
- **Treffer-Statistik Chat-Tab (`Treffer %`) & Live-Kuchendiagramm:** Erstellt automatisch ein eigenes WoW-Chat-Fenster (Tab direkt neben *Allgemein* & *Kampflog*, auch frei herausziehbar!) **plus** ein frei verschiebbares, farbcodiertes **Live-Kuchendiagramm** (per 1-Klick-Button **`% Kuchen`** oben rechts am Chat oder `/fb pie` an- und ausschaltbar) für **Treffer (Hit)**, **Crits**, **Verfehlt (Miss)**, **Pariert (Parry)**, **Ausgewichen (Dodge)** und **Geblockt/Sonst.** (Session & letzter Kampf).
- **Portrait-Transparenz außerhalb des Kampfes:** Blendet dein eigenes `PlayerFrame`-Portrait außerhalb des Kampfes sanft auf **0 % – 100 %** Sichtbarkeit ab (inkl. Schieberegler, Schnell-Presets und Mouseover-Aufblenden) — im Kampf sofort wieder 100 % sichtbar.
- **Einstellungen & Minimap-Icon:** Vollständig integriert unter **ESC → Optionen → AddOns → ForeverBars**, über das verschiebbare **Minimap-Icon** oben rechts sowie über **`/fb`** (inkl. interaktiver Live-Vorschau).

## Installation

### Option A: Automatisch über WowUp (empfohlen — inkl. Auto-Updates)
1. Öffne **WowUp** (ab Version 2.24) und wähle als Client **World of Warcraft: Forever**.
2. Gehe auf **AddOns holen** (*Get Addons*) → **Von URL installieren** (*Install from URL*).
3. Füge diesen Link ein:
   ```text
   https://github.com/Sanx777/ForeverBars
   ```

### Option B: Manuell per fertiger Release-ZIP (ohne Umbenennen)
1. Lade unter [**Releases**](https://github.com/Sanx777/ForeverBars/releases/latest) die aktuelle **`ForeverBars-v1.13.0.zip`** herunter.
2. Entpacke den Ordner `ForeverBars` direkt nach:
   ```text
   World of Warcraft\_forever_\Interface\AddOns\
   ```

## Bedienung im Spiel
- **Minimap-Icon (oben rechts an der Karte):**
  - *Linksklick:* Live-Vorschau & Schnell-Einstellungen (`/fb`)
  - *Rechtsklick:* Direkt zu **Optionen → AddOns → ForeverBars**
  - *Linksklick + Ziehen:* Icon frei um den Minimap-Rand verschieben
- **Chat-Befehle:** `/fb` (oder `/foreverbars`), `/fb pie` (Kuchendiagramm an/aus), `/fb stats` (Treffer-Chat öffnen), `/fb stats reset` (Statistik leeren), `/fb portrait 0..100`, `/fb mode auto|10%|100|500|1000|off`, `/fb text both|num|curmax|pct`, `/fb minimap`

## Credits & Lizenzen
- **Schriftarten:** *Russo One*, *Anton* und *Bangers* (Google Fonts, lizenziert unter der **SIL Open Font License 1.1**).
- **Sound-Effekte:** Eigene Synthese (*Juicy Impact*, *Klingen-Clang*, *Arcade-Pop*) sowie lizenzfreie Sound-Effekte von **[Pixabay](https://pixabay.com/)** (genutzt unter der **Pixabay Content License**; eingebunden als Teil dieses AddOns).
