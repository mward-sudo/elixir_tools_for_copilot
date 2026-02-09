defmodule McpServerTest do
  use ExUnit.Case
  doctest McpServer

  test "module exists" do
    assert is_atom(McpServer)
  end
end
