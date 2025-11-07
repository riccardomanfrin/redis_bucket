defmodule App do
  @moduledoc """
  Documentation for `RedisBucket`.
  """
  require Logger
  use Application

  def start(_type, _args) do
    app_name = Application.get_application(__MODULE__)
    server_port = Application.get_env(app_name, :listen_port)
    redis_url = Application.get_env(app_name, :redis_url)

    Logger.notice("Starting RedisBucket with server port: #{server_port} and redis url: #{redis_url}")

    RedisBucket.PromMetrics.init()

    children = [
      {DynamicSupervisor, name: RedisBucket.sup_name(), strategy: :one_for_one},
      {Registry, keys: :unique, name: RedisBucket.registry_name()},
      {Plug.Cowboy, scheme: :http, plug: Router, options: [port: server_port]},
      {Redix, [{:name, RedisBucket.redis_conn_name()} | Redix.URI.to_start_options(redis_url)]}
    ]

    opts = [strategy: :one_for_one, name: App.Supervisor]
    Supervisor.start_link(children, opts)
  end
end
