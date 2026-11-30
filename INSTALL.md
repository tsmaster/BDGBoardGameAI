# Installing BDG Board Game AI in another Godot project

Everything the library needs is in one folder: `addons/bdg_board_game_ai/`.
Nothing depends on `examples/` or the scripts in the repo root.

## Copy the addon

```bash
cp -r BDGBoardGameAI/addons/bdg_board_game_ai  /path/to/other_project/addons/
```

1. **Open the other project in the editor.** Godot rescans and registers the
   global classes (`BDGGameState`, `BDGAIPlayer`, `BDGMinimaxAI`, ...). If the
   project is already open, the editor picks the files up on refocus, or run
   `godot --headless --path . --import`.
2. **Enabling the plugin is optional.** `plugin.gd` is an empty stub, so
   Project Settings -> Plugins -> enable only lists it. The classes work
   without it.
3. **Keep the `.uid` files** next to the scripts. They are in the repo, so
   copying the folder includes them.

## Use it from your game

```gdscript
class_name MyGameState extends BDGGameState
# implement clone, get_current_player, get_legal_moves, apply_move,
# is_terminal, get_terminal_value (and optionally evaluate)

var ai := BDGAIRegistry.create("MCTS", 1000)   # or BDGMinimaxAI.new(6, true)
var move = ai.choose_move(state)
state.apply_move(move)
```

For a game with chance, also implement `is_chance_node()` and
`get_chance_outcomes()`, and call `state.resolve_chance_nodes(rng)` before each
`choose_move()`. The Random and Minimax AIs play such
games; MCTS does not yet.

`BDGAIRegistry.get_names()` lists the algorithms available for a runtime menu.
See `examples/tic_tac_toe_state.gd` for a short reference implementation of
`BDGGameState`; it is not needed in the other project.

## Keeping several projects in sync

- **Symlink:** `ln -s` the addon folder into each project's `addons/`. Edits to
  the library show up everywhere, but a symlink does not survive exporting or
  zipping as-is, and behaves differently on Windows.
- **Git submodule:** this repo keeps the addon in a subfolder, so a submodule
  would end up at `addons/bdg_board_game_ai/addons/bdg_board_game_ai`.
  Publishing just the addon folder as its own repo would make this cleaner.
