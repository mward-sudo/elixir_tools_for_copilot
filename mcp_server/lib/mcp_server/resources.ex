defmodule McpServer.Resources do
  @moduledoc """
  MCP Resources for project file access.
  """

  require Logger

  @spec list_resources(map()) :: list()
  def list_resources(params) when is_map(params) do
    working_directory = Map.get(params, "working_directory") || File.cwd!()

    # Find all Elixir source files, excluding build directories
    elixir_files =
      Path.wildcard(Path.join([working_directory, "**", "*.{ex,exs}"]))
      |> Enum.reject(&String.contains?(&1, ["/_build/", "/deps/", "/node_modules/"]))
      |> Enum.map(&file_to_resource/1)

    # Also include mix.exs if it exists
    mix_exs_file = Path.join(working_directory, "mix.exs")

    resources =
      if File.exists?(mix_exs_file) do
        [file_to_resource(mix_exs_file) | elixir_files]
      else
        elixir_files
      end

    Enum.uniq_by(resources, & &1["uri"])
  end

  @spec read_resource(binary()) :: {:error, <<_::64, _::_*8>>} | {:ok, binary()}
  def read_resource(uri) when is_binary(uri) do
    Logger.info("Reading resource: #{uri}")

    case parse_uri(uri) do
      {:ok, path} ->
        if File.exists?(path) do
          case File.read(path) do
            {:ok, content} ->
              {:ok, content}

            {:error, reason} ->
              Logger.error("Failed to read file #{path}: #{inspect(reason)}")
              {:error, "Failed to read file: #{inspect(reason)}"}
          end
        else
          Logger.warning("Resource file not found: #{path}")
          {:error, "File not found: #{uri}"}
        end

      {:error, reason} ->
        Logger.error("Invalid URI: #{uri} - #{inspect(reason)}")
        {:error, "Invalid URI: #{reason}"}
    end
  end

  defp file_to_resource(path) do
    case File.stat(path) do
      {:ok, stat} ->
        modified_time =
          case NaiveDateTime.from_erl(stat.mtime) do
            {:ok, naive} -> DateTime.from_naive!(naive, "Etc/UTC")
            {:error, _reason} -> nil
          end

        %{
          "uri" => "file://#{path}",
          "name" => Path.basename(path),
          "description" => "Elixir source file",
          "mimeType" => "text/x-elixir",
          "modifiedTime" => modified_time
        }

      {:error, _reason} ->
        nil
    end
  end

  defp parse_uri("file://" <> rest) do
    # Remove leading slashes and reconstruct absolute path
    parts = String.split(rest, "/", trim: true)
    path = "/" <> Enum.join(parts, "/")

    # Validate path is accessible
    case File.exists?(path) do
      true -> {:ok, path}
      false -> {:error, "File does not exist"}
    end
  end

  defp parse_uri(_uri) do
    {:error, "Invalid URI scheme, expected file://"}
  end
end
