# Agent guide

## Project

This is a Ruby terminal implementation of 2048. `bin/twenty-48` calls
`Twenty48.launch` in `lib/twenty_48.rb`. Game state and commands live in
`lib/twenty_48/controller.rb`; display adapters are in
`lib/twenty_48/display/`, and interactive views are in `lib/twenty_48/view/`.
The project uses Zeitwerk for autoloading.

## Setup and execution

- Install dependencies with `bundle install`. The README lists Ruby 3.4.6 as
  tested; the gemspec specifies `~> 3.1`.
- Run `bundle exec ruby bin/twenty-48 --tty-cursor` for the default interactive
  display, or use `--ncurses` for the curses display. Curses requires its native
  library and a suitable terminal.
- For non-interactive use, run `printf 'left\nup\nq\n' | bundle exec ruby bin/twenty-48 --basic`.
  Basic mode accepts direction words, WASD, and arrow characters, plus `undo`,
  `new board`, `hint`, and `quit` (or `u`, `n`, `h`, `q`); it exits at EOF and
  does not provide AI hints.
- AI hints use the Kimi client and require `MOONSHOT_AI_API_KEY` for live use.
  Do not commit credentials.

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

## Tests and changes

- Run the suite with `bundle exec rspec`; run a focused test with, for example,
  `bundle exec rspec spec/integration/basic_display_spec.rb`.
- Unit specs are under `spec/unit/` and display and invocation specs under
  `spec/integration/`. Follow the existing RSpec and Ruby style in nearby files.
- For deterministic game tests, construct a controller with `initial_state:`
  and `disable_cell_generation: true`. `spec/spec_helper.rb` configures VCR and
  WebMock with cassettes in `fixtures/vcr_cassettes`; avoid live API calls in tests.
- Terminal display tests can depend on terminal capabilities and curses
  availability. Keep basic mode compatible with piped input and output.