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

## Where the rest of the context lives

Read these on demand - don't load them all up front:

- Board reading and controls: @docs/agents/AGENT-RULES.md
- Optimal Strategy: @docs/agents/OPTIMAL-STRATEGY.md