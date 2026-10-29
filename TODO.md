# TODO

- [ ] Consider moving this code under the MeatEngine repo (`~/Dropbox/Dev/MeatEngine`).
      Decide on the layout (addon folder inside it vs. separate repo), and update
      `INSTALL.md` and the `GODOT` default path in `run_tests.sh` / `play.sh` if it moves.

## Support games with chance (e.g. backgammon)

Additive change: existing games and algorithms keep working unchanged.

- [ ] `BDGGameState` interface
  - `is_chance_node() -> bool`, default `false`.
  - `get_chance_outcomes() -> Array` of `[outcome, probability]` pairs (backgammon:
    the 21 distinct rolls; doubles 1/36, non-doubles 2/36).
  - At a chance node, `apply_move(outcome)` applies the outcome.
  - Backgammon flow: roll, then moves, then roll. One checker move at a time with the
    same player staying on turn (as in Cromwell's Checkers); forced passes use the
    existing pass-move convention.
- [ ] Helper that advances a state past chance nodes by sampling, so callers don't
      reimplement it. `choose_move()` is only called at decision nodes.
- [ ] Random AI: no change beyond the helper above.
- [ ] Minimax -> expectiminimax: probability-weighted average at chance nodes.
  - Alpha-beta is weaker: cutoffs can't pass through an average without value bounds,
    so `evaluate()` must stay in [-1, 1] and be reasonably calibrated.
  - Cost rises sharply (backgammon: 21 rolls x ~20-30 moves per ply), so expect depth
    2-3 at most. Heuristic quality matters more because averaging amplifies bad scaling.
- [ ] MCTS: playouts already sample outcomes. In the tree, at a chance node during
      selection sample an outcome by probability and descend into a child keyed by that
      outcome (create if missing). No UCT at chance nodes.
- [ ] Test case first: two-player **Pig** (roll; a 1 loses the turn's points; otherwise
      roll again or hold). Optimal Pig play is well studied, so it gives expectiminimax
      a ground truth to check against before attempting backgammon.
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
