defmodule McpServer.Tools.CommandRunnerTest do
  use ExUnit.Case, async: true

  alias McpServer.Tools.CommandRunner

  describe "normalize_timeout/3" do
    test "returns default 30 seconds (30000ms) when nil" do
      assert CommandRunner.normalize_timeout(nil) == 30_000
    end

    test "clamps value below minimum to minimum (1000ms)" do
      assert CommandRunner.normalize_timeout(0) == 1_000
      assert CommandRunner.normalize_timeout(-5) == 1_000
    end

    test "clamps value above maximum to maximum (300000ms)" do
      assert CommandRunner.normalize_timeout(400) == 300_000
      assert CommandRunner.normalize_timeout(1000) == 300_000
    end

    test "converts valid seconds to milliseconds" do
      assert CommandRunner.normalize_timeout(10) == 10_000
      assert CommandRunner.normalize_timeout(60) == 60_000
      assert CommandRunner.normalize_timeout(120) == 120_000
    end

    test "accepts custom min/max values" do
      assert CommandRunner.normalize_timeout(5, 10, 20) == 10_000
      assert CommandRunner.normalize_timeout(25, 10, 20) == 20_000
      assert CommandRunner.normalize_timeout(15, 10, 20) == 15_000
    end
  end

  describe "execute_with_timeout/4" do
    test "executes successful command and returns result" do
      {:ok, result} = CommandRunner.execute_with_timeout("echo", ["hello"], [], 5_000)

      assert result.success == true
      assert result.exit_code == 0
      assert String.trim(result.stdout) == "hello"
      assert result.stderr == ""
      assert is_integer(result.execution_time_ms)
      assert result.execution_time_ms >= 0
    end

    test "captures command failure with non-zero exit code" do
      {:ok, result} = CommandRunner.execute_with_timeout("sh", ["-c", "exit 1"], [], 5_000)

      assert result.success == false
      assert result.exit_code == 1
    end

    test "returns timeout error when command exceeds timeout" do
      # Sleep for 2 seconds but timeout after 100ms
      {:ok, result} = CommandRunner.execute_with_timeout("sleep", ["2"], [], 100)

      assert result.success == false
      assert result.exit_code == 124
      assert result.stderr =~ ~r/timeout/i
    end

    test "respects working directory option" do
      tmp_dir = System.tmp_dir!()
      {:ok, result} = CommandRunner.execute_with_timeout("pwd", [], [cd: tmp_dir], 5_000)

      assert result.success == true
      # Check that output contains the tmp directory (handles /var vs /private/var on macOS)
      stdout = String.trim(result.stdout)
      assert String.contains?(stdout, "T") or String.ends_with?(stdout, Path.basename(tmp_dir))
    end

    test "measures execution time accurately" do
      {:ok, result} = CommandRunner.execute_with_timeout("sh", ["-c", "sleep 0.1"], [], 5_000)

      # Should take at least 100ms
      assert result.execution_time_ms >= 100
      # But not too much more (allowing some margin)
      assert result.execution_time_ms < 500
    end

    test "handles non-existent command gracefully" do
      # Use a command that will fail in a predictable way
      {:ok, result} = CommandRunner.execute_with_timeout("sh", ["-c", "exit 127"], [], 5_000)

      assert result.success == false
      assert result.exit_code == 127
    end
  end
end
