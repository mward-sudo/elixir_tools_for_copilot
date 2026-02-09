defmodule McpServer.ProtocolTest do
  use ExUnit.Case, async: true

  alias McpServer.Protocol
  alias McpServer.Protocol.{Request, Response, Notification, Error}

  describe "decode_request/1" do
    test "decodes valid JSON-RPC request" do
      json = ~s({"jsonrpc":"2.0","id":1,"method":"initialize","params":{}})

      assert {:ok, request} = Protocol.decode_request(json)
      assert %Request{} = request
      assert request.jsonrpc == "2.0"
      assert request.id == 1
      assert request.method == "initialize"
      assert request.params == %{}
    end

    test "decodes request without params" do
      json = ~s({"jsonrpc":"2.0","id":2,"method":"tools/list"})

      assert {:ok, request} = Protocol.decode_request(json)
      assert request.method == "tools/list"
      assert is_nil(request.params)
    end

    test "decodes request with nested params" do
      json = ~s({"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"execute_elixir","arguments":{"code":"1+1"}}})

      assert {:ok, request} = Protocol.decode_request(json)
      assert request.params["name"] == "execute_elixir"
      assert request.params["arguments"]["code"] == "1+1"
    end

    test "returns error for invalid JSON" do
      json = ~s({invalid json})

      assert {:error, {:invalid_json, _}} = Protocol.decode_request(json)
    end

    test "returns error for malformed JSON" do
      json = ~s({"key": "value")

      assert {:error, {:invalid_json, _}} = Protocol.decode_request(json)
    end
  end

  describe "encode_response/1" do
    test "encodes success response" do
      response = %Response{
        jsonrpc: "2.0",
        id: 1,
        result: %{status: "ok"},
        error: nil
      }

      json = Protocol.encode_response(response)

      assert String.ends_with?(json, "\n")
      decoded = json |> String.trim() |> Jason.decode!()
      assert decoded["jsonrpc"] == "2.0"
      assert decoded["id"] == 1
      assert decoded["result"]["status"] == "ok"
      refute Map.has_key?(decoded, "error")
    end

    test "encodes error response" do
      response = %Response{
        jsonrpc: "2.0",
        id: 2,
        result: nil,
        error: %Error{
          code: -32600,
          message: "Invalid request",
          data: nil
        }
      }

      json = Protocol.encode_response(response)
      decoded = json |> String.trim() |> Jason.decode!()

      assert decoded["error"]["code"] == -32600
      assert decoded["error"]["message"] == "Invalid request"
      refute Map.has_key?(decoded, "result")
    end

    test "removes nil values from response" do
      response = %Response{
        jsonrpc: "2.0",
        id: 3,
        result: %{data: "test"},
        error: nil
      }

      json = Protocol.encode_response(response)
      decoded = json |> String.trim() |> Jason.decode!()

      refute Map.has_key?(decoded, "error")
    end
  end

  describe "encode_notification/1" do
    test "encodes notification without id" do
      notification = %Notification{
        jsonrpc: "2.0",
        method: "shutdown",
        params: nil
      }

      json = Protocol.encode_notification(notification)
      decoded = json |> String.trim() |> Jason.decode!()

      assert decoded["jsonrpc"] == "2.0"
      assert decoded["method"] == "shutdown"
      refute Map.has_key?(decoded, "id")
      refute Map.has_key?(decoded, "params")
    end

    test "encodes notification with params" do
      notification = %Notification{
        jsonrpc: "2.0",
        method: "progress",
        params: %{percentage: 50}
      }

      json = Protocol.encode_notification(notification)
      decoded = json |> String.trim() |> Jason.decode!()

      assert decoded["params"]["percentage"] == 50
    end
  end

  describe "success_response/2" do
    test "creates success response with result" do
      response = Protocol.success_response(123, %{status: "completed"})

      assert %Response{} = response
      assert response.jsonrpc == "2.0"
      assert response.id == 123
      assert response.result == %{status: "completed"}
      assert is_nil(response.error)
    end
  end

  describe "error_response/4" do
    test "creates error response with all fields" do
      response = Protocol.error_response(456, -32602, "Invalid params", %{details: "missing field"})

      assert %Response{} = response
      assert response.jsonrpc == "2.0"
      assert response.id == 456
      assert is_nil(response.result)
      assert response.error.code == -32602
      assert response.error.message == "Invalid params"
      assert response.error.data == %{details: "missing field"}
    end

    test "creates error response without data" do
      response = Protocol.error_response(789, -32601, "Method not found", nil)

      assert response.error.code == -32601
      assert is_nil(response.error.data)
    end
  end

  describe "notification/2" do
    test "creates notification with params" do
      notification = Protocol.notification("log", %{level: "info", message: "test"})

      assert %Notification{} = notification
      assert notification.jsonrpc == "2.0"
      assert notification.method == "log"
      assert notification.params == %{level: "info", message: "test"}
    end

    test "creates notification without params" do
      notification = Protocol.notification("ping")

      assert notification.method == "ping"
      assert is_nil(notification.params)
    end
  end

  describe "error codes" do
    test "parse_error returns -32700" do
      assert Protocol.parse_error() == -32700
    end

    test "invalid_request returns -32600" do
      assert Protocol.invalid_request() == -32600
    end

    test "method_not_found returns -32601" do
      assert Protocol.method_not_found() == -32601
    end

    test "invalid_params returns -32602" do
      assert Protocol.invalid_params() == -32602
    end

    test "internal_error returns -32603" do
      assert Protocol.internal_error() == -32603
    end

    test "server_error_start returns -32099" do
      assert Protocol.server_error_start() == -32099
    end

    test "server_error_end returns -32000" do
      assert Protocol.server_error_end() == -32000
    end
  end
end
