defmodule McpServer.Tools do
  @moduledoc """
  Tool registry and dispatcher for MCP server.
  """

  require Logger

  alias McpServer.Tools.{Executor, MixRunner, Formatter}

  def list_all_tools do
    [
      Executor.tool_definition(),
      MixRunner.tool_definition(),
      Formatter.tool_definition()
    ]
  end

  def call_tool("execute_elixir", args) do
    Executor.execute(args)
  end

  def call_tool("run_mix_task", args) do
    MixRunner.run(args)
  end

  def call_tool("format_elixir_code", args) do
    Formatter.format(args)
  end

  def call_tool(name, _args) do
    Logger.warning("Unknown tool: #{name}")
    {:error, "Unknown tool: #{name}"}
  end
end
