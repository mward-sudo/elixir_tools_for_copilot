# Development Guide

## Setup

### Prerequisites

- Node.js 18+ and npm
- Elixir 1.14+ (for building and testing the server)
- VS Code 1.85.0+
- GitHub Copilot Chat 1.110.0+ (with `mcpToolDefinitions` proposed API)

### Install Dependencies

```bash
npm install
```

### Build the Project

Compile TypeScript and package for distribution:

```bash
npm run compile    # Build TypeScript to JavaScript
npm run build      # Package as VS Code extension (.vsix)
```

## Project Structure

```
elixir_mcp/
  src/
    extension.ts      # Extension entry point, tool registration
    tools.ts          # Tool implementations for Copilot Chat
    logger.ts         # Logging utilities
    platform.ts       # Platform detection (macOS/Linux/Windows)
  mcp_server/          # Elixir MCP server source (Escript)
    lib/
      executor.ex      # Elixir code execution
      mix_runner.ex    # Mix task execution
      formatter.ex     # Code formatting
      ...
    mix.exs
    mix.lock
  bin/                 # Pre-compiled server binaries
    macos-arm64/
    macos-x64/
    linux-x64/
    linux-arm64/
    win32-x64/
  package.json         # Extension manifest
  tsconfig.json        # TypeScript config
```

## Architecture

### Tool Registration

The extension registers three tools directly with VS Code's language model API:

```typescript
vscode.lm.registerTool("tool-id", toolInstance)
```

Each tool implements `vscode.LanguageModelTool<Parameters>` interface.

### Tool-Server Communication

```
VS Code
  ->
Tool (TypeScript)
  -> stdin/stdout JSON-RPC
Elixir tool server
  ->
Elixir Runtime / Mix
```

Each tool manages its own server process lifecycle:
1. Spawn the Elixir server process on first use
2. Send JSON-RPC request over stdio
3. Parse response and return to Copilot Chat
4. Keep process alive for subsequent requests

### Tools Provided

1. **execute-elixir**: Run arbitrary Elixir code
2. **run-mix-task**: Execute Mix tasks (test, compile, format, etc.)

**Note:** The `format-elixir-code` tool is implemented in the Elixir backend but not yet registered in the TypeScript extension. See the [Elixir server README](mcp_server/README.md) for backend-only features.

## Making Changes

### Adding a New Tool

1. Create a new class in `src/tools.ts` extending `ElixirTool`
2. Implement required methods: `id`, `title`, `description`, and `executeTool()`
3. Register in `src/extension.ts` in the `createTools()` function
4. Add JSON-RPC method to Elixir server (`mcp_server/lib/`)
5. Test in Copilot Chat

### Modifying the Elixir Server

The server is an Escript executable that handles JSON-RPC requests:

```bash
cd mcp_server
mix escript.build
```

This creates `/mcp_server/mcp_server`. Copy to appropriate `bin/` folder:

```bash
cp mcp_server/mcp_server bin/macos-arm64/
cp mcp_server/mcp_server bin/macos-x64/
# etc. for other platforms
```

### Testing

#### Manual Testing in VS Code

1. Build the extension: `npm run compile`
2. Press F5 to launch Extension Development Host
3. Open Copilot Chat (Ctrl/Cmd + Shift + I)
4. Try using tools in natural conversation:
   - "Run my Elixir tests"
   - "Execute this Elixir code: IO.puts('Hello')"
   - "What's the output of mix help?"

#### Testing the Elixir Server

The Elixir server has comprehensive test coverage:

```bash
cd mcp_server
mix test
```

Test files:
- [test/mcp_server/protocol_test.exs](mcp_server/test/mcp_server/protocol_test.exs) - JSON-RPC protocol
- [test/mcp_server/server_test.exs](mcp_server/test/mcp_server/server_test.exs) - Server lifecycle
- [test/mcp_server/tools_test.exs](mcp_server/test/mcp_server/tools_test.exs) - Tool registry
- [test/mcp_server/resources_test.exs](mcp_server/test/mcp_server/resources_test.exs) - Resources API
- [test/mcp_server/tools/](mcp_server/test/mcp_server/tools/) - Individual tool tests

#### Debugging

**Extension Side (TypeScript):**
- Set breakpoints in VS Code source files
- Press F5 to launch with debugger attached
- View extension logs: Output panel → "Elixir Tools" channel
- Enable debug logging: Settings → `elixir-tools.enableLogging: true`

**Server Side (Elixir):**
The server communicates via stdio, which can be captured for debugging:

```bash
# Run server and log all stdio communication
./bin/macos-arm64/mcp_server 2>server_errors.log

# Send test request and see response
echo '{"jsonrpc":"2.0","method":"tools/list","id":1}' | \
  ./bin/macos-arm64/mcp_server | jq .
```

**Debugging Protocol Communication:**

1. Enable logging in VS Code settings
2. Check Output panel for JSON-RPC messages sent to server
3. Look for request/response pairs to identify failures
4. Common issues:
   - Malformed JSON requests
   - Missing required parameters
   - Server process crashes (check stderr)
   - Timeout errors (long-running operations)

**Testing Individual Tools:**

Test tools directly without the VS Code extension:

```bash
# Execute Elixir code
echo '{
  "jsonrpc": "2.0",
  "method": "tools/call",
  "params": {
    "name": "execute_elixir",
    "arguments": {
      "code": "IO.puts(1 + 1)"
    }
  },
  "id": 1
}' | ./bin/macos-arm64/mcp_server | jq .

# Run Mix task
echo '{
  "jsonrpc": "2.0",
  "method": "tools/call",
  "params": {
    "name": "run_mix_task",
    "arguments": {
      "task": "help"
    }
  },
  "id": 2
}' | ./bin/macos-arm64/mcp_server | jq .
```

#### Testing Server directly

```bash
# Test with direct JSON-RPC request
echo '{"jsonrpc":"2.0","method":"execute_elixir","params":{"code":"IO.puts(41 + 1)"},"id":1}' | ./bin/macos-arm64/mcp_server

# Expected response:
# {"result":{"stdout":"42\n"},"id":1}
```

## Cross-Platform Builds

**Current Status:** Only macOS ARM64 has a pre-compiled binary in [bin/macos-arm64/](bin/macos-arm64/).

Each platform needs its own compiled Elixir server binary. Escript binaries are platform-specific due to ERTS (Erlang Runtime System) differences.

### Building for Other Platforms

The Elixir server is compiled as a portable Escript executable. To build for each target platform:

**macOS ARM64 (Apple Silicon):**
```bash
cd mcp_server
mix deps.get
mix escript.build
cp mcp_server ../bin/macos-arm64/mcp_server
chmod +x ../bin/macos-arm64/mcp_server
```

**macOS x64 (Intel):**
```bash
# Must be run on Intel Mac or use cross-compilation
cd mcp_server
mix deps.get
mix escript.build
cp mcp_server ../bin/macos-x64/mcp_server
chmod +x ../bin/macos-x64/mcp_server
```

**Linux x64:**
```bash
# Must be run on Linux x64 or in Docker container
cd mcp_server
mix deps.get
mix escript.build
cp mcp_server ../bin/linux-x64/mcp_server
chmod +x ../bin/linux-x64/mcp_server
```

**Linux ARM64:**
```bash
# Must be run on ARM64 Linux (e.g., Raspberry Pi, AWS Graviton)
cd mcp_server
mix deps.get
mix escript.build
cp mcp_server ../bin/linux-arm64/mcp_server
chmod +x ../bin/linux-arm64/mcp_server
```

**Windows x64:**
```bash
# Must be run on Windows with Elixir installed
cd mcp_server
mix deps.get
mix escript.build
copy mcp_server ..\bin\win32-x64\mcp_server.exe
```

**Using Docker for Cross-Platform Builds:**

```bash
# Example: Build for Linux x64 using Docker
docker run --rm -v "$PWD/mcp_server:/app" -w /app elixir:1.14 sh -c "
  mix local.hex --force && 
  mix local.rebar --force && 
  mix deps.get && 
  mix escript.build
"
cp mcp_server/mcp_server bin/linux-x64/mcp_server
```

**Testing Platform Binaries:**

Each binary should respond to JSON-RPC requests:

```bash
# Test macOS ARM64 binary
echo '{"jsonrpc":"2.0","method":"tools/list","id":1}' | ./bin/macos-arm64/mcp_server

# Test Linux x64 binary
echo '{"jsonrpc":"2.0","method":"tools/list","id":1}' | ./bin/linux-x64/mcp_server

# Expected output: JSON response with available tools
```

## Code Quality

### Linting

```bash
npm run lint
```

### Formatting

```bash
npm run format
```

## Release Process

1. Update version in `package.json`
2. Update `CHANGELOG.md`
3. Run `npm run compile` to verify build
4. Create git tag: `git tag v1.0.0`
5. Push tag: `git push origin v1.0.0`
6. Package for marketplace:
   ```bash
   vsce package --out elixir-tools.vsix
   ```
7. Publish to VS Code Marketplace:
   ```bash
   vsce publish
   ```

## Troubleshooting Development

### Extension doesn't activate

- Check VS Code version (must be 1.85.0+)
- Check Copilot Chat version (must be 1.110.0+)
- Look for activation errors in Output panel → "Elixir Tools"
- Verify package.json has correct `activationEvents`

### Tools don't appear in Copilot Chat

- Verify `mcpToolDefinitions` proposed API is available
- Check for registration errors in Output panel
- Ensure tool classes are properly exported from tools.ts
- Verify tools are added to `createTools()` in extension.ts

### Server process won't start

- Verify Elixir is installed: `elixir --version`
- Check binary exists and has correct permissions:
  ```bash
  ls -la bin/macos-arm64/mcp_server
  chmod +x bin/macos-arm64/mcp_server
  ```
- Test server directly:
  ```bash
  echo '{"jsonrpc":"2.0","method":"tools/list","id":1}' | \
    ./bin/macos-arm64/mcp_server
  ```
- Check for ERTS version mismatches (rebuild server if needed)

### Elixir tests fail

- Ensure dependencies are installed:
  ```bash
  cd mcp_server
  mix deps.get
  ```
- Clean build artifacts:
  ```bash
  mix clean
  mix compile
  ```
- Run specific test file:
  ```bash
  mix test test/mcp_server/tools_test.exs
  ```

## References

- [VS Code Extension API](https://code.visualstudio.com/api)
- [Language Model Tool API](https://code.visualstudio.com/api/references/vscode-api#LanguageModelTool)
- [JSON-RPC 2.0 Specification](https://www.jsonrpc.org/specification)
- [Elixir Documentation](https://elixir-lang.org/docs.html)
- [Mix Tasks](https://hexdocs.pm/mix/Mix.html)
