require "test_helper"

class MultiMasterTest < Minitest::Test
  def test_starts_at_offset_and_adds_increment
    server = IdGenerator::MultiMaster.new(offset: 2, increment: 3)
    assert_equal [2, 5, 8, 11], Array.new(4) { server.next_id }
  end

  def test_two_servers_never_share_an_id
    a = IdGenerator::MultiMaster.new(offset: 1, increment: 2)
    b = IdGenerator::MultiMaster.new(offset: 2, increment: 2)
    ids = Array.new(1_000) { a.next_id } + Array.new(1_000) { b.next_id }

    assert_all_unique(ids)
  end

  def test_one_server_shared_by_many_threads
    server = IdGenerator::MultiMaster.new(offset: 1, increment: 2)
    ids = ids_from_threads([server] * 8, per_thread: 5_000)

    assert_all_unique(ids)
    assert ids.all?(&:odd?), "server with offset 1, step 2 must only make odd IDs"
  end

  # Documents the limitation: a new server needs a new step everywhere.
  def test_adding_a_server_without_changing_the_step_collides
    a = IdGenerator::MultiMaster.new(offset: 1, increment: 2)
    c = IdGenerator::MultiMaster.new(offset: 3, increment: 2)
    shared = Array.new(10) { a.next_id } & Array.new(10) { c.next_id }

    refute_empty shared
  end
end
