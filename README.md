# Wall movement for Roblox

Vault, window dive, pull up and wall cover for R6 characters, in one LocalScript. It finds walls by itself, so you don't have to tag or set up your map, and it uses no uploaded animations.

<!-- Drag your clip here while editing this file on GitHub -->

## About

<!-- Write this part in your own words. For example: what you were making, why you wanted these moves, what was hard. -->

## Moves

| Move | Keyboard | Controller | When |
| --- | --- | --- | --- |
| Vault | Space while moving at it | A | Wall 1.5 to 4.6 studs high, up to 3.2 thick |
| Dive and roll | Space while moving at it | A | Window at least 3 studs wide and 2.3 high |
| Pull up | Space while moving at it, or jump at the ledge | A | Ledge up to 8 studs above your feet |
| Hide against a wall | Q | B | Wall from 5 studs: standing. From 3: sitting |
| Move along the wall | A and D | Left stick | While hiding |
| Lean out | Keep walking at the edge | Left stick | While hiding |
| Let go | Q, Space or walk away | B, A or walk away | While hiding |

## Install

1. Download `WallMovement.rbxmx`.
2. In Roblox Studio, right-click **StarterPlayer > StarterPlayerScripts** in the Explorer, insert the file, and pick `WallMovement.rbxmx`.
3. Open **Avatar Settings**, click **⋯** and set the game to **R6 Only**. Keep **Abilities** on **Legacy Humanoid**.
4. Press Play, walk at a low wall and press Space.

Using Rojo? Point `StarterPlayer.StarterPlayerScripts.WallMovement` at the `src` folder.

## Settings

Keys, wall heights and speeds are in the `Settings` module inside the script.

- **Keep a wall or model out of it:** give it the attribute `NoParkour`, set to true.
- **Switch the moves off for a while**, for example in a cutscene: give the player the attribute `WallMovementOff`, set to true.
- **Look through NPCs:** give them the tag `WallMovementIgnore`.
- **Know what the player is doing:** during a move the character has the attribute `ParkourMove` (`Vault`, `Dive`, `Climb` or `Cover`). While leaning it also has `CoverPeek`: 1 to the character's right, -1 to its left.

## Limits

- R6 only.
- Only anchored parts work as walls.
- Other players see your body move, but not the poses.
- There is no touch button for hiding.
- It runs on the player's own device, so a server anti-cheat that checks speed or position may need to allow it.

## Files

- `WallMovement.rbxmx`: everything in one file, ready to insert
- `src/init.client.lua`: finds the walls and moves the body
- `src/Poses.lua`: the poses and the maths that blends them
- `src/Settings.lua`: the settings

## Credits

By G94NG. The code was made with AI help (Claude). The poses were made by studying a movement video by @goxky on TikTok. No code or animation files from it were used.

## License

[MIT](LICENSE). You can use, change and share it for free, as long as you keep the license text with it.
