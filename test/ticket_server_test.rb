require "test_helper"

class TicketServerTest < Minitest::Test
  def test_counts_up_from_start
    server = IdGenerator::TicketServer.new(start_at: 1000)
    assert_equal [1000, 1001, 1002], Array.new(3) { server.next_id }
  end

  def test_many_clients_get_unique_ids_with_no_gaps
    server = IdGenerator::TicketServer.new
    ids = ids_from_threads([server] * 8, per_thread: 2_000)

    assert_all_unique(ids)
    assert_equal (1..16_000).to_a, ids.sort
  end

  # Documents why the Mutex is needed.
  def test_without_the_lock_clients_get_duplicates
    server = IdGenerator::TicketServer.new(work_time: 0.001, lock: false)
    ids = ids_from_threads([server] * 3, per_thread: 4)

    assert_operator ids.size - ids.uniq.size, :>, 0
  end
end
