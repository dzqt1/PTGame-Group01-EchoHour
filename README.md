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

- Godot 4.8 (standard build, Forward+ renderer)
- Git
- Git LFS

```bash
git lfs install
git clone https://github.com/dzqt1/PTGame-Group01-EchoHour.git
cd PTGame-Group01-EchoHour
git checkout refactor
```

Open `project.godot` in Godot 4.8 and run the project. The main scene is
`ui/screens/main_menu/main_menu.tscn`.

There is no exported build. Run the game from the editor.

The sprites are stored in Git LFS. If you clone without `git lfs install`, the images arrive as
small text pointer files and the game shows blank tiles.

## Gameplay

- The player moves on a square grid. One arrow press moves one tile; holding the key keeps moving.
- The game records deliberate player steps. `Z` rewinds one turn and `R` restarts the level.
- After `echo_delay` steps, a ghost called the Echo appears on your starting tile.
- The Echo replays your recorded steps, one player turn behind, for up to `echo_turn` steps.
- Touching the Echo ends the run. It also remains active after finishing its steps until it falls
  off the map, collides with you, or the level is restarted.
- Buttons open and close linked doors and trapdoors. Ladders allow vertical movement.
- Open a trapdoor under the player and the player falls. Falling off the map restarts the level.
- The goal tile is the win tile. Only the player can activate it.

`Play` opens the chapter/level selector. Cleared progress is saved in `user://progress.cfg`, and
later levels unlock after clearing the previous one. `Editor` opens the level editor, which can
load/save custom levels under `user://custom_levels/` and test-play them.

## Project layout

| Path | Purpose |
| --- | --- |
| `project.godot` | Engine settings: main menu scene, window, `canvas_items` stretch, autoloads |
| `autoloads/` | `GameSession` (scene transitions, progress, level lists), `AudioManager` (SFX/BGM) |
| `game/game.tscn` | Game scene: map container, tile map, player, HUD, pause menu |
| `game/game_manager.gd` | Rules: loads levels, tracks occupancy/undo, buttons/doors, Echo, win/lose |
| `game/level/level_visuals.gd` | Shared tile/device rendering used by game and editor |
| `game/level/level_data/` | `LevelData` and `TileCell` with schema constants/helpers |
| `game/level/loaders/` | Static JSON loader and exporter (`JsonMapLoader`, `JsonMapExporter`) |
| `game/entities/player/` | Player input, grid movement, falling, step recording |
| `game/entities/echo/` | Echo replay, gravity, collision, fade/tint |
| `game/hud/` | `HintPanel`, `EchoTimeline`, shared HUD pieces |
| `game/level/link_color_helper.gd` | Link color keys, device textures, color-swap shader material |
| `editor/` | Level editor scene and painting/property logic |
| `ui/screens/main_menu/` | Main menu, settings sliders, hosted level selector |
| `ui/overlays/` | `LevelSelectPanel`, `PauseMenu`, `LevelResultPanel`, `ConfirmDialog` |
| `levels/*.json` | Official level data (`level_0-1` .. `level_0-3`, `level_1-1` .. `level_1-7`) |
| `assets/art/` | Tiles, entities, UI, backgrounds (`32x32` source tiles displayed at `72px`) |
| `assets/fonts/`, `assets/audio/`, `resources/` | Fonts, audio, shaders |

## Levels

Levels are JSON files loaded at runtime. There is no scene per level. Coordinates are zero-based
and start at the top-left tile. `level_name` is optional; `player_spawn` defaults to `(0, 0)`.

```json
{
  "level_name": "Button Tutorial",
  "echo_config": { "enabled": true, "echo_delay": 3, "echo_turn": 3 },
  "hints": [
    { "key": "Z", "text": "to rewind" },
    { "key": "R", "text": "to reset" }
  ],
  "width": 12,
  "height": 8,
  "player_spawn": { "x": 2, "y": 4 },
  "tiles": [
    { "x": 3, "y": 2, "type": "goal" },
    { "x": 4, "y": 2, "type": "normal" },
    {
      "x": 5,
      "y": 2,
      "type": "trapdoor",
      "properties": { "id": "blue", "start_closed": false, "is_open": true }
    },
    {
      "x": 5,
      "y": 4,
      "type": "button",
      "properties": { "mode": "hold", "target_id": "blue", "is_pressed": false }
    }
  ]
}
```

`tiles` only needs non-empty cells; the loader fills the rest with `empty`. `echo_config` is
optional (Echo off when absent). `hints` is optional and accepts `{ "key", "text" }` objects or
bare strings; the editor preserves loaded hints when saving.

| Field | Type | Meaning |
| --- | --- | --- |
| `level_name` | string | Level title and progress label |
| `width`, `height` | int | Map size in tiles |
| `player_spawn` | object | Start tile, `x` and `y` |
| `echo_config.enabled` | bool | Turns the Echo on or off |
| `echo_config.echo_delay` | int | Player steps before the Echo appears |
| `echo_config.echo_turn` | int | Number of recorded steps the Echo has slots for |
| `tiles` | array | Tiles that are not empty |

| Tile type | Behavior |
| --- | --- |
| `empty` | Empty space |
| `normal` | Solid floor |
| `ladder` | Allows up and down movement |
| `button` | Changes state when stepped on; sends `target_id` |
| `door` | Blocks sideways movement until open; has an `id` |
| `trapdoor` | Supports entities only while closed; has an `id` |
| `goal` | Win tile; player only |

Per-tile options live in the nested `properties` object:

- `button`: `mode` is `toggle` (default) or `hold`; `target_id` is a color key; `is_pressed`
  defaults to `false`.
- `door` / `trapdoor`: `id` is a color key; `start_closed` defaults to `true`; `is_open`
  defaults to `false`.
- Color keys are `blue` (default), `red`, `green`, `yellow`, `purple`, `orange`.
- A button opens/closes linked doors and trapdoors according to `should_open` and each device's
  `start_closed` (inverted when `start_closed` is `false`).
