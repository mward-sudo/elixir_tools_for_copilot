defmodule McpServer.ServerTest do
  use ExUnit.Case, async: false

  alias McpServer.Protocol
  alias McpServer.Protocol.{Request, Notification}

  setup do
    # Start the server for testing
    # Note: Server is already started by application, but we'll work with it directly
    :ok
  end

  describe "initialize request" do
    test "returns server info and capabilities" do
      request = %Request{
        jsonrpc: "2.0",
        id: 1,
        method: "initialize",
        params: %{}
      }

      response = McpServer.Server.handle_request_sync(request)

      assert response.jsonrpc == "2.0"
      assert response.id == 1
      assert is_nil(response.error)
      assert Map.has_key?(response.result, :protocolVersion)
      assert Map.has_key?(response.result, :capabilities)
      assert Map.has_key?(response.result, :serverInfo)
      assert response.result.serverInfo.name == "Elixir MCP Server"
      assert response.result.serverInfo.version == "1.0.0"
    end
  end

  describe "tools/list request" do
    test "returns list of available tools" do
      request = %Request{
        jsonrpc: "2.0",
        id: 2,
        method: "tools/list",
        params: %{}
      }

      response = McpServer.Server.handle_request_sync(request)

      assert response.id == 2
      assert is_nil(response.error)
      assert Map.has_key?(response.result, :tools)
      assert is_list(response.result.tools)
      assert length(response.result.tools) == 3

      tool_names = Enum.map(response.result.tools, & &1.name)
      assert "execute_elixir" in tool_names
      assert "run_mix_task" in tool_names
      assert "format_elixir_code" in tool_names
    end
  end

  describe "tools/call request" do
    test "executes tool successfully" do
      request = %Request{
        jsonrpc: "2.0",
        id: 3,
        method: "tools/call",
        params: %{
          "name" => "format_elixir_code",
          "arguments" => %{"code" => "def test do\n:ok\nend"}
        }
      }

      response = McpServer.Server.handle_request_sync(request)

      assert response.id == 3
      assert is_nil(response.error)
      assert response.result.success == true
      assert Map.has_key?(response.result, :formatted_code)
    end

    test "returns error for unknown tool" do
      request = %Request{
        jsonrpc: "2.0",
        id: 4,
        method: "tools/call",
        params: %{
          "name" => "unknown_tool",
          "arguments" => %{}
        }
      }

      response = McpServer.Server.handle_request_sync(request)

      assert response.id == 4
      assert is_nil(response.result)
      assert response.error.code == Protocol.invalid_params()
      assert response.error.message =~ "Tool execution failed"
    end

    test "executes code execution tool" do
      request = %Request{
        jsonrpc: "2.0",
        id: 5,
        method: "tools/call",
        params: %{
          "name" => "execute_elixir",
          "arguments" => %{"code" => "IO.puts(\"hello\")"}
        }
      }

      response = McpServer.Server.handle_request_sync(request)

      assert response.id == 5
      assert is_nil(response.error)
      assert response.result.success == true
    end
  end

  describe "resources/list request" do
    test "returns list of project resources" do
      request = %Request{
        jsonrpc: "2.0",
        id: 6,
        method: "resources/list",
        params: %{"working_directory" => File.cwd!()}
      }

      response = McpServer.Server.handle_request_sync(request)

      assert response.id == 6
      assert is_nil(response.error)
      assert Map.has_key?(response.result, :resources)
      assert is_list(response.result.resources)
      assert length(response.result.resources) > 0
    end
  end

  describe "resources/read request" do
    setup do
      # Create a temporary test file
      tmp_file = Path.join(System.tmp_dir!(), "test_resource_#{:rand.uniform(10000)}.ex")
      File.write!(tmp_file, "# Test content")

      on_exit(fn ->
        File.rm(tmp_file)
      end)

      {:ok, tmp_file: tmp_file}
    end

    test "reads resource successfully", %{tmp_file: tmp_file} do
      request = %Request{
        jsonrpc: "2.0",
        id: 7,
        method: "resources/read",
        params: %{"uri" => "file://#{tmp_file}"}
      }

      response = McpServer.Server.handle_request_sync(request)

      assert response.id == 7
      assert is_nil(response.error)
      assert Map.has_key?(response.result, :contents)
      assert is_list(response.result.contents)
      content = List.first(response.result.contents)
      assert content.text == "# Test content"
      assert content.mimeType == "text/x-elixir"
    end

    test "returns error for non-existent resource" do
      request = %Request{
        jsonrpc: "2.0",
        id: 8,
        method: "resources/read",
        params: %{"uri" => "file:///nonexistent/file.ex"}
      }

      response = McpServer.Server.handle_request_sync(request)

      assert response.id == 8
      assert is_nil(response.result)
      assert response.error.code == Protocol.invalid_params()
      assert response.error.message =~ "Resource read failed"
    end
  end

  describe "unknown method request" do
    test "returns method not found error" do
      request = %Request{
        jsonrpc: "2.0",
        id: 9,
        method: "unknown/method",
        params: %{}
      }

      response = McpServer.Server.handle_request_sync(request)

      assert response.id == 9
      assert is_nil(response.result)
      assert response.error.code == Protocol.method_not_found()
      assert response.error.message == "Method not found"
    end
  end

  describe "invalid request" do
    test "returns invalid request error for malformed request" do
      # Non-struct request
      request = %{invalid: "request"}

      response = McpServer.Server.handle_request_sync(request)

      assert response.id == nil
      assert is_nil(response.result)
      assert response.error.code == Protocol.invalid_request()
      assert response.error.message == "Invalid request"
    end
  end
end
