# Game Design Document – „Blutblüte“ (Arbeitstitel)

> **Status:** Entwurf · Version 0.11 · Stand 22.12.2026
> **Legende:** ✅ entschieden · 💡 Vorschlag (noch zu bestätigen) · ❓ offen

---

## 1. Überblick

| | |
|---|---|
| **Genre** | Singleplayer-Taktik-RPG mit Herrschafts- und Aufbauelementen |
| **Ton** | Dark Fantasy ✅ |
| **Perspektive** | Isometrisch, 2D ✅ |
| **Engine** | Godot 4.8 (neueste stabile Version), GDScript ✅ |
| **Plattform** | PC (Windows/Linux/Mac) 💡 |
| **Welt** | Nymbrea, die Welt aus dem Roman des Autors ✅ |
| **Protagonistin** | Seldanna Blutblüte ✅ |

**Kurzbeschreibung (Pitch) 💡**
Man spielt den Aufstieg der Seldanna Blutblüte: einer adligen Tochter, die einst zum Vampir gewandelt wurde und seitdem unerkannt als Söldnerin unter den Menschen lebt. Sie ist überzeugt, dass ihr die Baronie zusteht, und erkämpft sich in der Grafschaft Jolore ihre Herrschaft, mit Kortum als Ziel. Sie sammelt einen Kreis loyaler Gefährten um sich, baut eine Burg zum Machtzentrum aus und führt ihre Truppe durch taktische Rundenkämpfe, in denen jeder Tod endgültig ist. Währenddessen geschieht im Hintergrund das, wovon der Roman erzählt: Dämonenkulte, Goblins und dunkle Magie breiten sich in Nymbrea aus.

**Arbeitstitel 💡:** „Blutblüte“. Ein Platzhalter, der jederzeit geändert werden kann.

---

## 2. Design-Säulen 💡

An diesen vier Grundsätzen wird jede Entscheidung gemessen:

1. **Jeder Kampf zählt.** Taktische Rundenkämpfe mit Gewicht. Wer fällt, bleibt tot, also muss man Verluste spüren und Entscheidungen bedenken.
2. **Herrschaft wird verdient.** Ruf, Ressourcen, Burg und Truppe wachsen sichtbar mit den Taten der Spielerin oder des Spielers.
3. **Menschen statt Figuren.** Benannte Gefährten mit Persönlichkeit, Beziehungen untereinander (Supports) und eigenen Geschichten.
4. **Die Welt hat Zähne.** Dark Fantasy: Macht hat ihren Preis, besonders Blutmagie und dunkle Magie.

---

## 3. Bezug zum Roman ✅

- Das Spiel spielt **parallel** zu den Ereignissen des Buches.
- Es erzählt **nicht** die Handlung des Buches nach.
- **Norn und Natalie Blackthorn treten nicht selbst auf.**
- 💡 **Parallelen und Echos**: Die Ereignisse des Buches wirken in die Welt hinein, ohne dass man sie miterlebt. Beispiele:
  - Gerüchte in Tavernen, z. B. über einen einfachen Söldner, den der König in den Adelsstand erhoben hat
  - Zunehmende Goblinüberfälle und Spuren von Dämonenkulten in Seldannas Gebiet
  - Briefe, Bekanntmachungen und Kodexeinträge, die Orte wie Hanera oder das Haus Blackthorn erwähnen
  - Thematische Spiegelung: Bindung, Macht durch Blut, Aufstieg in den Adel
- ❓ Was darf das Spiel auf keinen Fall vorwegnehmen (Spoiler, mögliche Fortsetzungen)?

---

## 4. Die Welt: Nymbrea

### 4.1 Geografie
Die Weltkarte liegt unter `docs/karte_nymbrea.webp`.

**Auf der Karte erkennbare Orte** (Schreibweise bitte prüfen):

| Ort | Lage (grob) | Bemerkung |
|---|---|---|
| **Berm** | Westen, südlich der Wüste | ✅ **Hauptstadt der Grafschaft Jolore**, Sitz von Gräfin Ophelia Windhold; Startregion |
| **Kortum** | Nordöstlich von Berm, Wüstenrand | ✅ **Seldannas späterer Sitz** (Ziel ihres Aufstiegs) |
| Nijash | Westliche Wüste | |
| Merkalm | Südöstlich von Berm | |
| Lether | Zentrum, am großen Fluss | |
| Hanera | Zentrum-Ost, nahe Bartorwald | Hauptstadt von Dorun (aus dem Buch) |
| Bartorwald / Bartor | Südlich von Hanera | |
| Kilael | Zentrum | |
| Durandar, Kantre-Wald | Nördlich von Hanera | |
| Imeras | Östlich von Hanera | |
| Narjan, Vinrae, Kestron | Zentral-Nord | |
| Unart, Finstar | Nordosten | |
| Marlvin, Herante, Ingunai | Norden | |
| Krentar, Lekog | Süden | |
| Berlans | Südosten | |

### 4.1a Grafschaft Jolore ✅
- **Hauptstadt:** Berm
- **Herrscherin:** Gräfin Ophelia Windhold
- **Seldannas Ziel:** die Baronie um **Kortum**, die sie als ihr rechtmäßiges Erbe betrachtet

**Die Stadt Berm** ✅
- Große, **reiche Handelsstadt** mit einer **Festung im Zentrum** (Sitz der Gräfin).
- Im **Südosten** fließt ein **Fluss** an der Stadt vorbei; dort liegt der **Flusshafen**.
- Wichtigste Teile: **Schmiede, Taverne, Händlerviertel, Hafenviertel, Festung, Kräutergärten, mehrere kleine Tempel** für verschiedene Glauben, **Kasernen und Wachhäuser**.
- Im Prototyp umgesetzt (Anordnung ist ein Vorschlag 💡): Stadttor im Nordosten (Richtung Umland und Kortum), dahinter Marktplatz und Händlerviertel mit Schmiede, Taverne, Tuchhändler, Juwelier und Gewürzhändler; Kaserne mit Übungsplatz und zwei Wachhäuser; Festung mit Bergfried in der Mitte; Tempelviertel im Westen; Wohnviertel und Kräutergärten im Süden; Hafenviertel mit Lagerhaus, Hafenmeisterei und Kai am Fluss im Südosten.
- ❓ Haben Taverne, Schmiede usw. eigene Namen? Gibt es bekannte Persönlichkeiten in Berm (außer der Gräfin), die auftreten sollen?

❓ **Offene Fragen zur Geografie:**
- Zu welchem Reich gehört Jolore? Ebenfalls zu Dorun, unter demselben König wie im Buch?
- Welche weiteren Baronien oder Lehen gehören zu Jolore?
- Wer herrscht derzeit über Kortum?
- Gibt es Regionen, die für das Spiel tabu sind, weil sie im Buch eine Rolle spielen?

### 4.2 Völker
| Volk | Rolle im Spiel | Status |
|---|---|---|
| Menschen | Hauptvolk, Verbündete und Gegner | ✅ |
| Vampire | Adel, Verbündete und Gegner; Seldanna selbst ist eine | ✅ |
| Dämonen | Bedrohung, Gegner, Quelle dunkler Magie | ✅ |
| Goblins | Gegner, evtl. auch Händler oder Verbündete 💡 | ✅ |
| Vesperiden | Eigenes Volk, **vorerst zurückgestellt** | ⏸ später |

### 4.3 Magie
- **Blutmagie** ✅: selten, Familienmagie der Blutblüten
- **Dunkle Magie** ✅: verbunden mit Dämonen
- ❓ Welche weiteren Magiearten gibt es?
- ❓ Wie funktioniert Magie in Nymbrea grundsätzlich: angeboren, erlernt, an Götter gebunden?
- ❓ Was kostet Blutmagie? Eigenes Blut, fremdes Blut, Lebenszeit?

### 4.4 Gesellschaft und Alltag ❓
- Adelsränge (König → Graf → Baron …?)
- **Währung** ✅: Bezahlt wird in **Bronze, Silber und Gold**. 10 Bronze = 1 Silber, 100 Silber = 1 Gold (1 Gold = 1000 Bronze). Im Spiel als „1 G 23 S 4 B“ angezeigt.
  - ❓ Haben die Münzen eigene Namen (z. B. nach der Gräfin oder dem Reich)? Gelten sie überall in Nymbrea?
- Religion und Götter: siehe 4.5
- Technologiestand (Armbrüste? Schießpulver?)

### 4.5 Götter und Glauben
- **Redagros**, Gott der Bürde ✅
- **Lynera**, Göttin der Magie ✅
- **Berinte**, Göttin der Vernunft ✅
- In Berm hat jeder der drei einen kleinen Tempel ✅
- ❓ Gibt es weitere Götter? Wie stehen die Glaubensrichtungen zueinander, und wie zu Vampiren und Dämonen?
- 💡 Spielidee: Priester (vor allem der Lynera) könnten Seldannas wahre Natur erahnen und auf den Verdacht-Wert (5.2) einwirken.

---

## 5. Protagonistin: Seldanna Blutblüte ✅

### 5.1 Steckbrief
- **Alter:** 85 Jahre
- **Wesen:** **Vampir**, von den Menschen unentdeckt ✅
- **Herkunft:** einst Tochter einer Adelsfamilie, dann zum Vampir gewandelt ✅
- **Heute:** lebt als **Söldnerin** unter den Menschen ✅
- **Antrieb:** Sie ist überzeugt, dass ihr die Baronie zusteht (Kortum) ✅
- **Aussehen:** feuerrote, lange, glatte Haare; feuerrote, schräg gestellte Augen, die manche katzenhaft nennen
- **Kleidung:** meist funktionelle Lederrüstung mit viel Bewegungsfreiheit; bei Hofe schwarze oder rote Kleider
- **Tageslicht** macht ihr nichts aus, sie ist besonders ✅
- **Blut:** muss häufiger trinken, im Kampf oder außerhalb ✅
- **Kampf:** herausragende Schwertkämpferin mit zwei Schwertern
- **Magie:** Blutmagie, Familienerbe und Namensgeberin der Blutblüten
- **Wesen:** kampfeslustig und aufbrausend; regiert aggressiv, aber nicht tyrannisch, und ihre Leute lieben sie
- **Gegenpol:** sehr loyal, liebt den Frieden ihres Zuhauses und die Natur
- **Leidenschaften:** Kunstsammlerin (vor allem Statuen und Schmuck aus allen Ländern), sehr eitel und auf ihre Schönheit bedacht

❓ **Offen zu Seldannas Vergangenheit:**
- Wer hat sie gewandelt, und warum?
- Was geschah mit ihrer Familie und der Baronie? Wurden sie gestürzt, ausgelöscht, enteignet?
- In welchem Alter wurde sie gewandelt? Wie alt wirkt sie heute?
- Ernst kennt ihr Geheimnis ✅ (siehe 7.4). Weiß sonst noch jemand davon?

### 5.2 Übersetzung ins Gameplay 💡
| Charakterzug | Mechanik-Idee |
|---|---|
| **Unentdeckter Vampir** | **Verdacht-System:** Offene Blutmagie, Trinken vor Zeugen oder auffälliges Verhalten (z. B. Meiden der Sonne) erhöhen den Verdacht in einer Region. Zu viel Verdacht führt zu Jägern, Rufverlust oder Story-Konsequenzen. Im Kampf ist mehr Macht möglich, wenn man das Risiko eingeht. |
| Vampir: Blutdurst | **Blutdurst-Leiste:** Seldanna muss sich nähren (Gegner, Tiere, Freiwillige, Blutkonserven aus der Burg). Hungrig wird sie stärker, aber unberechenbarer; satt ist sie ausgeglichen. |
| Vampir: Biss | 💡 **Blutbund** (Parallele zum Buch): Seldanna kann ausgewählte Gefährten durch einen Biss an sich binden. Das bringt starke Boni und Fähigkeiten, aber auch Abhängigkeit und Konsequenzen in Beziehungen und Story. |
| Söldnerin | Der Einstieg als Hauptfrau einer kleinen **Söldnerkompanie**. Aufträge, Sold und Ruf als Söldner bilden die frühe Wirtschaft, bevor es eine Burg gibt. |
| Zwei Schwerter | Eigene Waffenklasse „Doppelklingen“: mehrere schwächere Treffer, gut gegen leichte Rüstung, schlecht gegen Platte |
| Blutmagie | Im Prototyp: **Blutdorn** (Fernangriff, kostet 4 LP) und **Aderlass** (Biss, heilt die Hälfte des Schadens). Allgemein: Zauber kosten **Lebenspunkte statt Mana**: mächtig, aber riskant bei Permadeath. Spätere Fähigkeiten können Blut von Gegnern ernten. |
| Kampfeslustig, aufbrausend | **Zorn-Leiste**: steigt, wenn sie trifft oder getroffen wird, und schaltet starke Angriffe frei. In Dialogen gibt es „aufbrausende“ Antwortoptionen mit eigenen Folgen. |
| Aggressiv, aber geliebt | Herrschaftsentscheidungen wirken auf zwei Achsen: **Furcht** und **Zuneigung** des Volkes |
| Kunstsammlerin | **Sammelsystem**: Kunstwerke finden, kaufen oder erbeuten und in der Burg ausstellen. Das bringt Ruf, Moral und Boni. |
| Eitel | Kosmetische Ausrüstung und Kleider für höfische Szenen. Höfische Kleidung beeinflusst Verhandlungen. |
| Liebt Natur und Frieden | Ruhige Momente in der Burg, Gespräche mit Gefährten, Gärten als Burgausbau |

---

## 6. Handlung

### 6.1 Rahmen ✅
Das Spiel erzählt **Seldannas Aufstieg zur Herrschaft**. Es beginnt also, bevor sie die gefestigte, geliebte Baronin aus dem Steckbrief ist.

### 6.2 Grobstruktur 💡 (nur Vorschlag, bitte frei verwerfen)
- **Ausgangslage ✅:** Seldanna lebt unerkannt als Söldnerin in der Grafschaft Jolore. Sie ist **gerade erst nach Berm gekommen**, aus ihrer „Heimat“, einem **Dorf in der Nähe** (❓ Name und Lage des Dorfes? Lebte sie dort offen oder versteckt?). Sie hält sich für die rechtmäßige Erbin der Baronie Kortum.
- **Prolog 💡:** ein Söldnerauftrag in oder um Berm, der sie auf eine Spur zu Kortum bringt. Ein Ereignis zwingt sie zum Handeln (❓ welches?).
- **Akt 1, Fuß fassen 💡:** Aufbau der eigenen Söldnerkompanie, erste Gefährten, Aufträge für Gräfin Ophelia Windhold, um sich Ansehen zu verdienen
- **Akt 2, Macht ausbauen 💡:** Anspruch auf Kortum (erkämpft, verliehen oder beides), Kortum als Sitz und Burg zum Ausbauen; Ruf bei Fraktionen, Bündnisse, Rivalen in der Nachbarschaft; Goblins und Kultisten tauchen vermehrt auf (Echo des Buches)
- **Akt 3, Die Prüfung:** Eine große Bedrohung, die mit der Dämonenhandlung des Buches verbunden ist, stellt alles auf die Probe.
- **Epilog:** Seldanna als Baronin. Der Zustand ihres Reiches spiegelt die Entscheidungen der Spielerin oder des Spielers.

❓ Gibt es einen Antagonisten oder eine Rivalin? 💡 Naheliegend wäre der derzeitige Herr von Kortum, oder wer auch immer Seldannas Familie die Baronie genommen hat. Auch ihr Erschaffer (der Vampir, der sie gewandelt hat) wäre ein starker Kandidat.
❓ Wie steht Gräfin Ophelia Windhold zu Seldanna: Gönnerin, Hindernis oder beides?

---

## 7. Gameplay-Systeme

### 7.1 Overworld
- Isometrische, **frei begehbare** Gebiete (Städte, Wälder, Dungeons, Umland) ✅
- Interaktion mit NPCs, Truhen, Türen und Objekten
- Fähigkeiten außerhalb des Kampfes (z. B. Schlösser knacken, Spuren lesen, Einschüchtern) ✅
- **Eine große, zusammenhängende Karte** ✅ (Entscheidung des Inhabers): Die Spielwelt ist durchgehend begehbar, ohne getrennte Gebiete und ohne Reisekarte. Zufallsevents finden direkt in der Welt statt. Technisch wird später nur der Teil der Welt geladen und gezeichnet, der gerade in der Nähe ist, damit es im Browser flüssig bleibt.
- 💡 Kampfbeginn: zuerst Wechsel in eine **eigene Kampfkarte**, später evtl. Kampf direkt auf der Overworld
- **Stand im Prototyp** ✅ (Grundgerüst, Inhalte sind Platzhalter):
  - **Berm und Umland sind eine zusammenhängende Karte** ✅: Man läuft einfach durchs Stadttor, ohne Ladepause und ohne Taste. Das Umland liegt im Nordosten vor dem Tor: Straße nach Kortum, Bach mit Brücke (Goblin-Hinterhalt), Bauernhof mit Feldern, Wald mit dem Lager der Wegelagerer, Hügel. Der große Fluss fließt an Umland und Stadt vorbei.
  - **Stadt Berm** (siehe 4.1a): Stadtviertel werden beim Betreten angezeigt.
  - Neue Regionen (z. B. der Weg nach Kortum und Kortum selbst) werden an diese Karte angebaut.
  - **Gebäude sind begehbar:** Beim Hineingehen verschwindet das Dach und die vorderen Wände werden niedrig, sodass man den Innenraum mit Möbeln und Personen sieht. Steht Seldanna hinter einem Gebäude, wird es durchscheinend. Manche Wohnhäuser sind verschlossen.
  - **Stadtleben:** Bewohner laufen umher (Wachen auf Streife, Bürger, Hafenarbeiter, Kinder, Gärtner), Händler stehen an ihren Ständen. Viele sagen kurze Sätze in Sprechblasen; wichtige Personen haben ganze Gespräche (Wirt, Schmied, Hauptmann, Priester, Kräuterfrau, Hafenmeister, Juwelier, Festungswache).
  - **Karte** (Taste M): Übersicht über das Gebiet mit Gebäuden, Vierteln, Ausgängen, wichtigen Personen und Seldannas Position.
  - 💡 Später: Tag und Nacht mit Tagesablauf der Bewohner (abhängig von den Vampirregeln), Aufträge von Stadtbewohnern.
  - **Auf der Karte läuft nur Seldanna** ✅ (Entscheidung des Inhabers). Ihr Gefolge sieht man in einer **Übersicht**, die man jederzeit aufrufen kann (Taste G oder Knopf „Gefolge“): Werte mit Boni durch Ausrüstung, Ausrüstung anlegen und ablegen, gemeinsames Inventar, Geld und die Gefallenen.
  - **Händler** (im Prototyp): Schmied (Waffen, Rüstungen, Waffen schärfen), Kräuterfrau (Heilmittel), Juwelier (Schmuck) und der fahrende Händler vor dem Tor. Handel startet aus dem Gespräch heraus.
  - Steuerung: Klick (Wegfindung) oder WASD/Pfeiltasten; E/Leertaste spricht an; G öffnet das Gefolge; M die Karte; Esc das Menü.
  - Gespräche mit Antwortmöglichkeiten; Antworten können **Merker** setzen (z. B. „Auftrag angenommen“) und Kämpfe starten.
  - Betritt die Gruppe bestimmte Bereiche, startet ein Ereignis (Beispiel: Goblin-Hinterhalt an der Brücke, mit Möglichkeit zum Rückzug).
  - Kampf → nach dem Sieg zurück in die Oberwelt; EXP, Stufen und Gefallene bleiben erhalten (Permadeath).
  - Kleine Nebenaufgabe als Beispiel: Die Bäuerin bittet um Hilfe gegen Wegelagerer.
  - Alle Gebiete, Figuren und Gespräche stehen in Datendateien (`game/data/orte/`, `game/data/dialoge.json`) und können ohne Programmierkenntnisse umgeschrieben werden. **Die jetzigen Texte sind Platzhalter** ❓ – Inhalt und Ton bestimmt der Autor.

### 7.2 Kampf ✅
- Rundenbasiert auf einem **isometrischen Raster**, inspiriert von Fire Emblem und Final Fantasy Tactics
- **Zugsystem: Initiative** wie bei Final Fantasy Tactics ✅. Jede Einheit sammelt Initiative nach ihrem Tempo-Wert und ist bei 100 am Zug. Bewegen und Handeln kostet 100, nur eines davon 80, nichts tun 60. Eine Leiste zeigt die kommenden Züge.
- **Gefahrenzone**: Fährt man mit der Maus über einen Gegner, zeigen orange Felder, wo er im nächsten Zug angreifen kann ✅ (im Prototyp)
- **Kampfvorschau** vor jedem Angriff: Schaden, Treffer- und Kritchance, Gegenangriff ✅ (im Prototyp)
- **Permadeath:** Gefallene Gefährten sind für diesen Spielstand dauerhaft tot ✅
  - Stirbt Seldanna, ist das Spiel verloren.
  - 💡 Ist ein Gefährte für die Story wichtig, wird er „schwer verwundet“ und verlässt die Truppe dauerhaft, statt zu sterben.
- 💡 Höhenstufen, Deckung, Blickrichtung (Angriffe von hinten oder der Flanke sind stärker)
- 💡 Statuseffekte: Blutung, Gift, Brand, Furcht, Betäubung …
- 💡 Siegbedingungen: alle besiegen, Anführer besiegen, überleben, entkommen, eskortieren

### 7.3 Effektivitäten 💡
- **Waffe gegen Rüstung:** Schadensarten Hieb, Stich und Wucht gegen die Rüstungsklassen Stoff, Leder, Kette und Platte
- **Waffe gegen Waffe:** ein Waffendreieck (z. B. Schwert > Axt > Speer > Schwert); Bögen sind stark gegen fliegende Gegner
- **Magie gegen Magie:** Schulen mit Stärken und Schwächen (abhängig von 4.3 ❓)
- **Gegen Völker:** z. B. Silber gegen Vampire, Weihe gegen Dämonen
- Alle Werte liegen in bearbeitbaren Tabellen und lassen sich ohne Programmierung anpassen.

### 7.4 Gefährten und Truppe ✅
- Breiter Cast **benannter Einheiten** mit Persönlichkeit, Hintergrund und **Supports** (Beziehungen untereinander mit Gesprächen und Kampfboni)
- **Generische Einheiten** können angeworben werden, spätestens nach Aufstieg in höhere Adelsränge
- 💡 Klassen mit Aufstiegen (z. B. Söldner → Klingenmeister)

#### Gefährten am Anfang ✅
**Ernst**, Seldannas rechte Hand (Mensch)
- Rolle: **Tank** mit Schwert und Schild
- Wesen: loyal und unerbittlich ehrlich
- Liebt: frisches Brot und den Krach der Stadt
- **Weiß als Einziger der drei, dass Seldanna ein Vampir ist** ✅

**Inira**, Söldnerin und Bogenschützin (Mensch)
- Wesen: sarkastisch, zynisch, unglaublich dreist; sehr von sich überzeugt, ohne es raushängen zu lassen; cool und abgebrüht
- Liebt (entgegen ihrer Art): die Stille der Natur, hat am liebsten ihre Ruhe
- Folgt Seldanna, weil sie von ihr einmal gerettet wurde und „eine Schuld zu bezahlen hat“

**Kert**, Axtkämpfer (Mensch)
- Wesen: rauer Bursche, ehrlich, rau aber respektvoll; oft in Schlägereien verwickelt, wenn ihm jemand krumm kommt
- Folgt Seldanna und Ernst aus Loyalität und Eigennutz: Sie retten ihn oft, wenn er die falschen Leute verprügelt

**Seldannas Geheimnis** ✅: Inira und Kert wissen nicht, dass sie ein Vampir ist. Nur Ernst weiß es.

❓ **Später:** Aussehen und Alter der drei (im Spiel noch Platzhalter), Gespräche.

💡 **Was sie bei Lehrern lernen können** (`units.json → lernbar`): Ernst Speer und Axt, Inira Schwert, Kert Speer und Schwert, Seldanna alles.

💡 **Ideen:** Ernst, Inira und Kert kommentieren Orte und Ereignisse (Ernst blüht auf dem Markt auf, Inira im Wald); eine Nebenmission, in der Kert die falschen Leute verprügelt hat.

### 7.5 Fortschritt
- **EXP und Level** ✅ (im Prototyp umgesetzt)
  - Acht Werte mit **Wachstumsraten** ✅: LP, Stärke, Magie, Geschick, Tempo, **Glück**, Verteidigung, Resistenz. Bewegung wächst nicht.
  - **Stufenaufstieg wie bei Fire Emblem** ✅: Für jeden Wert wird gegen seine Wachstumsrate gewürfelt; bei Erfolg +1.
  - Jede Figur hat ein eigenes Wachstumsprofil (z. B. Seldanna: Tempo 65 %, Geschick 60 %; Kert: LP 95 %, Stärke 60 %). Werte in `game/data/units.json`.
  - EXP pro Kampf (nur Spielereinheiten): 10 für Schaden, 30 für einen besiegten Gegner, +40 für Bosse, 1 ohne Schaden; ±1 bzw. ±3 pro Stufenunterschied. Bei 100 EXP folgt der Aufstieg. Werte in `game/data/rules.json → erfahrung`.
  - **Glück** ✅: erhöht Trefferchance (+Glück/2) und Ausweichen (+Glück) und senkt die Chance, kritisch getroffen zu werden (−Glück).
  - 💡 Höchststufe 20 (eingestellt), Werte-Obergrenzen und Klassenaufstiege später
  - ❓ Später: Wie werden Gegner mit höherer Stufe stärker? (automatisch über Wachstumsraten oder von Hand festgelegt)
- **Skillbäume** pro Charakter ✅, 💡 mit einem persönlichen Zweig je benanntem Gefährten
- **Fähigkeiten** im und außerhalb des Kampfes ✅

### 7.5a Waffenränge und Lehrer ✅
- Jeder Gefährte hat je Waffenart einen **Waffenrang** ✅. Am Anfang sind die Ränge niedrig (alle beginnen mit einer Waffenart auf E).
- **Ränge steigen durch Treffer** ✅: Jeder Angriff, der trifft, gibt **1 Punkt** (auch Gegenangriffe; 💡 mehrere Schläge in einem Angriff zählen zusammen als ein Punkt).

| Rang | E | D | C | B | A | S (Maximum) |
|---|---|---|---|---|---|---|
| ab Punkten ✅ | 1 | 31 | 71 | 121 | 181 | 251 |

- 💡 Bessere Waffen verlangen einen Mindestrang (z. B. Stahlschwert: D).
- **Neue Waffenarten** lernt man bei **Lehrern**, die man in der Welt finden muss ✅.
  - Der Spieler entscheidet, **wer was lernt**. Jeder Lehrer bringt aber nur **ein einziges Mal** höchstens **eine** Waffe bei, danach ist er gesperrt ✅.
  - Der Gefährte trainiert danach und **fehlt eine Weile im Kampf** ✅. 💡 Zurzeit 3 Tage im Spiel (siehe 7.10a).
  - **Auch Seldanna kann lernen** ✅: Solange kämpft die Gruppe ohne sie, und **Hauptmissionen sind nicht möglich** ✅. 💡 Auf der Karte läuft dann ein Gefährte an ihrer Stelle; mindestens einer muss immer bei der Gruppe bleiben.
  - Im Prototyp zwei Platzhalter-Lehrer: ein Veteran am Hafen (Schwert, Axt, Speer) und eine Jägerin westlich der Hügel (Bogen, Speer). Einstellbar in `game/data/lehrer.json`.
- **Später** ✅:
  - Weitere Lehrer, z. B. **Magielehrer**.
  - **Nicht jeder kann alles lernen**, jede Figur hat ihre eigene Liste (umgesetzt, Vorschlag siehe 7.4).
  - Eine **Kaserne in der Burg**: Dort geht das auch, dauert aber länger und kostet Ressourcen.

### 7.6 Gegenstände
- **Inventar** ✅. Im Prototyp ein **gemeinsames Inventar** für die ganze Gruppe; Heilmittel daraus kann jede Einheit im Kampf benutzen (kostet die Aktion des Zuges). 💡 Später: Jede Einheit trägt wenige Plätze bei sich, der Rest liegt im Tross oder im Lager.
- **Ausrüstung** ✅ (Entscheidung des Inhabers, im Prototyp umgesetzt): zehn Plätze je Gefährte: **Waffe, Schild, Hut, Oberteil, Hose, Schuhe, zwei Ringe, Kette, Amulett**.
  - **Zweihändige Waffen** belegen Waffen- und Schildplatz ✅. 💡 Im Prototyp zweihändig: Doppelklingen, Bögen, Streitaxt.
  - 💡 Das **Oberteil** bestimmt die Rüstungsklasse (Stoff, Leder, Kette, Platte, siehe 7.3). Alle Plätze können Werte ändern (z. B. Eisenschild: VER +2, TEM −1).
  - Es wird verschiedene Waffen, Rüstungen und Schmuckstücke geben ✅. 💡 Seltene Schmuckstücke als Sammelobjekte für Seldanna.
  - Stirbt ein Gefährte, landet seine Ausrüstung im **Lager** ✅.
- **Waffenhaltbarkeit** ✅ (im Prototyp umgesetzt): Jeder Angriff kostet Haltbarkeit ✅. Die genauen Werte legen wir später fest ❓ (zurzeit 1 pro Angriff, auch bei Gegenangriffen). 💡 Bei 0 ist die Waffe **stumpf**; die Einheit kämpft dann mit bloßen Fäusten, bis der **Schmied** sie schärft. 💡 Gegnerwaffen nutzen sich nicht ab.
- **Beute** (im Prototyp): Besiegte Gegner lassen Geld und manchmal Gegenstände fallen (Goblinohren, Heiltränke …). Gutgeschrieben wird sie nur bei einem Sieg.
- **Lager** ✅ in der Burg. 💡 Solange es keine Burg gibt, ist es in der Gefolge-Übersicht überall erreichbar.
- **Handel** ✅ (im Prototyp umgesetzt): kaufen, verkaufen, Waffen schärfen. Händler zahlen beim Ankauf nur einen Teil des Preises (meist die Hälfte). 💡 Preise hängen vom Ruf und von Ereignissen ab (Krieg → teures Eisen).
- 💡 Startausstattung: 35 Silber, 3 Heiltränke, 2 Kräuterverbände.
- Alle Gegenstände, Preise und Händler stehen in `game/data/items.json`, `weapons.json` und `haendler.json`. **Namen, Preise und Werte sind Platzhalter** ❓ und können frei geändert werden.

### 7.7 Burg und Herrschaft ✅
- Eine Burg wird erworben und **schrittweise ausgebaut**, ohne freien Bau: Gebäude werden auf festen Plätzen errichtet und verbessert.
- 💡 Gebäude-Ideen: Schmiede, Kaserne, Lazarett, Lager, Ställe, Kapelle, Bibliothek, Galerie (Kunstsammlung), Gärten, Kerker, Blutsanktum (Blutmagie)
- **Ressourcenmanagement** ✅: 💡 Gold, Nahrung, Holz, Stein, Eisen, evtl. eine seltene Ressource wie „Blutkristalle“
- Unterhalt für Truppe und Burg

### 7.8 Ruf und Beziehungen ✅
- **NPC-Beziehungen**: Zuneigung oder Abneigung einzelner Figuren
- **Ruf** bei Fraktionen und Regionen. 💡 Für das eigene Volk gibt es zusätzlich die Achsen Furcht und Zuneigung.

### 7.9 Missionen ✅
- **Hauptmissionen** gehen nur mit Seldanna ✅. In den Kampfkarten steht dafür `"hauptmission": true`. 💡 Im Prototyp ist das der Goblin-Hinterhalt; die Wegelagerer sind eine Nebenmission.
- Hauptquests (Story), Nebenquests, Gefährtenquests, Aufträge von Fraktionen
- **Questbuch** ✅ (Taste Q): offene Quests mit Ziel, Restzeit und Belohnung, dazu Neuigkeiten und abgeschlossene Quests. Ziele sind auf der Karte markiert.
- **Fristen** ✅: Ein Teil der Quests läuft ab, manche werden nur in einem bestimmten Zeitraum angeboten. Zu spät zu sein hat Folgen in der Welt. 💡 Hauptquests laufen nie ab. Wer das Ziel rechtzeitig erreicht hat, darf sich mit der Abgabe Zeit lassen.
- **Verschiedene Siegbedingungen** ✅: alle besiegen, den Anführer besiegen, eine Zahl von Zügen durchhalten, jemanden beschützen. 💡 Später: ein Feld erreichen, etwas stehlen, fliehen.
- 💡 **Quests im Prototyp** (Platzhalter, `game/data/quests.json`):
  - Der Weg nach Kortum (Hauptquest, ohne Frist)
  - Gestohlene Wintervorräte (Bäuerin, 4 Tage). Zu spät: Essen kostet in Berm 10 Tage lang das Doppelte.
  - Der überfällige Wagen (Hafenmeister, nur an Tag 2 bis 6, dann 2 Tage Zeit; Kaufmann beschützen). Zu spät: 7 Tage lang höhere Preise.
  - Prämie auf Goblinohren (Hauptmann, 6 Tage, wiederholbar)

### 7.10 Zufallsevents ✅
- **Zufällige Begegnungen** ✅ (im Prototyp umgesetzt): im Umland beim Laufen, nachts häufiger. 💡 Goblins, Wegelagerer, Krämer, hungrige Reisende, geplünderter Karren, Nebel. Kämpfen kann man meist mit einem Umweg vermeiden, der aber Stunden kostet. Die Gegner haben ungefähr die Stufe der Gruppe. Einstellbar in `game/data/ereignisse.json`.
- **Ereignisse mit Zeitfenster** ✅: 💡 im Prototyp ein Markttag alle 7 Tage (15 % günstiger).
- Auf Reisen (Überfälle, Händler, Fundstücke), in der Burg (Streit, Krankheit, Besuch), in der Welt (Echos des Buches)

### 7.10a Zeit, Proviant und Rasten ✅
- Die Welt rechnet in **Tagen** ✅. Warten soll immer etwas kosten (Nahrung, Fristen), damit man nicht einfach drei Tage auf eine Ausbildung wartet ✅.
- 💡 Zeit vergeht beim Gehen (rund 65 Felder = 1 Stunde), Kämpfen (2 Stunden) und Rasten, nie beim Lesen oder Stehenbleiben.
- 💡 **Proviant:** Jeder Anwesende isst eine Portion am Tag. Reicht es nicht, hungert die Gruppe: Stärke, Geschick und Tempo sinken im Kampf um 1 pro Hungertag (höchstens 3).
- 💡 **Rasten** im Feldlager (4 Stunden oder bis zum Morgen, kostet Proviant, 25 % Gefahr eines Überfalls) oder in der Taverne (bis zum Morgen, 2 Silber pro Kopf, mit Essen, sicher).
- 💡 Ausbildung bei Lehrern dauert 3 Tage. Wer in Ausbildung ist, isst beim Lehrer.
- ❓ Isst Seldanna als Vampir überhaupt normales Essen, oder tut sie nur so? Zurzeit zählt sie beim Proviant mit.
- Einstellbar in `game/data/rules.json → zeit`.

### 7.10b Energie, Feldlager und Kampfgruppe ✅
- **Energie** ✅: Gefährten werden müde und müssen rasten, Seldanna nie. 💡 Ein Kampf kostet 25 von 100, dazu 2 pro Stunde unterwegs. Unter 50 „müde“ (−1), unter 20 „erschöpft“ (−3 auf Stärke, Geschick, Tempo, Verteidigung).
- **Wer pausiert, bekommt keine EXP** ✅. Eine gute Balance zu finden, gehört zum Spiel; ohne breiten Cast muss man eben rasten.
- **Kampfgruppe** ✅: Anfangs kommen vier mit in den Kampf (💡 Seldanna eingeschlossen), mit dem Fortschritt der Story mehr. 💡 Im Prototyp fünf nach dem Sieg über die Goblins. Wer in Reserve ist, begleitet Seldanna, kämpft aber nicht. Einstellbar in `game/data/kampagne.json → kampfplaetze`.
- **Feldlager** ✅ (Taste R im Umland): Steht auf der Karte, bis es abgebaut wird. Dort legt man fest, wer bleibt und wer mitkommt. Bis ein Lager steht, begleiten alle Seldanna. 💡 Bei einem Überfall kämpfen auch die mit, die dort warten.
- **Taverne** ✅: Dort bleibt nur, wen man ausdrücklich zurücklässt. 💡 2 Silber pro Tag und Kopf; ist das Geld alle, kommen sie zur Gruppe zurück.
- Der endgültige Tod bleibt ✅.
- 💡 Ideen: Söldner zum Anwerben in Tavernen, damit ein breiter Cast entsteht; Inira und Kert könnte auffallen, dass Seldanna nie müde wird.
- Einstellbar in `game/data/rules.json → energie`.

### 7.10c Blutdurst und Verdacht ✅
- Seldanna muss häufiger trinken ✅. 💡 Die Blutanzeige sinkt um 2 pro Stunde; durstig −1, ausgehungert −3 auf Stärke, Geschick, Tempo, Magie.
- **Im Kampf** ✅: 💡 jeder treffende Aderlass bringt 20 Blut, gutgeschrieben nach einem Sieg.
- **Außerhalb** ✅ (Taste T bei einfachen Leuten): bringt mehr Blut, zieht aber **Reaktionen der Umgebung** nach sich ✅. 💡 Jeder Zeuge kann es bemerken, nachts seltener. Das Spiel zeigt vorher, wie groß die Gefahr ist. Von Kindern und wichtigen Personen trinkt sie nicht.
- 💡 **Verdacht** (0 bis 100, sinkt um 4 am Tag): ab 25 Gerüchte, ab 50 höhere Preise, ab 75 Kopfgeldjäger im Umland.
- 💡 Wer das Geheimnis nicht kennt (Inira, Kert), wird vorher unter einem Vorwand fortgeschickt.
- ❓ Aderlass ist ein Biss mitten im Kampf: Warum schöpfen Inira und Kert dabei keinen Verdacht?
- ❓ Was geschieht mit den Gebissenen? Erinnern sie sich?
- Einstellbar in `game/data/rules.json → blutdurst` und `verdacht`.

### 7.11 Lernende Gegner ✅
- Regelbasierte, **adaptive KI**, kein maschinelles Lernen:
  - Gegner merken sich die bevorzugten Taktiken (z. B. viel Feuermagie → Feuerresistenz).
  - Gegner erkennen Schlüsseleinheiten (Heiler, Seldanna) und konzentrieren sich darauf.
  - Wiederkehrende Rivalen „erinnern“ sich an frühere Begegnungen.

### 7.12 Weitere Systeme 💡
- **Speichern und Laden** ✅ (im Prototyp): drei Speicherplätze plus ein automatischer Spielstand vor jedem Kampf; „Fortsetzen“ im Hauptmenü lädt den neuesten. Bei einer Niederlage kann der automatische Spielstand geladen werden. Im Browser liegen die Spielstände im Speicher des Browsers. 💡 Ironman-Modus
- **Tag-/Nacht-Zyklus** (Licht wechselt im Prototyp mit der Uhrzeit): Tageslicht schadet Seldanna nicht ✅. Quests und Ereignisse können an Tag oder Nacht gebunden sein (technisch vorbereitet).
- **Kodex/Lexikon** mit Lore-Einträgen zu Nymbrea
- **Journal** und Kartenansicht
- **Schwierigkeitsgrade**
- **Mehrsprachigkeit** Deutsch/Englisch von Anfang an
- **Debug-Menü** für Tests

---

## 8. Vertical Slice (erstes spielbares Ziel) 💡

**Ort:** Berm und Umgebung
**Umfang:** ca. 1–2 Stunden Spielzeit
- Prolog und Beginn von Akt 1
- 1 Stadt (Berm), 1 Umlandgebiet, 1 kleiner Dungeon
- Seldanna und 3–4 benannte Gefährten
- 4–6 Kämpfe, darunter ein Bosskampf
- Grundversionen aller Kernsysteme: Kampf, Inventar, Ausrüstung, EXP, ein kleiner Skillbaum, Handel, einige Quests, eine erste Burgstufe, Speichern

---

## 9. Technik ✅ / 💡
- **Godot 4.8** (neueste stabile Version, Stand Dez. 2026), **GDScript**
- Isometrische TileMaps
- **Datengetrieben:** Waffen, Gegner, Items, Klassen und Effektivitäten liegen in eigenen Datendateien und Tabellen, die ohne Code bearbeitet werden können.
- Dialoge über ein Dialog-Plugin (z. B. *Dialogue Manager*), geschrieben fast wie ein Drehbuch
- Versionsverwaltung mit Git und GitHub
- Automatisierte Tests für Regeln (Schadensformeln, Effektivitäten)

## 10. Grafik und Audio
- Vorerst **Platzhalter** (frei lizenzierte isometrische Asset-Packs, z. B. von Kenney.nl oder itch.io; Lizenzen dokumentieren)
- Später: eigene oder beauftragte Grafiken und Musik
- ❓ Stilrichtung: Pixelart oder gemalt?

---

## 11. Rechtliches
- ❓ Verlagsvertrag prüfen: Liegen Spiele- und Merchandisingrechte (Nebenrechte) beim Verlag?

---

## 12. Offene Fragen (gesammelt)

**Beantwortet ✅**
- Seldanna ist ein Vampir, unentdeckt unter den Menschen, einst adlige Tochter, heute Söldnerin.
- Berm ist die Hauptstadt der Grafschaft Jolore unter Gräfin Ophelia Windhold; Kortum wird Seldannas Sitz.
- Berm: reiche Handelsstadt, Festung im Zentrum, Fluss mit Hafen im Südosten; Götter Redagros, Lynera, Berinte; Seldanna ist gerade erst aus ihrem Heimatdorf nach Berm gekommen.
- Eine große, zusammenhängende Weltkarte.
- Währung: Bronze, Silber, Gold (10 Bronze = 1 Silber, 100 Silber = 1 Gold).
- Auf der Karte läuft nur Seldanna; das Gefolge zeigt eine eigene Übersicht.
- Waffenränge, einmalige Lehrer in der Welt, später eine Kaserne in der Burg.
- Erste Gefährten: Ernst, Inira und Kert (siehe 7.4).
- Zehn Ausrüstungsplätze; Zweihandwaffen belegen den Schildplatz; Ausrüstung Gefallener kommt ins Lager.

**Wichtig für die nächsten Schritte**
1. **Vampirregeln in Nymbrea:** Seldanna verträgt Tageslicht, weil sie besonders ist ✅. Gilt das auch für andere Vampire, und warum ist sie anders? Erinnern sich Gebissene? Was bewirkt der Biss (Bindung wie bei Natalie und Norn)? Wie entsteht ein Vampir?
2. **Seldannas Vergangenheit:** Wer hat sie gewandelt? Was geschah mit ihrer Familie und Kortum? Wer herrscht dort heute?
3. **Auslöser:** Welches Ereignis bringt die Handlung ins Rollen?
4. **Blutmagie** und weitere Magiearten
5. Offene Punkte zu Ernst, Inira und Kert (siehe 7.4)
6. **Antagonist bzw. Rivale**
7. Zu welchem Reich gehört Jolore?

**Später**
- Fraktionen, Religion, Namen der Münzen, Adelsränge
- Spoiler-Grenzen zum Buch
- Grafikstil
- Vesperiden
- Rechtliches (Nebenrechte)
