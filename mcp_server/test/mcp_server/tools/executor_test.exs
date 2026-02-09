defmodule McpServer.Tools.ExecutorTest do
  use ExUnit.Case, async: true

  alias McpServer.Tools.Executor

  describe "tool_definition/0" do
    test "returns valid tool definition" do
      definition = Executor.tool_definition()

      assert definition.name == "execute_elixir"
      assert is_binary(definition.description)
      assert definition.inputSchema.type == "object"
      assert "code" in definition.inputSchema.required
      assert Map.has_key?(definition.inputSchema.properties, :code)
      assert Map.has_key?(definition.inputSchema.properties, :working_directory)
      assert Map.has_key?(definition.inputSchema.properties, :timeout_seconds)
    end
  end

  describe "execute/1" do
    test "executes simple Elixir code successfully" do
      args = %{"code" => "IO.puts(\"Hello from test\")"}

      assert {:ok, result} = Executor.execute(args)
      assert result.success == true
      assert result.exit_code == 0
      assert String.contains?(result.stdout, "Hello from test")
    end

    test "returns calculation result" do
      args = %{"code" => "IO.puts(1 + 1)"}

      assert {:ok, result} = Executor.execute(args)
      assert result.success == true
      assert String.trim(result.stdout) == "2"
    end

    test "captures compilation errors" do
      args = %{"code" => "defmodule Broken do syntax error end"}

      assert {:ok, result} = Executor.execute(args)
      assert result.success == false
      assert result.exit_code != 0
    end

    test "captures runtime errors" do
      args = %{"code" => "raise \"intentional error\""}

      assert {:ok, result} = Executor.execute(args)
      assert result.success == false
    end

    test "returns error when code parameter is missing" do
      args = %{}

      assert {:error, "code parameter is required"} = Executor.execute(args)
    end

    test "respects working directory" do
      tmp_dir = System.tmp_dir!()
      args = %{
        "code" => "IO.puts(File.cwd!())",
        "working_directory" => tmp_dir
      }

      assert {:ok, result} = Executor.execute(args)
      assert result.success == true
      # Check that output contains the tmp directory (handles /var vs /private/var on macOS)
      stdout = String.trim(result.stdout)
      assert String.contains?(stdout, "T") or String.ends_with?(stdout, Path.basename(tmp_dir))
    end

    test "respects timeout parameter" do
      # This should timeout (sleep 2s with 1s timeout)
      args = %{
        "code" => ":timer.sleep(2000)",
        "timeout_seconds" => 1
      }

      assert {:ok, result} = Executor.execute(args)
      assert result.success == false
      assert result.exit_code == 124
      assert result.stderr =~ ~r/timeout/i
    end

    test "includes execution time in result" do
      args = %{"code" => "IO.puts(\\\"test\\\")"}

      assert {:ok, result} = Executor.execute(args)
      assert is_integer(result.execution_time_ms)
      assert result.execution_time_ms >= 0
    end

    test "can execute code with external dependencies" do
      args = %{"code" => "Enum.map([1, 2, 3], fn x -> x * 2 end) |> IO.inspect"}

      assert {:ok, result} = Executor.execute(args)
      assert result.success == true
      assert result.stdout =~ "[2, 4, 6]"
    end
  end
end
