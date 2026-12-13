<div align="center">

<img src="docs/banner.png" alt="Mini Warriors" width="100%">

<br>

[![Godot 4.3](https://img.shields.io/badge/Godot-4.3-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org)
[![GDScript](https://img.shields.io/badge/language-GDScript-355570)](https://docs.godotengine.org/en/4.3/tutorials/scripting/gdscript/)
[![Platform: Android](https://img.shields.io/badge/platform-Android%205.0%2B-3DDC84?logo=android&logoColor=white)](#-download)
[![Multiplayer: LAN](https://img.shields.io/badge/multiplayer-Hotspot%20%2F%20WiFi-ff9f1c)](#-how-lan-multiplayer-works)
[![Version](https://img.shields.io/badge/version-0.4.3-blue)](CHANGELOG.md)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

**A fast 2D jetpack shooter for Android. Turn on your hotspot, invite friends, and fight. No internet needed.**

[📥 Download APK](../../releases/latest) ·
[🎮 How to play](#-how-to-play) ·
[🛠 Build from source](#-build-from-source) ·
[🧠 Architecture](#-architecture) ·
[🇧🇩 Bangla guide](#-bangla-guide)

<br>

<img src="docs/screenshots/gameplay.gif" alt="Gameplay" width="85%">

</div>

---

## ✨ Features

<table>
<tr>
<td width="50%" valign="top">

### 🚀 Gameplay
- **Jetpack flight** with a fuel bar that refills when you land
- **Dual-joystick controls**: left stick moves/flies, right stick aims, push it far to fire
- **Straight shots**: bullets fly exactly along the barrel and the laser sight
- **Custom controls**: move and resize every stick, button and HUD panel; zoom out up to 2x
- **14 weapons**: Pistol, Uzi, AK-47, Shotgun, Sniper, Rocket Launcher, M14, Bullpup, Burst Rifle,
  Heavy Sniper, Minigun, Flamethrower, Grenade Launcher, Railgun
- **Knife** for close-range kills (55 damage)
- **4 grenade types**: Frag, Sticky, Toxic gas, Mine, plus **rocket blasts** with knockback
- **Items**: Medkit, Armor, Fuel Cell (unlimited jetpack)
- **Headshots** do 1.4× damage
- **Health regen** 4 s after your last hit
- **Spawn shield** for 1.6 s after respawn
- **Weapon drops**: your 2nd gun falls when you die, so anyone can grab it
- Limited ammo with reloads (the pistol never runs out)

</td>
<td width="50%" valign="top">

### 📡 Multiplayer
- **LAN over hotspot or WiFi** with no internet or server
- Up to **8 players** plus bots
- **Auto room discovery**: rooms appear in the Join list by themselves
- **Manual IP join** as a fallback
- **Join mid-match** at any time
- **Host-authoritative** combat, so everyone sees the same result
- **3 game modes**: Deathmatch, Team Deathmatch (Red vs Blue) and Capture the Flag
- No friendly fire in team modes, and you pick your team in the waiting room
- Kill feed, live scoreboard, end-of-match results, "Play again"

### 🤖 Solo
- **Practice mode** against bots, in any game mode
- 3 bot levels: Easy, Normal and Hard

</td>
</tr>
</table>

### 🗺 Maps

Every map has hand-drawn scenery in code: 3-4 parallax layers, trees with layered leaves,
animated water, torches, smoke and weather.

| Sundarban | Ruins |
|:---:|:---:|
| <img src="docs/screenshots/sundarban.png" width="420"> | <img src="docs/screenshots/ruins.png" width="420"> |
| Mangrove forest by day: giant trees, stilt roots, plank walkways and a river in the middle | A terracotta temple at night: torches, broken pillars, vines and fireflies |
| **Foundry** | **Frostbite** |
| <img src="docs/screenshots/foundry.png" width="420"> | <img src="docs/screenshots/frostbite.png" width="420"> |
| Steel catwalks, furnaces, chimneys and a sunken middle pit | Snowy pines, log cabins, ice blocks and falling snow |
| **Skyline** | **Soldier screen** |
| <img src="docs/screenshots/skyline.png" width="420"> | <img src="docs/screenshots/customize.png" width="420"> |
| Rooftops at sunset: lit windows, water towers, traffic below | Pick your color and character |

---

## 📸 Screenshots

| Main menu | Host a room |
|:---:|:---:|
| <img src="docs/screenshots/menu.png" width="420"> | <img src="docs/screenshots/host.png" width="420"> |
| **Room auto-discovery** | **Waiting room** |
| <img src="docs/screenshots/join.png" width="420"> | <img src="docs/screenshots/lobby.png" width="420"> |
| **Respawn screen** | **Match results** |
| <img src="docs/screenshots/death.png" width="420"> | <img src="docs/screenshots/match-end.png" width="420"> |

---

## 📥 Download

1. Go to **[Releases](../../releases/latest)** and download `MiniWarriors-vX.Y.Z.apk`.
2. On your phone, allow **Install unknown apps** for your browser or file manager.
3. Install it on **every phone** that will play.

> ⚠️ Everyone must use the **same version**. Different versions cannot join each other.

**Requirements:** Android 5.0+ (ARM64 or ARMv7), and every phone on the same hotspot or WiFi network.

---

## 🎮 How to play

### Start a LAN match

```text
 Host phone                         Friend phones
 ──────────                         ─────────────
 1. Turn ON mobile hotspot          1. Connect to the host's hotspot (WiFi)
 2. Host Game → Create Room         2. Join Game → tap the room
 3. Wait for friends → START        3. Play!
```

If a room doesn't show up in the list, type the **IP shown on the host's waiting-room screen** (for example `192.168.43.1`) and tap **Join IP**.

### Controls

| Action | 📱 Phone | 🖥 PC |
|---|---|---|
| Walk | Left stick ← → | `A` / `D` |
| Jetpack | Push the left stick **up** | `W` / `Space` |
| Dive down | Push the left stick **down** | `S` |
| Aim | Right stick | Mouse |
| Shoot | Push the right stick **far** | Left click |
| Switch weapon | Tap the weapon panel (top-right) | `Q` |
| Grenade | Grenade button (next to the left stick) | `G` |
| Knife | Knife button (next to the right stick) | `F` / `V` / Right click |
| Reload | Reload button (top-right) | `R` |
| Pick up / swap a gun | Pick-up button (or walk over it if your 2nd slot is empty) | `E` |
| Zoom out (1x / 1.5x / 2x) | Zoom button (top-left) | `Z` |
| Scoreboard | Scores button (top-left) | `Tab` |
| Menu | Pause button on the health panel / Back button | `Esc` |

Every stick, button and HUD panel can be moved and resized in **Settings → Controls layout → Customize**.

### Weapons

| Weapon | Damage | Fire rate | Magazine | Notes |
|---|:---:|:---:|:---:|---|
| Pistol | 20 | 4/s | 12 | Unlimited ammo, always in slot 1 |
| Uzi | 10 | 14/s | 35 | Close-range spray |
| AK-47 | 17 | 9/s | 30 | All-rounder |
| Shotgun | 12 × 8 | 1.3/s | 6 | Devastating up close |
| Sniper | 95 | 0.8/s | 5 | Camera zoom + laser sight |
| M14 | 34 | 3.2/s | 15 | Precise mid/long range |
| Rocket | 105 (splash) | 0.7/s | 1 | Blast radius + knockback, you move a bit slower |
| Bullpup | 15 | 11/s | 32 | Fast, compact assault rifle |
| Burst Rifle | 24 | 3-round bursts | 30 | Accurate at mid range |
| Heavy Sniper | 135 | 0.5/s | 4 | One-shot kill, goes through 1 player, big zoom |
| Minigun | 7 | up to 22/s | 150 | Spins up first; you walk slowly while holding it |
| Flamethrower | 3 × 2 | 14/s | 90 | Short range, sets enemies on fire (12 dmg/s for 2.5 s) |
| Grenade Launcher | 85 (splash) | 1.3/s | 6 | Arcing shells: bounce once, burst on contact with a player |
| Railgun | 90 | 0.55/s | 4 | Beam goes through every player (walls stop it) |

**Grenades** (`G` / `BOMB`, 3 per life; grab a grenade pack to switch type):

| Grenade | Effect |
|---|---|
| Frag | 110 splash damage, bounces, 2.6 s fuse (the default) |
| Sticky | Sticks to walls or players, blows up after 2 s |
| Toxic | Bursts into a green gas cloud: 18 dmg/s for 6 s |
| Mine | Sticks where it lands, arms after 1 s, blows up when an enemy comes close |

**Items** (used automatically when you walk over them, respawn after 22 s):

| Item | Effect |
|---|---|
| Medkit | +60 HP and puts out fire |
| Armor | +50 armor (max 100): absorbs 60% of incoming damage |
| Fuel Cell | Unlimited jetpack for 10 s (blue flame) |

---

## 🧠 Architecture

The game uses a **host-authoritative** model. The host phone runs the real match: shooting, damage, kills, pickups, projectiles, respawns and bots. Each phone moves its own soldier for zero-lag controls.

```mermaid
flowchart LR
    subgraph Host["📱 Host phone (hotspot on)"]
        L1[Lobby server<br/>UDP 7778]
        S[Game server<br/>ENet 7777]
        W1[World authoritative<br/>combat · bots · pickups]
    end
    subgraph Client["📱 Client phone"]
        L2[Lobby browser<br/>UDP 7779]
        N[Network client]
        W2[World copy<br/>interpolation · effects]
        J[Dual joystick + HUD]
    end
    L1 -- "room broadcast 1/s" --> L2
    J --> N
    N -- "position · aim · fire (30/s)" --> S
    S --> W1
    W1 -- "snapshot (20/s) + events" --> W2
```

### What happens when someone fires

```mermaid
sequenceDiagram
    participant C as Client phone
    participant H as Host phone
    participant O as Other phones
    C->>H: c_state(pos, aim, shooting=true)
    Note over H: checks cooldown + ammo,<br/>raycasts the bullet,<br/>applies damage
    H-->>C: s_shot (tracer, sound)
    H-->>O: s_shot (tracer, sound)
    alt HP reaches 0
        H-->>C: s_kill (kill feed)
        H-->>O: s_kill (kill feed)
        Note over H: respawn after 3 s
        H-->>C: s_respawn
        H-->>O: s_respawn
    end
```

### Network messages

| Message | Direction | Mode | Rate |
|---|---|---|---|
| Room announcement / query | Host ⇄ All | UDP broadcast + unicast | 1/s |
| `c_state`: position, velocity, aim, fire | Client → Host | Unreliable ordered | 30/s |
| `s_snapshot`: all players + projectiles | Host → Clients | Unreliable ordered | 20/s |
| `c_action`: swap, reload, grenade, pickup | Client → Host | Reliable | on event |
| `s_shot`, `s_explode` | Host → All | Unreliable / Reliable | on event |
| `s_kill`, `s_respawn`, `s_pickups`, `s_match_end` | Host → All | Reliable | on event |

**Ports:** game `7777/udp` (ENet), discovery `7778–7779/udp`.

---

## 📁 Project structure

```text
MiniWarriors/
├── project.godot              # Godot project config (GL Compatibility renderer)
├── export_presets.cfg         # Android export preset
├── autoload/                  # Global singletons
│   ├── Net.gd                 # ENet host/join, player list, start match
│   ├── Lobby.gd               # UDP room discovery
│   ├── Settings.gd            # Saved name / sound / bot level / controls layout + input map
│   ├── Sfx.gd                 # Procedurally generated sound effects
│   └── DevReload.gd           # --live preview: reloads changed scripts/scenes
├── icon.png                   # App icon (made by art/make_icons.gd)
├── art/                       # Logo source art + icon/banner scripts (not exported)
├── assets/                    # Launcher icons, logo emblem, fonts (OFL), map thumbnails
├── scenes/                    # Thin .tscn files (UI is built in code)
├── scripts/
│   ├── game/
│   │   ├── World.gd           # The match: server logic, RPCs, snapshots, drawing
│   │   ├── Player.gd          # Movement, jetpack, soldier drawing
│   │   ├── Weapons.gd         # Weapon stats + gun drawings  ← add guns here
│   │   ├── Look.gd            # Soldier looks, hats, hand grips per gun
│   │   ├── Shapes.gd          # Shared drawing shapes
│   │   ├── Maps.gd            # Map layouts                  ← add maps here
│   │   ├── Scenery.gd         # Sky, parallax backgrounds, terrain art, water, weather
│   │   ├── Props.gd           # Trees, bushes, rocks, lamps, torches (drawing helpers)
│   │   ├── BotBrain.gd        # Bot AI
│   │   ├── Fx.gd              # Tracers, sparks, blood, explosions
│   │   └── DrawLayer.gd       # Callback-based drawing node
│   └── ui/
│       ├── MainMenu.gd · HostMenu.gd · JoinMenu.gd · WaitingRoom.gd
│       ├── Customize.gd       # Soldier screen: color + character
│       ├── SettingsMenu.gd    # Name, sound, bot level, fire sensitivity, controls
│       ├── DesignGallery.gd   # Dev screen: all soldiers and guns (live preview)
│       ├── MapViewer.gd       # Dev screen: tour any map's scenery (live preview)
│       ├── UI.gd              # UI kit: fonts, colors, buttons, panels, chips, steppers
│       ├── Icons.gd           # Icons drawn in code
│       ├── Backdrop.gd        # Animated map scenery behind the menus
│       ├── Logo.gd            # Logo: emblem + 3D block-letter title
│       ├── HUD.gd             # Bars, ammo, kill feed, scoreboard, menus
│       ├── TouchControls.gd   # Dual joysticks + buttons placed by the saved layout
│       ├── Layout.gd          # Default place / size of every control and HUD panel
│       ├── HudDraw.gd         # Top HUD panels (health/jet, weapon)
│       └── ControlsEditor.gd  # Drag / resize controls, saved in Settings
└── docs/                      # Banner, screenshots, gif
```

Everything in the game is drawn in code (only the logo emblem and map thumbnails are images): no sprite sheets and no audio files. That keeps the project small and easy to change.

---

## 🛠 Build from source

### Run on PC
1. Install **[Godot 4.3](https://godotengine.org/download/archive/4.3-stable/)** (standard version, not .NET).
2. Clone the repo:
   ```bash
   git clone https://github.com/Sowpnil-Roy/Mini-Warriors.git
   ```
3. In Godot, click **Import**, choose `project.godot`, then press **F5**.

> 💡 **Test multiplayer on one PC:** Debug → Customize Run Instances → run 2 instances. Host in one, then **Join IP** `127.0.0.1` in the other.

### Build the Android APK
1. Godot → **Editor → Manage Export Templates → Download** (4.3).
2. Install the **Android SDK** (command-line tools + `build-tools;34.0.0` + `platform-tools`) and **JDK 17+**.
3. Godot → **Editor Settings → Export → Android**: set the SDK path and debug keystore.
4. **Project → Export → Android → Export Project**.

For a signed release build, pass the keystore with environment variables so passwords never end up in the repo:

```bash
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/to/release.keystore
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=your_alias
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=your_password
godot --headless --export-release "Android" build/MiniWarriors.apk
```

> 🔐 **Never commit your keystore.** `keys/`, `*.keystore` and `*.apk` are already in `.gitignore`. Back up the keystore somewhere safe: Android only installs updates signed with the **same** key.

### Developer flags
Pass these after `--` when running from the command line:

| Flag | What it does |
|---|---|
| `--auto-practice` | Jump straight into a bot match |
| `--live` | Live preview: reloads the screen when a `.gd`/`.tscn` file changes (use with `--scene=res://scenes/DesignGallery.tscn` for soldiers and guns, or `--scene=res://scenes/MapViewer.tscn` for maps) |
| `--map=N` / `--view=X,Y,ZOOM` | Map Viewer: open map N (0-4) / fix the camera |
| `--host-only[=MODE]` | Host a room with 3 bots and stay in the waiting room |
| `--hud-menu` / `--hud-scores` | Open the pause menu / scoreboard when a match starts |
| `--practice=MODE:MAP` | Bot match in a given mode (0 DM, 1 TDM, 2 CTF) and map (0-4) |
| `--auto-host` / `--auto-join=IP` | Host or join automatically |
| `--demo` | The local player is driven by the bot AI (for recording) |
| `--touch` | Show the touch controls on PC |
| `--debug-log` | Print match state every 2 s |
| `--shot=SEC:PATH` | Save a screenshot |

---

## 🧩 Extending the game

**Add a weapon:** add one entry to `DEFS` in `scripts/game/Weapons.gd`, a drawing in `draw_gun()` and the hand positions in `GRIPS` in `scripts/game/Look.gd`.

```gdscript
{"name": "Laser", "dmg": 25, "rate": 6.0, "mag": 20, "reserve": 3, "reload": 1.5,
 "spread": 0.0, "pellets": 1, "range": 1800.0, "zoom": 1.2, "len": 44.0,
 "snd": "rifle", "proj": false, "kick": 20.0},
```

**Add a map:** add a function in `scripts/game/Maps.gd` that returns solids (polygons), spawn points, pickup spots, colors and a `style`. Then add its name to `NAMES`. The `style` picks the scenery in `scripts/game/Scenery.gd` (`mangrove`, `ruins`, `factory`, `snow`, `city`). Open the Map Viewer with `--live` to see it while you work.

---

## 🗺 Roadmap

- [x] Jetpack movement + dual joystick
- [x] 14 weapons, 4 grenade types, items (medkit, armor, fuel cell)
- [x] Hotspot/WiFi LAN multiplayer with auto discovery
- [x] Bots + practice mode
- [x] 5 maps with parallax scenery
- [x] Team Deathmatch (Red vs Blue)
- [x] Melee attack (knife)
- [x] Character customization (colors, hats)
- [x] Settings: fire sensitivity, sound, and a Controls editor (move / resize every button, stick and panel)
- [x] Capture the Flag
- [ ] Online play

---

## 🇧🇩 Bangla guide

<details>
<summary><b>Bangla te kivabe khelbo (click koro)</b></summary>

<br>

**Install:** Releases theke APK namao, sob phone e install koro. Sobar phone e **same version** lagbe.

**Bondhuder sathe khela:**
1. Host er phone e **Hotspot on** koro.
2. Host: **Host Game → Create Room**.
3. Bondhura host er hotspot e WiFi connect korbe → **Join Game** → room e tap.
4. Sobai dhukle host **START** chapbe.

Room list e room na ashle host er screen e je IP lekha ache (jemon `192.168.43.1`) seta **Join IP** e dao.

**Ekla practice:** Main menu → **Practice (Bots)**.

**Control:**
- Bam joystick: hata, upore tanle jetpack
- Dan joystick: aim, beshi tanle guli
- Upore dan dike weapon panel e tap korle gun change, joystick er pashe Grenade ar Knife button, Reload upore dane, Zoom ar Scores upore bame, Pick-up button e gun tola

**Mode:** Deathmatch (sobai sobar against e), Team Deathmatch (RED vs BLUE), Capture the Flag (enemy flag churi kore nijer base e ano, kintu nijer flag base e thakte hobe).

**Soldier:** Main menu → **Soldier** e color ar hat bechhe nao. **Settings → Controls layout → Customize** e sob button, joystick ar panel tene sorano ar boro-choto kora jay.
- 2nd slot khali thakle gun er upor diye gelei auto pick hobe

**Gun:** 14 ta gun. Minigun ghurte ghurte druto chole (dhore thakle tumi dhire hato), Flamethrower e agun lage, Railgun er beam deyal chara sob bhed kore, Heavy Sniper ek gulite mare.

**Grenade:** Frag (normal), Sticky (deyale/gaye lege thake), Toxic (sobuj gas er megh), Mine (enemy kache ele fete). Grenade pack er upor diye hete gele type bodlay.

**Item:** Medkit (+60 HP), Armor (+50, damage kome), Fuel Cell (10 second unlimited jetpack). Hete gelei nijei tule nibe.

</details>

---

## 🤝 Contributing

Issues and pull requests are welcome!

1. Fork the repo and create a branch: `git checkout -b feature/team-mode`
2. Commit your changes: `git commit -m "Add team deathmatch"`
3. Push and open a pull request

Please test with at least one host and one client before submitting multiplayer changes.

---

## 📜 License

Released under the [MIT License](LICENSE).

Fonts: [Russo One](https://fonts.google.com/specimen/Russo+One) and [Rajdhani](https://fonts.google.com/specimen/Rajdhani), both under the SIL Open Font License 1.1 (see `assets/fonts/`).

*Mini Warriors is an independent fan-made game inspired by classic 2D jetpack shooters. All code, art and sounds are original (fonts are open-licensed, see above). It is not affiliated with any other game or company.*

<div align="center">

<br>

Made with ❤️ in Bangladesh by **Sowpnil Roy** using [Godot Engine](https://godotengine.org)

⭐ **If you like the game, give it a star!** ⭐

</div>
