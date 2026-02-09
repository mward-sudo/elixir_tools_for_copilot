import * as vscode from "vscode";
import * as cp from "child_process";
import { logger } from "./logger";
import { getPlatform } from "./platform";
import { createTools } from "./tools";

let tools: ReturnType<typeof createTools> = [];

export async function activate(context: vscode.ExtensionContext) {
  logger.info("Activating Elixir Tools extension...");
  logger.info(`Extension path: ${context.extensionPath}`);
  logger.info(`VS Code version: ${vscode.version}`);

  // Check if lm API is available
  if (!vscode.lm) {
    logger.error("❌ vscode.lm API not available - Language Model support requires newer VS Code");
    vscode.window.showErrorMessage(
      "Elixir Tools requires VS Code with Language Model API support. Please update VS Code."
    );
    return;
  }

  logger.info("✅ vscode.lm API is available");

  try {
    // Check if Elixir is installed
    await checkElixirInstalled();

    // Verify platform support
    try {
      getPlatform();
      logger.info("Platform detected successfully");
    } catch (error) {
      const errorMessage = error instanceof Error ? error.message : String(error);
      logger.error("Unsupported platform", error as Error);
      vscode.window.showErrorMessage(`Elixir Tools: ${errorMessage}`);
      return;
    }

    // Create and register tools
    logger.info("Creating and registering language model tools...");
    tools = createTools(context.extensionPath);

    for (const tool of tools) {
      try {
        const disposable = vscode.lm.registerTool(tool.id, tool);
        context.subscriptions.push(disposable);
        logger.info(`✅ Registered tool: ${tool.id}`);
      } catch (error) {
        const errorMessage = error instanceof Error ? error.message : String(error);
        logger.error(`Failed to register tool ${tool.id}:`, error as Error);
      }
    }

    logger.info(`✅ Registered ${tools.length} language model tools`);

    // Show output on activation for debugging
    logger.show();

    if (vscode.workspace.getConfiguration("elixir-tools").get("enableLogging")) {
      logger.info("Debug logging enabled via settings");
    }

    logger.info("Elixir Tools extension activated successfully");
  } catch (error) {
    const errorMessage = error instanceof Error ? error.message : String(error);
    logger.error("Failed to activate extension", error as Error);
    vscode.window.showErrorMessage(`Failed to activate Elixir Tools: ${errorMessage}`);
  }
}

export async function deactivate() {
  logger.info("Deactivating Elixir Tools extension...");
  // Dispose all tools
  for (const tool of tools) {
    tool.dispose();
  }
  logger.dispose();
}

/**
 * Check if Elixir is installed on the system
 */
async function checkElixirInstalled(): Promise<void> {
  return new Promise((resolve, reject) => {
    const config = vscode.workspace.getConfiguration("elixir-tools");
    const elixirPath = config.get<string>("elixirPath") || "elixir";

    cp.exec(`${elixirPath} --version`, (error) => {
      if (error) {
        const message = "Elixir is not installed or not in PATH. Please install Elixir >= 1.14";
        logger.warning(message);
        vscode.window.showWarningMessage(message);
        resolve(); // Don't reject, continue but warn
      } else {
        logger.info("Elixir installation verified");
        resolve();
      }
    });
  });
}
