defmodule RedisBucketTest do
  use ExUnit.Case
  doctest RedisBucket

  test "greets the world" do
    assert ClientMock.acquire_tokens("test123", 4) == [:ok, :ok, :ok, :ok]
  end
end
