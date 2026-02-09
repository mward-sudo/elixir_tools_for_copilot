# Development Guide

## Setup

### Prerequisites

- Node.js 18+ and npm
- Elixir 1.14+
- VS Code 1.85.0+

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
3. **format-elixir-code**: Format code using project formatter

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

1. `npm run compile` - Build TypeScript
2. Press F5 to launch extension in debug environment
3. Open Copilot Chat (Ctrl/Cmd + Shift + I)
4. Tools should appear in the "@-mention" dropdown
5. Try using a tool in chat

#### Debugging

- View extension logs: Output panel -> "Elixir Tools" channel
- Set breakpoints in TypeScript source
- Use `logger.info()`, `logger.warn()`, `logger.error()` throughout code

#### Testing Server directly

```bash
# Test with direct JSON-RPC request
echo '{"jsonrpc":"2.0","method":"execute_elixir","params":{"code":"IO.puts(41 + 1)"},"id":1}' | ./bin/macos-arm64/mcp_server

# Expected response:
# {"result":{"stdout":"42\n"},"id":1}
```

## Cross-Platform Builds

Each platform needs its own compiled Elixir server binary. Currently, only macOS arm64 is provided.

### Building for Other Platforms

The Elixir server is compiled as a portable Escript executable. To build for other platforms, you need to compile on (or for) each target:

**Linux x64:**
```bash
cd mcp_server
mix escript.build
# Then copy to bin/linux-x64/mcp_server
```

**Windows x64:**
```bash
cd mcp_server
mix escript.build
# Then copy to bin/win32-x64/mcp_server.exe
```

Note: Escript binaries are platform-specific. You must compile on/for the target platform.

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

### Tools don't appear in Copilot Chat

- Ensure Copilot Chat 1.110.0+ is installed
- Check extension is enabled in VS Code
- Check output panel for errors
- Reload VS Code window (Cmd/Ctrl + R)

### Tools call but return no output

- Check Elixir server binary exists at detected path
- Test server directly with JSON-RPC request (see Testing section)
- Check logs in Output panel -> "Elixir Tools"

### Build errors

- Ensure Node 18+: `node --version`
- Ensure TypeScript installed: `npm install -g typescript`
- Clean and rebuild: `rm -rf out && npm run compile`

## References

- [VS Code Extension API](https://code.visualstudio.com/api)
- [Language Model Tool API](https://code.visualstudio.com/api/references/vscode-api#LanguageModelTool)
- [JSON-RPC 2.0 Specification](https://www.jsonrpc.org/specification)
- [Elixir Documentation](https://elixir-lang.org/docs.html)
- [Mix Tasks](https://hexdocs.pm/mix/Mix.html)
