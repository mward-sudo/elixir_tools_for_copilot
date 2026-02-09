defmodule McpServer.Stdio do
  @moduledoc """
  Stdio communication handler for MCP server.

  Reads JSON-RPC 2.0 messages from stdin and writes responses to stdout.
  Routes messages to the McpServer.Server for handling.
  """

  use GenServer
  require Logger

  alias McpServer.Protocol

  @spec start_link(any()) :: :ignore | {:error, any()} | {:ok, pid()}
  def start_link(opts) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @spec init(any()) :: {:ok, nil, {:continue, :start_reading}}
  def init(_opts) do
    Logger.info("Starting Stdio handler")
    {:ok, nil, {:continue, :start_reading}}
  end

  @spec handle_continue(:start_reading, any()) :: {:noreply, nil}
  def handle_continue(:start_reading, _state) do
    Logger.info("Spawning stdin reader task")

    # Spawn the read loop as a linked task
    {:ok, _pid} =
      Task.start_link(fn ->
        Logger.info("Stdin reader loop started")
        read_loop()
      end)

    Logger.info("Stdin reader task started successfully")
    {:noreply, nil}
  end

  defp read_loop do
    case IO.read(:stdio, :line) do
      :eof ->
        Logger.info("EOF received on stdin")
        System.halt(0)

      {:error, reason} ->
        Logger.error("Error reading from stdin: #{inspect(reason)}")
        # Continue reading instead of halting, as this might be temporary
        read_loop()

      line ->
        handle_message(String.trim(line))
        read_loop()
    end
  rescue
    e ->
      Logger.error("Unhandled error in read_loop: #{Exception.message(e)}")
      read_loop()
  end

  defp handle_message(""), do: :ok

  defp handle_message(json_line) do
    Logger.debug("Received message: #{json_line}")

    case Protocol.decode_request(json_line) do
      {:ok, request} ->
        Logger.debug("Decoded request: #{request.method}")
        McpServer.Server.handle_request(request)

      {:error, reason} ->
        Logger.error("Failed to decode request: #{inspect(reason)}")
        response = Protocol.error_response(nil, Protocol.parse_error(), "Parse error", nil)
        write_response(response)
    end
  rescue
    e ->
      Logger.error("Unhandled error in message handler: #{Exception.message(e)}")
      response = Protocol.error_response(nil, Protocol.internal_error(), "Internal error", nil)
      write_response(response)
  end

  @spec write_response(struct()) :: :ok
  def write_response(response) do
    json = Protocol.encode_response(response)
    IO.write(:stdio, json)
  end

  @spec write_notification(struct()) :: :ok
  def write_notification(notification) do
    json = Protocol.encode_notification(notification)
    IO.write(:stdio, json)
  end
end
