defmodule McpServer.ToolsTest do
  use ExUnit.Case, async: true

  alias McpServer.Tools

  describe "list_all_tools/0" do
    test "returns a list of tool definitions" do
      tools = Tools.list_all_tools()

      assert is_list(tools)
      assert length(tools) == 3
    end

    test "all tools have required fields" do
      tools = Tools.list_all_tools()

      for tool <- tools do
        assert Map.has_key?(tool, :name)
        assert Map.has_key?(tool, :description)
        assert Map.has_key?(tool, :inputSchema)
        assert is_binary(tool.name)
        assert is_binary(tool.description)
        assert is_map(tool.inputSchema)
      end
    end

    test "includes execute_elixir tool" do
      tools = Tools.list_all_tools()
      names = Enum.map(tools, & &1.name)

      assert "execute_elixir" in names
    end

    test "includes run_mix_task tool" do
      tools = Tools.list_all_tools()
      names = Enum.map(tools, & &1.name)

      assert "run_mix_task" in names
    end

    test "includes format_elixir_code tool" do
      tools = Tools.list_all_tools()
      names = Enum.map(tools, & &1.name)

      assert "format_elixir_code" in names
    end
  end

  describe "call_tool/2" do
    test "calls execute_elixir tool" do
      args = %{"code" => "IO.puts(\"test\")"}

      assert {:ok, result} = Tools.call_tool("execute_elixir", args)
      assert result.success == true
    end

    test "calls run_mix_task tool" do
      args = %{"task" => "help", "working_directory" => File.cwd!()}

      assert {:ok, result} = Tools.call_tool("run_mix_task", args)
      assert result.success == true
    end

    test "calls format_elixir_code tool" do
      args = %{"code" => "def test do\n:ok\nend"}

      assert {:ok, result} = Tools.call_tool("format_elixir_code", args)
      assert result.success == true
    end

    test "returns error for unknown tool" do
      args = %{}

      assert {:error, message} = Tools.call_tool("unknown_tool", args)
      assert message =~ "Unknown tool"
    end
  end
end
