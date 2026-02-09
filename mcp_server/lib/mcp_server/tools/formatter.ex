defmodule McpServer.Tools.Formatter do
  @moduledoc """
  Tool for formatting Elixir code using Code.format_string!.
  """

  require Logger

  def tool_definition do
    %{
      name: "format_elixir_code",
      description: "Format Elixir code according to standard formatting rules.",
      inputSchema: %{
        type: "object",
        properties: %{
          code: %{
            type: "string",
            description: "Elixir code to format"
          },
          dot_formatter_path: %{
            type: "string",
            description:
              "Optional path to .formatter.exs configuration file for custom formatting rules"
          }
        },
        required: ["code"]
      }
    }
  end

  @spec format(map()) ::
          {:error, <<_::208>>}
          | {:ok,
             %{
               :success => boolean(),
               optional(:error) => <<_::64, _::_*8>>,
               optional(:formatted_code) => binary()
             }}
  def format(args) when is_map(args) do
    code = Map.get(args, "code")

    if code do
      do_format(code)
    else
      {:error, "code parameter is required"}
    end
  end

  defp do_format(code) do
    Logger.info("Formatting Elixir code")

    try do
      # Code.format_string! expects a string and returns a list of formatted pieces
      # We need to join them together
      formatted_pieces = Code.format_string!(code)
      formatted_code = IO.iodata_to_binary(formatted_pieces)

      result = %{
        success: true,
        formatted_code: formatted_code
      }

      {:ok, result}
    rescue
      e ->
        Logger.error("Formatting error: #{Exception.message(e)}")

        result = %{
          success: false,
          error: "Formatting failed: #{Exception.message(e)}"
        }

        {:ok, result}
    end
  end
end
