# Elixir Tools for Copilot Chat

A VS Code extension that integrates Elixir development tools directly into GitHub Copilot Chat. Execute Elixir code, run Mix tasks, and format code through natural conversation.

## Features

- **Execute Elixir Code**: Run arbitrary Elixir expressions and get immediate results
- **Mix Task Runner**: Execute Mix tasks like `test`, `format`, `compile`, etc. in your project
- **Timeout Control**: Configurable execution timeouts (default 30s, up to 300s)
- **Direct Integration**: Appears as tools in Copilot Chat - just ask for Elixir help
- **Resources API**: Backend support for listing and reading Elixir project files

## Requirements

- **VS Code**: version 1.85.0 or later
- **GitHub Copilot Chat**: 1.110.0 or later (with proposed API support)
- **Elixir**: 1.14+ installed on your machine (to execute Elixir code and Mix tasks)

## Installation

> **Note**: This extension is currently in development and not yet published to the VS Code Marketplace.

For now, install from source:
```bash
git clone https://github.com/mward-sudo/elixir_tools_for_copilot.git
cd elixir_tools_for_copilot
npm install
npm run compile
npm run build
```

Then install the generated `.vsix` file in VS Code.

The extension will automatically:
- Detect your platform (currently macOS ARM64 only)
- Use the embedded Elixir MCP server binary
- Register tools with Copilot Chat
- Make tools available immediately in chat

## How It Works

This extension uses the Model Context Protocol (MCP) to integrate Elixir tools with GitHub Copilot Chat:

```
GitHub Copilot Chat (VS Code)
        ↓
Extension (TypeScript)
   - Registers tools with VS Code Language Model API
   - Manages server lifecycle
        ↓ (JSON-RPC 2.0 over stdio)
Elixir MCP Server (Escript binary)
   - Processes tool requests
   - Executes Elixir code and Mix tasks
   - Returns results as JSON
        ↓
Elixir Runtime / Mix
```

**Key Components:**
- [src/extension.ts](src/extension.ts) - Extension activation and tool registration
- [src/tools.ts](src/tools.ts) - Tool implementations that communicate with server
- [mcp_server/lib/mcp_server/server.ex](mcp_server/lib/mcp_server/server.ex) - MCP server GenServer
- [mcp_server/lib/mcp_server/protocol.ex](mcp_server/lib/mcp_server/protocol.ex) - JSON-RPC 2.0 protocol handler

The Elixir server is compiled as a portable escript binary and embedded in the extension for zero-configuration deployment.

## Configuration

Open VS Code settings and search for "elixir-tools":

- **elixir-tools.enableLogging** (boolean, default: `false`): Enable debug logging of tool communication to the Output panel. Useful for troubleshooting.
- **elixir-tools.elixirPath** (string, optional): Custom path to the Elixir binary. Auto-detected from PATH if not set.

## Usage

Once installed, you can use the Elixir tools in Copilot Chat. The tools are invoked automatically when Copilot determines they would be helpful.

> **Note**: These tools require the `mcpToolDefinitions` proposed API in GitHub Copilot Chat 1.110.0+

### Example Conversations

**Running Tests:**
```
You: Can you run my Elixir tests?
Copilot: I'll run the tests for you.
[Uses run-mix-task with task="test"]
Copilot: Your tests passed! Here are the results...
```

**Executing Code:**
```
You: What's 42 factorial in Elixir?
Copilot: Let me calculate that for you.
[Uses execute-elixir with code="Enum.reduce(1..42, 1, &*/2)"]
Copilot: The result is 1405006117752879898543142606244511569936384000000000
```

**Mix Tasks with Arguments:**
```
You: Can you run mix format on my code?
Copilot: I'll format your Elixir code.
[Uses run-mix-task with task="format", args=[]]
Copilot: Your code has been formatted successfully.
```

**Long-running Tasks:**
```
You: Run the integration tests with a 2 minute timeout
Copilot: I'll run the integration tests with an extended timeout.
[Uses run-mix-task with task="test", args=["test/integration"], timeout_seconds=120]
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

### Resources API (Backend Only)

The Elixir MCP server also implements the MCP Resources protocol, which allows listing and reading Elixir source files:

- **resources/list**: Lists all `.ex` and `.exs` files in the project
- **resources/read**: Reads the contents of a specific file by URI

Implementation:
- [mcp_server/lib/mcp_server/resources.ex](mcp_server/lib/mcp_server/resources.ex)
- Fully tested in [mcp_server/test/mcp_server/resources_test.exs](mcp_server/test/mcp_server/resources_test.exs)

> **Note**: The Resources API is currently only implemented in the Elixir backend. TypeScript tool wrappers for Copilot Chat integration are planned for a future release.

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

1. **Check Copilot Chat version**: Ensure you have version 1.110.0 or later
   - Go to Extensions panel
   - Search for "GitHub Copilot Chat"
   - Check version number

2. **Verify proposed API is enabled**: The extension requires the `mcpToolDefinitions` proposed API
   - This should be automatically enabled in compatible Copilot Chat versions

3. **Check extension is activated**:
   - Open the Output panel (View → Output)
   - Select "Elixir Tools" from the dropdown
   - Look for "Elixir Tools extension activated" message

4. **Reload VS Code window**: Press Cmd/Ctrl + Shift + P, then type "Reload Window"

5. **Enable debug logging**:
   - Open Settings (Cmd/Ctrl + ,)
   - Search for "elixir-tools.enableLogging"
   - Enable it and check Output panel for detailed logs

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

Ask Copilot to use a longer timeout: "Please run the tests with a 120 second timeout"

### Mix task failures

**Problem**: Task fails or returns unexpected errors

**Solutions**:
1. Verify the Mix project is properly set up:
   ```bash
   cd your-project
   mix deps.get
   mix compile
   ```

2. Check the `working_directory` is set correctly
   - The tool should run from your project root
   - Directory must contain `mix.exs`

3. Test the task manually in terminal:
   ```bash
   mix test  # Or whatever task is failing
   ```

### Server process issues

**Problem**: "Failed to start Elixir server" or communication timeouts

**Solutions**:
1. Verify Elixir is installed:
   ```bash
   elixir --version  # Should show 1.14.0 or later
   ```

2. Check binary permissions (macOS/Linux):
   ```bash
   chmod +x bin/macos-arm64/mcp_server
   ```

3. Test the server directly:
   ```bash
   echo '{"jsonrpc":"2.0","method":"tools/list","id":1}' | ./bin/macos-arm64/mcp_server
   ```
   Should return JSON with available tools

4. Check for port conflicts or hung processes:
   ```bash
   ps aux | grep mcp_server
   ```

### "Unsupported platform" error

**Current Status:** Only macOS ARM64 (Apple Silicon) is currently supported with a pre-compiled binary.

Planned platform support:
- macOS Intel (x64)
- Linux (x64 and ARM64)
- Windows (x64)

To use on other platforms, you'll need to build the Elixir server binary yourself. See [DEVELOPMENT.md](DEVELOPMENT.md) for instructions.

## Development

See [DEVELOPMENT.md](DEVELOPMENT.md) for full development setup and architecture documentation.

## License

MIT

## Contributing

Contributions are welcome! See [DEVELOPMENT.md](DEVELOPMENT.md) for setup instructions.
