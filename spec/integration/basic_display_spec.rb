# frozen_string_literal: true

require 'spec_helper'
require 'open3'
require 'stringio'
require 'twenty_48/display/basic_display'

describe 'basic display' do
  def run_basic(input)
    Open3.capture3('bundle', 'exec', 'ruby', 'bin/twenty-48', '--basic', stdin_data: input)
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

  it 'treats the removed help command as unsupported' do
    stdout, stderr, status = run_basic("help\nquit\n")

    expect(status.success?).to be true
    expect(stderr).to be_empty
    expect(stdout.scan('Unknown command').size).to eq(1)
    expect(stdout.scan(Twenty48::APP_USAGE).size).to eq(1)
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