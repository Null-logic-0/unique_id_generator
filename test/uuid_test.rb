require "test_helper"

class UuidTest < Minitest::Test
  # 8-4-4-4-12 hex digits, version digit 4, variant digit 8/9/a/b
  V4_FORMAT = /\A\h{8}-\h{4}-4\h{3}-[89ab]\h{3}-\h{12}\z/

  def test_format_is_version_4
    assert_match V4_FORMAT, IdGenerator::Uuid.new.next_id
  end

  def test_many_machines_at_once_never_collide
    machines = Array.new(8) { IdGenerator::Uuid.new }
    ids = ids_from_threads(machines, per_thread: 5_000)

    assert_all_unique(ids)
  end
end
