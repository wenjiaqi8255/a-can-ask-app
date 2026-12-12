# CLAUDE.md

Belle - iOS health tracking app with 3D body visualization, CloudKit sync, and Apple ID auth.

> 跨项目协作：设计规范源、截图库与测试登记统一在 `~/Downloads/visual-master/`（入口 `AGENTS.md`；本项目规范 `design/belle.md` 待补，截图标准 `screenshots/SPEC.md`）。

## Quick Start

### Build (MCP Tools - Recommended)
```
mcp__xcodebuildmcp__build_sim_name_proj
  project_path: "belle.xcodeproj"
  scheme: "belle"
  configuration: "Debug"
```

### Test (MCP Tools - Recommended)
```
mcp__xcodebuildmcp__test_sim_name_proj
  project_path: "belle.xcodeproj"
  scheme: "belle"
  destination: "iPhone 16"
```

**⚠️ Always prefer MCP tools over shell commands.** See [docs/MCP_TOOLS.md](docs/MCP_TOOLS.md) for details.

## Essential Rules

Follow rules in:
- **`~/.claude/rules/common/`** - Global development workflow
  - Immutability: NEVER mutate, ALWAYS create new objects
  - File org: 200-400 lines typical, 800 max
  - Error handling: Explicit at every level
  - Testing: 80% coverage, TDD approach
- **`~/.claude/rules/swift/`** - Swift-specific patterns
  - MainActor isolation for UI/SceneKit
  - Proper async/await patterns
  - No bypassing error handling

## Most Common Pitfalls

❌ **Retry logic before validation** → Check preconditions BEFORE retry loops
❌ **MainActor not marked** → SceneKit/UI classes MUST be `@MainActor`
❌ **Test async timing** → Add `Task.sleep()` for state propagation (50-100ms)
❌ **Clear error state** → Set `errorMessage = nil` before recovery attempts

**See complete list**: [docs/PITFALLS.md](docs/PITFALLS.md)

## Architecture Overview

```
Views (SwiftUI)
  ↓
ViewModels (@MainActor)
  ↓
Services (Protocol-based)
  ↓
Data (CloudKit, Keychain)
```

**Key patterns**:
- Protocol-oriented design (testability)
- Repository pattern (CloudKit abstraction)
- Mock services for DEBUG builds
- Singleton `SyncManager.shared`

**See detailed architecture**: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)

## Common Tasks

### Add Symptom Entry
1. User selects body part → `BodyPartDetector` handles tap
2. `PainLevelSelectorView` presented
3. `AppViewModel.submitSymptomEntry()` called
4. LLM analysis via `EdgeFunctionService`
5. CloudKit save via `CloudKitService`
6. UI updates, pattern analysis in background

### Modify CloudKit Schema
1. Update model properties
2. Update `toCKRecord()` method
3. Update `fromCKRecord()` method
4. Add Codable `CodingKeys` if needed
5. Update CloudKit dashboard
6. Test migration path

### Create ViewModel
1. Mark class `@MainActor`
2. Conform to `ObservableObject`
3. Add `@Published` properties
4. Accept service protocols in `init()` (DI)
5. Use `Task { await ... }` for async calls
6. Publish errors to `errorMessage`

## Important Files

- **belle/belleApp.swift** - Entry point, auth flow, tabs
- **belle/ViewModels/AppViewModel.swift** - Main coordinator
- **belle/Services/CloudKitRepository.swift** - CloudKit operations
- **belle/Services/SyncManager.swift** - Offline queue, background sync
- **belle/Services/Security/KeychainService.swift** - Secure storage
- **belle/Models/** - Domain models with CloudKit serialization

## Project Specs

- **Target SDK**: iOS 17.0+
- **Language**: Swift 5.9+
- **Interface**: SwiftUI
- **Bundle ID**: com.wenjiaqi.belle
- **CloudKit Container**: iCloud.com.wenjiaqi.belle

## Further Reading

- [docs/PITFALLS.md](docs/PITFALLS.md) - Complete list of known pitfalls
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) - Detailed architecture guide
- [docs/MCP_TOOLS.md](docs/MCP_TOOLS.md) - MCP tools usage guide
