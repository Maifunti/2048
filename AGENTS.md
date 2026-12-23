# Agent guide

## Project

This is a Ruby terminal implementation of 2048. `bin/twenty-48` calls
`Twenty48.launch` in `lib/twenty_48.rb`. Game state and commands live in
`lib/twenty_48/controller.rb`; display adapters are in
`lib/twenty_48/display/`, and interactive views are in `lib/twenty_48/view/`.

## Setup and execution

- Install dependencies with `bundle install`
- Run `bundle exec ruby bin/twenty-48 --tty-cursor` for the default interactive
  display, or use `--ncurses` for the curses display. Curses requires its native
  library and a suitable terminal.
- Interactive displays use a `55×36` canvas and show a resize message when the
  adapter-reported terminal width is `55` or less, or height is `36` or less
  (so the reported dimensions must be at least `56×37`).
- In interactive mode, arrow keys move immediately when the command prompt is
  empty; enter `u`, `n`, `h`, or `q` and press Enter for undo, new board, hint,
  or quit. Escape cancels an active hint fetch or dismisses its displayed text.
- For non-interactive use, run `printf 'left\nup\nq\n' | bundle exec ruby bin/twenty-48 --basic`.
  Basic mode reads one command per line and accepts direction words, WASD,
  arrow characters, `undo` (`u`), `new board` (`n`), `hint` (`h`), and `quit`
  (`q`). It exits at EOF; its prompt is printed only when input is a terminal.
  `hint` is recognized but is not functional in Basic mode: its display does not
  implement the callbacks required by the AI hint flow.
- AI hints stream through the Kimi client. Export `MOONSHOT_AI_API_KEY` before
  launching the app; the client builds its authorization header when loaded.
  While a hint is loading, game commands are ignored; Escape aborts the fetch.
  Hints are model suggestions, not guaranteed optimal moves. Do not commit
  credentials or make live API calls from tests.


## Tests and changes

- Run the suite with `bundle exec rspec`; run a focused test with, for example,
  `bundle exec rspec spec/integration/basic_display_spec.rb`.
- Unit specs are under `spec/unit/` and display and invocation specs under
  `spec/integration/`. Follow the existing RSpec and Ruby style in nearby files.
- For deterministic game tests, construct a controller with `initial_state:`
  and `disable_cell_generation: true`. `spec/spec_helper.rb` configures VCR and
  WebMock with cassettes in `fixtures/vcr_cassettes`; avoid live API calls in tests.
- Terminal display tests can depend on terminal capabilities and curses
  availability. Keep basic mode compatible with piped input and output, and
  account for its line-oriented input and unsupported hint callbacks.

## Where the rest of the context lives

Read these on demand - don't load them all up front:

- Board reading and controls: @docs/agents/AGENT-RULES.md
- Optimal Strategy: @docs/agents/OPTIMAL-STRATEGY.md