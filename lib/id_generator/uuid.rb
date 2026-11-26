require "securerandom" # Ruby's standard library for secure random numbers

module IdGenerator
  class Uuid
    # 128-bit version 4 UUID, returned as 36-char text
    def next_id
      SecureRandom.uuid
    end
  end
end
