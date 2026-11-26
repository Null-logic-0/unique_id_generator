module IdGenerator
  class TicketServer
    def initialize(start_at: 1, work_time: 0, lock: true)
      # the one shared counter
      @next_id = start_at
      # seconds the server spends saving each ID (simulates database)
      @work_time = work_time
      # demo switch: false shows what breaks without the Mutex
      @lock = lock
      @mutex = Mutex.new
    end

    def next_id
      @lock ? @mutex.synchronize { issue } : issue
    end

    private

    def issue
      # 1. read the counter
      id = @next_id
      # 2. pretend the database is writing
      sleep(@work_time) if @work_time.positive?
      # 3. save the new counter
      @next_id = id + 1
      id
    end
  end
end
