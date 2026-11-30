# TODO

- [ ] Consider moving this code under the MeatEngine repo (`~/Dropbox/Dev/MeatEngine`).
      Decide on the layout (addon folder inside it vs. separate repo), and update
      `INSTALL.md` and the `GODOT` default path in `run_tests.sh` / `play.sh` if it moves.

## Support games with chance (e.g. backgammon)

Additive change: existing games and algorithms keep working unchanged.

- [x] `BDGGameState` interface
  - `is_chance_node() -> bool`, default `false`.
  - `get_chance_outcomes() -> Array` of `[outcome, probability]` pairs (backgammon:
    the 21 distinct rolls; doubles 1/36, non-doubles 2/36).
  - At a chance node, `apply_move(outcome)` applies the outcome.
  - Backgammon flow: roll, then moves, then roll. One checker move at a time with the
    same player staying on turn (as in Cromwell's Checkers); forced passes use the
    existing pass-move convention.
- [x] Helper that advances a state past chance nodes by sampling, so callers don't
      reimplement it. `choose_move()` is only called at decision nodes. Done as
      `resolve_chance_nodes(rng)` and `sample_chance_outcome(rng)` on
      `BDGGameState`.
- [x] Random AI: no change beyond the helper above.
- [x] Minimax -> expectiminimax: probability-weighted average at chance nodes.
  - Done in `BDGMinimaxAI`. `depth` counts decisions; chance nodes are free.
  - Alpha-beta is weaker: cutoffs can't pass through an average without value bounds,
    so `evaluate()` must stay in [-1, 1] and be reasonably calibrated.
  - Cost rises sharply (backgammon: 21 rolls x ~20-30 moves per ply), so expect depth
    2-3 at most. Heuristic quality matters more because averaging amplifies bad scaling.
- [ ] MCTS: playouts already sample outcomes. In the tree, at a chance node during
      selection sample an outcome by probability and descend into a child keyed by that
      outcome (create if missing). No UCT at chance nodes.
- [x] Test case first: two-player **Pig** (roll; a 1 loses the turn's points; otherwise
      roll again or hold). Optimal Pig play is well studied, so it gives expectiminimax
      a ground truth to check against before attempting backgammon.
  - Done: `examples/pig_state.gd`, `pig_solver.gd` (exact optimal play),
    `test_pig.gd` and `pig_tournament.gd` (slow strength measurement).
  - Lesson: `evaluate()` must be consistent across a turn boundary. Inconsistent
    estimates passed at depth 1 and lost almost every game at depth 2.
- [ ] Faster chance search: Star1/Star2 pruning. Alpha-beta only cuts between
      consecutive decisions, which Pig never has.
- [ ] Second chance test game: **Farkle** (after Pig). Roll 6 dice; set aside scoring
      dice; then roll the rest or bank. No scoring dice = "farkle" (lose the turn's
      points); scoring with all 6 = "hot dice" (roll all 6 again). Race to a target
      score (commonly 10,000, with a final round after someone reaches it).
  - Chance outcomes: a roll of n dice. Use the 462 multisets (6 dice) with multinomial
    probabilities, not 6^6 ordered rolls; smaller counts for fewer dice.
  - Decisions: which scoring dice to set aside (each subset/combo is a move), then a
    separate "roll" or "bank" move. Same player stays on turn between them.
  - Rules to make options (like Cromwell's): scoring table (straights, three pairs,
    n-of-a-kind values), minimum score to get on the board, target score, final-round
    rule, hot-dice behavior.
  - Needs a good `evaluate()`: terminal win/loss comes late, so depth-limited search
    leans on score difference plus turn points at risk.
  - Many players is the common form; the interface is two-player only, so start with
    two players (multi-player is out of scope below).
- Out of scope / known limits:
  - More than two players (Farkle is often played with 3+, so this limits it to the
    two-player variant for now).
  - Hidden information (poker etc.) needs information-set search (ISMCTS): a separate
    interface and project.
  - Gammon/backgammon scoring and the doubling cube break the plain win/draw/loss
    model. Values scale to [-1, 1] but lose how much a win is worth.

## AI commentary on the player's moves

Idea: opponent AIs comment on the human's moves ("you took my queen", "nice, you hold
the center"). The library emits structured facts; turning them into text is the game
layer's job (templates, personalities, or an LLM).

- [ ] Layer 1, move quality from search values (not just static evaluation).
  - Add something like `evaluate_moves(state)` on `BDGAIPlayer`, returning a move -> value
    map. Minimax already has these at the root; MCTS has a win rate per root child.
  - Compare the played move to the best available (regret, like centipawn loss) to label
    moves great / fine / inaccuracy / blunder.
  - Search values beat a static before/after delta: a capture can be a blunder if it was
    bait, and only search sees that.
- [ ] Layer 2, game-supplied move features: optional
      `get_move_features(state, move) -> Dictionary`, e.g. `{"captured": "queen",
      "gave_check": true}`. The generic layer gives the tone; the game gives the vocabulary.
- [ ] Layer 3, named evaluation terms (covers "strong presence in the middle"): the game
      exposes `evaluate_terms(player) -> Dictionary` (material, center control, mobility,
      corners, ...) and `evaluate()` becomes their weighted sum. Commentary reports the
      term that changed most between positions. Also useful for tuning the AI.
  - Real pattern awareness (forks, pins, ...) would need per-game detectors; optional,
    cannot be inferred by the library.
- [ ] Facts record per human move: move, features, value swing, biggest term changes,
      who is ahead.
- [ ] Analyze the human's position while they think (`WorkerThreadPool`; `clone()` gives
      each search its own state) so commentary is ready the moment they move.
- [ ] Prototype on Cromwell's Checkers first (terms: material, advancement, back-row
      presence), then a richer game (chess, Reversi, Connect Four).
- Limit: commentary is only as insightful as `evaluate()` and its terms; tic-tac-toe
  will be thin.

## Test-case games

- [x] Tic-tac-toe
- [x] Cromwell's Checkers (rules are options)
- [ ] Connect Four
- [ ] Mancala (Kalah)
- [ ] Reversi/Othello (needs a pass-move convention)
- [ ] Nim
- [ ] Dots and Boxes
- [ ] Hex
- [ ] Breakthrough (optional)
- [ ] Pig and Farkle (dice games; see the chance section above)
