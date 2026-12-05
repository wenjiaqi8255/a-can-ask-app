# MCP Tools - Belle iOS App

This project uses XcodeBuildMCP for all Xcode operations.

## Why MCP Tools Over Shell Commands?

### Benefits
- **Structured output parsing** - No regex needed for parsing xcodebuild output
- **Automatic error detection** - Better error reporting and diagnostics
- **Consistent interface** - Uniform API across all Xcode operations
- **Better integration** - Designed for Claude Code's planning system

### When NOT to Use MCP Tools
Raw `xcodebuild` commands should only be used when:
- MCP tools are unavailable
- Testing MCP tool behavior itself
- Quick one-off checks outside the build system

## Available Tools

### `mcp__xcodebuildmcp__build_sim_name_proj`
Build the project for simulator.

**Parameters**:
- `project_path` (string): Path to .xcodeproj file
- `scheme` (string): Scheme name to build
- `configuration` (string): Build configuration (Debug/Release)
- `for_testing` (boolean, optional): Build for testing

**Example**:
```
Call: mcp__xcodebuildmcp__build_sim_name_proj
  project_path: "belle.xcodeproj"
  scheme: "belle"
  configuration: "Debug"
```

### `mcp__xcodebuildmcp__test_sim_name_proj`
Run tests on simulator.

**Parameters**:
- `project_path` (string): Path to .xcodeproj file
- `scheme` (string): Scheme name to test
- `destination` (string): Simulator device name (e.g., "iPhone 16")
- `only_testing` (string, optional): Specific test to run (format: "TestSuite/TestCase")
- `only_testing_exceptions` (string, optional): Tests to skip

**Examples**:

Run all tests:
```
Call: mcp__xcodebuildmcp__test_sim_name_proj
  project_path: "belle.xcodeproj"
  scheme: "belle"
  destination: "iPhone 16"
```

Run specific test class:
```
Call: mcp__xcodebuildmcp__test_sim_name_proj
  project_path: "belle.xcodeproj"
  scheme: "belle"
  destination: "iPhone 16"
  only_testing: "belleTests/Body3DModelLoaderTests"
```

Run specific test method:
```
Call: mcp__xcodebuildmcp__test_sim_name_proj
  project_path: "belle.xcodeproj"
  scheme: "belle"
  destination: "iPhone 16"
  only_testing: "belleTests/Body3DModelLoaderTests/testModelInitialization"
```

### `mcp__xcodebuildmcp__capture_logs`
Capture build and test logs.

**Parameters**:
- `project_path` (string): Path to .xcodeproj file

**Example**:
```
Call: mcp__xcodebuildmcp__capture_logs
  project_path: "belle.xcodeproj"
```

## Common Workflows

### Build and Test Workflow
1. Clean build (optional): `xcodebuild -project belle.xcodeproj -scheme belle clean`
2. Build for testing: `mcp__xcodebuildmcp__build_sim_name_proj` with `for_testing: true`
3. Run tests: `mcp__xcodebuildmcp__test_sim_name_proj`
4. Capture logs if needed: `mcp__xcodebuildmcp__capture_logs`

### Quick Development Cycle
1. Make code changes
2. Build: `mcp__xcodebuildmcp__build_sim_name_proj`
3. If build fails, review error output
4. If build succeeds, run specific test: `mcp__xcodebuildmcp__test_sim_name_proj` with `only_testing`

### Debugging Test Failures
1. Run failed test with `mcp__xcodebuildmcp__test_sim_name_proj`
2. Capture logs: `mcp__xcodebuildmcp__capture_logs`
3. Review logs for detailed error messages
4. Fix issue and repeat

## Shell Command Equivalents

For reference, here are the shell commands that MCP tools replace:

### Build
```bash
# MCP tool (recommended)
mcp__xcodebuildmcp__build_sim_name_proj

# Shell equivalent (use only when MCP unavailable)
xcodebuild -project belle.xcodeproj -scheme belle -configuration Debug build
```

### Test
```bash
# MCP tool (recommended)
mcp__xcodebuildmcp__test_sim_name_proj

# Shell equivalent (use only when MCP unavailable)
xcodebuild test -project belle.xcodeproj -scheme belle \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

### Clean
```bash
# No MCP tool equivalent
xcodebuild -project belle.xcodeproj -scheme belle clean
```

## Error Handling

MCP tools provide structured error output:

```
Error: Build failed
  - Scheme: belle
  - Configuration: Debug
  - Error count: 3
  - Errors:
      1. /path/to/file.swift:123:15: cannot find 'SomeType' in scope
      2. /path/to/file.swift:456:10: value of type 'String' has no member 'foo'
      3. /path/to/file.swift:789:5: cannot convert value of type 'Int' to expected type 'String'
```

This is much easier to parse than raw xcodebuild output.

## Best Practices

1. **ALWAYS use MCP tools** for build and test operations
2. **Use specific test targeting** when debugging: `only_testing` parameter
3. **Capture logs** after failures for detailed analysis
4. **Clean build** only when needed (saves time)
5. **Check tool availability** before starting work
