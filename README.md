# Puzish Hub — THE WRAITH: SURVIVAL

Keyless script hub for **[THE WRAITH: SURVIVAL](https://www.roblox.com/games/118511908531842)** (`PlaceId: 118511908531842`).

- **Keyless** & clean defaults (nothing enabled on launch)
- **Menu toggle:** `Insert` (rebindable & auto-saved)
- **UI:** Obsidian + SaveManager / ThemeManager

## Loadstring

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/JustANoviceCoder/THE-WRAITH-Survival-hub/main/Wraith_Hub.luau"))()
```

## Features

### Survival & ESP
- **Godmode** (damage block, entity look check bypass, auto-parry/block)
- **Inf Stamina** & **Inf NV Batteries**
- **NV Upgrade (1000m)** & **Lantern / Darkeye+**
- **No Cooldowns**, **Anti-Debuffs**, **Rad Barrier**
- **Instant Prompts / Vest / Heal / Vitamins**, **Auto Adrenaline**
- **Hazard Alerts**, **SR / PSR / GSR HUD**
- **Dedicated ESP Tab:** Wraith, TP Warning, Player, Scrap, Gift (Rarity Colors) & Orb ESP with custom ColorPickers, 2D Box ESP, Tracers, Rainbow RGB & shared ESP RGB Speed
- **Teleports:** Fruit Plate, Weather Machine, Shop, Mythic, Hide, Cave, Spawn, Buildings

### Combat
- **Gun Mods** (no recoil/spread, auto fire, faster velocity/cooldown)
- **Silent Aim** (head aim + wallbang)
- **Inf Hold / Instant Reload**
- **Auto Assist** (M1 Garand / MP4 / Mark XIX / B50 — auto-un-sprints when running, skips GSR/SSR, stops on `Has Assisted!`)
- **Melee KillAura** (Hitbox Touch & Range modes, 0-750 Hits/s with built-in Anti-Ping, Auto-Equip, Multi-Melee Swap), **Fast Melee**, **Auto-Evade Wraith**

### Scraps & Move
- **Auto Scrap** (rad-zone safe) + **Scrap Filter** multi-select (all scraps including `Wet Scrap`, `Windy Scrap`, `Lightning Scrap` & weather drops)
- **Auto Orb** & **Smart Auto Put Orb** (`Orb of Wind` -> `Orb of the Sea`, including `Orb of the Sun` & `Orb of Aurora`, automatically waits during `50%+` or equal/higher luck weather)
- **Auto Loot Nearby**, **Free Keen Eye**, **Auto Skip Day**, **Smart Loot Priority**, **Skip Low Scraps**
- **Fly**, **Noclip**, **Infinite Jump**, **ClickTP (Ctrl+LMB)**, **WalkSpeed**, **JumpPower**

### Misc, Observe & Telegram Bot
- **UI & Keybinds:** Home tab (executor/account/live server stats/changelog), Christmas!! theme, Menu Blur & Snowflakes, keybinds on KillAura / Auto Assist / Auto Kill Wraith / Panic Mode
- **FullBright**, **No Fog**, **Clear Blur**, **No Cam Shake**, **Anti-AFK**, **Rejoin / ServerHop**
- **Freecam**, **Wraith Cam**, **Spectate Player**, **Session Stats**
- **Telegram Alert & Control Bot:**
  - Alerts on rare nights (`PSR` / `GSR` / `SSR`)
  - Commands: `/start`, `/pity`, `/weather`, `/scraps`, `/screen`, `/app`, `/status`
  - Inline buttons under bot messages (`Auto Scraps`, `Auto Assist`, `Screen`, `📱 Open Hub + Screen`)

## Telegram Live Mini App & `/screen` Helper (Windows)

Stream only the `Roblox` window live inside Telegram and control every Puzish Hub toggle, slider, dropdown, teleport, and mouse/keyboard action remotely:

1. Install Python 3 + Pillow (`pip install pillow`).
2. Run [`tg_screen_helper/start_screen_helper.bat`](./tg_screen_helper/start_screen_helper.bat) (auto-downloads portable `cloudflared.exe` if missing).
3. Keep it open alongside Puzish Hub — it starts an ephemeral Cloudflare Tunnel (`https://*.trycloudflare.com/app`), registers the bot's **Open Hub** menu button via Telegram `setChatMenuButton`, verifies Telegram `initData` HMAC-SHA256 against your configured `chat_id`, and syncs Hub UI state two-way over `127.0.0.1:17890`.
