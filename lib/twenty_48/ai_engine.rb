module Twenty48
  class AiEngine
    SYSTEM = "You are playing a game of 2048. The current board state is:\n\n\n%s"
    USER = "What is the optimal next move? Return only: UP, DOWN, LEFT, or RIGHT"

    attr_accessor :board_state, :callback, :client, :hint

    def self.fetch(board_state, callback, client = Client::KimiAi)
      instance = new(board_state, callback, client)
      instance.fetch
      instance
    end

    def initialize(board_state, callback, client)
      self.board_state = board_state
      self.callback = callback
      self.client = client
    end

    def fetch
      board_state_string = board_state.each_slice(Twenty48::BOARD_CELL_X_COUNT).map do |row|
        row.map { |cell| cell || "null" }.join(',')
      end.join("\n")
      system = SYSTEM % board_state_string
      self.hint = ''

      on_update = lambda do |updated_hint|
        return if @aborted || @finished

        self.hint = updated_hint
        callback.on_hint_fetch_update hint
      end

      on_error = lambda do |error|
        return if @aborted || @finished

        self.hint << "\n\nError fetching data\n\n"
        self.hint << error.to_s
        @finished = true
        callback.on_hint_fetch_error hint
      end

      on_complete = lambda do
        return if @aborted || @finished

        @finished = true
        callback.on_hint_fetch_complete hint
      end

      self.client = client.create system, USER, update: on_update, complete: on_complete, error: on_error
    rescue => e
      return if @aborted || @finished

      @aborted = true
      @finished = true
      self.hint << "\n\nError fetching data\n\n"
      self.hint << e.message
      callback.on_hint_fetch_error(hint)
    end

    def abort
      @aborted = true
      self.client&.close
      self.hint << "\n\n\nABORTED\n\n"
    end
  end
end