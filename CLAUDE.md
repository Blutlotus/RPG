# Projekt „Blutblüte“: Hinweise für Claude

## Worum es geht
Ein isometrisches 2D-Taktik-RPG (Dark Fantasy) in der Welt **Nymbrea** aus dem Roman des Projektinhabers.
Protagonistin: **Seldanna Blutblüte**, ein Mensch, 25, adlige Tochter, die als Söldnerin lebt und die Baronie Kortum beansprucht. Keine Magie oder besonderen Fähigkeiten, kämpft mit Doppelklingen. (Frühere Fassung als Vampir ist verworfen.) Wegen ihrer roten Augen halten Fremde sie oft für einen Vampir; dass sie eine Blutblüte ist, weiß nur Ernst.
Das Spiel läuft **parallel** zum Buch und erzählt dessen Handlung **nicht** nach. Norn und Natalie Blackthorn treten nicht auf.

**Maßgeblich ist das Game Design Document: `docs/GDD.md`.** Vor Design- oder Inhaltsentscheidungen lesen.
Weltkarte: `docs/karte_nymbrea.webp`.

## Zusammenarbeit
- Der Projektinhaber ist Autor und hat **keine Programmiererfahrung**. Mit ihm wird **Deutsch** gesprochen, verständlich und ohne unnötigen Fachjargon. Fachbegriffe werden kurz erklärt.
- Er entscheidet über Welt, Story, Figuren und Design. Claude macht Vorschläge, trifft aber keine Lore-Entscheidungen eigenmächtig. Neue Ideen kommen als 💡 ins GDD, offene Punkte als ❓.
- Neue Entscheidungen des Inhabers werden zeitnah ins GDD übernommen (✅).

## Technik
- **Godot 4.8** (Standard-Version, nicht .NET), **GDScript**. Ziel ist immer die neueste stabile Godot-Version. Vor größeren Arbeiten prüfen, ob es eine neuere gibt: `git ls-remote --tags https://github.com/godotengine/godot`
- Datengetrieben: Spielwerte (Waffen, Gegner, Items, Effektivitäten …) liegen in eigenen Daten-/Ressourcendateien, nicht im Code, damit der Inhaber sie selbst bearbeiten kann.
- Texte für Mehrsprachigkeit (DE/EN) vorbereiten, also nicht fest im Code verdrahten.
- Platzhaltergrafiken nur mit freier Lizenz; Herkunft und Lizenz in `assets/CREDITS.md` vermerken.

## Git
- Änderungen werden **direkt auf `main`** committet und gepusht, ohne Branches und Pull Requests (Wunsch des Inhabers).

## Projektaufbau
- `game/` ist das Godot-Projekt (`project.godot`), `docs/` das GDD, `tools/` Hilfsskripte.
- `game/data/` enthält alle Spielwerte als JSON: Regeln (inkl. Währung, Haltbarkeit), Waffen (mit Preis und Haltbarkeit), Gegenstände (`items.json`: Rüstung, Schmuck, Verbrauchsgüter, Beute), Händler (`haendler.json`), Waffenlehrer (`lehrer.json`), Quests (`quests.json`), Begegnungen und Weltereignisse (`ereignisse.json`), Fähigkeiten, Einheiten (`units.json`, mit Beute und Geld), anwerbbare Gefährten (`gefaehrten.json`, landen auch in `Data.unit_templates`), Kampfkarten (`maps/`), Oberwelt-Gebiete (`orte/`), Gespräche (`dialoge.json`, Option `handel` öffnet einen Händler, `lehrer` einen Lehrer, `annehmen`/`abgeben` Quests, dazu `gib`, `nimm`, `zeit`, `unterkunft`; alle Bedingungen in `Game.check`), Kampagnenstart (`kampagne.json`, inkl. Startgeld und -inventar).
- Geld wird überall als ganze Zahl in **Bronze** gezählt (10 Bronze = 1 Silber, 100 Silber = 1 Gold); Anzeige über `Items.format_money`.
- `game/scripts/`: `battle.gd` (Kampfablauf, Initiative), `combat_rules.gd` (Formeln), `enemy_ai.gd`, `progression.gd` (EXP, Stufenaufstieg), `unit.gd`, `map_view.gd`, `hud.gd`, `prop.gd`, `data.gd` (Autoload „Data“), `game_state.gd` (Autoload „Game“: Gruppe, Merker, Spielstände, Szenenwechsel), `overworld.gd` + `overworld_hud.gd` (Oberwelt, Gespräche, Menü, Stadtleben), `building.gd` (begehbare Gebäude mit ausblendbarem Dach), `area_map.gd` (Gebietskarte, Taste M), `items.gd` (Gegenstände, Geld, Preise), `party_menu.gd` (Gefolge-Übersicht, Taste G), `shop_menu.gd` (Handel), `teacher_menu.gd` (Waffenlehrer), `weapon_ranks.gd` (Waffenränge), `quests.gd` (Questlogik, Fristen), `quest_menu.gd` (Questbuch, Taste Q), `camp_menu.gd` (Feldlager und Taverne), `main_menu.gd`, `save_menu.gd`, `ui_kit.gd` (gemeinsame UI-Bausteine).
- `orte/berm.json` enthält Stadt **und** Umland als eine gemeinsame Karte (Umland oben, Stadt ab Zeile 30). `tools/gen_berm.py` hat den ersten Entwurf erzeugt (mit Prüfungen auf Erreichbarkeit). Ein erneuter Lauf überschreibt die Datei; Änderungen danach direkt im JSON machen.
- Auf der Oberwelt läuft nur Seldanna; die Gruppe steht in `Game.roster` (mit `ausruestung`), Geld und Inventar in `Game.geld` / `Game.inventar`. Ausrüstungsplätze: `Items.SLOTS`. Gefährten in Ausbildung (`ausbildung`) fehlen im Kampf; gemessen wird an `Game.weltzeit` (Stunden seit Tag 1; vergeht nur über `Game.advance_time`, dort auch Essen, Fristen und Wirkungen). Ausrüstung Gefallener kommt in `Game.lager` (Vorratslager; nicht zu verwechseln mit dem Feldlager `Game.camp`). Aufenthalt je Gefährte: `platz` (fehlt = dabei, lager, taverne), `reserve`, `energie`; wer kämpft, bestimmt `Game.fighters()`. Zahlen zur Energie in `rules.json`. Seldanna kann aussetzen wie alle anderen; in Hauptmissionen kämpft sie auch aus der Reserve. Anwerben: `Game.recruits` (je Durchlauf ausgelost), `Game.hire`. Fehlt Seldanna, läuft `Game.map_leader()` auf der Karte; Hauptmissionen (`hauptmission` in der Kampfkarte) brauchen in Gesprächen die Bedingung `seldanna_dabei`. Startgefährten: Ernst, Inira, Kert (GDD 7.4). Kampfkarten: `sieg.art` (alle, anfuehrer, ueberleben), `schutz` an einer Einheit = Schützling, `gegner_zufall` = ausgewürfelte Gegner. Spielstand-Version 8 (`_migrate` ergänzt ältere Stände).
- Startszene ist das Hauptmenü. Spielstände: JSON unter `user://saves/` (im Browser: IndexedDB).

## Testen und Ausliefern
- Der Inhaber spielt **im Browser**, ohne Godot. Nach jeder spielrelevanten Änderung neu exportieren und das Artifact aktualisieren.
- Godot 4.8 liegt in Cloud-Sitzungen unter `/opt/godot/` (falls nicht: von den GitHub-Releases laden, Prüfsumme prüfen; für den Web-Export die Vorlagen `web_nothreads_*.zip` nach `~/.local/share/godot/export_templates/4.8.stable/` entpacken).
- Regeltests: `godot --headless --path game res://tests/tests.tscn`
- Automatische Testkämpfe (KI gegen KI): `godot --headless --path game res://scenes/battle.tscn -- --autoplay --seed=1 --kampf=hinterhalt`
- Kampf aus einem neuen Spielstand heraus (prüft Übernahme in die Gruppe): `godot --headless --path game res://tests/campaign_test.tscn -- --autoplay --seed=1 --test-kampf=wegelagerer`
- Web-Export (führt auch die Tests aus): `tools/export_web.sh`. Ergebnis in `build/web/` (nicht im Repository).
- Spielbare Version: Artifact „Blutblüte – Prototyp“, Slug `15b8c446-997c-4bae-90e9-2747f796bed4`. Aktualisieren mit `publish_files` (geänderte Dateien aus `build/web/`, meist `index.html` und `index.pck.js`). `.pck` wird vom Server nicht ausgeliefert, deshalb packt `export_web.sh` die Spieldaten als `index.pck.js`.
