# Contributing

Thank you for your interest in contributing to Elixir Tools for Copilot Chat! Here's how you can help:

## Getting Started

1. **Fork** the repository on GitHub
2. **Clone** your fork: `git clone https://github.com/your-username/elixir-tools-copilot.git`
3. **Create a branch**: `git checkout -b feature/my-feature`

## Development Setup

See [DEVELOPMENT.md](DEVELOPMENT.md) for full setup instructions.

Quick start:
```bash
npm install
npm run compile
```

## Types of Contributions

### Bug Reports

Found a bug? Open an issue with:
- Clear title describing the problem
- Steps to reproduce
- Expected vs. actual behavior
- Your environment (macOS/Linux/Windows, VS Code version, Copilot Chat version)
- Relevant logs from Output panel

### Feature Requests

Want a new tool or feature? Open an issue with:
- Clear description of what you want
- Example use case
- Why it would be useful

### Code Changes

Contributing code?

1. **Keep it focused**: One feature or fix per PR
2. **Follow conventions**: Use existing code style
3. **Test thoroughly**: Verify manually in VS Code before submitting
4. **Update docs**: Update README.md or DEVELOPMENT.md if needed
5. **Write clear commits**: Use descriptive commit messages

### Documentation

Documentation improvements are always welcome:
- README.md clarifications
- Better examples
- Troubleshooting additions
- Code comments for complex logic

## Pull Request Process

1. **Push** your branch to your fork
2. **Create a PR** on GitHub with:
   - Clear title and description
   - Reference any related issues
   - Description of changes made
3. **Respond to feedback** - maintainers may ask for changes
4. **Get approval** from at least one maintainer
5. **Merge** when approved

## Code Guidelines

### TypeScript / JavaScript

- Use 2-space indentation
- Use strict TypeScript (`strict: true` in tsconfig.json)
- Use descriptive variable names
- Add comments for complex logic
- Use async/await, not callbacks

### Elixir

- Follow [Elixir style guide](https://hexdocs.pm/elixir/syntax-reference.html)
- Use 2-space indentation
- Add moduledocs and function docs
- Pattern matching over conditionals
- Use pipe operator naturally

## Testing

Before submitting a PR:

1. **Compile**: `npm run compile` - should succeed with no errors
2. **Manual test**: Press F5 to test in debug VS Code window
3. **Test all tools**: Try each of the three tools in Copilot Chat
4. **Check logs**: Verify no errors in Output panel

## Commit Message Guidelines

Use clear, concise commit messages:

```
Add rate limiting to tool execution

- Limit concurrent requests to 5 per tool
- Queue additional requests with fair ordering
- Add configurable limit in settings

Fixes #42
```

Format:
- First line: short summary (50 chars max)
- Blank line
- Detailed explanation if needed
- Reference issues: `Fixes #123` or `Relates to #456`

## Questions?

Open a [Discussion](https://github.com/mward-dev/elixir-tools-copilot/discussions) on GitHub - questions are contributions too!

## Code of Conduct

Please be respectful and constructive. We welcome diverse perspectives and backgrounds.

---

**Thank you for contributing!**
