# RedisBucket

Implements a multi client, multi gateway distributed Redis Token Bucket management system 
in Elixir for resource usage throttling.

## Installation

If [available in Hex](https://hex.pm/docs/publish), the package can be installed
by adding `redis_bucket` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:redis_bucket, "~> 0.1.0"}
  ]
end
```

## Config

The following illustrates a sample `config.exs`:

```elixir
config :redis_bucket,
  #Redis db URL to connect to
  redis_url: "redis://redis",
  #Max token capacity
  capacity: 10,
  #Local acquired capacity
  local_capacity: 3,
  #Time slot to refill to capacity from empty
  time_slot: 1000,
  #Inactivity timeout to terminate bucket
  terminate_timeout: 5000,
  #API port
  listen_port: 5050,
  #Enable atomic transactions on Redis
  atomic_transactions: true
```

## Deploy

    cd extra && docker-compose up

# Testing

    while [ 1 ]; do for i in {0..7}; do curl http://localhost:5050/alloc/ciao; done; sleep 1; done;

In the following image ![Testing image](extra/grafana.png) (with reference to the above config snippet) you can see that the amount of 
served tokens is 10 when the requests exceed the limit, and coincides with the requested tokens when the requests 
are within the limit.
