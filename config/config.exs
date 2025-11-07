import Config

config :redis_bucket,
  redis_url: "redis://redis",
  capacity: 10,
  local_capacity: 3,
  time_slot: 1000,
  terminate_timeout: 5000,
  listen_port: 5050,
  atomic_transactions: true

config :logger, :console,
  level: :debug,
  format: "$time [$level] \t$metadata \t$message\n"

config :prometheus,
  collectors: []
