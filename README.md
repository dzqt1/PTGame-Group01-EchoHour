# Echo Hour

A 2D grid puzzle platformer built with Godot 4. This was made for the group project of the Game Development course.

## Team

Group 01 - cam on lord gaben

| Student ID | Name |
| --- | --- |
| 23120059 | Trần Đình Luân | 
| 23120064 | Nguyễn Thiện Nhân |
| 23120066 | Võ Thiện Nhân |

## Run the game

Requirements:

- Godot 4. (standard build, Forward+ renderer)
- Git
- Git LFS

```bash
git lfs install
git clone https://github.com/dzqt1/PTGame-Group01-EchoHour.git
cd PTGame-Group01-EchoHour
git checkout temp
```

Open `project.godot` in Godot 4. The main scene is `game.tscn`.

There is no exported build. Run the game from the editor.

The sprites are stored in Git LFS. If you clone without `git lfs install`, the images arrive as
small text pointer files and the game shows blank tiles.

## Gameplay

- The player moves on a square grid. One arrow press moves one tile; holding the key keeps moving.
- The game records every step you take.
- After `echo_delay` steps, a ghost called the Echo appears on your starting tile.
- The Echo replays your recorded steps, delayed by `echo_delay` steps, for `echo_turn` steps.
- Touching the Echo ends the run. This happens when both stand on the same tile.
- Buttons open and close doors and trapdoors. Ladders allow vertical movement.
- Open a trapdoor under the player and the player falls. Falling off the map restarts the level.
- The goal tile is the win tile. Only the player can activate it.

## Project layout

| Path | Purpose |
| --- | --- |
| `project.godot` | Engine settings: main scene, 960x640 window, `canvas_items` stretch |
| `game.tscn` | Root scene: map container, tile map, player |
| `scripts/systems/game_manager.gd` | Connects the parts: loads a level, draws tiles, handles buttons and doors, spawns the Echo, checks collisions, restarts |
| `scripts/character/player.gd` | Input, grid movement, step recording |
| `scripts/character/echo.gd` | Replays recorded steps, gravity, fade out |
| `scripts/level/level_data.gd` | Hold current level's state |
| `scripts/level/tile_cell.gd` | Coords and properties of each tile. Held by LevelData |
| `scripts/level/loaders/*` | Reads and save level JSON |
| `levels/*.json` | Level data. Only `level_1.json` is loaded |
| `scenes/*` | Contains scenes, duh |
| `assets/tiles/sprites/` | 32x32 tile images, drawn at 64x64 |
| `assets/entities/sprites/` | Player and Echo images |

## Levels

Levels are JSON files loaded at runtime. There is no scene per level. Coordinates are zero-based
and start at the top-left tile.

```json
{
  "level_name": "Test level",
  "width": 12,
  "height": 7,
  "player_spawn": { "x": 1, "y": 5 },
  "echo_config": { "enabled": true, "echo_delay": 3, "echo_turn": 3 },
  "tiles": [
    { "x": 1, "y": 5, "type": "normal" },
    { "x": 4, "y": 5, "type": "ladder" },
    { "x": 6, "y": 2, "type": "goal" }
  ]
}
```

| Field | Type | Meaning |
| --- | --- | --- |
| `level_name` | string | Label printed in the output panel |
| `width`, `height` | int | Map size in tiles |
| `player_spawn` | object | Start tile, `x` and `y` |
| `echo_config.enabled` | bool | Turns the Echo on or off |
| `echo_config.echo_delay` | int | Player steps before the Echo appears |
| `echo_config.echo_turn` | int | Steps the Echo repeats before it vanishes |
| `tiles` | array | Tiles that are not empty |

`echo_config` is optional. When it is absent, the Echo is off.

| Tile type | Behavior |
| --- | --- |
| `normal` | Solid floor |
| `ladder` | Allows up and down movement |
| `button` | Changes state when stepped on; sends `target_id` |
| `door` | Blocks sideways movement until its `id` is open |
| `trapdoor` | Supports the player only while closed; has an `id` |
| `goal` | Win tile; player only |

Button properties: `mode` is `toggle` (default) or `hold`. `target_id` matches the `id` of a door
or trapdoor. Doors and trapdoors use `is_open` as their state.
