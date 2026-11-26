module IdGenerator
  class MultiMaster
    def initialize(offset:, increment:)
      # first ID this server will hand out
      @next_id = offset
      # total number of servers
      @increment = increment
      # only one thread at a time may change `@next_id`
      @mutex = Mutex.new
    end

    def next_id
      # read and update happen together,
      # with no thread switch in between
      @mutex.synchronize do
        id = @next_id
        @next_id += @increment
        id
      end
    end
  end
end
