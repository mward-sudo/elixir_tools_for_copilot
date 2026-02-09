defmodule McpServer.CLI do
  @moduledoc """
  CLI entrypoint for the MCP server when running as an escript.
  """

  require Logger

  @spec main(any()) :: :ok
  def main(_args) do
    IO.write(:stderr, "MCP Server starting...\n")
    Logger.info("Starting MCP Server via escript...")

    # Start the application (which starts the supervision tree)
    try do
      case Application.start(:mcp_server) do
        :ok ->
          IO.write(:stderr, "MCP Server application started successfully\n")
          Logger.info("MCP Server started successfully")
          # Keep the application alive indefinitely
          Process.sleep(:infinity)

        {:error, {:already_started, :mcp_server}} ->
          IO.write(:stderr, "MCP Server already started\n")
          Process.sleep(:infinity)

        {:error, reason} ->
          error_msg = "Failed to start MCP Server: #{inspect(reason)}"
          IO.write(:stderr, "#{error_msg}\n")
          Logger.error(error_msg)
          System.halt(1)
      end
    rescue
      e ->
        error_msg = "Error in MCP Server startup: #{Exception.message(e)}\n#{Exception.format_stacktrace()}"
        IO.write(:stderr, error_msg)
        Logger.error("Error in MCP Server startup: #{Exception.message(e)}")
        System.halt(1)
    end
  end
end
