defmodule ClientMock do
  @moduledoc """
  Mock client for testing purposes.
  """

  def acquire_tokens(bucket_name, amount) do
    tasks = for _ <- 1..amount, do: Task.async(fn ->
      HTTPoison.get!("http://localhost:5050/alloc/#{bucket_name}")
    end)
    Enum.map(tasks, fn task ->
      status = Task.await(task) |> Map.get(:status_code)
      if status == 200 do
        :ok
      else
        :nok
      end
    end)

  end
end
