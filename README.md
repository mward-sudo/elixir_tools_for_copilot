# Elixir Tools for Copilot Chat

A VS Code extension that integrates Elixir development tools directly into GitHub Copilot Chat. Execute Elixir code, run Mix tasks, and format code through natural conversation.

## Features

- **Execute Elixir Code**: Run arbitrary Elixir expressions and get immediate results
- **Mix Task Runner**: Execute Mix tasks like `test`, `format`, `compile`, etc. in your project
- **Code Formatting**: Format Elixir code according to your project's `.formatter.exs`
- **Timeout Control**: Configurable execution timeouts (default 30s, up to 300s)
- **Direct Integration**: Appears as tools in Copilot Chat - just ask for Elixir help

## Requirements

- **VS Code**: version 1.85.0 or later
- **GitHub Copilot Chat**: 1.110.0 or later (with proposed API support)
- **Elixir**: 1.14+ installed on your machine (to execute Elixir code and Mix tasks)

## Installation

1. Open VS Code Extensions (Cmd/Ctrl + Shift + X)
2. Search for "Elixir Tools for Copilot Chat"
3. Click Install

The extension will automatically:
- Detect your platform (macOS/Linux/Windows)
- Use the embedded Elixir MCP server binary
- Register tools with Copilot Chat
- Make tools available immediately in chat

## Configuration

Open VS Code settings and search for "elixir-mcp":

- **Enable Logging**: Toggle debug logging of tool communication
- **Elixir Path**: Custom path to the Elixir binary (auto-detected if not set)

## Usage

Once installed, you can use the Elixir tools in Copilot Chat:

```
You: Can you help me test my Elixir code?
Copilot: I can help! Let me first run your tests...
[Copilot uses the "run-mix-task" tool to run "mix test"]
```

### Available Tools

#### execute-elixir
Execute arbitrary Elixir code with optional timeout and working directory:

**Parameters:**
- `code` (required): Elixir code to execute
- `working_directory` (optional): Directory context for the execution
- `timeout_seconds` (optional): Execution timeout in seconds (1-300, default 30)

**Example:** `IO.puts("Hello from Elixir!")`

#### run-mix-task
Execute Mix tasks in your Elixir project:

**Parameters:**
- `task` (required): Mix task name (e.g., "test", "format", "compile")
- `args` (optional): Additional task arguments as array of strings
- `working_directory` (optional): Path to your Elixir project
- `timeout_seconds` (optional): Execution timeout in seconds (1-300, default 30)

**Example:** Run tests with `task: "test"`

#### format-elixir-code
Format Elixir code using your project's formatter rules:

**Parameters:**
- `code` (required): Elixir code to format
- `dot_formatter_path` (optional): Path to `.formatter.exs` (auto-detected if not specified)

**Example:** Format a code snippet from your project

## Security Considerations

⚠️ **Important**: The tools execute code with your user's permissions:

- Can read/write files in your workspace
- Can execute system commands via Elixir
- Has access to your environment variables
- Should only be used with trusted AI agents

**Best Practices:**
- Review code suggestions before approving execution
- Use project-specific working directories when applicable
- For untrusted code, inspect before asking Copilot to execute it
- Set appropriate timeout limits for long-running operations

## Troubleshooting

### Tools don't appear in Copilot Chat

- Ensure you have Copilot Chat 1.110.0 or later
- Reload VS Code window (Cmd/Ctrl + R)
- Check the extension is listed as enabled in Extensions panel

### "Elixir is not installed" error

Install Elixir from [elixir-lang.org/install.html](https://elixir-lang.org/install.html)

Verify installation:
```bash
elixir --version
mix --version
```

### Execution timeout errors

Increase the `timeout_seconds` parameter for long-running tasks:
- Default: 30 seconds
- Maximum: 300 seconds (5 minutes)

Request Copilot to use a longer timeout: "Please run the tests with a 120 second timeout"

### "Unsupported platform" error

The extension currently supports:
- macOS (Apple Silicon and Intel)
- Linux (x64 and ARM64)
- Windows (x64)

## Development

### Building from Source

```bash
npm install
npm run compile
npm run build
```

### Project Structure

- `src/` - VS Code extension code (TypeScript)
  - `extension.ts` - Extension entry point and tool registration
  - `tools.ts` - Tool implementations for Copilot Chat
  - `logger.ts` - Logging utilities
  - `platform.ts` - Platform detection
- `mcp_server/` - Elixir MCP server (Escript)
- `bin/` - Pre-compiled server binaries for each platform

## License

MIT

## Contributing

Contributions are welcome! See [DEVELOPMENT.md](DEVELOPMENT.md) for setup instructions.
