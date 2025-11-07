defmodule RedisBucket.PromMetrics do
  @labels []
  @counter_metrics [
    {:total_requests, @labels, "Amount of requested tokens"},
    {:total_granted_tokens, @labels, "Amount of granted tokens"},
    {:total_refused_tokens, @labels, "Amount of refused token requests"}
  ]

  def init() do
    for {name, labels, help} <- @counter_metrics do
      :prometheus_counter.new(
        name: name,
        labels: labels,
        help: help
      )
    end
    :ok
  end

  def inc(name, labels \\ []) do
    :ok = :prometheus_counter.inc(name, labels)
  end
end
