#!/usr/bin/env python3
"""Erzeugt den ersten Entwurf der Karte von Berm mit Umland (game/data/orte/berm.json).

Stadt und Umland sind eine gemeinsame Karte: oben (Nordosten) das Umland mit der
Straße nach Kortum, darunter die Stadt. Die Stadt wird zuerst in eigenen
Koordinaten gebaut und dann um OY Felder nach unten verschoben.

Einmalig genutzt, um das Grundgerüst aufzubauen. Danach wird die JSON-Datei
direkt bearbeitet. Achtung: Ein erneuter Lauf überschreibt die Datei!

Koordinaten: x wächst auf dem Bildschirm nach rechts unten, y nach links unten.
Norden = oben, Osten = rechts, Süden = unten, Westen = links.
Der Fluss fließt im Südosten (große x-Werte) vorbei.
"""
import json
import re
import sys
from collections import deque
from pathlib import Path

W, H = 60, 56
grid = [["." for _ in range(W)] for _ in range(H)]


def fill(x1, y1, x2, y2, ch):
    for y in range(y1, y2 + 1):
        for x in range(x1, x2 + 1):
            grid[y][x] = ch


def setc(x, y, ch):
    grid[y][x] = ch


# ------------------------------------------------------------ Umgebung und Fluss
for y in range(H):
    for x in range(W):
        if x < 2 or y < 2 or y > 53:
            grid[y][x] = "t" if (x * 7 + y * 13) % 5 == 0 else "."
fill(51, 0, 57, H - 1, "w")
fill(58, 0, 59, H - 1, ".")
for y in range(0, H, 3):
    setc(59 - (y % 2), y, "t")

# ------------------------------------------------------------ Stadtmauer
for x in range(2, 48):
    setc(x, 2, "B")
    setc(x, 53, "B")
for y in range(2, 54):
    setc(2, y, "B")
    setc(47, y, "B")
# Hafen: Öffnung zum Fluss mit Mauerarmen bis ans Wasser
fill(44, 30, 50, 46, "k")
for x in range(47, 51):
    setc(x, 29, "B")
    setc(x, 47, "B")
fill(48, 3, 50, 28, ".")
fill(48, 48, 50, 52, ".")
for y in (32, 33, 37, 38, 42, 43):
    fill(51, y, 54, y, "k")
towers = [(2, 2), (47, 2), (2, 53), (47, 53), (12, 2), (36, 2), (22, 2), (26, 2),
          (2, 14), (2, 28), (2, 41), (14, 53), (35, 53), (47, 15), (47, 29), (50, 29), (47, 47), (50, 47)]
for x, y in towers:
    setc(x, y, "T")
for gx in (23, 24, 25):
    setc(gx, 2, "G")

# ------------------------------------------------------------ Straßen und Plätze
fill(23, 3, 25, 7, "s")      # Torstraße
fill(15, 7, 33, 7, "s")      # Gasse vor Schmiede, Tuchhaus und Wachhaus
fill(15, 3, 17, 16, "s")     # Gasse West
fill(31, 3, 33, 16, "s")     # Gasse Ost
fill(18, 8, 30, 16, "s")     # Marktplatz
fill(15, 17, 33, 18, "s")    # Festungsring Nord
fill(15, 34, 33, 35, "s")    # Festungsring Süd
fill(15, 17, 16, 35, "s")    # Festungsring West
fill(32, 17, 33, 35, "s")    # Festungsring Ost
fill(3, 24, 14, 26, "s")     # Weststraße
fill(10, 27, 14, 41, "s")    # Tempelplatz
fill(34, 23, 43, 25, "s")    # Oststraße
fill(41, 23, 43, 46, "s")    # Hafenstraße
fill(23, 36, 25, 52, "s")    # Südstraße
fill(3, 42, 43, 44, "s")     # Querstraße Süd
fill(22, 36, 22, 41, "s")
fill(34, 10, 46, 15, "d")    # Übungsplatz der Kaserne

# Festung
for x in range(17, 32):
    setc(x, 19, "F")
    setc(x, 33, "F")
for y in range(19, 34):
    setc(17, y, "F")
    setc(31, y, "F")
fill(18, 20, 30, 32, "s")
setc(24, 19, "s")
for x, y in [(17, 19), (31, 19), (17, 33), (31, 33), (23, 19), (25, 19)]:
    setc(x, y, "T")

# Kräutergärten
for y in range(45, 53):
    fill(9, y, 16, y, "g" if y % 2 == 1 else "d")
fill(9, 45, 16, 45, "d")
fill(8, 45, 8, 52, "d")

# Bäume und Grünflächen
for x, y in [(11, 18), (13, 20), (11, 22), (14, 22), (4, 6), (6, 4), (17, 37), (16, 40), (33, 37), (34, 40),
             (44, 26), (46, 28), (10, 33), (14, 33), (46, 52), (27, 52), (36, 52), (4, 43)]:
    if grid[y][x] in ".d":
        setc(x, y, "t")

# ------------------------------------------------------------ Gebäude
buildings = []


def building(bid, rect, door, **kw):
    b = {"id": bid}
    if "name" in kw:
        b["name"] = kw.pop("name")
    b["bereich"] = list(rect)
    b["tueren"] = [list(door)]
    b.update(kw)
    b.setdefault("moebel", [])
    buildings.append(b)
    return b


def m(b, art, x, y, **kw):
    e = {"art": art, "pos": [x, y]}
    e.update(kw)
    b["moebel"].append(e)


HOUSE = {"wand": "#9a8466", "dach": "#6e2f22", "fachwerk": True}
STONE = {"wand": "#7a746a", "innenwand": "#625c54", "dach": "#3d4450", "boden": "j"}

b = building("schmiede", (9, 3, 14, 7), (14, 5), name="Schmiede", wand="#6b645a", dach="#3a3632", schornstein=True, boden="j")
m(b, "esse", 10, 4); m(b, "amboss", 11, 4); m(b, "fass", 13, 4); m(b, "waffenstaender", 10, 6); m(b, "kisten", 13, 6)

b = building("tuchhaus", (18, 3, 21, 6), (20, 6), name="Tuchhändler", **HOUSE)
m(b, "regal", 19, 4, farbe="#7a3a5a"); m(b, "theke", 20, 4); m(b, "regal", 19, 5, farbe="#3a5a7a")

b = building("wachhaus_tor", (27, 3, 30, 6), (30, 5), name="Wachhaus", **STONE)
m(b, "tisch", 28, 4); m(b, "waffenstaender", 29, 4); m(b, "bett", 28, 5, farbe="#5a4a3a")

b = building("kaserne", (35, 3, 43, 9), (39, 9), name="Kaserne", hoehe=66, schornstein=True, **STONE)
for x in (36, 37, 38):
    m(b, "bett", x, 4, farbe="#5a4a3a")
for x in (40, 41, 42):
    m(b, "bett", x, 4, farbe="#5a4a3a")
m(b, "tisch", 37, 6); m(b, "tisch", 41, 6); m(b, "waffenstaender", 36, 8); m(b, "kisten", 42, 8); m(b, "kamin", 39, 4)

b = building("taverne", (8, 9, 14, 15), (14, 12), name="Taverne", hoehe=78, schornstein=True, wand="#9a8466", dach="#5a2a1e", fachwerk=True)
m(b, "theke", 9, 11); m(b, "theke", 10, 11); m(b, "theke", 11, 11)
m(b, "faesser", 13, 10); m(b, "regal", 9, 10, farbe="#6a2a1f")
m(b, "tisch", 10, 13); m(b, "tisch", 12, 13); m(b, "kamin", 9, 14); m(b, "bank", 12, 14)

b = building("juwelier", (35, 17, 39, 21), (37, 21), name="Juwelier", wand="#a89a86", dach="#4a2a3a", fachwerk=True)
m(b, "theke", 37, 19); m(b, "regal", 36, 18, farbe="#c8a15a"); m(b, "regal", 38, 18, farbe="#8a2a3a"); m(b, "teppich", 37, 20, farbe="#5a1a2a")

b = building("gewuerzhaus", (41, 17, 45, 21), (43, 21), name="Gewürzhändler", **HOUSE)
m(b, "faesser", 42, 18); m(b, "kisten", 44, 18); m(b, "theke", 42, 19)

b = building("bergfried", (21, 23, 27, 29), (27, 26), name="Bergfried der Gräfin", hoehe=96, wand="#6e685f", innenwand="#5a554e", dach="#2e333c", boden="j")
m(b, "thron", 22, 26, farbe="#7a1f2b")
for y in (24, 25, 27, 28):
    m(b, "teppich", 23, y, farbe="#5a1a24")
m(b, "teppich", 23, 26, farbe="#5a1a24"); m(b, "teppich", 24, 26, farbe="#5a1a24"); m(b, "teppich", 25, 26, farbe="#5a1a24"); m(b, "teppich", 26, 26, farbe="#5a1a24")
m(b, "regal", 22, 24, farbe="#5a4a3a"); m(b, "tisch", 25, 24); m(b, "kerzen", 26, 28); m(b, "kerzen", 22, 28)

TEMPLE = {"wand": "#b0a690", "innenwand": "#8a8270", "hoehe": 70, "boden": "j"}
b = building("tempel_redagros", (4, 17, 10, 23), (7, 23), name="Tempel des Redagros", dach="#4a3a2a", **TEMPLE)
m(b, "altar", 7, 18, farbe="#6a5a3a"); m(b, "kerzen", 5, 18); m(b, "kerzen", 9, 18)
m(b, "bank", 6, 21); m(b, "bank", 8, 21)
b = building("tempel_lynera", (4, 28, 9, 33), (9, 30), name="Tempel der Lynera", dach="#2a3a6a", **TEMPLE)
m(b, "altar", 5, 30, farbe="#3a4a9a"); m(b, "kerzen", 5, 29)
m(b, "bank", 7, 29); m(b, "bank", 8, 29); m(b, "bank", 8, 32)
b = building("tempel_berinte", (4, 35, 9, 40), (9, 37), name="Tempel der Berinte", dach="#3a5a4a", **TEMPLE)
m(b, "altar", 5, 37, farbe="#d8d0b8"); m(b, "regal", 5, 36, farbe="#5a4a3a")
m(b, "bank", 7, 36); m(b, "bank", 8, 36); m(b, "bank", 8, 39)

b = building("lagerhaus", (35, 27, 40, 32), (40, 29), name="Lagerhaus", hoehe=64, wand="#7a6a52", dach="#4a3a2a")
for x, y in [(36, 28), (37, 28), (36, 31), (38, 31), (39, 28)]:
    m(b, "kisten", x, y)
m(b, "faesser", 36, 30)
b = building("hafenmeisterei", (35, 34, 39, 39), (39, 36), name="Hafenmeisterei", **HOUSE)
m(b, "tisch", 37, 37); m(b, "regal", 36, 35, farbe="#8a7a5a"); m(b, "kiste", 36, 38)
b = building("wachhaus_hafen", (41, 48, 45, 51), (45, 49), name="Wachhaus am Hafen", **STONE)
m(b, "tisch", 43, 50); m(b, "waffenstaender", 42, 50); m(b, "bett", 44, 50, farbe="#5a4a3a")

b = building("kraeuterhaus", (3, 46, 7, 50), (7, 48), name="Kräuterhaus", wand="#9a8a6a", dach="#4a5a2a", fachwerk=True)
m(b, "regal", 4, 47, farbe="#5a7a3a"); m(b, "tisch", 5, 49); m(b, "fass", 4, 49)

# Wohnhäuser (die meisten verschlossen)
homes = [
    ((3, 10, 6, 14), (6, 12), False), ((17, 37, 21, 41), (21, 39), True), ((27, 36, 31, 40), (29, 40), False),
    ((27, 46, 31, 50), (31, 48), True), ((34, 46, 38, 50), (38, 48), True), ((18, 46, 21, 50), (21, 48), True),
    ((3, 3, 7, 7), (7, 5), True),
]
for i, (r, d, locked) in enumerate(homes):
    b = building("haus_%d" % (i + 1), r, d, verschlossen=locked, **HOUSE)
    if not locked:
        x1, y1, x2, y2 = r
        m(b, "bett", x1 + 1, y1 + 1, farbe="#7a3a2a"); m(b, "tisch", x2 - 1, y1 + 1); m(b, "kiste", x1 + 1, y2 - 1)

for b in buildings:
    x1, y1, x2, y2 = b["bereich"]
    if "schornstein" not in b and (x2 - x1) * (y2 - y1) >= 12 and "verschlossen" in b:
        b["schornstein"] = True

# ------------------------------------------------------------ Deko
deko = []


def d(art, x, y, **kw):
    e = {"art": art, "pos": [x, y]}
    e.update(kw)
    deko.append(e)


d("brunnen", 24, 12)
for (x, y), col in zip([(19, 9), (21, 9), (27, 9), (29, 9), (19, 15), (21, 15), (27, 15), (29, 15)],
                       ["#8a2a2a", "#2a5a8a", "#8a6a2a", "#3a6a3a", "#6a2a5a", "#8a2a2a", "#2a5a8a", "#8a6a2a"]):
    d("marktstand", x, y, farbe=col)
for x, y in [(18, 12), (30, 12), (23, 8), (25, 16), (17, 4), (31, 4), (15, 18), (33, 18), (15, 35), (33, 35),
             (25, 38), (25, 50), (12, 27), (12, 41), (3, 26), (34, 25), (43, 30), (43, 40), (45, 44), (25, 20), (23, 32),
             (38, 42), (8, 43), (16, 25)]:
    d("laterne", x, y)
d("karren", 26, 5); d("faesser", 22, 16); d("kisten", 26, 16); d("fass", 20, 12)
d("amboss", 15, 4, begehbar=False)
for x in (36, 38, 40, 42):
    d("puppe", x, 12)
d("waffenstaender", 45, 11); d("kisten", 45, 14)
d("statue", 12, 34); d("bank", 11, 30); d("bank", 13, 30); d("bank", 11, 37); d("bank", 13, 37)
d("blumen", 10, 28, farbe="#9a6ac0"); d("blumen", 14, 28, farbe="#e0c050"); d("blumen", 10, 40, farbe="#d8d0b8"); d("blumen", 14, 40, farbe="#9a6ac0")
d("statue", 20, 21); d("statue", 28, 21); d("faesser", 19, 31); d("kisten", 29, 31); d("waffenstaender", 29, 23); d("laterne", 19, 25)
for x, y in [(45, 31), (49, 33), (46, 36), (49, 39), (45, 41), (48, 44), (44, 46)]:
    d("kisten" if (x + y) % 2 else "faesser", x, y)
d("marktstand", 45, 34, farbe="#2a5a8a"); d("marktstand", 45, 38, farbe="#3a6a7a")
d("karren", 42, 47)
for x, y in [(52, 34), (53, 39), (52, 44), (55, 31), (54, 36)]:
    d("boot", x, y, begehbar=True)

# ------------------------------------------------------------ Figuren
fig = []


def f(fid, name, pos, **kw):
    e = {"id": fid, "name": name, "pos": list(pos)}
    e.update(kw)
    fig.append(e)


GUARD = {"koerper": "#5a5f66", "akzent": "#7a1f2b", "haut": "#d6b394", "haar": "#3b2a1e"}
f("torwache_innen", "Torwache", (22, 4), aussehen=GUARD, waffe="speer",
  spruch=["Willkommen in Berm. Keine Waffen ziehen innerhalb der Mauern.", "Das Tor schließt bei Einbruch der Nacht.", "Weitergehen, nicht stehen bleiben."])
f("stadtwache_1", "Stadtwache", (24, 9), aussehen=GUARD, waffe="speer", route=[[24, 9], [17, 10], [16, 17], [24, 17], [32, 17], [32, 10]], tempo=1.3, pause=[0.5, 2.0],
  spruch=["Ruhig bleiben, Bürger.", "Habt Ihr etwas Verdächtiges gesehen?", "Wieder Ärger am Hafen …"])
f("stadtwache_2", "Stadtwache", (42, 25), aussehen=GUARD, waffe="speer", route=[[42, 25], [42, 44], [30, 43], [24, 43], [24, 36], [32, 35], [32, 25]], tempo=1.3, pause=[0.5, 2.0],
  spruch=["Haltet Eure Börse fest. Am Hafen gibt es flinke Finger.", "Alles ruhig.", "Weitergehen."])
f("stadtwache_3", "Stadtwache", (5, 25), aussehen=GUARD, waffe="speer", route=[[5, 25], [14, 25], [14, 43], [5, 43], [12, 30]], tempo=1.2, pause=[1.0, 3.0],
  spruch=["Ruhig bleiben.", "In den Tempeln wird nicht gestritten."])

f("wirt", "Wirt", (10, 10), dialog="wirt", wandern=[10, 10, 12, 10], tempo=1.0, pause=[2.0, 6.0],
  aussehen={"koerper": "#6a5040", "akzent": "#3a2a1c", "haut": "#e2c2a2", "haar": "#8a5a2b", "schuerze": "#d8cfc0"})
f("schankmagd", "Schankmagd", (12, 12), wandern=[9, 12, 13, 14], tempo=1.6, pause=[1.0, 3.0],
  aussehen={"zufall": True, "rock": True, "schuerze": "#d8cfc0"},
  spruch=["Noch einen Krug?", "Setzt Euch, wo Platz ist.", "Der Eintopf ist heute fast genießbar."])
f("gast_1", "Zecher", (13, 11), spruch=["Auf die Gräfin! … Oder auf wen auch immer.", "Hab' gehört, auf dem Kortum-Pfad verschwinden Händler.", "Söldner? Hier gibt's Arbeit, wenn Ihr nicht wählerisch seid."])
f("gast_2", "Flussschiffer", (13, 14), spruch=["Der Fluss ist ruhig dieses Jahr. Zu ruhig.", "Wer zahlt die nächste Runde?"])

f("schmied", "Schmied", (12, 5), dialog="schmied", wandern=[11, 5, 12, 6], tempo=1.0, pause=[2.0, 5.0],
  aussehen={"koerper": "#4a3a2a", "akzent": "#2a1c12", "haut": "#c9a184", "haar": "#1a1412", "schuerze": "#5a3d24"})
f("tuchhaendlerin", "Tuchhändlerin", (20, 5), aussehen={"zufall": True, "rock": True, "koerper": "#6a3a5a"},
  spruch=["Feinstes Tuch aus dem Süden!", "Für Euch hätte ich etwas in Rot … passend zum Haar."])
f("juwelier", "Juwelier", (37, 18), dialog="juwelier", aussehen={"zufall": True, "koerper": "#3a2a4a", "hut": "#2a1c2a"})
f("gewuerzhaendler", "Gewürzhändler", (43, 18), aussehen={"zufall": True, "kapuze": "#8a5a2a"},
  spruch=["Pfeffer, Safran, Zimt – riecht nur!", "Gewürze aus fernen Häfen, frisch vom Fluss."])
for i, (x, y) in enumerate([(19, 8), (21, 8), (27, 8), (29, 8), (19, 14), (27, 14)]):
    f("marktfrau_%d" % (i + 1), ["Obsthändlerin", "Fischhändler", "Bäckerin", "Krämer", "Gemüsehändlerin", "Töpfer"][i], (x, y),
      aussehen={"zufall": True, "schuerze": "#c8bca8"},
      spruch=[["Frische Äpfel! Süß wie die Sünde!", "Birnen, Pflaumen, alles aus dem Umland!"],
              ["Fisch aus dem Fluss, heute Morgen gefangen!", "Hecht! Aal! Kommt näher!"],
              ["Warmes Brot! Noch dampfend!", "Honigkuchen, nur heute!"],
              ["Kerzen, Seile, Nägel – alles, was man braucht.", "Handeln? Handeln kann jeder. Kaufen müsst Ihr."],
              ["Kohl und Rüben, frisch vom Feld!", "Gutes Gemüse für gutes Geld."],
              ["Krüge und Schüsseln, unzerbrechlich! … Fast.", "Echte Berm'sche Töpferware!"]][i])
for i in range(8):
    areas = [[18, 8, 30, 16], [18, 8, 30, 16], [18, 8, 30, 16], [15, 3, 33, 7], [3, 24, 16, 26], [23, 36, 25, 52], [3, 42, 43, 44], [15, 17, 33, 18]]
    starts = [(22, 11), (26, 13), (23, 14), (20, 7), (8, 25), (24, 45), (30, 43), (20, 18)]
    f("buerger_%d" % (i + 1), "Bürgerin" if i % 2 else "Bürger", starts[i], wandern=areas[i], tempo=1.2 + (i % 3) * 0.2,
      aussehen={"zufall": True},
      spruch=[["Habt Ihr die neuen Stoffe gesehen?", "Die Preise steigen jede Woche."],
              ["Man sagt, die Gräfin trägt nie zweimal dasselbe Kleid.", "Was für ein Gedränge heute."],
              ["Mein Vetter dient in der Kaserne. Angeber.", "Schönes Wetter für Berm."],
              ["Aus dem Weg, ich hab's eilig!", "Hat jemand meinen Hund gesehen?"],
              ["Ich bete heute bei Berinte. Vernunft kann man immer brauchen.", "Die Tempel sind voll in letzter Zeit."],
              ["Der Hafen stinkt, aber er bringt das Geld.", "Rote Haare … man sieht Euch hier nicht oft."],
              ["Ich muss noch zu den Kräutergärten.", "Habt Ihr von den Goblins gehört?"],
              ["Die Festung macht mir Angst, ehrlich gesagt.", "Sie sagen, die Gräfin sieht alles."]][i])
f("kind_1", "Kind", (11, 31), wandern=[10, 28, 14, 40], tempo=2.4, pause=[0.3, 1.5], aussehen={"zufall": True, "groesse": 0.72},
  spruch=["Fang mich doch!", "Bist du eine Ritterin?"])
f("kind_2", "Kind", (13, 35), wandern=[10, 28, 14, 40], tempo=2.4, pause=[0.3, 1.5], aussehen={"zufall": True, "groesse": 0.7},
  spruch=["Du hast ja zwei Schwerter!", "Ich werd' später Stadtwache!"])

f("hauptmann", "Hauptmann der Wache", (39, 11), dialog=[{"wenn": "goblins_besiegt", "id": "hauptmann_dank"}, {"id": "hauptmann"}],
  aussehen={"koerper": "#4a4f58", "akzent": "#7a1f2b", "haut": "#d0a888", "haar": "#5a5550"}, waffe="eisenschwert")
for i, x in enumerate((37, 41)):
    f("rekrut_%d" % (i + 1), "Rekrut", (x, 13), aussehen=GUARD, waffe="speer" if i else "eisenschwert",
      spruch=["Hah! … Hah! …", "Der Hauptmann lässt uns schon seit dem Morgengrauen üben."])
f("festungswache_tor", "Festungswache", (23, 20), aussehen={"koerper": "#3a3f48", "akzent": "#7a1f2b", "haut": "#d6b394"}, waffe="speer",
  spruch=["Die Festung der Gräfin. Benehmt Euch.", "Kein Zutritt zu den oberen Stockwerken."])
f("festungswache", "Festungswache", (28, 25), dialog="festungswache", aussehen={"koerper": "#3a3f48", "akzent": "#7a1f2b", "haut": "#c9a184"}, waffe="speer")
f("schreiber", "Schreiber", (25, 25), wandern=[23, 24, 26, 28], tempo=1.0, aussehen={"zufall": True, "koerper": "#2a2a3a"},
  spruch=["Steuern, Zölle, Abgaben … und keiner will zahlen.", "Leise bitte, ich zähle."])

f("priester_redagros", "Priester des Redagros", (7, 19), dialog="priester_redagros", aussehen={"koerper": "#5a4a3a", "akzent": "#3a2a1c", "haut": "#d6b394", "kapuze": "#4a3a2a"})
f("priesterin_lynera", "Priesterin der Lynera", (6, 31), dialog="priesterin_lynera", aussehen={"koerper": "#2a3a6a", "akzent": "#8a9ad0", "haut": "#e2c2a2", "haar": "#1a1412", "rock": True})
f("priester_berinte", "Priester der Berinte", (6, 38), dialog="priester_berinte", aussehen={"koerper": "#d8d0b8", "akzent": "#3a5a4a", "haut": "#c9a184", "haar": "#9a9088"})
f("glaeubige", "Gläubige", (6, 20), spruch=["*murmelt ein Gebet*", "Redagros, nimm mir die Last …"])

f("kraeuterfrau", "Kräuterfrau", (5, 48), dialog="kraeuterfrau", wandern=[4, 47, 6, 49], tempo=0.8, pause=[3.0, 6.0],
  aussehen={"koerper": "#4a5a3a", "akzent": "#8a6a3a", "haut": "#d9b99b", "haar": "#c8c0b0", "rock": True})
f("gaertner_1", "Gärtner", (10, 46), wandern=[9, 46, 16, 52], tempo=0.9, pause=[3.0, 7.0], aussehen={"zufall": True, "hut": "#8a7a3a"},
  spruch=["Vorsicht, nicht auf die Beete treten!", "Salbei, Thymian, Wolfsmilch … alles hat seinen Platz."])
f("gaertner_2", "Gärtnerin", (14, 50), wandern=[9, 46, 16, 52], tempo=0.9, pause=[3.0, 7.0], aussehen={"zufall": True, "hut": "#8a7a3a", "rock": True},
  spruch=["Die Kräuter wachsen dieses Jahr prächtig.", "Manche Pflanzen hier sind giftig. Nur so als Warnung."])

f("hafenmeister", "Hafenmeister", (37, 35), dialog="hafenmeister", aussehen={"zufall": True, "koerper": "#2a3a4a", "hut": "#1a2a3a"})
for i in range(3):
    f("hafenarbeiter_%d" % (i + 1), "Hafenarbeiter", (47, 32 + i * 5), wandern=[44, 30, 50, 46], tempo=1.3, aussehen={"zufall": True, "koerper": "#5a4a3a"},
      spruch=["Kisten schleppen, den ganzen Tag …", "Ein Schiff aus dem Süden kommt heute noch.", "Aus dem Weg, die Kiste ist schwer!"])
f("fischer", "Fischer", (49, 37), aussehen={"zufall": True, "hut": "#5a4a3a"}, spruch=["Beißen heute nicht.", "Der Fluss gibt, der Fluss nimmt."])
f("hafenwache", "Hafenwache", (44, 47), aussehen=GUARD, waffe="speer", spruch=["Schmuggler sind hier nicht willkommen.", "Weiter."])
f("bettler", "Bettler", (40, 42), aussehen={"koerper": "#4a4440", "akzent": "#3a3430", "haut": "#c9a184", "haar": "#5a5048"},
  spruch=["Eine Münze für einen alten Mann?", "Die Gräfin vergisst die Armen."])

# ------------------------------------------------------------ Viertel, Ausgang
bezirke = [
    {"name": "Händlerviertel", "bereich": [8, 3, 34, 16]},
    {"name": "Kaserne", "bereich": [34, 3, 46, 15]},
    {"name": "Festung", "bereich": [17, 19, 31, 33]},
    {"name": "Tempelviertel", "bereich": [3, 16, 16, 41]},
    {"name": "Hafenviertel", "bereich": [34, 22, 50, 52]},
    {"name": "Kräutergärten", "bereich": [3, 45, 16, 52]},
    {"name": "Wohnviertel", "bereich": [15, 34, 33, 52]},
    {"name": "Händlerviertel", "bereich": [34, 16, 46, 21]},
]

# ------------------------------------------------------------ Stadt nach unten schieben, Umland davor
OY = 28


def shift_rect(r):
    return [r[0], r[1] + OY, r[2], r[3] + OY]


def shift_pos(p):
    return [p[0], p[1] + OY]


for bd in buildings:
    bd["bereich"] = shift_rect(bd["bereich"])
    bd["tueren"] = [shift_pos(t) for t in bd["tueren"]]
    for e in bd["moebel"]:
        e["pos"] = shift_pos(e["pos"])
for e in deko:
    e["pos"] = shift_pos(e["pos"])
for e in fig:
    e["pos"] = shift_pos(e["pos"])
    if "wandern" in e:
        e["wandern"] = shift_rect(e["wandern"])
    if "route" in e:
        e["route"] = [shift_pos(w) for w in e["route"]]
for z in bezirke:
    z["bereich"] = shift_rect(z["bereich"])

UH = OY + 2
U = [["." for _ in range(W)] for _ in range(UH)]


def ufill(x1, y1, x2, y2, ch):
    for y in range(y1, y2 + 1):
        for x in range(x1, x2 + 1):
            U[y][x] = ch


# Fluss (Fortsetzung) und Bach, der in ihn mündet
ufill(51, 0, 57, UH - 1, "w")
for y in range(0, UH, 3):
    U[y][59 - (y % 2)] = "t"
for x in range(0, 51):
    yc = 13 + (1 if (x // 7) % 2 else 0)
    U[yc][x] = "w"
    U[yc + 1][x] = "w"
# Wälder
ufill(0, 0, 18, 11, "f")
ufill(4, 3, 11, 8, ".")        # Lichtung der Wegelagerer
ufill(12, 6, 18, 7, ".")       # Pfad zur Lichtung
ufill(37, 0, 50, 7, "f")
ufill(40, 8, 46, 10, "f")
for x, y in [(20, 2), (22, 8), (33, 3), (34, 10), (2, 17), (3, 25), (12, 19), (15, 26), (47, 19), (48, 24), (30, 27), (19, 17)]:
    U[y][x] = "f"
for x, y in [(21, 5), (32, 8), (35, 11), (10, 22), (18, 22), (14, 17), (49, 12), (1, 27), (8, 27), (41, 27), (45, 22), (29, 21), (20, 27)]:
    U[y][x] = "t"
ufill(4, 18, 8, 22, "h")       # Hügel
for x, y in [(10, 20), (11, 24), (45, 12), (20, 4), (16, 9)]:
    U[y][x] = "r"
ufill(39, 17, 46, 25, "c")     # Felder
ufill(31, 24, 37, 26, "c")
# Straße nach Kortum (vom Tor nach Nordosten) mit Brücke über den Bach
for y in range(18, UH):
    ufill(24, y, 25, y, "p")
ufill(23, 28, 25, 29, "p")
ufill(25, 18, 26, 18, "p")
for y in range(10, 18):
    ufill(26, y, 27, y, "p")
ufill(27, 9, 28, 9, "p")
for y in range(0, 9):
    ufill(28, y, 29, y, "p")
for x in (26, 27):
    yc = 13 + (1 if (x // 7) % 2 else 0)
    U[yc][x] = "b"
    U[yc + 1][x] = "b"
# Rand außerhalb der Stadtmauer (Zeilen der alten Karte oberhalb der Mauer)
grid = U + grid[2:]
H = len(grid)

# Umland: Bauernhof, Händler, Wegweiser, Wachen, Lager der Wegelagerer
b = building("bauernhaus", (33, 18, 37, 22), (35, 22), name="Bauernhof", wand="#9a8a6a", dach="#6e3a22", fachwerk=True, schornstein=True)
m(b, "bett", 34, 19, farbe="#7a5a3a"); m(b, "tisch", 36, 19); m(b, "kamin", 34, 21); m(b, "fass", 36, 21)
d("karren", 38, 23); d("heu", 32, 23); d("heu", 32, 21); d("faesser", 38, 21)
d("karren", 21, 22); d("kisten", 21, 21)
d("lagerfeuer", 7, 5); d("zelt", 5, 4, farbe="#5a4a3a"); d("zelt", 10, 4, farbe="#4a4038"); d("kisten", 4, 7)
d("laterne", 22, 28); d("laterne", 26, 28)

UMLAND_FIGUREN = [
    {"id": "torwache", "name": "Torwache", "pos": [22, 27], "dialog": "torwache",
     "aussehen": {"koerper": "#5a5f66", "akzent": "#7a1f2b", "haut": "#d6b394", "haar": "#3b2a1e"}, "waffe": "speer"},
    {"id": "torwache_2", "name": "Torwache", "pos": [27, 27],
     "aussehen": {"koerper": "#5a5f66", "akzent": "#7a1f2b", "haut": "#c9a184", "haar": "#1a1412"}, "waffe": "speer",
     "spruch": ["Berm öffnet seine Tore für jeden, der Steuern zahlt.", "Kein Gedränge am Tor!"]},
    {"id": "baeuerin", "name": "Bäuerin", "pos": [35, 24],
     "dialog": [{"wenn": "wegelagerer_besiegt", "id": "baeuerin_dank"}, {"wenn": "auftrag_wegelagerer", "id": "baeuerin_warten"}, {"id": "baeuerin"}],
     "aussehen": {"koerper": "#6b5a3a", "akzent": "#a0522d", "haut": "#e2c2a2", "haar": "#8a5a2b", "rock": True}},
    {"id": "bauer", "name": "Bauer", "pos": [41, 20], "wandern": [39, 17, 46, 25], "tempo": 0.8, "pause": [3.0, 8.0],
     "aussehen": {"zufall": True, "hut": "#8a7a3a"}, "spruch": ["Die Ernte wird mager dieses Jahr.", "Seit die Wegelagerer da sind, schlafe ich schlecht."]},
    {"id": "haendler", "name": "Fahrender Händler", "pos": [22, 22], "dialog": "haendler",
     "aussehen": {"koerper": "#3d4a5a", "akzent": "#b08a3c", "haut": "#d9b99b", "haar": "#ccc4b8"}},
    {"id": "reisender", "name": "Reisender", "pos": [25, 20], "route": [[25, 26], [26, 12], [28, 3], [26, 12]], "tempo": 1.1, "pause": [1.0, 4.0],
     "aussehen": {"zufall": True, "kapuze": "#4a4a3a"}, "spruch": ["Schöner Tag für eine Reise. Hoffentlich.", "Nach Kortum? Ich würde es mir überlegen."]},
    {"id": "wegweiser", "name": "Wegweiser", "objekt": "schild", "pos": [23, 25], "dialog": "wegweiser"},
    {"id": "wegelagerer_anfuehrer", "name": "Wegelagerer", "pos": [6, 6], "dialog": "wegelagerer", "versteckt_wenn": "wegelagerer_besiegt", "feind": True,
     "aussehen": {"koerper": "#4a3f35", "akzent": "#6b2a1f", "haut": "#d9b99b", "haar": "#2b1d14"}, "waffe": "eisenschwert"},
    {"id": "wegelagerer_2", "name": "Wegelagerer", "pos": [8, 6], "dialog": "wegelagerer", "versteckt_wenn": "wegelagerer_besiegt", "feind": True,
     "aussehen": {"koerper": "#3f3a30", "akzent": "#4a2a1a", "haut": "#c9a184", "haar": "#1d1712"}, "waffe": "jagdbogen"},
    {"id": "wegelagerer_3", "name": "Wegelagerer", "pos": [9, 7], "dialog": "wegelagerer", "versteckt_wenn": "wegelagerer_besiegt", "feind": True,
     "aussehen": {"koerper": "#4b4136", "akzent": "#5c3a22", "haut": "#d0a888"}, "waffe": "rostspeer"},
]
fig.extend(UMLAND_FIGUREN)

bezirke.append({"name": "", "bereich": [2, OY + 2, 47, OY + 53]})
bezirke.append({"name": "Umland", "bereich": [0, 0, W - 1, OY + 1]})
bezirke.append({"name": "Vor der Stadtmauer", "bereich": [0, 0, W - 1, H - 1], "karte": False})

ausloeser = [
    {"id": "hinterhalt", "bereich": [25, 3, 31, 9], "dialog": "hinterhalt", "bedingung": "!goblins_besiegt"},
    {"id": "nach_kortum", "bereich": [27, 0, 30, 1], "karte": "Kortum",
     "dialog": [{"wenn": "goblins_besiegt", "id": "kortum_frei"}, {"id": "kortum_gesperrt"}]},
]
START = (25, 24)

gelaende = {
    "_hinweis": "Begehbarkeit in Berm und Umland. Zeichen, die hier fehlen, gelten wie in rules.json.",
    "f": {"name": "Dichter Wald", "begehbar": False},
    "h": {"name": "Hügel", "begehbar": True, "hoehe": 1},
    "c": {"name": "Feld", "begehbar": True},
    "s": {"name": "Pflaster", "begehbar": True},
    "d": {"name": "Erde", "begehbar": True},
    "g": {"name": "Kräuterbeet", "begehbar": True},
    "k": {"name": "Kai", "begehbar": True},
    "i": {"name": "Holzboden", "begehbar": True},
    "j": {"name": "Steinboden", "begehbar": True},
    "t": {"name": "Baum", "begehbar": False},
    "B": {"name": "Stadtmauer", "begehbar": False},
    "T": {"name": "Turm", "begehbar": False},
    "F": {"name": "Festungsmauer", "begehbar": False},
    "G": {"name": "Stadttor", "begehbar": True},
    "w": {"name": "Fluss", "begehbar": False},
}

loc = {
    "name": "Berm",
    "_hinweis": ("Stadt Berm, Hauptstadt der Grafschaft Jolore, mit Umland (eine gemeinsame Karte). karte: ein Zeichen pro Feld. "
                 "gebaeude: begehbare Häuser (bereich [x1, y1, x2, y2] inkl. Wände, tueren auf dem Rand, moebel innen). "
                 "deko: Gegenstände draußen. figuren: wandern = Bereich, in dem sie umherlaufen; route = Wegpunkte; "
                 "spruch = kurze Sätze in einer Sprechblase; dialog = Gespräch aus dialoge.json. "
                 "bezirke: Stadtviertel (Name erscheint beim Betreten; der erste passende gilt). "
                 "ausloeser: Bereiche, die beim Betreten einen Dialog starten (bedingung: 'flag' oder '!flag'); mit wechsel: Ausgang in ein anderes Gebiet."),
    "stimmung": "#ece4dc",
    "tor_offen": True,
    "gelaende": gelaende,
    "karte": ["".join(r) for r in grid],
    "gebaeude": buildings,
    "deko": deko,
    "figuren": fig,
    "bezirke": bezirke,
    "ausloeser": ausloeser,
}

# ------------------------------------------------------------ Prüfungen
WALK = {"s", "d", "g", "k", ".", "G", "i", "j", "p", "c", "b", "h"}
solid = set()
floor = {}
for bd in buildings:
    x1, y1, x2, y2 = bd["bereich"]
    for y in range(y1, y2 + 1):
        for x in range(x1, x2 + 1):
            if (x, y) in floor:
                sys.exit("Gebäude überlappen bei %s (%s)" % ((x, y), bd["id"]))
            floor[(x, y)] = bd["id"]
            if grid[y][x] in "tf":
                grid[y][x] = "."
            if grid[y][x] not in ".sdc":
                sys.exit("Gebäude %s steht auf '%s' bei %s" % (bd["id"], grid[y][x], (x, y)))
            if x in (x1, x2) or y in (y1, y2):
                solid.add((x, y))
    doors = [tuple(t) for t in bd["tueren"]]
    for dx, dy in doors:
        if not (dx in (x1, x2) or dy in (y1, y2)):
            sys.exit("Tür von %s liegt nicht auf dem Rand" % bd["id"])
        if not bd.get("verschlossen"):
            solid.discard((dx, dy))
    for e in bd["moebel"]:
        x, y = e["pos"]
        if not (x1 < x < x2 and y1 < y < y2):
            sys.exit("Möbel %s außerhalb von %s" % (e, bd["id"]))
        if e["art"] != "teppich":
            solid.add((x, y))
for e in deko:
    x, y = e["pos"]
    if (x, y) in floor:
        sys.exit("Deko in Gebäude: %s" % e)
    if e["art"] != "teppich":
        solid.add((x, y))


def walkable(x, y):
    if not (0 <= x < W and 0 <= y < H) or (x, y) in solid:
        return False
    if (x, y) in floor:
        return True
    return grid[y][x] in WALK


for e in fig:
    if "wandern" not in e and "route" not in e:
        solid.add(tuple(e["pos"]))
start = START
seen = {start}
q = deque([start])
while q:
    x, y = q.popleft()
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        n = (x + dx, y + dy)
        if n not in seen and walkable(*n):
            seen.add(n)
            q.append(n)
for e in fig:
    p = tuple(e["pos"])
    moving = "wandern" in e or "route" in e
    if moving and p not in seen:
        sys.exit("Figur %s steht nicht erreichbar bei %s" % (e["id"], p))
    if not moving:
        ok = any((p[0] + dx, p[1] + dy) in seen for dx in (-1, 0, 1) for dy in (-1, 0, 1))
        if not ok:
            sys.exit("Figur %s ist nicht ansprechbar bei %s" % (e["id"], p))
    for wp in e.get("route", []):
        if tuple(wp) not in seen:
            sys.exit("Wegpunkt %s von %s nicht erreichbar" % (wp, e["id"]))
for bd in buildings:
    if bd.get("verschlossen"):
        continue
    for t in bd["tueren"]:
        if tuple(t) not in seen:
            sys.exit("Tür von %s nicht erreichbar" % bd["id"])
    x1, y1, x2, y2 = bd["bereich"]
    for y in range(y1 + 1, y2):
        for x in range(x1 + 1, x2):
            if walkable(x, y) and (x, y) not in seen:
                sys.exit("Raum in %s teilweise abgeschnitten bei %s" % (bd["id"], (x, y)))
for t in ausloeser:
    x1, y1, x2, y2 = t["bereich"]
    if not any((x, y) in seen for x in range(x1, x2 + 1) for y in range(y1, y2 + 1)):
        sys.exit("Auslöser %s nicht erreichbar" % t["id"])

if "--zeigen" in sys.argv:
    for y in range(H):
        row = ""
        for x in range(W):
            if (x, y) in floor:
                row += "#" if (x, y) in solid and (x, y) not in [tuple(t) for t in []] else "_"
            elif (x, y) in solid:
                row += "o"
            else:
                row += grid[y][x]
        print("%2d %s" % (y, row))

# ------------------------------------------------------------ Schreiben (Zahlenlisten kompakt)
loc["karte"] = ["".join(r) for r in grid]
text = json.dumps(loc, ensure_ascii=False, indent=2)
text = re.sub(r"\[\s+([-\d.,\s]+?)\s+\]", lambda mt: "[" + ", ".join(v.strip() for v in mt.group(1).split(",")) + "]", text)
out = Path(__file__).resolve().parent.parent / "game" / "data" / "orte" / "berm.json"
out.write_text(text + "\n", encoding="utf-8")
print("geschrieben:", out, "|", len(buildings), "Gebäude,", len(deko), "Deko,", len(fig), "Figuren")
