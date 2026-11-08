# is_deco – Industrial Survival Decoration

Deko-Mod für **Industrial Survival**: Lampen, Wand-Poster, Möbel und das
tägliche Toilettengang-System.

Marke: Im Spiel taucht nirgends „Steffes Industries" auf, maximal **STI**
(z. B. auf dem Poster `poster_sti`). Alle Texturen sind selbst gezeichnet
(16×16, PIL), die Poster sind 64×32-Pixelbilder aus dem Repo-Vorlagenordner.

## Inhalt

### Lampen
| Node | Aussehen | Licht |
|------|----------|-------|
| `is_deco:crystal_lamp` | Höhlenkristall-Lampe (Block) | 12 |
| `is_deco:torch_lamp` | Block im Fackel-Look | 13 (wie eine Fackel) |
| `is_deco:glowstone_lamp` | Glowstone-Look | 14 (Maximum) |
| `is_deco:mese_lamp_off` / `_on` | Lampe mit Mesecon in der Mitte | 0 / 14 |

Die Mesecon-Lampe nutzt die echte **mesecons-API**: Sie ist als `effector`
registriert (`mesecon.register_node`) und wird von `mesecon.rules.alldirs`
aus allen Richtungen versorgt. Bei Signal wird `_off` → `_on` getauscht
(`action_on` / `action_off`). Ein Schalter/Knopf/Leitung in der Nachbarschaft
genügt.

### Poster
`is_deco:poster_nacht`, `is_deco:poster_sonnenaufgang`, `is_deco:poster_sti`
– als wandmontierte Nodebox (Thin Panel, 1,0 breit × 0,5 hoch, passt zum
2:1-Format 64×32). An Wand-, Boden- und Deckenflächen aufhängbar.

### Möbel
`is_deco:chair`, `is_deco:table` sind – wie vorgegeben – erst einfache
**Würfel-Platzhalter** mit eigener Textur. `is_deco:toilet` ist die Toilette.

### Dünger-Items
- `is_deco:bio_fertilizer` (fester Biodünger) – **nur** angelegt, wenn
  `is_plants` nicht geladen ist. Ist `is_plants` vorhanden, verwendet die Mod
  automatisch `is_plants:bio_fertilizer` (`optional_depends = is_plants`).
- `is_deco:liquid_fertilizer` – Flüssigdünger als **Item-Variante**. Es gibt
  keine freien Fluid-Nodes, darum ist die einfachste tragfähige Lösung ein
  Item: Die Toilette füllt einen leeren Eimer (`bucket:bucket_empty`) oder
  eine Glasflasche (`vessels:glass_bottle`) mit diesem Item. Rechtsklick auf
  die Toilette mit Behälter in der Hand.

## Toilettengang-System

Regeln:
- Nach **24 In-Game-Stunden** (ein voller Tag; `time_speed` 72 ⇒ 20 reale
  Minuten = 1200 s, berechnet als `24*3600/time_speed`) erscheint im Chat:
  „Toilettengang nötig, bitte Taste K drücken".
- Nur wenn der Spieler in diesem Spieltag etwas **gegessen** hat
  (`minetest.register_on_item_eat`).
- **Einmal pro Spieltag.**
- Es zählt nur **Online-Zeit** – die Zeit wird pro `globalstep` aus `dtime`
  der verbundenen Spieler aufsummiert; Offline-Zeit zählt nicht. Beim
  Verlassen wird der Zustand gelöscht.
- Drückt der Spieler die Taste, entsteht **an seiner Stelle** ein
  Dünger-Item (`is_deco.bio_fertilizer`).
- Reagiert er **nicht innerhalb von 5 Minuten** (300 s), läuft es
  **automatisch** ab.
- **Kein eigener HUD-Balken** – die Meldung ist eine Chat-Zeile.

### Tastenlösung (wichtig)
Luanti 5.16 hat **kein** `minetest.register_key` / `register_on_keypress`.
Deshalb wird die Taste über `globalstep` + `player:get_player_control()`
abgefragt:

- Abgefragt wird **`aux1`** (die „Benutzen/Sekundär"-Taste des Clients).
  Diese Taste ist über *Einstellungen → Steuerung → Sonstiges → Taste für
  „Sekundär (aux1)/Benutzen"* frei belegbar – dort **K** eintragen, dann ist
  es genau die geforderte „Taste K". Die Flankenerkennung (gedrückt, vorher
  nicht gedrückt) verhindert Mehrfachauslösung.
- **Fallback**: Chat-Befehl `/toilet` funktioniert immer, unabhängig von der
  Tastenbelegung. Beide Wege erzeugen denselben Effekt.

Der Grund für diese Lösung: Eine Mod kann in Luanti keine Client-Taste
registrieren; der einzige serverseitig abfragbare Tastenzustand ist
`get_player_control()`.

## Dateien
`mod.conf`, `init.lua`, `recipes.lua`, `LICENSE.txt`, `README.md`,
`locale/template.txt`, `locale/is_deco.de.tr` (und als Kopie `locale/de.tr`),
`textures/is_deco_*.png`.

Hinweis zur Locale: Luanti liest die Sprache aus dem Dateinamen
`<textdomain>.<lang>.tr`; wirksam ist daher `locale/is_deco.de.tr`. Zusätzlich
liegt die gewünschte `locale/de.tr` bei (identischer Inhalt). Quellstrings
sind Englisch, übersetzt über `local S = minetest.get_translator("is_deco")`.

## Paintings and the toilet (08.11.2026)

**Paintings instead of posters.** The three motifs (night, sunrise, STI) are
wall paintings in Minecraft style: full block face, only 1/16 block thick, with
a wooden frame inside the texture. Each motif exists as

* `is_deco:poster_<motif>` - 1x1,
* `is_deco:painting_<motif>_1x2` (item) - 1x2, which places the two half blocks
  `is_deco:painting_<motif>_bottom` and `_top` and only drops once. Recipe: two
  1x1 paintings above each other.

**Toilet without a key.** No key is bound any more (K is the fly key). Instead:
right-click the toilet to sit down, sneak or right-click again to get up. While
sitting, a due toilet break happens after two seconds and drops the fertilizer.
Holding a bucket or a glass bottle still fills it with liquid fertilizer, and
`/toilet` remains as a chat fallback.
