defmodule McpServer.Protocol do
  @moduledoc """
  MCP (Model Context Protocol) JSON-RPC 2.0 protocol implementation.

  Handles encoding and decoding of JSON-RPC 2.0 messages following the MCP specification.
  """

  defmodule Request do
    @moduledoc "JSON-RPC 2.0 request"
    defstruct [:jsonrpc, :id, :method, :params]
  end

  defmodule Response do
    @moduledoc "JSON-RPC 2.0 response"
    defstruct [:jsonrpc, :id, :result, :error]
  end

  defmodule Notification do
    @moduledoc "JSON-RPC 2.0 notification (no id)"
    defstruct [:jsonrpc, :method, :params]
  end

  defmodule Error do
    @moduledoc "JSON-RPC 2.0 error object"
    @derive Jason.Encoder
    defstruct [:code, :message, :data]
  end

  @spec decode_request(binary()) ::
          {:error, {:decode_error, binary()} | {:invalid_json, Jason.DecodeError.t()}}
          | {:ok,
             %McpServer.Protocol.Request{id: any(), jsonrpc: any(), method: any(), params: any()}}
  @doc """
  Decode a JSON-RPC 2.0 request from a JSON string.

  Returns a tuple {:ok, decoded_request} or {:error, reason}
  """
  def decode_request(json_string) when is_binary(json_string) do
    case Jason.decode(json_string) do
      {:ok, data} ->
        request = parse_request(data)
        {:ok, request}

      {:error, reason} ->
        {:error, {:invalid_json, reason}}
    end
  rescue
    e ->
      {:error, {:decode_error, Exception.message(e)}}
  end

  @spec encode_response(struct()) :: nonempty_binary()
  @doc """
  Encode a response as JSON.
  """
  def encode_response(response) when is_struct(response) do
    data = response |> Map.from_struct() |> remove_nils()
    Jason.encode!(data) <> "\n"
  end

  @spec encode_notification(struct()) :: nonempty_binary()
  @doc """
  Encode a notification as JSON.
  """
  def encode_notification(notification) when is_struct(notification) do
    data = notification |> Map.from_struct() |> remove_nils()
    Jason.encode!(data) <> "\n"
  end

  # Private helper to remove nil values from top-level map
  defp remove_nils(map) when is_map(map) do
    map |> Enum.reject(fn {_k, v} -> is_nil(v) end) |> Map.new()
  end

  @spec error_response(any(), any(), any()) :: %McpServer.Protocol.Response{
          error: %McpServer.Protocol.Error{code: any(), data: any(), message: any()},
          id: any(),
          jsonrpc: <<_::24>>,
          result: nil
        }
  @doc """
  Create an error response.
  """
  def error_response(id, code, message, data \\ nil) do
    error = %Error{
      code: code,
      message: message,
      data: data
    }

    %Response{
      jsonrpc: "2.0",
      id: id,
      error: error
    }
  end

  @spec success_response(any(), any()) :: %McpServer.Protocol.Response{
          error: nil,
          id: any(),
          jsonrpc: <<_::24>>,
          result: any()
        }
  @doc """
  Create a success response.
  """
  def success_response(id, result) do
    %Response{
      jsonrpc: "2.0",
      id: id,
      result: result
    }
  end


  @spec notification(any(), any()) :: %McpServer.Protocol.Notification{
          jsonrpc: <<_::24>>,
          method: any(),
          params: any()
        }
  @doc """
  Create a notification.
  """
  def notification(method, params \\ nil) do
    %Notification{
      jsonrpc: "2.0",
      method: method,
      params: params
    }
  end

  # Private helpers

  defp parse_request(data) when is_map(data) do
    %Request{
      jsonrpc: Map.get(data, "jsonrpc"),
      id: Map.get(data, "id"),
      method: Map.get(data, "method"),
      params: Map.get(data, "params")
    }
  end

  # JSON-RPC 2.0 Error codes
  def parse_error, do: -32700
  def invalid_request, do: -32600
  def method_not_found, do: -32601
  def invalid_params, do: -32602
  def internal_error, do: -32603
  def server_error_start, do: -32099
  def server_error_end, do: -32000
end
