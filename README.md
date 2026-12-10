<div align="center">

<img src="docs/banner.png" alt="Mini Warriors" width="100%">

<br>

[![Godot 4.3](https://img.shields.io/badge/Godot-4.3-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org)
[![GDScript](https://img.shields.io/badge/language-GDScript-355570)](https://docs.godotengine.org/en/4.3/tutorials/scripting/gdscript/)
[![Platform: Android](https://img.shields.io/badge/platform-Android%205.0%2B-3DDC84?logo=android&logoColor=white)](#-download)
[![Multiplayer: LAN](https://img.shields.io/badge/multiplayer-Hotspot%20%2F%20WiFi-ff9f1c)](#-how-lan-multiplayer-works)
[![Version](https://img.shields.io/badge/version-0.7.3-blue)](CHANGELOG.md)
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
- **Dual-joystick controls**: left stick moves/flies/crouches, right stick aims, push it far to fire
- **13 weapons** with **real gun artwork**: Pistol, Magnum, Uzi, TEC-9, AK-47, M4, M14, Shotgun, Sniper, Rocket Launcher, Flamethrower, Laser, Saw Gun
- **Free-aim**: the gun rotates a full 360° to point exactly where you aim; bullets, the laser sight and the crosshair all leave the real barrel tip
- **Right-sized guns**: each weapon is scaled to the soldier's own height and sits properly in the hand
- **Dual wield** small guns: pick up a second Pistol, Uzi, Magnum or TEC-9
- **3 bomb types**: frag grenade, gas grenade (poison cloud), proximity mine
- **Melee** punch, **crouch** for steadier aim, **zoom**, and **wall climb / slide**
- **Headshots** do 1.4× damage; the **flamethrower** sets players on fire
- **Health regen** after 4 s, **spawn shield** for 1.6 s
- **Weapon drops**: your 2nd gun falls to the ground when you die
- **Kill streaks**: Double Kill, Rampage, Godlike...

</td>
<td width="50%" valign="top">

### 📡 Multiplayer
- **LAN over hotspot or WiFi** with no internet or server
- **3 modes**: Deathmatch, **Team Deathmatch** (Red vs Blue), **Survival** (everyone vs bots)
- Up to **8 players** plus bots
- **Auto room discovery** with **manual IP join** as a fallback
- **Join mid-match** at any time
- **Host-authoritative** combat, so everyone sees the same result
- Kill feed, live scoreboard, team scores, "Play again"

### ⚙️ Controls
- **Clean icon-only on-screen controls** (no text) in the classic layout: move stick bottom-left, aim/fire stick bottom-right, zoom top-left, and grenade · reload · melee grouped in the centre
- **Weapon swap** by tapping the weapon box in the HUD; **pickup is automatic**
- **Fully customizable**: drag, resize and toggle every button and stick, set control **opacity**, and turn on **left-hand mode**
- Aim sensitivity, fire threshold, sound volume, laser-sight toggle, FPS counter

### 🎨 Style
- Cartoon "doodle" commandos with **10 colors and 7 hats**
- **4 maps** with parallax backgrounds — faded mountains, grassy hills and grey rock
- Everything drawn in code; procedural sound effects

### 🤖 Solo
- **Practice mode** against bots, 3 bot levels

</td>
</tr>
</table>

### 🗺 Maps

| Hill Base | Crypt |
|:---:|:---:|
| <img src="docs/screenshots/map-hillbase.png" width="420"> | <img src="docs/screenshots/map-crypt.png" width="420"> |
| Grassy hills with faded mountains, floating platforms and a sniper perch | A dark cave with stalactites and a central pillar |
| **Skyline** | **Frost** |
| <img src="docs/screenshots/map-skyline.png" width="420"> | <img src="docs/screenshots/map-frost.png" width="420"> |
| City rooftops at night: jetpack across the gaps | Snowy mountain base with icy ledges and a watchtower |

---

## 📸 Screenshots

| Main menu | Customize your soldier |
|:---:|:---:|
| <img src="docs/screenshots/menu.png" width="420"> | <img src="docs/screenshots/avatar.png" width="420"> |
| **Team Deathmatch** | **Host a room** |
| <img src="docs/screenshots/tdm.png" width="420"> | <img src="docs/screenshots/host.png" width="420"> |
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

On-screen the buttons are **icons** (no words): a crosshair for zoom, a D-pad knob for the move stick, a target reticle for the aim stick, a grenade (with its count), a circular-arrow for reload and a fist for melee.

| Action | 📱 Phone | 🖥 PC |
|---|---|---|
| Walk | Left stick ← → | `A` / `D` |
| Jetpack | Push the left stick **up** | `W` / `Space` |
| Crouch / dive | Push the left stick **down** | `S` |
| Aim | Right stick | Mouse |
| Shoot | Push the right stick **far** (adjustable in Settings) | Left click |
| Melee | Fist button | `F` |
| Switch weapon | **Tap the weapon box** in the HUD | `Q` |
| Throw bomb | Grenade button | `G` |
| Reload | Reload button (also auto-reloads when empty) | `R` |
| Pick up a gun | **Automatic** — walk over it (or it swaps your 2nd slot) | `E` |
| Zoom | Zoom button | `Z` |
| Scoreboard | `Score` | `Tab` |
| Menu | `Menu` / Back button | `Esc` |

> 💡 The control layout is fully editable: **Settings → Edit Controls** lets you drag, resize, hide/show any button (including optional SWAP / bomb-type / pickup buttons), set the overall opacity, and switch to left-hand mode.

### Game modes

| Mode | Rules |
|---|---|
| **Deathmatch** | Everyone for themselves. First to the kill limit wins. |
| **Team Deathmatch** | Red vs Blue, no friendly fire. First team to the kill limit wins. Players can switch teams in the waiting room. |
| **Survival** | All humans (Red) vs a squad of tougher bots (Blue). |

### Weapons

| Weapon | Damage | Fire rate | Magazine | Notes |
|---|:---:|:---:|:---:|---|
| Pistol | 20 | 4/s | 12 | Unlimited ammo, always in slot 1. Dual wield |
| Magnum | 45 | 2/s | 6 | Hand cannon. Dual wield |
| Uzi | 10 | 14/s | 35 | Close-range spray. Dual wield |
| TEC-9 | 9 | 12/s | 32 | Close-range spray. Dual wield |
| AK-47 | 17 | 9/s | 30 | All-rounder |
| M4 | 15 | 11/s | 30 | Accurate assault rifle |
| M14 | 34 | 3.2/s | 15 | Precise mid/long range, laser sight |
| Shotgun | 12 × 8 | 1.3/s | 6 | Devastating up close |
| Sniper | 95 | 0.8/s | 5 | Camera zoom + laser sight |
| Rocket | 105 (splash) | 0.7/s | 1 | Blast radius + knockback |
| Flamethrower | 4 × 2 + burn | 18/s | 90 | Short range, sets targets on fire |
| Laser | 34 | 2.2/s | 10 | Pierces through players, bounces off walls once |
| Saw Gun | 48 | 1.8/s | 5 | Blades bounce off walls up to 3 times |

| Bomb | Effect | Per life |
|---|---|:---:|
| Frag grenade | 110 splash damage, bounces, 2.6 s fuse | 3 |
| Gas grenade | Poison cloud, 15 damage/s for 6 s | 1 |
| Proximity mine | Sticks to walls, arms in 1 s, explodes when an enemy comes close | 1 |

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
    Note over H: checks cooldown + ammo,<br/>raycasts from the barrel tip,<br/>applies damage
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
| `c_action`: swap, reload, bomb, melee, pickup | Client → Host | Reliable | on event |
| `s_shot`, `s_beam`, `s_explode`, `s_gas`, `s_melee` | Host → All | Unreliable / Reliable | on event |
| `s_kill`, `s_respawn`, `s_pickups`, `s_match_end` | Host → All | Reliable | on event |

**Ports:** game `7777/udp` (ENet), discovery `7778–7779/udp`. Aim is packed as a signed 16-bit angle, so it stays exact in every direction.

---

## 📁 Project structure

```text
MiniWarriors/
├── project.godot              # Godot project config (GL Compatibility renderer)
├── export_presets.cfg         # Android export preset
├── assets/
│   └── guns/                  # 32 sliced weapon sprites (PNG)
├── autoload/                  # Global singletons
│   ├── Net.gd                 # ENet host/join, player list, start match
│   ├── Lobby.gd               # UDP room discovery
│   ├── Settings.gd            # Saved name / sound / bot level, control layout + opacity
│   └── Sfx.gd                 # Procedurally generated sound effects
├── scenes/                    # Thin .tscn files (UI is built in code)
├── scripts/
│   ├── game/
│   │   ├── World.gd           # The match: server logic, RPCs, snapshots, drawing, muzzle math
│   │   ├── Player.gd          # Movement, jetpack, soldier drawing
│   │   ├── Weapons.gd         # Weapon stats + sprite drawing/scaling  ← add guns here
│   │   ├── GunAnchors.gd      # Auto-detected grip + muzzle point per gun sprite
│   │   ├── Maps.gd            # Map data                     ← add maps here
│   │   ├── MapArt.gd          # Map visuals, mountains + parallax backgrounds
│   │   ├── BotBrain.gd        # Bot AI
│   │   └── Fx.gd              # Tracers, sparks, blood, explosions
│   └── ui/
│       ├── MainMenu.gd · HostMenu.gd · JoinMenu.gd · WaitingRoom.gd
│       ├── AvatarMenu.gd · SettingsMenu.gd · ControlEditor.gd
│       ├── HUD.gd             # Bars, ammo, kill feed, scoreboard, tap-to-swap
│       ├── TouchControls.gd   # Floating dual joysticks + icon buttons
│       └── UI.gd              # Styled UI helpers
├── dev/                       # Dev scenes: check_scripts, MapPreview, HandCheck, AimCheck
└── docs/                      # Banner, screenshots, gif
```

The soldiers, maps and effects are drawn in code; the guns use sprite art under `assets/guns/`. That keeps the project small and easy to change.

---

## 🛠 Build from source

### Run on PC
1. Install **[Godot 4.3](https://godotengine.org/download/archive/4.3-stable/)** (standard version, not .NET).
2. Clone the repo:
   ```bash
   git clone https://github.com/<your-username>/MiniWarriors.git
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
| `--auto-host` / `--auto-join=IP` | Host or join automatically |
| `--auto-tdm` / `--auto-survival` | Start a team match (`--map=N`, `--bots=N`) |
| `--ff` / `--lowgrav` / `--inffuel` / `--startgun=N` | Match modifiers for testing |
| `--demo` | The local player is driven by the bot AI (for recording) |
| `--touch` | Show the touch controls on PC |
| `--debug-log` | Print match state every 2 s |
| `--shot=SEC:PATH` / `--quit-after=SEC` | Save a screenshot / quit after N seconds |

---

## 🧩 Extending the game

**Add a weapon:** add one entry to `DEFS` in `scripts/game/Weapons.gd`, drop its sprite in `assets/guns/`, and map it in `GUN_FILE`. `len` sets the drawn length (the gun is scaled to the character automatically); grip and muzzle points are read from `GunAnchors.gd`.

```gdscript
{"name": "Minigun", "kind": "hit", "dmg": 8, "rate": 20.0, "mag": 100, "reserve": 2,
 "reload": 3.0, "spread": 0.08, "pellets": 1, "range": 1100.0, "zoom": 1.1, "len": 50.0,
 "snd": "smg", "kick": 15.0, "dual": false},
```

**Add a map:** add a function in `scripts/game/Maps.gd` that returns solids (polygons), spawn points, team spawns, pickup spots and a theme. Add its name to `NAMES`, then run `dev/MapPreview.tscn` to check spawns and take preview screenshots.

---

## 🗺 Roadmap

- [x] Jetpack movement + dual joystick
- [x] 7 weapons, grenades, rockets
- [x] Hotspot/WiFi LAN multiplayer with auto discovery
- [x] Bots + practice mode
- [x] Team Deathmatch + Survival
- [x] Melee, crouch, zoom, dual wield
- [x] 13 weapons, 3 bomb types
- [x] 4 maps with parallax backgrounds
- [x] Character customization (colors, hats, gun skins)
- [x] Realistic scenery lighting + match modifiers
- [x] Settings: full control editor, sensitivity, volume, opacity
- [x] Wall climb / slide
- [x] Real weapon sprite art + character-sized, correctly-aimed guns
- [x] Clean icon-only Mini Militia-style control layout
- [ ] Capture the Flag
- [ ] More maps and a map editor
- [ ] Full sprite-rigged soldier art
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

**Control (sob button ekhon icon, kono lekha nai):**
- Bam joystick (D-pad icon): hata, upore tanle jetpack, niche tanle bosha (crouch)
- Dan joystick (target icon): aim, beshi tanle guli
- Grenade icon = bomb, reload icon (golakar tir) = reload, musti (fist) icon = melee, uporer crosshair = zoom
- Gun change korte **uporer weapon box e tap** koro; gun er upor diye gelei **auto pick** hoy
- Same choto gun (Pistol/Uzi/Magnum/TEC-9) duita tulle dual wield

**Control customize:** Settings → Edit Controls — protita button/stick drag kore sorano, boro-choto kora, on/off, opacity kom-beshi, ar left-hand mode — **sob kichu changeable**.

**Mode:** Deathmatch (sobai sobar against e), Team Deathmatch (Red vs Blue), Survival (sob manush vs bot).

**Customize:** Main menu → Customize e rong ar tupi/helmet bachai koro.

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

*Mini Warriors is an independent fan-made game inspired by classic 2D jetpack shooters. All code and sounds are original. It is not affiliated with any other game or company.*

<div align="center">

<br>

Made with ❤️ in Bangladesh by **Sowpnil Roy** using [Godot Engine](https://godotengine.org)

⭐ **If you like the game, give it a star!** ⭐

</div>
