require "minitest/autorun"
require_relative "../lib/id_generator/multi_master"
require_relative "../lib/id_generator/uuid"
require_relative "../lib/id_generator/ticket_server"
require_relative "../lib/id_generator/snowflake"

module IdTestHelpers
  # One thread per generator; all threads run at the same time.
  # Pass the same generator several times to make threads share it.
  def ids_from_threads(generators, per_thread:)
    threads = generators.map do |generator|
      Thread.new { Array.new(per_thread) { generator.next_id } }
    end
    threads.flat_map(&:value)
  end

  def assert_all_unique(ids)
    duplicates = ids.size - ids.uniq.size
    assert_equal 0, duplicates, "expected no duplicates, found #{duplicates}"
  end
end

Minitest::Test.include(IdTestHelpers)
