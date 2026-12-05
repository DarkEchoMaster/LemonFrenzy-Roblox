# LemonFrenzy 🍋

A colorful, team-based Roblox paintball game. The Roblox source project is maintained in GitHub and built with [Rojo](https://rojo.space/).

## Current prototype

- Red vs. Blue team balancing
- Procedurally assembled Container Yard blockout
- Server-validated paintball raycasts and team damage
- Paint trails and impact effects
- Respawning, Tags/Wins leaderstats
- Timed rounds and first-to-30 scoring
- Desktop mouse and mobile fire button HUD

This is an early playable foundation, not a finished or published Roblox experience. The map is currently a graybox-style blockout made from Parts; custom art, animation, audio, persistent progression, and production matchmaking are future work.

## Project structure

```
default.project.json
aftman.toml
src/
  shared/Config.lua
  server/Game.server.lua
  client/Client.client.lua
```

## Build with Rojo

Requirements: Roblox Studio and Aftman.

1. Install [Aftman](https://github.com/LPGhatguy/aftman).
2. Clone this repository.
3. Run `aftman install`.
4. Run `rojo build default.project.json -o LemonFrenzy.rbxlx`.
5. Open the generated `.rbxlx` file in Roblox Studio.
6. Use **Test → Start** with multiple local players to test team play.

For live synchronization while developing, run:

```sh
rojo serve default.project.json
```

Then connect Roblox Studio's Rojo plugin to the local server.

## Publishing

Publishing to an existing Roblox experience can be automated with Roblox Open Cloud's Place Publishing API. Before enabling that workflow, configure a Roblox experience/place and an Open Cloud API key with the minimum required place-publishing permission. Store the key as a GitHub Actions secret; never commit credentials. The game has not yet been connected to a Roblox experience or published.

## Planned next

1. Improve arena art, cover, spawn rooms, and map boundaries.
2. Add a proper first-person paintball marker and reload/ammo system.
3. Add match intermission UI, kill feed, and team selection.
4. Add persistent player progression and cosmetic unlocks.
5. Add automated build validation and controlled Open Cloud publishing.
