MUIO - modernised user interface overhaul (X4: Foundations)
===========================================================

A new, calm look for the menus of X4: Foundations - dark panels, fine lines, own
line icons, the Exo 2 font and an adjustable font size.

Redesigned menus
- Map: side bars, layers and search, object list, missions, build plots,
  Property Owned (two-line rows with shield/hull and status badges)
- Context menu (right-click) with four configurable quick buttons
- Info panel with text tabs and sub-tabs
- Player information (empire, logbook, messages, transactions, statistics)
- Encyclopedia in three columns
- Shipyard and equipment, station building
- Logical Station Overview, station transaction log
- Diplomacy (faction list and details without tabs)
- Ship and dock interactions (compact panel in the cockpit)
- Research
- Options

Settings
Options > Settings > MUIO. Every part can be switched off on its own; it
then looks like in the original game. Changes take effect the next time a menu is
opened.

Installation
1. Subscribe on the Steam Workshop - or copy the folder "x4ui" into
   "X4 Foundations/extensions/".
2. In the game: Options > Settings > "Protected UI mode" must be OFF
   (the mod changes the game's Lua menus).
3. Start or load a game.

Languages
English and German. Texts that come from the game itself appear in the game's
language; the mod's own texts are English for all languages other than German.

Font
Exo 2, Copyright 2013 The Exo 2 Project Authors, SIL Open Font License 1.1 (see x4ui/lizenz/Exo2_OFL.txt).

Requirements
Game version 9.00.


Fleet list improvements in the development branch
------------------------------------------------
- Owned ship rows show the current order alongside ship type, size and location.
- Status badges use order and behaviour identifiers, with visible order text as a fallback when an icon is unavailable.
- Combat-readiness bars warn when shields are low, in addition to the existing hull warnings.

Errors
If a redesigned menu fails, the game's own menu is shown and a message is written
to the logbook. Please send the debug log (start the game with -debug all -logfile
debuglog.txt) to the author.

Fleet status classification (development branch): the ship information panel now recognises additional common order families, including hold/wait, defend/intercept/bombard, repeat orders, loading/unloading, automine/local/sector mining, and travel/docking aliases. Unknown non-string values are handled safely. These indicators require in-game verification against X4 9.00 order icon IDs.

Fleet status fallback (development branch): subordinate ship status chips now fall back from the order icon to the displayed order name, description, and behaviour name when an icon is missing. The same order classifier is used for the ship information panel and its subordinate list.

Map multi-selection (development branch): grouped ship icons in the map selection bar now show a hover summary of the current orders represented in that group, including counts for repeated orders. The summary is informational only; selection, grouping, and command behaviour are unchanged.
