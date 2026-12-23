# frozen_string_literal: true

require 'spec_helper'
require 'open3'
require 'stringio'
require 'twenty_48/display/basic_display'

describe 'basic display' do
  def run_basic(input)
    Open3.capture3('bundle', 'exec', 'ruby', 'bin/twenty-48', '--basic', stdin_data: input)
  end

  def stub_hint_client(&behavior)
    Class.new do
      define_singleton_method(:create) do |system, user, update:, complete:, error:|
        behavior.call(system, user, update, complete, error)
      end
    end
  end

  def run_with_hint_client(input, client_class)
    output = StringIO.new
    board = [nil, 2, 2] + Array.new(13)
    controller = nil
    allow(Twenty48::Controller).to receive(:new).and_wrap_original do |original, listener|
      controller = original.call(listener, initial_state: board, disable_cell_generation: true,
                                 ai_client_klass: client_class)
    end

    Twenty48::Display::BasicDisplay.new(StringIO.new(input), output).run
    [output.string, controller]
  end

  it 'prints the initial board and exits at EOF without terminal control sequences' do
    stdout, stderr, status = run_basic('')

    expect(status.success?).to be true
    expect(stderr).to be_empty
    expect(stdout).to include('PLAYING')
    expect(stdout).not_to include("\e")
    expect(stdout.scan(/^\|.*\|$/).size).to eq(4)
  end

  it 'processes each line in order, reports invalid commands, and stops at quit' do
    stdout, stderr, status = run_basic("left\ninvalid\nq\ninvalid\n")

    expect(status.success?).to be true
    expect(stderr).to be_empty
    expect(stdout).to include('Unknown command')
    expect(stdout.scan('Unknown command').size).to eq(1)
    expect(stdout.scan(/^\|.*\|$/).size).to eq(16)
  end

  it 'applies directions and undo to the board' do
    board = [nil, 2, 2] + Array.new(13)
    controller = Twenty48::Controller.new(nil, initial_state: board, disable_cell_generation: true)
    allow(Twenty48::Controller).to receive(:new).and_return(controller)
    output = StringIO.new

    Twenty48::Display::BasicDisplay.new(StringIO.new("left\nu\n"), output).run

    rows = output.string.lines.grep(/^\|/)
    expect(rows[0]).to eq("|    . |    2 |    2 |    . |\n")
    expect(rows[4]).to eq("|    4 |    . |    . |    . |\n")
    expect(rows[8]).to eq(rows[0])
  end

  it 'prints shared usage after an unsupported command and continues until quit' do
    board = [nil, 2, 2] + Array.new(13)
    controller = Twenty48::Controller.new(nil, initial_state: board, disable_cell_generation: true)
    allow(Twenty48::Controller).to receive(:new).and_return(controller)
    output = StringIO.new

    Twenty48::Display::BasicDisplay.new(StringIO.new("!\nleft\nq\ninvalid\n"), output).run

    expect(output.string).to include("'!' Unknown command\n#{Twenty48::APP_USAGE}Status: PLAYING\n")
    expect(output.string.scan(Twenty48::APP_USAGE).size).to eq(1)
    expect(output.string.scan('Unknown command').size).to eq(1)
    rows = output.string.lines.grep(/^\|/)
    expect(rows.size).to eq(16)
    expect(rows[4, 4]).to eq(rows[0, 4])
    expect(rows[8]).to eq("|    4 |    . |    . |    . |\n")
    expect(rows[12, 4]).to eq(rows[8, 4])
  end

  it 'accepts full command names and resets history and status for a new board' do
    board = [nil, 2, 2] + Array.new(13)
    controller = Twenty48::Controller.new(nil, initial_state: board, disable_cell_generation: true)
    allow(Twenty48::Controller).to receive(:new).and_return(controller)
    output = StringIO.new

    Twenty48::Display::BasicDisplay.new(StringIO.new("left\nundo\nleft\nnew board\nundo\nquit\ninvalid\n"), output).run

    rows = output.string.lines.grep(/^\|/)
    expect(rows[8]).to eq(rows[0])
    expect(rows[16, 4]).to eq(rows[20, 4])
    expect(controller.history).to be_empty
    expect(output.string).not_to include('Unknown command')
    expect(output.string).not_to include(Twenty48::APP_USAGE)
  end

  it 'updates status when undoing a winning move or starting a new board' do
    board = [1024, 1024] + Array.new(14)
    controller = Twenty48::Controller.new(nil, initial_state: board, disable_cell_generation: true)
    allow(Twenty48::Controller).to receive(:new).and_return(controller)
    output = StringIO.new

    Twenty48::Display::BasicDisplay.new(StringIO.new("left\nu\nleft\nn\n"), output).run

    expect(output.string.scan(/^Status: (.*)$/).flatten).to eq(%w[PLAYING VICTORY PLAYING VICTORY PLAYING])
  end

  it 'prints a streamed hint before processing subsequent commands' do
    client = stub_hint_client do |_system, _user, update, complete, _error|
      Thread.new do
        sleep 0.02
        update.call('RIGHT')
        complete.call
      end
    end

    output, controller = run_with_hint_client("h\nleft\nq\n", client)

    expect(output).to include('RIGHT')
    expect(output).to include("|    4 |    . |    . |    . |\n")
    expect(controller.loading_hint?).to be false
  end

  it 'prints a hint when the client completes synchronously' do
    client = stub_hint_client do |_system, _user, update, complete, _error|
      update.call('UP')
      complete.call
    end

    output, controller = run_with_hint_client("h\nq\n", client)

    expect(output).to include('UP')
    expect(controller.hint).to eq('UP')
    expect(controller.loading_hint?).to be false
  end

  it 'prints synchronous hint errors and continues processing input' do
    client = stub_hint_client do |_system, _user, _update, _complete, error|
      error.call('service unavailable')
    end

    output, controller = run_with_hint_client("h\nleft\n", client)

    expect(output).to include('Error fetching data')
    expect(output).to include('service unavailable')
    expect(output).to include("|    4 |    . |    . |    . |\n")
    expect(controller.loading_hint?).to be false
  end

  it 'prints asynchronous hint errors before processing subsequent commands' do
    client = stub_hint_client do |_system, _user, _update, _complete, error|
      Thread.new do
        sleep 0.02
        error.call('connection lost')
      end
    end

    output, controller = run_with_hint_client("h\nleft\n", client)

    expect(output).to include('connection lost')
    expect(output).to include("|    4 |    . |    . |    . |\n")
    expect(controller.loading_hint?).to be false
  end

  it 'prints client exceptions as hint errors and exits cleanly at EOF' do
    client = stub_hint_client do |_system, _user, _update, _complete, _error|
      raise 'client failed'
    end

    output, controller = run_with_hint_client("h\n", client)

    expect(output).to include('Error fetching data')
    expect(output).to include('client failed')
    expect(controller.loading_hint?).to be false
  end

  { 'w' => 1, 'up' => 1, 'a' => 4, 'left' => 4,
    's' => 13, 'down' => 13, 'd' => 7, 'right' => 7 }.each do |key, destination|
    [key, key.upcase].each do |command|
      it "moves #{command} in the corresponding direction" do
        board = Array.new(16)
        board[5] = 2
        controller = Twenty48::Controller.new(nil, initial_state: board, disable_cell_generation: true)
        allow(Twenty48::Controller).to receive(:new).and_return(controller)

        Twenty48::Display::BasicDisplay.new(StringIO.new("#{command}\n"), StringIO.new).run

        expected = Array.new(16)
        expected[destination] = 2
        expect(controller.board_state.to_a).to eq(expected)
      end
    end
  end
end