<div align="center">

<img src="docs/banner.png" alt="Mini Warriors" width="100%">

<br>

[![Godot 4.3](https://img.shields.io/badge/Godot-4.3-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org)
[![GDScript](https://img.shields.io/badge/language-GDScript-355570)](https://docs.godotengine.org/en/4.3/tutorials/scripting/gdscript/)
[![Platform: Android](https://img.shields.io/badge/platform-Android%205.0%2B-3DDC84?logo=android&logoColor=white)](#-download)
[![Multiplayer: LAN](https://img.shields.io/badge/multiplayer-Hotspot%20%2F%20WiFi-ff9f1c)](#-how-lan-multiplayer-works)
[![Version](https://img.shields.io/badge/version-0.1.1-blue)](CHANGELOG.md)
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
- **7 weapons**: Pistol, Uzi, AK-47, Shotgun, Sniper (zoom + laser sight), Rocket Launcher, M14
- **Grenades** that bounce, plus **rocket blasts** with knockback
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
- **Deathmatch** with a kill limit and a time limit
- Kill feed, live scoreboard, end-of-match results, "Play again"

### 🤖 Solo
- **Practice mode** against bots
- 3 bot levels: Easy, Normal and Hard

</td>
</tr>
</table>

### 🗺 Maps

| Outpost | Catacomb |
|:---:|:---:|
| <img src="docs/screenshots/gameplay.png" width="420"> | <img src="docs/screenshots/catacomb.png" width="420"> |
| Daylight hills, floating platforms and a sniper perch on top | A dark cave with stalactites, tight corridors and a central pillar |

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
| Switch weapon | `SWAP` | `Q` |
| Grenade | `BOMB` | `G` |
| Reload | `RELOAD` | `R` |
| Pick up / swap a gun | `PICK` (or walk over it if your 2nd slot is empty) | `E` |
| Scoreboard | `Score` | `Tab` |
| Menu | `Menu` / Back button | `Esc` |

### Weapons

| Weapon | Damage | Fire rate | Magazine | Notes |
|---|:---:|:---:|:---:|---|
| Pistol | 20 | 4/s | 12 | Unlimited ammo, always in slot 1 |
| Uzi | 10 | 14/s | 35 | Close-range spray |
| AK-47 | 17 | 9/s | 30 | All-rounder |
| Shotgun | 12 × 8 | 1.3/s | 6 | Devastating up close |
| Sniper | 95 | 0.8/s | 5 | Camera zoom + laser sight |
| M14 | 34 | 3.2/s | 15 | Precise mid/long range |
| Rocket | 105 (splash) | 0.7/s | 1 | Blast radius + knockback |
| Grenade | 110 (splash) | — | 3 per life | Bounces, 2.6 s fuse |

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
│   ├── Settings.gd            # Saved name / sound / bot level + input map
│   └── Sfx.gd                 # Procedurally generated sound effects
├── scenes/                    # Thin .tscn files (UI is built in code)
├── scripts/
│   ├── game/
│   │   ├── World.gd           # The match: server logic, RPCs, snapshots, drawing
│   │   ├── Player.gd          # Movement, jetpack, soldier drawing
│   │   ├── Weapons.gd         # Weapon stats + gun drawings  ← add guns here
│   │   ├── Maps.gd            # Map data                     ← add maps here
│   │   ├── BotBrain.gd        # Bot AI
│   │   ├── Fx.gd              # Tracers, sparks, blood, explosions
│   │   └── DrawLayer.gd       # Callback-based drawing node
│   └── ui/
│       ├── MainMenu.gd · HostMenu.gd · JoinMenu.gd · WaitingRoom.gd
│       ├── HUD.gd             # Bars, ammo, kill feed, scoreboard, menus
│       ├── TouchControls.gd   # Floating dual joysticks + buttons
│       └── UI.gd              # Styled UI helpers
└── docs/                      # Banner, screenshots, gif
```

Everything is drawn in code: no sprite sheets and no audio files. That keeps the project small and easy to change.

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
| `--demo` | The local player is driven by the bot AI (for recording) |
| `--touch` | Show the touch controls on PC |
| `--debug-log` | Print match state every 2 s |
| `--shot=SEC:PATH` | Save a screenshot |

---

## 🧩 Extending the game

**Add a weapon:** add one entry to `DEFS` in `scripts/game/Weapons.gd` and a drawing case in `draw_gun()`.

```gdscript
{"name": "Laser", "dmg": 25, "rate": 6.0, "mag": 20, "reserve": 3, "reload": 1.5,
 "spread": 0.0, "pellets": 1, "range": 1800.0, "zoom": 1.2, "len": 44.0,
 "snd": "rifle", "proj": false, "kick": 20.0},
```

**Add a map:** add a function in `scripts/game/Maps.gd` that returns solids (polygons), spawn points, pickup spots and colors. Then add its name to `NAMES`.

---

## 🗺 Roadmap

- [x] Jetpack movement + dual joystick
- [x] 7 weapons, grenades, rockets
- [x] Hotspot/WiFi LAN multiplayer with auto discovery
- [x] Bots + practice mode
- [x] 2 maps
- [ ] Team Deathmatch (Red vs Blue)
- [ ] Melee attack
- [ ] More maps
- [ ] Character customization (colors, helmets)
- [ ] Settings: joystick size and sensitivity
- [ ] Capture the Flag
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
- `SWAP` gun change, `BOMB` grenade, `RELOAD`, `PICK` gun tola
- 2nd slot khali thakle gun er upor diye gelei auto pick hobe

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

*Mini Warriors is an independent fan-made game inspired by classic 2D jetpack shooters. All code, art and sounds are original. It is not affiliated with any other game or company.*

<div align="center">

<br>

Made with ❤️ in Bangladesh by **Sowpnil Roy** using [Godot Engine](https://godotengine.org)

⭐ **If you like the game, give it a star!** ⭐

</div>
