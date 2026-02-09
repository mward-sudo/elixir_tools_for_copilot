defmodule McpServer.Tools.CommandRunner do
  @moduledoc """
  Common utilities for running commands with timeout handling.
  """

  require Logger

  @doc """
  Execute a system command with timeout handling.

  Returns a result map with success, stdout, stderr, exit_code, and execution_time_ms.
  """
  @spec execute_with_timeout(String.t(), [String.t()], keyword(), pos_integer()) ::
          {:ok, map()} | {:error, String.t()}
  def execute_with_timeout(command, args, opts, timeout_ms) do
    Logger.info("Executing command: #{command} with timeout #{timeout_ms}ms")

    start_time = System.monotonic_time(:millisecond)

    task =
      Task.async(fn ->
        System.cmd(command, args, opts ++ [into: ""])
      end)

    try do
      {output, exit_code} = Task.await(task, timeout_ms)
      execution_time_ms = System.monotonic_time(:millisecond) - start_time

      result = %{
        success: exit_code == 0,
        stdout: output,
        stderr: "",
        exit_code: exit_code,
        execution_time_ms: execution_time_ms
      }

      {:ok, result}
    rescue
      e ->
        execution_time_ms = System.monotonic_time(:millisecond) - start_time

        result = %{
          success: false,
          stdout: "",
          stderr: "Error: #{Exception.message(e)}",
          exit_code: 1,
          execution_time_ms: execution_time_ms
        }

        {:ok, result}
    catch
      :exit, reason ->
        execution_time_ms = System.monotonic_time(:millisecond) - start_time

        error_msg =
          case reason do
            {:timeout, _} -> "Execution timeout exceeded (#{timeout_ms}ms)"
            _ -> "Execution error: #{inspect(reason)}"
          end

        result = %{
          success: false,
          stdout: "",
          stderr: error_msg,
          exit_code: if(error_msg =~ ~r/timeout/i, do: 124, else: 1),
          execution_time_ms: execution_time_ms
        }

        {:ok, result}
    end
  end

  @doc """
  Clamp timeout value between min and max seconds, convert to milliseconds.
  """
  @spec normalize_timeout(integer() | nil, integer(), integer()) :: pos_integer()
  def normalize_timeout(timeout_seconds, min_seconds \\ 1, max_seconds \\ 300) do
    timeout_seconds
    |> Kernel.||(30)
    |> min(max_seconds)
    |> max(min_seconds)
    |> Kernel.*(1000)
  end
end
