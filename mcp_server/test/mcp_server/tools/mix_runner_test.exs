defmodule McpServer.Tools.MixRunnerTest do
  use ExUnit.Case, async: true

  alias McpServer.Tools.MixRunner

  describe "tool_definition/0" do
    test "returns valid tool definition" do
      definition = MixRunner.tool_definition()

      assert definition.name == "run_mix_task"
      assert is_binary(definition.description)
      assert definition.inputSchema.type == "object"
      assert "task" in definition.inputSchema.required
      assert Map.has_key?(definition.inputSchema.properties, :task)
      assert Map.has_key?(definition.inputSchema.properties, :args)
      assert Map.has_key?(definition.inputSchema.properties, :working_directory)
      assert Map.has_key?(definition.inputSchema.properties, :timeout_seconds)
    end
  end

  describe "run/1" do
    setup do
      # Use the mcp_server project directory as working directory
      working_dir = File.cwd!()
      {:ok, working_directory: working_dir}
    end

    test "runs mix help successfully", %{working_directory: wd} do
      args = %{
        "task" => "help",
        "working_directory" => wd
      }

      assert {:ok, result} = MixRunner.run(args)
      assert result.success == true
      assert result.exit_code == 0
      assert result.task == "help"
      assert String.contains?(result.stdout, "mix")
      assert is_integer(result.execution_time_ms)
    end

    test "runs mix compile", %{working_directory: wd} do
      args = %{
        "task" => "compile",
        "working_directory" => wd
      }

      assert {:ok, result} = MixRunner.run(args)
      assert result.success == true
      assert result.task == "compile"
    end

    test "returns error when task parameter is missing" do
      args = %{"working_directory" => File.cwd!()}

      assert {:error, "task parameter is required"} = MixRunner.run(args)
    end

    test "returns error when mix.exs not found" do
      args = %{
        "task" => "compile",
        "working_directory" => System.tmp_dir!()
      }

      assert {:error, "No mix.exs found in specified directory"} = MixRunner.run(args)
    end

    test "uses current directory when working_directory not specified" do
      args = %{"task" => "help"}

      # This will work if current directory has mix.exs
      assert {:ok, result} = MixRunner.run(args)
      assert result.success == true
    end

    test "respects timeout parameter", %{working_directory: wd} do
      # Create a task that takes too long
      args = %{
        "task" => "run",
        "args" => ["-e", ":timer.sleep(5000)"],
        "working_directory" => wd,
        "timeout_seconds" => 1
      }

      assert {:ok, result} = MixRunner.run(args)
      assert result.success == false
      assert result.exit_code == 124
      assert result.stderr =~ ~r/timeout/i
    end

    test "passes arguments to mix task", %{working_directory: wd} do
      args = %{
        "task" => "help",
        "args" => ["compile"],
        "working_directory" => wd
      }

      assert {:ok, result} = MixRunner.run(args)
      assert result.success == true
      assert String.contains?(result.stdout, "compile")
    end

    test "includes execution time in result", %{working_directory: wd} do
      args = %{
        "task" => "help",
        "working_directory" => wd
      }

      assert {:ok, result} = MixRunner.run(args)
      assert is_integer(result.execution_time_ms)
      assert result.execution_time_ms >= 0
    end

    test "handles non-existent mix task", %{working_directory: wd} do
      args = %{
        "task" => "nonexistent_task_12345",
        "working_directory" => wd
      }

      assert {:ok, result} = MixRunner.run(args)
      # Mix will return error for unknown task
      assert result.success == false
    end
  end
end
