require "test_helper"

class SnowflakeTest < Minitest::Test
  Snowflake = IdGenerator::Snowflake

  def setup
    @now = Snowflake::EPOCH + 1_000                 # fake clock, moved by hand
    @clock = -> { @now }
  end

  def test_id_contains_time_worker_and_sequence
    id = Snowflake.new(worker_id: 7, clock: @clock).next_id
    parts = Snowflake.decode(id)

    assert_equal 7, parts[:worker_id]
    assert_equal 0, parts[:sequence]
    assert_equal @now, (parts[:time].to_r * 1000).round
  end

  def test_same_millisecond_increments_sequence
    generator = Snowflake.new(worker_id: 1, clock: @clock)
    sequences = Array.new(3) { Snowflake.decode(generator.next_id)[:sequence] }

    assert_equal [0, 1, 2], sequences
  end

  def test_new_millisecond_resets_sequence
    generator = Snowflake.new(worker_id: 1, clock: @clock)
    2.times { generator.next_id }
    @now += 1

    assert_equal 0, Snowflake.decode(generator.next_id)[:sequence]
  end

  def test_two_workers_in_the_same_millisecond_differ
    a = Snowflake.new(worker_id: 1, clock: @clock).next_id
    b = Snowflake.new(worker_id: 2, clock: @clock).next_id

    refute_equal a, b
    assert_equal 1 << Snowflake::WORKER_SHIFT, b - a
  end

  # 4096 IDs fill one millisecond. ID number 4097 must wait for the next one.
  def test_full_sequence_waits_for_next_millisecond
    start = @now
    times = [start] * 4_097 + [start + 1]           # clock moves only after 4097 reads
    generator = Snowflake.new(worker_id: 1, clock: -> { times.size > 1 ? times.shift : times.first })

    ids = Array.new(4_097) { generator.next_id }
    last = Snowflake.decode(ids.last)

    assert_all_unique(ids)
    assert_equal 0, last[:sequence]
    assert_equal start + 1, (last[:time].to_r * 1000).round
  end

  def test_clock_moving_backwards_raises
    generator = Snowflake.new(worker_id: 1, clock: @clock)
    generator.next_id
    @now -= 5

    error = assert_raises(RuntimeError) { generator.next_id }
    assert_match(/backwards/, error.message)
  end

  def test_worker_id_must_fit_in_10_bits
    assert_raises(ArgumentError) { Snowflake.new(worker_id: 1024) }
    assert_raises(ArgumentError) { Snowflake.new(worker_id: -1) }
  end

  # Real clock from here on.
  def test_one_generator_shared_by_many_threads
    generator = Snowflake.new(worker_id: 1)
    ids = ids_from_threads([generator] * 8, per_thread: 5_000)

    assert_all_unique(ids)
  end

  def test_many_workers_at_once_never_collide
    workers = Array.new(4) { |i| Snowflake.new(worker_id: i) }
    ids = ids_from_threads(workers, per_thread: 10_000)

    assert_all_unique(ids)
  end

  def test_ids_from_one_generator_are_sorted
    generator = Snowflake.new(worker_id: 1)
    ids = Array.new(10_000) { generator.next_id }

    assert_equal ids.sort, ids
  end
end
