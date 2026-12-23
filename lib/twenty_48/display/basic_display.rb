# frozen_string_literal: true

module Twenty48
  module Display
    class BasicDisplay
      DIRECTIONS = {
        'UP' => '↑', 'DOWN' => '↓', 'LEFT' => '←', 'RIGHT' => '→',
        'W' => '↑', 'S' => '↓', 'A' => '←', 'D' => '→',
        'UNDO' => 'U', 'NEW' => 'N', 'NEW BOARD' => 'N', 'HINT' => 'H', 'QUIT' => 'Q'
      }.freeze

      def initialize(input = $stdin, output = $stdout)
        @input = input
        @output = output
        @hint_mutex = Mutex.new
        @hint_condition = ConditionVariable.new
        @controller = Controller.new(self)
      end

      def invalidate
        @hint_mutex.synchronize { @hint_condition.broadcast }
      end

      def run
        render
        loop do
          if @input.tty?
            @output.print PROMPT
            @output.flush
          end
          line = @input.gets
          break unless line

          command = line.strip.upcase

          result = @controller.process(UserInput.command(DIRECTIONS.fetch(command, command)))
          if command == 'H'
            wait_for_hint
            @output.puts @controller.hint if @controller.hint
          end

          @output.puts result.formatted_message unless result.success
          @output.puts Twenty48::APP_USAGE if !result.success && result.message == 'Unknown command'
          @output.print "\n"
          render

          break if result.exiting?
        end
      end

      private

      def wait_for_hint
        @hint_mutex.synchronize do
          @hint_condition.wait(@hint_mutex) while @controller.loading_hint?
        end
      end

      def render
        @output.puts "Status: #{@controller.status}"
        Array.new(BOARD_CELL_X_COUNT * BOARD_CELL_Y_COUNT) { |i| @controller.board_state[i] }
             .each_slice(BOARD_CELL_X_COUNT) do |row|
          @output.puts "| #{row.map { |cell| (cell || '.').to_s.rjust(4) }.join(' | ')} |"
        end
      end
    end
  end
end