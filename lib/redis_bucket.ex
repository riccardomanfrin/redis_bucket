defmodule RedisBucket do
  use GenServer, restart: :transient
  require Logger

  @time_slot Application.compile_env(:redis_bucket, :time_slot)
  @capacity Application.compile_env(:redis_bucket, :capacity)
  @local_capacity Application.compile_env(:redis_bucket, :local_capacity)
  @refill_rate div(@capacity * 1000, @time_slot)
  @terminate_timeout Application.compile_env(:redis_bucket, :terminate_timeout)
  @redis_terminate_timeout div(@terminate_timeout, 1000) + 1

  def start_link(%{key: key} = init_arg) do
    GenServer.start_link(__MODULE__, init_arg, name: {:via, Registry, {registry_name(), key}})
  end

  def init(%{key: key}) do
    #Logger.info("RedisBucket started for #{key}")
    Process.send_after(self(), :terminate, @terminate_timeout)
    local_tokens = manage_redis_bucket(key)
    {:ok, %{tokens: local_tokens, key: key}}
  end

  def handle_call(:alloc, _from, %{tokens: tokens} = state) when tokens > 0 do
    #Logger.debug("Allocating token, tokens left: #{tokens - 1}")
    {:reply, :ok, %{state | tokens: tokens - 1}}
  end

  def handle_call(:alloc, _from, %{tokens: 0, key: key} = state) do
    #Logger.debug("No tokens available, trying refill")
    local_tokens = manage_redis_bucket(key)

    if local_tokens > 0 do
      #Logger.debug("Refilled tokens: #{local_tokens}")
      {:reply, :ok, %{state | tokens: local_tokens}}
    else
      #Logger.debug("No tokens available: denying service")
      {:reply, :nok, state}
    end
  end

  def handle_info(:terminate, state) do
    Logger.info("RedisBucket expired")
    {:stop, :normal, state}
  end

  defp now(), do: :erlang.system_time(:millisecond)

  defp redis_updated_tokens(left_tokens, elapsed),
    do: min(@capacity, left_tokens + div(@refill_rate * elapsed, @time_slot))

if Application.compile_env(:redis_bucket, :atomic_transactions) do
  defp pipeline(args), do:
    Redix.transaction_pipeline(RedisBucket.redis_conn_name(), args)
else
  defp pipeline(args), do: Redix.pipeline(RedisBucket.redis_conn_name(), args)
end

  defp manage_redis_bucket(key) do
    #Logger.debug("Managing redis bucket #{key}")
    # atomic (But we are accounting a possible negative debt into next round)!
    ts = now()

    case get(key) do
      # Redis conn up but no record found
      {:ok, [nil, nil]} ->
        #Logger.debug("No record found for #{key}")
        put(key, ts, @capacity - @local_capacity)
        @local_capacity

      # Redis record found
      {:ok, [tokens, updated_ts]} ->
        #Logger.debug("Record found for #{key}")
        tokens = String.to_integer(tokens)
        updated_ts = String.to_integer(updated_ts)
        elapsed = ts - updated_ts
        redis_updated_tokens = redis_updated_tokens(tokens, elapsed)

        if redis_updated_tokens > @local_capacity do
          redis_updated_tokens = redis_updated_tokens - @local_capacity
          put(key, ts, redis_updated_tokens)
          @local_capacity
        else
          #Logger.debug("Can't satisfy local capacity, so just refilling")
          # Sufficient time has elapsed and We do actually have something to refill with
          if elapsed > @time_slot and redis_updated_tokens > 0 do
            put(key, ts, redis_updated_tokens)
          end

          0
        end
    end
  end

  def put(key, update_ts, remote_redis_tokens) do
    Logger.debug("Updating redis bucket #{key} to #{remote_redis_tokens} tokens")
    pipeline([
      [
        "HSET",
        key,
        "tokens",
        remote_redis_tokens,
        "update_ts",
        update_ts
      ],
      ["EXPIRE", key, @redis_terminate_timeout]
    ])
  end

  defp get(key) do
    pipeline([
      ["HGET", key, "tokens"],
      ["HGET", key, "update_ts"]
    ])
  end

  def redis_conn_name(), do: __MODULE__.Redis
  def registry_name(), do: __MODULE__.Registry
  def sup_name(), do: __MODULE__.Sup
end
