defmodule McpServer.Tools.Executor do
  @moduledoc """
  Tool for executing arbitrary Elixir code snippets.
  """

  alias McpServer.Tools.CommandRunner

  @spec tool_definition() :: %{
          description: <<_::848>>,
          inputSchema: %{
            properties: %{code: map(), timeout_seconds: map(), working_directory: map()},
            required: [<<_::32>>, ...],
            type: <<_::48>>
          },
          name: <<_::112>>
        }
  def tool_definition do
    %{
      name: "execute_elixir",
      description:
        "Execute arbitrary Elixir code and return the result. Can run in the context of an existing Elixir project.",
      inputSchema: %{
        type: "object",
        properties: %{
          code: %{
            type: "string",
            description: "Elixir code to execute"
          },
          working_directory: %{
            type: "string",
            description: "Optional path to Elixir project directory for execution context"
          },
          timeout_seconds: %{
            type: "integer",
            description:
              "Timeout for execution in seconds. Default 30, max 300. Use higher values for long-running operations like tests.",
            default: 30,
            minimum: 1,
            maximum: 300
          }
        },
        required: ["code"]
      }
    }
  end

  @spec execute(map()) :: {:error, binary()} | {:ok, map()}
  def execute(args) when is_map(args) do
    code = Map.get(args, "code")
    working_directory = Map.get(args, "working_directory")
    timeout_seconds = Map.get(args, "timeout_seconds")

    if code do
      timeout_ms = CommandRunner.normalize_timeout(timeout_seconds)

      opts = [cd: working_directory || File.cwd!()]
      CommandRunner.execute_with_timeout("elixir", ["-e", code], opts, timeout_ms)
    else
      {:error, "code parameter is required"}
    end
  end
end
