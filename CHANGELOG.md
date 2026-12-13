# Changelog

All notable changes to Mini Warriors are listed here.

## [0.4.3] - 2026-12-13
### Fixed
- **Bullets fly in a straight line.** Guns no longer scatter shots at random: every bullet
  goes exactly along the barrel and the laser line (measured: 0° off for every gun).
  The shotgun fires its 8 pellets in an even, tighter fan (±5°), the flamethrower in a narrow one.
- Tracers fade faster (0.1 s, railgun beam 0.22 s), so they don't trail far behind a
  flying shooter and look off the laser.

### Changed
- Bots miss a little more often, to make up for the removed spread.

## [0.4.2] - 2026-12-13
### Fixed
- **Gun pointing when facing left**: the gun was drawn mirrored (aiming down-left showed
  the gun pointing up-left), so it never matched the laser or the bullets. Now the gun,
  laser and shots all follow the same line in every direction.

### Added
- **New in-game controls layout**: fixed joysticks in the bottom corners (move / fly on the
  left, aim / fire on the right), grenade and knife buttons next to them, zoom and scores
  buttons top-left, reload top-right.
- **New top HUD**: a health + armor + jet panel with a pause button (top-left), and a
  weapon panel with gun, ammo, the other gun and grenades (top-right). Tap the weapon
  panel to swap guns.
- **Zoom button** (key Z on PC): 1x / 1.5x / 2x, shows more of the map.
- **Controls editor** (Settings > Controls layout > Customize): drag any stick, button or
  panel to move it, change its size (60%-180%) and the buttons' opacity. Reset brings back
  the default layout.

### Changed
- The old Joystick size and Button size settings are replaced by the Controls editor.

## [0.4.1] - 2026-12-13
### Fixed
- **Laser sight and bullets now line up.** Laser guns (Sniper, M14, Heavy Sniper, Railgun)
  fire with no spread, and the laser starts at the same muzzle point and runs to the same
  range as the bullet, so a shot lands on the red dot.
- Camera shake from your own shot no longer moves the mouse aim.
- On a joined phone, shots start from where you are on your own screen (your last reported
  position), and your tracer is drawn from the gun you see.

### Changed
- **The whole game is now in English**: menus, HUD, notifications, connection errors and
  the dev gallery. The README keeps its Bangla guide.
- Creator credit: "Created by Sowpnil Roy" on the main menu and in Settings.
- Waiting room tag "TUMI" is now "YOU".

Same network protocol as 0.4.0, so 0.4.0 and 0.4.1 can still play together. Update everyone
to 0.4.1 to get the laser fix: the host decides where a shot goes.

## [0.4.0] - 2026-12-13
### Added
- **New scenery for every map** (`scripts/game/Scenery.gd`, `scripts/game/Props.gd`):
  gradient skies with sun or moon and soft clouds, 3 parallax background layers,
  textured ground with soil layers and stones, and styled platforms per map.
- Detailed trees drawn in code: broadleaf, mangrove (stilt roots), pine (with snow) and dead
  trees, plus bushes, grass tufts, flowers, rocks, lamps, barrels and sandbags.
- Animations: river water with waves, flickering torches, furnace glow and sparks, chimney
  smoke, blinking city lights, cars, a plane, birds, and weather (snow, falling leaves,
  embers, fireflies).
- **2 new maps** in place of the old first two:
  - **Sundarban**: a mangrove forest with giant trees, plank walkways on stilts and a river in the middle.
  - **Ruins**: a terracotta temple at night with torches, broken pillars and vines.
- **New logo**: a jetpack commando emblem with the title in custom 3D block letters, on
  the main menu (with a little bob and shine) and the README banner. New app icon and
  Android launcher icons (adaptive too), made from `art/logo_source.png` by `art/make_icons.gd`.
- **New interface design** ("Tactical Night"): every screen rebuilt.
  - Menus sit on a live, slowly drifting map scene; gunmetal panels with cut corners,
    skewed 3D buttons, chips, steppers, switches and icons drawn in code.
  - Fonts: Russo One (titles, buttons) and Rajdhani (text), both SIL OFL.
  - Main menu: soldier card with live preview and name, big Practice / Host / Join tiles,
    practice mode and bot level chips.
  - Host: map picker with thumbnails, mode chips, steppers for limit, time and bots.
  - Join: room cards with map thumbnail, players and status; radar while searching.
  - Waiting room: map and match card, your IP, Red/Blue columns with HOST/BOT/TUMI tags.
  - Soldier: spotlight stage, 8 character cards with live previews, color swatches.
  - Settings: one row per option with chips and a sound switch.
- **New HUD**: segmented health bar with armor strip, jetpack bar, weapon card with the
  real gun drawing and big ammo count, grenade icon, timer and team score plates, kill
  feed with weapon icons and team colors, "ELIMINATED" screen with a respawn ring,
  new scoreboard, results and pause menu, keycap hints on PC.
- Touch controls: icon buttons (swap, grenade, reload, knife, pick) and new sticks.
- `art/make_thumbs.gd` renders map thumbnails; `--host-only[=MODE]`, `--hud-menu` and
  `--hud-scores` dev flags for UI work.
- **Map Viewer** (`scenes/MapViewer.tscn`): tour any map's scenery with soldiers for scale.
  Keys 1-5 pick the map, Space toggles the camera tour, WASD/drag moves, the wheel zooms.
  Works with `--live`; `--map=N` and `--view=X,Y,ZOOM` set it from the command line.

### Fixed
- Frostbite: snow on the pine trees didn't draw (bad polygons, 115 errors per load).

### Changed
- Foundry, Frostbite and Skyline keep their layouts with all-new art.
- New network protocol ID: v0.3.x and v0.4.0 can't join each other.

### Removed
- The Outpost and Catacomb maps.

## [0.3.0] - 2026-12-10
### Added
- **Arsenal: 14 guns**, all redrawn with detailed outlined art (`scripts/game/Shapes.gd` helpers).
  New: **Bullpup**, **Burst Rifle** (3-round bursts), **Heavy Sniper** (goes through 1 player),
  **Minigun** (spins up, slows you down), **Flamethrower** (sets enemies on fire),
  **Grenade Launcher** (arcing shells) and **Railgun** (beam through every player).
- **4 grenade types**: Frag, Sticky (sticks to walls and players), Toxic (gas cloud) and
  Mine (proximity). Grenade packs on the maps switch your type.
- **Items**, used automatically when you walk over them: Medkit (+60 HP), Armor (+50,
  absorbs 60% of damage) and Fuel Cell (10 s unlimited jetpack, blue flame).
- All 5 maps have the new guns and items, placed symmetrically.
- HUD: armor strip on the health bar, grenade type, "Jet MAX!" boost, orange tint while burning.
- Bots use each gun's best range, lob grenade launcher shells, and fetch medkits/armor.
- Design Gallery: new **Arsenal** page (Tab switches pages; `--page=arsenal` opens it).
- `--debug-log` also prints kills (with weapon) and item pickups.

### Changed
- New network protocol ID: v0.2.x and v0.3.0 can't join each other.

## [0.2.0] - 2026-12-10
### Added
- **Game modes**: Deathmatch, **Team Deathmatch** (Red vs Blue) and **Capture the Flag**.
  - No friendly fire: bullets and rockets pass through teammates.
  - Team spawns on your own side; CTF spawns near your base.
  - Players pick RED or BLUE in the waiting room; bots fill the smaller team.
  - CTF: grab the enemy flag, bring it to your base while your own flag is home.
    Dropped flags return after 15 s or when a teammate touches them.
  - Edge-of-screen flag arrows, team score bar, team scoreboard and team results.
- **Knife (melee)**: `KNIFE` button, or `F` / right click. 55 damage at close range.
- **3 new maps**: Foundry (factory), Frostbite (snow base), Skyline (rooftops at dusk).
- **New chibi character art** (`scripts/game/Look.gd`): big heads, outlines, faces that blink
  and frown while shooting, two-handed gun grips, chest rigs, boots and jetpacks.
  8 original characters: Sarge, Nova, Brick, Frost, Shade, Ronin, Ace, Unit-7.
- **Soldier screen**: pick your shirt color and character (live preview).
- **Design Gallery + live preview** (`--live`): every character, pose, gun and map on one
  screen; the window reloads by itself when code changes.
- **Settings screen**: joystick size, fire sensitivity, button size, sound.
- Practice mode can use any game mode, on a random map.
- Bots: team-aware targeting, knife at close range, CTF attack/defend roles.
- `--practice=MODE:MAP` developer flag.

### Changed
- New network protocol ID: v0.1.x and v0.2.0 can't join each other.

## [0.1.1] - 2026-12-07
### Changed
- Renamed the game from "Jet Clash" to **Mini Warriors**.
- New Android package ID: `com.sowpnil.miniwarriors` (uninstall the old "Jet Clash" app).
- New network protocol ID, so v0.1.0 and v0.1.1 can't join each other.

### Added
- `--demo` developer flag (local player driven by bot AI, for recording gifs).
- GitHub README, banner, screenshots and gameplay gif.

## [0.1.0] - 2026-12-07
### Added
- First playable version.
- Jetpack movement with a fuel bar, and floating dual-joystick touch controls.
- 7 weapons (Pistol, Uzi, AK-47, Shotgun, Sniper, Rocket, M14), grenades, headshots.
- Weapon pickups and drops, limited ammo, reloads, health regen, spawn shield.
- 2 maps: Outpost and Catacomb.
- Bot AI with 3 difficulty levels; Practice mode.
- Hotspot/WiFi LAN multiplayer (ENet), host-authoritative combat, up to 8 players.
- Auto room discovery with manual IP fallback; mid-match join.
- Kill feed, scoreboard, match end screen with "Play again".
- Procedurally generated sound effects.
- Android back-button handling.
