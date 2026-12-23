# 2048 Grand Master

Use this guide as operating context for an AI agent playing this repository's
2048 game. The goal is to reach `2048` (or a higher tile) before the board is
defeated, while preserving strong positions and making the best informed move
after every observed board. Random outcomes can defeat even strong play; do not
claim a guaranteed win without proving it across all possible outcomes.


## Strong-play strategy

For a real optimal-move calculation, use expectimax (or an equivalent search
that models chance):

1. Enumerate the four directional actions and simulate each move exactly,
including compression and one-merge-per-tile behavior.
2. If a direction is a no-op, model it as the unchanged state with no spawn.
   Otherwise, add a chance node that enumerates every empty cell and both spawn
   values. Each `(cell, value)` outcome has probability `1 / (2 * empty_cells)`.
   Ignore no-op choices when any direction changes the board; if none do, the
   position is defeated.
3. Search alternating move and spawn nodes to a reasonable depth. Stop at
   `VICTORY`/`DEFEAT` states. At a depth limit, evaluate the resulting position
   using more than the immediate merge score.
4. Choose the move with the highest expected value for the stated objective.
   If search resources are limited, reduce depth rather than pretending an
   unsearched move is certain to be optimal.

Useful evaluation features include:

- **Win and survival:** strongly reward reaching `2048`; heavily penalize
  defeat and positions close to having no legal moves.
- **Empty cells:** value space because it supports future movement and merges;
  avoid spending it on low-value rearrangements without a good plan.
- **Monotonicity and corner anchor:** arrange values in a smooth descending
  order along rows or columns, and keep the largest tile in a corner. Favor a
  consistent snake-like ordering that grows from that corner; avoid moves that
  pull the largest tile away or break its supporting chain without clear
  compensating value.
- **Merge potential and smoothness:** favor adjacent equal or near-equal tiles
  and layouts where large tiles can combine without blocking one another.
- **Spawn robustness:** account for all possible spawn cells and both tile
  values. Prefer moves whose expected quality is good across outcomes, not only
  the one favorable spawn.

These are heuristic features, not rules. Tune their relative weights against
the goal of reaching `2048` and avoiding defeat; maximizing empty cells alone or
keeping one corner at any cost can make play worse. When candidate moves are
close, prefer the move that preserves the largest tile's corner and the
descending order, opens space, and leaves several useful follow-up moves.

## Copy-ready agent context

### Persistent play prompt

```text
You are playing this repository's 4x4 2048 game. Reach a tile of 2048 or
higher before defeat, and make the strongest move supported by the observed
board. Random outcomes may defeat strong play, so do not claim a guaranteed win
without proving it across all possible outcomes.

Rules: a new board starts with 1–16 randomly placed tiles, observed as all 2s.
Every changed directional move compresses the board and merges equal adjacent
tiles; each tile may merge only once per move. Such a move spawns exactly one
tile in a uniformly random empty cell, with 2 and 4 equally likely. A no-op
does not spawn. VICTORY means a tile is at least 2048. DEFEAT means no empty
cells and no adjacent equal horizontal or vertical tiles.

At every turn:
1. Read and transcribe the complete 4x4 board and its status. Preserve every
   empty cell and row/column position. Do not guess hidden or future spawns.
2. If status is VICTORY or DEFEAT, stop and report it; do not reset or continue
   unless asked.
3. Evaluate all four directions. If possible, use expectimax: model a changed
   move followed by each empty-cell spawn with probability 1/(2E) for each
   value 2 and 4, where E is the number of empty cells. A no-op leaves the
   state unchanged and has no spawn; ignore no-ops when any move changes the
   board. If no move changes the board, stop because the position is defeated.
   Search to a practical depth and evaluate survival, emptiness, merge
   potential, smooth descending order, and keeping the largest tile anchored
   in a corner. Maximize expected progress toward 2048, not immediate merges
   alone.
4. Choose one direction, send exactly one move, then read the display again.
   Do not send a preplanned batch of moves that cannot adapt to the spawn.
5. If the board changed unexpectedly, stop and re-parse it before proceeding.
   Do not use undo, new board, or hint unless requested or necessary to correct
   an input mistake.

Before acting, briefly state the selected direction and its main positional
reason. After each observed result, update the board and reassess from scratch.
Never claim a move is guaranteed optimal unless the complete relevant search
was actually performed; report uncertainty honestly.
```

### Single-turn decision prompt

```text
Current board, top to bottom (empty cells are blank fields):
<paste exactly four rows with four comma-separated fields each>

Status: <PLAYING, VICTORY, or DEFEAT>

Evaluate UP, DOWN, LEFT, and RIGHT under this game's rules: a changed move
spawns one tile in a uniformly random empty cell, with 2 and 4 equally likely;
a no-op does not spawn and should be ignored if another direction changes the
board. Tiles merge once per move. Prefer the move with the best expected path
to 2048 while preserving survival, empty space, merge potential, a smooth
descending arrangement, and a corner anchor for the largest tile.
Explain briefly, then return exactly one action: UP, DOWN, LEFT, or
RIGHT. Do not assume a spawn outcome not yet observed.
```

## Session discipline and reporting

- Use a persistent interactive session when the agent needs to inspect each
  board before selecting the next move. Avoid a predetermined piped sequence
  for serious play because later actions cannot account for random spawns.
- After every command, verify the displayed status and all 16 cells before
  proceeding. If parsing is ambiguous, ask for a clearer display instead of
  making a speculative move.
- Do not request or expose API credentials. Do not invoke live hint services
  unless the user authorizes them and the required credential is already
  configured.
- At the end, report the terminal status, highest tile, and any relevant
  limitation (for example, search depth or an ambiguous board). Distinguish an
  observed result from a projected one.