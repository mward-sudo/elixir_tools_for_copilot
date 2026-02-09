defmodule McpServer.Tools.FormatterTest do
  use ExUnit.Case, async: true

  alias McpServer.Tools.Formatter

  describe "tool_definition/0" do
    test "returns valid tool definition" do
      definition = Formatter.tool_definition()

      assert definition.name == "format_elixir_code"
      assert is_binary(definition.description)
      assert definition.inputSchema.type == "object"
      assert "code" in definition.inputSchema.required
      assert Map.has_key?(definition.inputSchema.properties, :code)
    end
  end

  describe "format/1" do
    test "formats unformatted code" do
      unformatted = "def hello do\n:world\nend"
      args = %{"code" => unformatted}

      assert {:ok, result} = Formatter.format(args)
      assert result.success == true
      # Code.format_string! doesn't add trailing newline
      assert result.formatted_code == "def hello do\n  :world\nend"
    end

    test "handles already formatted code" do
      formatted = "def hello do\n  :world\nend\n"
      args = %{"code" => formatted}

      assert {:ok, result} = Formatter.format(args)
      assert result.success == true
      # Trailing newline is removed
      assert result.formatted_code == "def hello do\n  :world\nend"
    end

    test "formats complex code structures" do
      unformatted = "defmodule Test do\ndef add(a,b) do\na+b\nend\nend"
      args = %{"code" => unformatted}

      assert {:ok, result} = Formatter.format(args)
      assert result.success == true
      assert String.contains?(result.formatted_code, "defmodule Test do")
      assert String.contains?(result.formatted_code, "  def add(a, b) do")
      assert String.contains?(result.formatted_code, "    a + b")
    end

    test "handles malformed code gracefully" do
      # Use truly invalid code that formatter will reject
      malformed = "defmodule do end do end"
      args = %{"code" => malformed}

      assert {:ok, result} = Formatter.format(args)
      assert result.success == false
      assert Map.has_key?(result, :error)
      assert is_binary(result.error)
    end

    test "returns error when code parameter is missing" do
      args = %{}

      assert {:error, "code parameter is required"} = Formatter.format(args)
    end

    test "formats code with pipes" do
      unformatted = "[1,2,3]|>Enum.map(fn x->x*2 end)|>Enum.sum()"
      args = %{"code" => unformatted}

      assert {:ok, result} = Formatter.format(args)
      assert result.success == true
      assert String.contains?(result.formatted_code, "|>")
      assert String.contains?(result.formatted_code, "fn x -> x * 2 end")
    end

    test "formats code with pattern matching" do
      unformatted = "case x do\n{:ok,value}->value\n_->nil\nend"
      args = %{"code" => unformatted}

      assert {:ok, result} = Formatter.format(args)
      assert result.success == true
      assert String.contains?(result.formatted_code, "{:ok, value} ->")
      assert String.contains?(result.formatted_code, "_ ->")
    end

    test "preserves docstrings" do
      code_with_doc = "@moduledoc \"Test module\""
      args = %{"code" => code_with_doc}

      assert {:ok, result} = Formatter.format(args)
      assert result.success == true
      assert String.contains?(result.formatted_code, "@moduledoc")
    end
  end
end
