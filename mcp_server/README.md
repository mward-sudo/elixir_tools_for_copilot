# MCP Server for Elixir Tools

An Elixir-based Model Context Protocol (MCP) server that provides Elixir development tools to AI assistants like GitHub Copilot Chat. This server implements the MCP specification for tool execution and resource access via JSON-RPC 2.0 over stdio.

## Overview

This MCP server enables AI assistants to:
- Execute arbitrary Elixir code
- Run Mix tasks (test, format, compile, etc.)
- List and read Elixir project files via the Resources protocol

The server is compiled as a standalone escript binary for easy deployment with the VS Code extension.

## Architecture

**Communication Protocol:**
- JSON-RPC 2.0 over stdio (standard input/output)
- Request/response based with async message handling
- Supervisor/GenServer architecture for reliability

**Key Modules:**
- [lib/mcp_server/cli.ex](lib/mcp_server/cli.ex) - Escript entry point
- [lib/mcp_server/application.ex](lib/mcp_server/application.ex) - OTP application and supervision tree
- [lib/mcp_server/server.ex](lib/mcp_server/server.ex) - Main GenServer handling requests
- [lib/mcp_server/protocol.ex](lib/mcp_server/protocol.ex) - JSON-RPC 2.0 protocol implementation
- [lib/mcp_server/stdio.ex](lib/mcp_server/stdio.ex) - Stdio communication handler
- [lib/mcp_server/tools.ex](lib/mcp_server/tools.ex) - Tool registry and dispatcher
- [lib/mcp_server/resources.ex](lib/mcp_server/resources.ex) - MCP Resources protocol implementation

## Implemented Tools

### 1. execute_elixir
Execute arbitrary Elixir code with timeout protection.

**Implementation:** [lib/mcp_server/tools/executor.ex](lib/mcp_server/tools/executor.ex)

**Parameters:**
- `code` (string, required) - Elixir code to execute
- `working_directory` (string, optional) - Execution context directory
- `timeout_seconds` (integer, optional) - Timeout in seconds (1-300, default 30)

**Returns:** `{stdout, stderr, exit_code}`

### 2. run_mix_task
Execute Mix tasks in an Elixir project.

**Implementation:** [lib/mcp_server/tools/mix_runner.ex](lib/mcp_server/tools/mix_runner.ex)

**Parameters:**
- `task` (string, required) - Mix task name (e.g., "test", "compile")
- `args` (list, optional) - Additional task arguments
- `working_directory` (string, optional) - Project directory (must contain mix.exs)
- `timeout_seconds` (integer, optional) - Timeout in seconds (1-300, default 30)

**Returns:** Task output (stdout/stderr)

### 3. format_elixir_code (Backend Only)
Format Elixir code using Code.format_string!/1.

**Implementation:** [lib/mcp_server/tools/formatter.ex](lib/mcp_server/tools/formatter.ex)

**Parameters:**
- `code` (string, required) - Elixir code to format

**Returns:** Formatted code string

> **Note:** This tool is implemented in the backend but not yet exposed via TypeScript wrapper in the VS Code extension.

## MCP Resources Protocol

The server implements the MCP Resources protocol for file system access:

**Implementation:** [lib/mcp_server/resources.ex](lib/mcp_server/resources.ex)

### resources/list
Lists all Elixir source files (`.ex`, `.exs`) in the project.

**Parameters:**
- `working_directory` (string, optional) - Project root to scan

**Returns:** Array of file URIs

### resources/read
Reads the contents of a specific file.

**Parameters:**
- `uri` (string, required) - File URI (e.g., "file:///path/to/file.ex")

**Returns:** File contents as string

## Building

Build the escript executable:

```bash
mix deps.get
mix escript.build
```

This creates an executable `mcp_server` file in the project root.

## Testing

Run the comprehensive test suite:

```bash
mix test
```

Tests cover:
- Protocol handling ([test/mcp_server/protocol_test.exs](test/mcp_server/protocol_test.exs))
- Server lifecycle ([test/mcp_server/server_test.exs](test/mcp_server/server_test.exs))
- Tool execution ([test/mcp_server/tools_test.exs](test/mcp_server/tools_test.exs))
- Resources API ([test/mcp_server/resources_test.exs](test/mcp_server/resources_test.exs))
- Each tool implementation (in [test/mcp_server/tools/](test/mcp_server/tools/))

## Manual Testing

Test the server directly via stdio:

```bash
# List available tools
echo '{"jsonrpc":"2.0","method":"tools/list","id":1}' | ./mcp_server

# Execute Elixir code
echo '{"jsonrpc":"2.0","method":"tools/call","params":{"name":"execute_elixir","arguments":{"code":"IO.puts(\"Hello\")"}},"id":2}' | ./mcp_server

# Run Mix task
echo '{"jsonrpc":"2.0","method":"tools/call","params":{"name":"run_mix_task","arguments":{"task":"help"}},"id":3}' | ./mcp_server

# List resources
echo '{"jsonrpc":"2.0","method":"resources/list","id":4}' | ./mcp_server
```

## Dependencies

- **jason** (~> 1.4) - JSON parsing and encoding

## Deployment

The compiled escript binary is platform-specific and should be built on the target platform. The binary is embedded in the VS Code extension at:

```
bin/
  macos-arm64/mcp_server
  macos-x64/mcp_server
  linux-x64/mcp_server
  linux-arm64/mcp_server
  win32-x64/mcp_server
```

## Protocol Reference

- [Model Context Protocol Specification](https://spec.modelcontextprotocol.io/)
- [JSON-RPC 2.0 Specification](https://www.jsonrpc.org/specification)

## License

MIT - See [../LICENSE](../LICENSE)

