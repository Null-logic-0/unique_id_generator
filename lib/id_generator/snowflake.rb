module IdGenerator
  class Snowflake
    # Twitter's epoch: 2010-11-04 01:42:54.657 UTC, in ms
    # `Twitter's epoch` means a particular period of time,
    # especially one marked by important events or changes
    EPOCH = 1_288_834_974_657

    WORKER_BITS = 10
    SEQUENCE_BITS = 12

    MAX_WORKER_ID = (1 << WORKER_BITS) - 1 # 1023
    MAX_SEQUENCE = (1 << SEQUENCE_BITS) - 1 # 4095

    TIMESTAMP_SHIFT = WORKER_BITS + SEQUENCE_BITS # 22
    WORKER_SHIFT = SEQUENCE_BITS

    def initialize(worker_id:, clock: -> { (Time.now.to_f * 1000).to_i })
      raise ArgumentError, "Invalid worker ID" unless worker_id.between?(0, MAX_WORKER_ID)

      @worker_id = worker_id
      @clock = clock
      @last_timestamp = -1
      @sequence = 0
      @mutex = Mutex.new # NEW
    end

    def next_id
      @mutex.synchronize do
        # NEW: one thread at a time
        timestamp = current_timestamp

        raise "Clock moved backwards" if timestamp < @last_timestamp

        if timestamp == @last_timestamp
          @sequence = (@sequence + 1) & MAX_SEQUENCE
          timestamp = wait_for_next_millisecond if @sequence.zero?
        else
          @sequence = 0
        end

        @last_timestamp = timestamp

        (timestamp << TIMESTAMP_SHIFT) |
          (@worker_id << WORKER_SHIFT) |
          @sequence
      end
    end

    # NEW: reverse the bit packing
    def self.decode(id)
      timestamp = id >> TIMESTAMP_SHIFT
      {
        time: Time.at((timestamp + EPOCH) / 1000.0).utc,
        worker_id: (id >> WORKER_SHIFT) & MAX_WORKER_ID,
        sequence: id & MAX_SEQUENCE
      }
    end

    private

    # NEW: small helper, removes repetition
    def current_timestamp
      @clock.call - EPOCH
    end

    def wait_for_next_millisecond
      timestamp = current_timestamp
      while timestamp <= @last_timestamp
        sleep(0.0001)
        timestamp = current_timestamp
      end
      @sequence = 0
      timestamp
    end
  end
end
