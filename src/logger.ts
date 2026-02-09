import * as vscode from "vscode";

export class Logger {
  private outputChannel: vscode.OutputChannel;

  constructor() {
    this.outputChannel = vscode.window.createOutputChannel("Elixir Tools");
  }

  info(message: string): void {
    this.log(`[INFO] ${message}`);
  }

  error(message: string, error?: Error): void {
    const errorMessage = error ? `${message}: ${error.message}` : message;
    this.log(`[ERROR] ${errorMessage}`);
    if (error?.stack) {
      this.log(error.stack);
    }
  }

  debug(message: string): void {
    const config = vscode.workspace.getConfiguration("elixir-tools");
    if (config.get("enableLogging")) {
      this.log(`[DEBUG] ${message}`);
    }
  }

  warning(message: string): void {
    this.log(`[WARN] ${message}`);
  }

  private log(message: string): void {
    const timestamp = new Date().toISOString();
    this.outputChannel.appendLine(`${timestamp} ${message}`);
  }

  show(): void {
    this.outputChannel.show();
  }

  dispose(): void {
    this.outputChannel.dispose();
  }
}

export const logger = new Logger();
