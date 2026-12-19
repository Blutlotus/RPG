# Projekt „Blutblüte“: Hinweise für Claude

## Worum es geht
Ein isometrisches 2D-Taktik-RPG (Dark Fantasy) in der Welt **Nymbrea** aus dem Roman des Projektinhabers.
Protagonistin: **Seldanna Blutblüte**, ein unentdeckter Vampir, der als Söldnerin lebt und die Baronie Kortum beansprucht.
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
