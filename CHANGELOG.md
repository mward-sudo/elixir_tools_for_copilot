# Changelog

All notable changes to Elixir Tools for Copilot Chat will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2025-02-09

### Added

- Initial release of Elixir Tools for Copilot Chat
- **Tools**:
  - `execute_elixir`: Execute arbitrary Elixir code snippets
  - `run_mix_task`: Run Mix tasks (test, format, compile, etc.)
  - `format_elixir_code`: Format Elixir code using standard formatter
- **Features**:
  - Tool registration in Copilot Chat
  - Configurable execution timeouts (default 30s, max 300s)
  - Debug logging for troubleshooting
  - Platform detection for automatic binary selection
  - Status bar indicator for tool status
- **Platforms**: macOS (x64/ARM), Linux (x64/ARM), Windows x64

### Security

- Executes code with user's permissions
- Timeout protection for runaway processes
- Clear security warnings in documentation

## Planned Features

### [0.2.0] - Upcoming

- Persistent IEx session for multi-step workflows
- Enhanced error parsing and reporting
- Code evaluation with proper context preservation
- Module/function discovery and documentation
- Project dependency parsing
- Custom test runners

### Future

- Web-based REPL for interactive development
- Integration with Phoenix LiveView development
- Debugging support
- Performance profiling tools
- Multi-file project analysis
