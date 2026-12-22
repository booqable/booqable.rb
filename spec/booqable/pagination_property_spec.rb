# frozen_string_literal: true

# Property test: for any number of records, page size and starting page,
# auto-pagination returns every record from the starting page onwards.
describe "auto pagination properties" do
  # Serves pages from a plain array instead of the network
  fake_client = Class.new do
    include Booqable::HTTP

    const_set(:Response, Struct.new(:body, :headers, :data))

    def initialize(records)
      @records = records
      @auto_paginate = true
      @requests = 0
    end

    def request(_method, _url, options)
      @requests += 1
      raise "runaway pagination: #{@requests} requests" if @requests > 50

      number, size = options[:page].values_at(:number, :size)
      body = {
        data: @records.drop((number - 1) * size).first(size),
        meta: { stats: { total: { count: @records.length } } }
      }

      @last_response = self.class::Response.new(JSON.dump(body), {}, body)
      body
    end
  end

  it "returns every record from the starting page onwards" do
    random = Random.new(RSpec.configuration.seed)

    1_000.times do
      records = (1..random.rand(0..6)).to_a
      size = random.rand(1..3)
      start = random.rand(1..4)

      expected = records.drop((start - 1) * size)
      actual = begin
        fake_client.new(records).paginate("/orders", page: { size: size, number: start })
      rescue RuntimeError => e
        e.message
      end

      expect(actual).to eq(expected),
        "records=#{records} size=#{size} start=#{start}: expected #{expected}, got #{actual.inspect}"
    end
  end
end
