defmodule McpServer.Server do
  @moduledoc """
  MCP Server that handles initialize, tools/list, tools/call, resources/list, resources/read.
  """

  use GenServer
  require Logger

  alias McpServer.Protocol

  @spec start_link(any()) :: :ignore | {:error, any()} | {:ok, pid()}
  def start_link(opts) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @spec handle_request(any()) :: :ok
  def handle_request(request) do
    GenServer.cast(__MODULE__, {:handle_request, request})
  end

  @doc """
  Synchronous version for testing purposes
  """
  @spec handle_request_sync(any()) :: any()
  def handle_request_sync(request) do
    GenServer.call(__MODULE__, {:handle_request_sync, request})
  end

  @spec init(any()) :: {:ok, %{server_name: binary(), version: binary()}}
  def init(_opts) do
    Logger.info("Starting MCP Server")

    {:ok,
     %{
       version: "1.0.0",
       server_name: "Elixir MCP Server"
     }}
  end

  def handle_cast({:handle_request, request}, state) do
    response = process_request(request, state)
    McpServer.Stdio.write_response(response)
    {:noreply, state}
  end

  def handle_call({:handle_request_sync, request}, _from, state) do
    response = process_request(request, state)
    {:reply, response, state}
  end

  defp process_request(
         %Protocol.Request{id: id, method: "initialize", params: _params},
         state
       ) do
    Logger.info("Processing initialize request")

    result = %{
      protocolVersion: "2024-11-05",
      capabilities: %{
        tools: %{}
      },
      serverInfo: %{
        name: state.server_name,
        version: state.version
      }
    }

    Protocol.success_response(id, result)
  end

  defp process_request(
         %Protocol.Request{id: id, method: "tools/list", params: _params},
         _state
       ) do
    Logger.info("Processing tools/list request")

    try do
      tools = McpServer.Tools.list_all_tools()
      Logger.debug("Tools loaded: #{inspect(tools)}")

      result = %{
        tools: tools
      }

      Logger.debug("Response: #{inspect(result)}")
      Protocol.success_response(id, result)
    rescue
      e ->
        Logger.error("Error listing tools: #{Exception.message(e)}")
        Protocol.error_response(id, Protocol.internal_error(), "Failed to list tools", nil)
    end
  end

  defp process_request(
         %Protocol.Request{id: id, method: "tools/call", params: params},
         _state
       ) do
    Logger.info("Processing tools/call request for tool: #{params["name"]}")

    case McpServer.Tools.call_tool(params["name"], params["arguments"] || %{}) do
      {:ok, result} ->
        Protocol.success_response(id, result)

      {:error, reason} ->
        Protocol.error_response(id, Protocol.invalid_params(), "Tool execution failed", %{
          reason: reason
        })
    end
  end

  defp process_request(
         %Protocol.Request{id: id, method: "resources/list", params: params},
         _state
       ) do
    Logger.info("Processing resources/list request")

    resources = McpServer.Resources.list_resources(params || %{})

    result = %{
      resources: resources
    }

    Protocol.success_response(id, result)
  end

  defp process_request(
         %Protocol.Request{id: id, method: "resources/read", params: params},
         _state
       ) do
    Logger.info("Processing resources/read request: #{params["uri"]}")

    case McpServer.Resources.read_resource(params["uri"]) do
      {:ok, content} ->
        result = %{
          contents: [
            %{
              uri: params["uri"],
              mimeType: "text/x-elixir",
              text: content
            }
          ]
        }

        Protocol.success_response(id, result)

      {:error, reason} ->
        Protocol.error_response(id, Protocol.invalid_params(), "Resource read failed", %{
          reason: reason
        })
    end
  end

  defp process_request(%Protocol.Request{id: id, method: method}, _state) do
    Logger.warning("Unknown method: #{method}")
    Protocol.error_response(id, Protocol.method_not_found(), "Method not found", nil)
  end

  defp process_request(%Protocol.Notification{method: "shutdown"}, _state) do
    Logger.info("Shutdown notification received")
    System.halt(0)
    # Return a dummy response (never reached due to halt)
    Protocol.success_response(nil, %{})
  end

  defp process_request(request, _state) do
    Logger.warning("Invalid request: #{inspect(request)}")
    Protocol.error_response(nil, Protocol.invalid_request(), "Invalid request", nil)
  end
end
