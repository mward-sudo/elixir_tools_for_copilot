import * as vscode from "vscode";
import * as cp from "child_process";
import { logger } from "./logger";
import { getPlatform, getBinaryPath } from "./platform";

// Interface for tool parameters
interface ToolParameters {
  [key: string]: unknown;
}

/**
 * Base tool wrapper that communicates with the Elixir server process
 */
abstract class ElixirTool implements vscode.LanguageModelTool<ToolParameters> {
  protected extensionPath: string;
  protected serverProcess: cp.ChildProcess | null = null;
  protected requestId = 0;
  protected pendingRequests = new Map<number, (response: unknown) => void>();
  protected buffers = { stdout: "", stderr: "" };

  constructor(extensionPath: string) {
    this.extensionPath = extensionPath;
  }

  abstract get id(): string;
  abstract get title(): string;
  abstract get description(): string;

  protected async sendRequest(method: string, params: unknown): Promise<unknown> {
    try {
      // Start server if not running
      if (!this.serverProcess) {
        await this.startServer();
      }

      return new Promise((resolve, reject) => {
        const id = ++this.requestId;
        let responseReceived = false;

        const resolve_handler = (response: unknown) => {
          responseReceived = true;
          clearTimeout(timeoutHandle);
          resolve(response);
        };

        this.pendingRequests.set(id, resolve_handler);

        const request = {
          jsonrpc: "2.0",
          id,
          method,
          params,
        };

        const message = JSON.stringify(request) + "\n";
        logger.debug(`[${this.id}] Sending request #${id}: ${method}`);

        if (!this.serverProcess?.stdin) {
          this.pendingRequests.delete(id);
          reject(new Error("Server process stdin not available"));
          return;
        }

        this.serverProcess.stdin.write(message, (err) => {
          if (err) {
            this.pendingRequests.delete(id);
            reject(new Error(`Failed to send request: ${err.message}`));
          }
        });

        // Timeout after 60 seconds (give server time to execute code)
        const timeoutHandle = setTimeout(() => {
          if (this.pendingRequests.has(id)) {
            this.pendingRequests.delete(id);
            const errorMsg = `Request timeout (60s) for method: ${method} #${id}`;
            logger.error(`[${this.id}] ${errorMsg}`);
            reject(new Error(errorMsg));
          }
        }, 60000);
      });
    } catch (error) {
      logger.error(`[${this.id}] Request failed: ${error}`);
      throw error;
    }
  }

  private async startServer(): Promise<void> {
    return new Promise((resolve, reject) => {
      try {
        const platform = getPlatform();
        const binaryPath = getBinaryPath(this.extensionPath, platform);

        logger.debug(`[${this.id}] Starting server: ${binaryPath}`);

        this.serverProcess = cp.spawn(binaryPath, [], {
          stdio: ["pipe", "pipe", "pipe"],
        });

        if (!this.serverProcess) {
          reject(new Error("Failed to spawn server process"));
          return;
        }

        // Handle stdout (MCP responses)
        this.serverProcess.stdout?.on("data", (data) => {
          this.buffers.stdout += data.toString();
          this.handleServerOutput();
        });

        // Handle stderr
        this.serverProcess.stderr?.on("data", (data) => {
          const message = data.toString();
          logger.debug(`[${this.id}] Server stderr: ${message}`);
          this.buffers.stderr += message;
        });

        // Handle process exit
        this.serverProcess.on("exit", (code) => {
          logger.warning(`[${this.id}] Server process exited with code ${code}`);
          this.serverProcess = null;
          // Reject all pending requests
          this.pendingRequests.forEach((resolve) => resolve({ error: "Server crashed" }));
          this.pendingRequests.clear();
        });

        // Give server a moment to start
        setTimeout(() => {
          logger.debug(`[${this.id}] Server started successfully`);
          resolve();
        }, 100);
      } catch (error) {
        reject(error);
      }
    });
  }

  private handleServerOutput(): void {
    const lines = this.buffers.stdout.split("\n");

    // Keep the last incomplete line in the buffer
    this.buffers.stdout = lines[lines.length - 1];

    for (let i = 0; i < lines.length - 1; i++) {
      const line = lines[i].trim();
      if (!line) continue;

      // Skip log lines (they usually contain timestamps and [info], [debug], etc.)
      if (line.match(/^\d{2}:\d{2}:\d{2}\.\d{3}\s+\[/)) {
        logger.debug(`[${this.id}] Server log: ${line}`);
        continue;
      }

      // Only try to parse lines that look like JSON
      if (!line.startsWith("{")) {
        logger.debug(`[${this.id}] Skipping non-JSON output: ${line}`);
        continue;
      }

      try {
        const response = JSON.parse(line);
        if (response.id && this.pendingRequests.has(response.id)) {
          const resolve = this.pendingRequests.get(response.id)!;
          this.pendingRequests.delete(response.id);
          logger.debug(`[${this.id}] Received response for request ${response.id}`);
          resolve(response);
        } else if (response.id) {
          logger.debug(`[${this.id}] Received response for unknown request id: ${response.id}`);
        }
      } catch (error) {
        logger.warning(`[${this.id}] Failed to parse JSON response: ${line}`);
      }
    }
  }

  async invoke(
    options: vscode.LanguageModelToolInvocationOptions<ToolParameters>,
    token: vscode.CancellationToken
  ): Promise<vscode.LanguageModelToolResult> {
    try {
      const result = await this.executeTool(options.input, token);
      return new vscode.LanguageModelToolResult([new vscode.LanguageModelTextPart(result)]);
    } catch (error) {
      const errorMessage = error instanceof Error ? error.message : String(error);
      return new vscode.LanguageModelToolResult([
        new vscode.LanguageModelTextPart(`Error: ${errorMessage}`),
      ]);
    }
  }

  protected abstract executeTool(
    input: ToolParameters,
    token: vscode.CancellationToken
  ): Promise<string>;

  dispose(): void {
    if (this.serverProcess) {
      this.serverProcess.kill();
      this.serverProcess = null;
    }
  }
}

/**
 * Tool for executing Elixir code snippets
 */
export class ExecuteElixirTool extends ElixirTool {
  get id(): string {
    return "execute-elixir";
  }

  get title(): string {
    return "Execute Elixir Code";
  }

  get description(): string {
    return "Execute Elixir code snippets and return results";
  }

  protected async executeTool(
    input: ToolParameters,
    token: vscode.CancellationToken
  ): Promise<string> {
    const code = input.code as string;
    const timeout = (input.timeout_seconds as number) ?? (input.timeout as number) ?? 30;
    const workingDirectory = input.working_directory as string | undefined;

    if (!code) {
      throw new Error('Parameter "code" is required');
    }

    logger.debug(`[${this.id}] Executing code: ${code.substring(0, 50)}...`);

    // Initialize if needed
    const initResponse = (await this.sendRequest("initialize", {
      protocolVersion: "2024-11-05",
      capabilities: {},
      clientInfo: { name: "vscode-elixir-tools", version: "0.1.0" },
    })) as any;

    logger.debug(`[${this.id}] Initialize response: ${JSON.stringify(initResponse)}`);

    // Call the execute_elixir tool
    // Use timeout_seconds (not timeout) for the server parameter
    logger.debug(`[${this.id}] Calling tools/call with timeout_seconds: ${timeout}`);
    const args: Record<string, unknown> = { code, timeout_seconds: timeout };

    if (workingDirectory) {
      args.working_directory = workingDirectory;
    }

    const response = (await this.sendRequest("tools/call", {
      name: "execute_elixir",
      arguments: args,
    })) as any;

    logger.debug(`[${this.id}] Tool response: ${JSON.stringify(response)}`);

    if (response.error) {
      throw new Error(response.error.message || JSON.stringify(response.error));
    }

    if (response.result) {
      const result = response.result;
      if (result.success) {
        return result.stdout || "(no output)";
      } else {
        return `Error: ${result.stderr || "Unknown error"}`;
      }
    }

    return "No output";
  }
}

/**
 * Tool for running Mix tasks
 */
export class RunMixTaskTool extends ElixirTool {
  get id(): string {
    return "run-mix-task";
  }

  get title(): string {
    return "Run Mix Task";
  }

  get description(): string {
    return "Run Mix tasks and capture their output";
  }

  protected async executeTool(
    input: ToolParameters,
    token: vscode.CancellationToken
  ): Promise<string> {
    const task = input.task as string;
    const args = input.args as string[] | undefined;
    const timeout = (input.timeout_seconds as number) ?? (input.timeout as number) ?? 30;
    const workingDirectory = input.working_directory as string | undefined;

    if (!task) {
      throw new Error('Parameter "task" is required');
    }

    logger.debug(`[${this.id}] Running mix ${task}`);

    // Initialize if needed
    await this.sendRequest("initialize", {
      protocolVersion: "2024-11-05",
      capabilities: {},
      clientInfo: { name: "vscode-elixir-tools", version: "0.1.0" },
    });

    // Call the run_mix_task tool
    const toolArgs: Record<string, unknown> = {
      task,
      args,
      timeout_seconds: timeout,
    };

    if (workingDirectory) {
      toolArgs.working_directory = workingDirectory;
    }

    const response = (await this.sendRequest("tools/call", {
      name: "run_mix_task",
      arguments: toolArgs,
    })) as any;

    logger.debug(`[${this.id}] Tool response: ${JSON.stringify(response)}`);

    if (response.error) {
      throw new Error(response.error.message || JSON.stringify(response.error));
    }

    if (response.result) {
      const result = response.result;
      if (result.success) {
        return result.stdout || "(no output)";
      } else {
        return `Error: ${result.stderr || "Unknown error"}`;
      }
    }

    return "Task completed";
  }
}

/**
 * Factory function to create and register all tools
 */
export function createTools(extensionPath: string): ElixirTool[] {
  return [new ExecuteElixirTool(extensionPath), new RunMixTaskTool(extensionPath)];
}
