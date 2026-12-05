# LemonFrenzy 🍋

A team-based Roblox paintball game built with Luau and Rojo.

## Implemented gameplay foundation

- First-person-only camera and a locally rendered marker viewmodel with firing recoil and movement sway.
- Three marker loadouts: Classic, Rapid, and Heavy, each with different damage, fire rate, magazine size, reserve ammo, reload time, range, and spread.
- Server-authoritative firing, hit validation, team damage, ammunition, reload timing, and cooldown checks.
- Keyboard and touch controls: click/tap to fire, R to reload, 1/2/3 to select owned markers, and B to open the locker.
- Lobby platform, opt-in match queue, countdown, team balancing, and match return to lobby.
- Three selectable arenas with map voting: Container Yard, Candy Park, and The Depot.
- Locker with unlockable marker styles and paint cosmetics bought with earned Coins.
- Persistent Tags, Wins, Coins, owned items, selected marker, and selected cosmetic using Roblox DataStores.
- Desktop and mobile HUD, team score, match timer, ammo display, and player leaderboard stats.

## Important matchmaking scope

The current queue matches players who are in the **same Roblox server**. Cross-server matchmaking (MemoryStore queue + TeleportService reserved match servers) is a separate deployment stage and needs a published experience with the destination place configured. This repository does not claim cross-server matchmaking is active yet.

## Project structure

```
default.project.json
aftman.toml
src/
  shared/
    Config.lua
    Maps.lua
    Weapons.lua
  server/
    Game.server.lua
  client/
    Client.client.lua
```

## Build with Rojo

1. Install Roblox Studio and [Aftman](https://github.com/LPGhatguy/aftman).
2. Clone this repository.
3. Run `aftman install`.
4. Run `rojo build default.project.json -o LemonFrenzy.rbxlx`.
5. Open `LemonFrenzy.rbxlx` in Roblox Studio.
6. Test with **Test → Start** and at least two local players.

For live synchronization, run `rojo serve default.project.json` and connect Studio's Rojo plugin.

## DataStore testing

After publishing the experience, enable **Game Settings → Security → Enable Studio Access to API Services** for Studio testing. DataStores are experience-scoped; use the same published experience when testing saved progress. Do not use production player data for experiments.

## Publish under your Roblox account

1. Sign in to the Roblox account that should own LemonFrenzy.
2. Open Roblox Studio and create a new experience from the account's **New Experience** flow.
3. Open the generated `.rbxlx` in Studio, then use **File → Publish to Roblox** (or **Publish to Roblox As…**) and select the experience created under your account.
4. In **Game Settings**, set the experience name, description, icon, supported devices, and access settings.
5. Publish again after changes. The experience will appear in your Creator Dashboard under your account.

For automated GitHub publishing later, create an Open Cloud API key with only the place-publishing permission needed for the target place, then save it as a GitHub Actions secret. Never commit the key or paste it into chat. The Place ID and Universe ID are identifiers, not passwords.

## Current status

The source has been committed to GitHub. It still needs a Rojo build, Studio playtesting, DataStore/API configuration, UI/device polish, and publishing from the intended Roblox account. The current queue is same-server only; cross-server matchmaking and production asset/animation uploads remain future work.
