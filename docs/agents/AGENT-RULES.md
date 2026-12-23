## Rules of this implementation

- The board is 4 by 4. At a new game, the implementation places a random number
  of `2` AND `4` tiles, from 1 through 16, in random cells. Do not assume the classic
  two-tile opening
- A directional move slides all tiles as far as possible in that direction.
  Adjacent equal tiles combine into their sum; each tile can participate in at
  most one merge during a move. A resulting tile cannot merge again in that
  same move.
- If a move changes the board, exactly one tile spawns in an empty cell. The
  observed spawn values are `2` and `4`, with a 50/50 split; the
  code chooses between them with equal probability. Treat the spawn location
  as uniformly random among empty cells.
- A move that leaves the board unchanged is a no-op and does not spawn a tile.
- The status is `VICTORY` when any tile reaches `2048` or higher. The status is
  `DEFEAT` when there are no empty cells and no equal horizontal or vertical
  neighbors. Stop after victory or defeat unless the user explicitly asks to
  continue.
- `undo` returns to the previous saved board state when one exists. `new board`
  discards the current game. Neither is a strategic move; do not use either
  unless requested or needed to recover from an explicitly identified input
  mistake.
- `hint` requests an AI suggestion through the configured AI client. It may
  require `MOONSHOT_AI_API_KEY` and should not be treated as an oracle or
  guaranteed optimal answer.


## Reading board state

Represent a board as four comma-separated rows, top to bottom, with four fields
per row. An empty cell is an empty field: preserve leading, middle, and trailing
empty fields, so each row has exactly three commas. Ignore status and other
non-board output.

### Basic mode

Each board row is between outer `|` delimiters; split on the internal pipes,
trim whitespace from each of the four cells, and convert `.` to an empty field.

Example 1:

```text
|    2 |    . |    . |    . |
|    2 |    . |    . |    . |
|    . |    . |    . |    . |
|    . |    2 |    . |    2 |
```

```text
2,,,
2,,,
,,,
,2,,2
```

Example 2:

```text
|    . |    4 |    8 |    . |
|   16 |    . |    . |    2 |
|    . |    . |   32 |    . |
|   64 |    4 |    2 |    8 |
```

```text
,4,8,
16,,,2
,,32,
64,4,2,8
```

Example 3:

```text
|    . |    . |    . |  128 |
|    4 |    . |   16 |    . |
|    . |    8 |    . |    . |
|    2 |    . |    4 |    . |
```

```text
,,,128
4,,16,
,8,,
2,,4,
```

### Interactive ncurses mode

Read the four columns separated by `│` and the four rows separated by `─`.
Each cell spans several screen lines; a cell without a number anywhere within
its bounds is empty. The first and last cells extend from the outer chrome to
the nearest vertical separator. Ignore the chrome, status, and prompt. When
capturing terminal output, reconstruct the screen from cursor-positioning
escape sequences before reading it; raw output lines are not board rows.

These grid excerpts are reconstructed from three fresh ncurses games captured
in a 100-column by 50-row terminal. The surrounding chrome is included for
orientation.

Example 1:

```text
║             │            │            │             ║
║      2      │     2      │     2      │             ║
║             │            │            │             ║
║ ────────────│────────────│────────────│──────────── ║
║             │            │            │             ║
║      2      │            │     2      │             ║
║             │            │            │             ║
║ ────────────│────────────│────────────│──────────── ║
║             │            │            │             ║
║      2      │            │            │             ║
║             │            │            │             ║
║ ────────────│────────────│────────────│──────────── ║
║             │            │            │             ║
║             │            │     2      │             ║
║             │            │            │             ║
```

```text
2,2,2,
2,,2,
2,,,
,,2,
```

Example 2:

```text
║             │            │            │             ║
║      2      │            │            │             ║
║             │            │            │             ║
║ ────────────│────────────│────────────│──────────── ║
║             │            │            │             ║
║      2      │     2      │            │     2       ║
║             │            │            │             ║
║ ────────────│────────────│────────────│──────────── ║
║             │            │            │             ║
║             │     2      │     2      │     2       ║
║             │            │            │             ║
║ ────────────│────────────│────────────│──────────── ║
║             │            │            │             ║
║      2      │     2      │     2      │             ║
║             │            │            │             ║
```

```text
2,,,
2,2,,2
,2,2,2
2,2,2,
```

Example 3:

```text
║             │            │            │             ║
║      2      │            │     2      │     2       ║
║             │            │            │             ║
║ ────────────│────────────│────────────│──────────── ║
║             │            │            │             ║
║      2      │            │            │     2       ║
║             │            │            │             ║
║ ────────────│────────────│────────────│──────────── ║
║             │            │            │             ║
║      2      │            │     2      │     2       ║
║             │            │            │             ║
║ ────────────│────────────│────────────│──────────── ║
║             │            │            │             ║
║      2      │     2      │     2      │             ║
║             │            │            │             ║
```

```text
2,,2,2
2,,,2
2,,2,2
2,2,2,
```
