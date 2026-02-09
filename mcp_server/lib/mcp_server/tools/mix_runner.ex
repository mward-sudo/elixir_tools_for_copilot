defmodule McpServer.Tools.MixRunner do
  @moduledoc """
  Tool for running Mix tasks in an Elixir project.
  """

  alias McpServer.Tools.CommandRunner

  @spec tool_definition() :: %{
          description: <<_::624>>,
          inputSchema: %{
            properties: %{
              args: map(),
              task: map(),
              timeout_seconds: map(),
              working_directory: map()
            },
            required: [<<_::32>>, ...],
            type: <<_::48>>
          },
          name: <<_::96>>
        }
  def tool_definition do
    %{
      name: "run_mix_task",
      description:
        "Run a Mix task in an Elixir project. Examples: test, format, compile, deps.get",
      inputSchema: %{
        type: "object",
        properties: %{
          task: %{
            type: "string",
            description: "The Mix task to run (e.g., 'test', 'format', 'compile')"
          },
          args: %{
            type: "array",
            items: %{type: "string"},
            description: "Optional arguments to pass to the Mix task"
          },
          working_directory: %{
            type: "string",
            description: "Path to the Elixir project directory containing mix.exs (uses current directory if not specified)"
          },
          timeout_seconds: %{
            type: "integer",
            description:
              "Timeout for execution in seconds. Default 30, max 300. Use higher values for test suites.",
            default: 30,
            minimum: 1,
            maximum: 300
          }
        },
        required: ["task"]
      }
    }
  end

  @spec run(map()) :: {:error, binary()} | {:ok, map()}
  def run(args) when is_map(args) do
    task = Map.get(args, "task")
    task_args = Map.get(args, "args", [])
    working_directory = Map.get(args, "working_directory", File.cwd!())
    timeout_seconds = Map.get(args, "timeout_seconds")

    cond do
      !task ->
        {:error, "task parameter is required"}

      !File.exists?(Path.join(working_directory, "mix.exs")) ->
        {:error, "No mix.exs found in specified directory"}

      true ->
        timeout_ms = CommandRunner.normalize_timeout(timeout_seconds)
        cmd_args = [task | task_args]
        opts = [cd: working_directory]

        {:ok, result} = CommandRunner.execute_with_timeout("mix", cmd_args, opts, timeout_ms)
        {:ok, Map.put(result, :task, task)}
    end
  end
end
