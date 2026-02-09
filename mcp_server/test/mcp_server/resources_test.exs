defmodule McpServer.ResourcesTest do
  use ExUnit.Case, async: true

  alias McpServer.Resources

  describe "list_resources/1" do
    test "lists Elixir files in current directory" do
      params = %{"working_directory" => File.cwd!()}

      resources = Resources.list_resources(params)

      assert is_list(resources)
      assert length(resources) > 0

      # Should find at least some .ex files
      ex_files = Enum.filter(resources, fn r -> String.ends_with?(r["name"], ".ex") end)
      assert length(ex_files) > 0
    end

    test "uses current directory when working_directory not provided" do
      params = %{}

      resources = Resources.list_resources(params)

      assert is_list(resources)
      assert length(resources) > 0
    end

    test "excludes build directories" do
      params = %{"working_directory" => File.cwd!()}

      resources = Resources.list_resources(params)

      # Check that no resources are from _build, deps, or node_modules
      for resource <- resources do
        refute String.contains?(resource["uri"], "/_build/")
        refute String.contains?(resource["uri"], "/deps/")
        refute String.contains?(resource["uri"], "/node_modules/")
      end
    end

    test "includes mix.exs if present" do
      params = %{"working_directory" => File.cwd!()}

      resources = Resources.list_resources(params)
      uris = Enum.map(resources, & &1["uri"])

      assert Enum.any?(uris, &String.ends_with?(&1, "mix.exs"))
    end

    test "resource has required fields" do
      params = %{"working_directory" => File.cwd!()}

      resources = Resources.list_resources(params)
      resource = List.first(resources)

      assert Map.has_key?(resource, "uri")
      assert Map.has_key?(resource, "name")
      assert Map.has_key?(resource, "description")
      assert Map.has_key?(resource, "mimeType")
      assert resource["mimeType"] == "text/x-elixir"
      assert String.starts_with?(resource["uri"], "file://")
    end

    test "deduplicates resources" do
      params = %{"working_directory" => File.cwd!()}

      resources = Resources.list_resources(params)
      uris = Enum.map(resources, & &1["uri"])
      unique_uris = Enum.uniq(uris)

      assert length(uris) == length(unique_uris)
    end
  end

  describe "read_resource/1" do
    setup do
      # Create a temporary test file
      tmp_file = Path.join(System.tmp_dir!(), "test_#{:rand.uniform(10000)}.ex")
      File.write!(tmp_file, "defmodule TestModule do\n  def test, do: :ok\nend\n")

      on_exit(fn ->
        File.rm(tmp_file)
      end)

      {:ok, tmp_file: tmp_file}
    end

    test "reads existing file successfully", %{tmp_file: tmp_file} do
      uri = "file://#{tmp_file}"

      assert {:ok, content} = Resources.read_resource(uri)
      assert String.contains?(content, "defmodule TestModule")
      assert String.contains?(content, "def test")
    end

    test "returns error for non-existent file" do
      uri = "file:///nonexistent/file.ex"

      assert {:error, message} = Resources.read_resource(uri)
      assert message =~ "File does not exist"
    end

    test "returns error for invalid URI scheme" do
      uri = "http://example.com/file.ex"

      assert {:error, message} = Resources.read_resource(uri)
      assert message =~ "Invalid URI scheme"
    end

    test "reads real project file" do
      # Read this test file itself
      test_file = __ENV__.file
      uri = "file://#{test_file}"

      assert {:ok, content} = Resources.read_resource(uri)
      assert String.contains?(content, "defmodule McpServer.ResourcesTest")
    end

    test "handles files with special characters in path" do
      # Create file with space in name
      special_file = Path.join(System.tmp_dir!(), "test file #{:rand.uniform(10000)}.ex")
      File.write!(special_file, "# test")

      uri = "file://#{special_file}"

      assert {:ok, content} = Resources.read_resource(uri)
      assert content == "# test"

      File.rm(special_file)
    end
  end
end
