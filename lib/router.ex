defmodule Router do
  use Plug.Router

  # plug Plug.Logger
  plug(:match)
  plug(:dispatch)

  get "/alloc/:key" do
    pid =
      case DynamicSupervisor.start_child(
             RedisBucket.sup_name(),
             {RedisBucket, %{key: conn.params["key"]}}
           ) do
        {:ok, pid} ->
          pid

        {:error, {:already_started, pid}} ->
          pid
      end

    RedisBucket.PromMetrics.inc(:total_requests)

    case GenServer.call(pid, :alloc) do
      :ok ->
        RedisBucket.PromMetrics.inc(:total_granted_tokens)
        send_resp(conn, 200, "ok")

      :nok ->
        RedisBucket.PromMetrics.inc(:total_refused_tokens)
        send_resp(conn, 403, "nok")
    end
  end

  get "/metrics" do
    body = :prometheus_text_format.format()
    send_resp(conn, 200, body)
  end
end
