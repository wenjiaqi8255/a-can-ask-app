# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Belle is a native iOS health tracking application built with SwiftUI that combines 3D body visualization, CloudKit data persistence, and Apple ID authentication. The app allows users to track symptoms, analyze patterns through LLM insights, and maintain health history with iCloud synchronization.

## Build and Development Commands

### Building the Project
```bash
# Build the project
xcodebuild -project belle.xcodeproj -scheme belle -configuration Debug build

# Build for testing
xcodebuild -project belle.xcodeproj -scheme belle -configuration Debug build-for-testing

# Clean build folder
xcodebuild -project belle.xcodeproj -scheme belle clean
```

### Running Tests
```bash
# Run all tests
xcodebuild test -project belle.xcodeproj -scheme belle -destination 'platform=iOS Simulator,name=iPhone 15'

# Run specific test class
xcodebuild test -project belle.xcodeproj -scheme belle -destination 'platform=iOS Simulator,name=iPhone 15' -only-testing:belleTests/belleTests

# Run specific test method
xcodebuild test -project belle.xcodeproj -scheme belle -destination 'platform=iOS Simulator,name=iPhone 15' -only-testing:belleTests/belleTests/testSymptomEntryInitialization
```

### Development Workflow
- **Target SDK**: iOS 17.0+
- **Language**: Swift 5.9+
- **Interface**: SwiftUI
- **Bundle ID**: com.wenjiaqi.belle
- **CloudKit Container**: iCloud.com.wenjiaqi.belle

## Architecture

### Layer Architecture

The app follows a clean layered architecture with clear separation of concerns:

```
Views (SwiftUI)
    ↓
ViewModels (@MainActor, ObservableObject)
    ↓
Services (Protocol-based, async/await)
    ↓
Data Layer (CloudKit, Keychain)
```

### Key Design Patterns

**Protocol-Oriented Design**: All services use protocol abstractions for testability and dependency injection. When adding new services, always create a `*Protocol` interface first.

**Repository Pattern**: CloudKit operations are abstracted through `CloudKitRepositoryProtocol`, with the concrete `CloudKitRepository` handling record conversion and retry logic.

**Mock Services**: Debug builds use mock services (`MockCloudKitService`, `MockAuthenticationService`) for development without CloudKit dependencies.

**Singleton Pattern**: `SyncManager.shared` coordinates background synchronization and offline queue management.

### Core Models

**SymptomEntry** (`belle/Models/SymptomEntry.swift`):
- Represents a single symptom tracking event
- Required fields: bodyPart, painLevel (1-10), llmAnalysis, userID
- Includes CloudKit record ID for synchronization
- Provides computed properties: `isValidPainLevel`, `painSeverity`

**User** (`belle/Models/User.swift`):
- User profile linked to Apple ID
- Stores preferences: language, notifications enabled
- Created on first sign-in, persisted in Keychain

**PatternAnalysis** (`belle/Models/PatternAnalysis.swift`):
- LLM-generated insights from symptom history
- Fields: pattern description, confidence (0.0-1.0), timeframe, relatedBodyParts
- Generated after every 3+ symptom entries

### Service Layer Architecture

**Authentication Flow**:
```
SignInView → AuthViewModel → AuthenticationService
    ↓                    ↓                    ↓
UI Display          State Management    AppleID ASAuthorization
                         ↓                    ↓
                   KeychainService      Credential Storage
```

**Data Synchronization**:
```
AppViewModel → CloudKitService → CloudKitRepository
    ↓               ↓                      ↓
Business Logic  Protocol Wrapper    CKDatabase Operations
                     ↓                      ↓
                SyncManager         CloudKit Private DB
```

**3D Body Interaction** (planned):
```
3DBodyView → BodyPartDetector → GestureHandler
     ↓              ↓                 ↓
SceneKit    Hit Testing      Touch/Rotate Events
```

### Critical Implementation Details

**CloudKit Record Conversion**: Models implement `toCKRecord()` and static `fromCKRecord()` methods for bidirectional CloudKit serialization. The `cloudKitRecordID` property is excluded from Codable to prevent duplication issues.

**Offline-First Design**: `SyncManager` maintains a queue of `PendingOperation` objects stored in Keychain. Failed operations are retried during background sync (every 15 minutes via `BGAppRefreshTask`).

**Main Actor Isolation**: All ViewModels are marked `@MainActor` to ensure UI updates on the main thread. When calling async service methods from ViewModels, use `Task { await ... }` blocks.

**Keychain Security**: All sensitive data (user credentials, auth tokens, pending operations) is stored using `KeychainService`, not UserDefaults. Keychain keys use reverse-domain notation: `com.belle.auth.*`.

**Error Handling**: Services throw domain-specific errors (`CloudKitError`, `AuthenticationError`, `SyncError`) with localized descriptions and recovery suggestions. ViewModels catch these and publish to `@Published var errorMessage: String?`.

### Authentication Implementation

**Sign In Flow**:
1. User taps "Sign in with Apple" in `SignInView`
2. `AuthViewModel.signIn()` calls `AuthenticationService.signIn()`
3. `ASAuthorizationController` presents Apple ID sheet
4. On success, credential stored in Keychain, `User` object created
5. `AuthViewModel` observes state changes via Combine publishers
6. UI updates to show `MainTabView`

**Session Restoration**:
- On app launch, `AuthViewModel.restoreSession()` attempts to load user from Keychain
- Validates credential exists alongside user data
- Auto-signs in if valid, clears state if corrupted/missing

### CloudKit Schema

**SymptomEntry Record Type**:
- `id` (String/UUID)
- `bodyPart` (String)
- `painLevel` (Int)
- `timestamp` (Date/DateTime)
- `llmAnalysis` (String)
- `userID` (String)

**PatternAnalysis Record Type**:
- `id` (String/UUID)
- `userID` (String)
- `pattern` (String)
- `confidence` (Double)
- `timeframe` (String)
- `relatedBodyParts` (String[List])
- `createdAt` (Date/DateTime)

**User Record Type**:
- `id` (String)
- `createdAt` (Date/DateTime)
- `preferredLanguage` (String)
- `notificationsEnabled` (Int/Bool)

### State Management Patterns

**ViewModel Communication**:
- ViewModels expose `@Published` properties for SwiftUI observation
- Services marked `ObservableObject` but ViewModels use polling/Combine for state sync
- `AuthViewModel` uses timer-based polling to observe `AuthenticationService` state (0.5s interval, 100ms debounce)

**Dependency Injection**:
- ViewModels accept optional protocol parameters in `init()`
- If `nil`, default concrete implementations created (mock for DEBUG, real for RELEASE)
- Example: `AppViewModel(cloudKitService: mockService)` for testing

## Testing Strategy

**Unit Tests**: Located in `belleTests/`, test model validation, service logic, and state management without CloudKit dependencies.

**UI Tests**: `AuthenticationNavigationTests.swift` verifies sign-in flow and navigation transitions.

**Mock Data**: All models include `static let mock*` properties (e.g., `SymptomEntry.mockEntries`, `PatternAnalysis.mockPatterns`) for preview/testing.

**Test Setup**: Mock services simulate network delays and failure conditions for edge case testing.

## Common Tasks

### Adding a New Symptom Entry
1. User selects body part on 3D model (`BodyPartDetector` handles tap detection)
2. `PainLevelSelectorView` presented as sheet
3. On selection, `AppViewModel.submitSymptomEntry()` called
4. LLM analysis fetched via `EdgeFunctionService`
5. Entry saved to CloudKit via `CloudKitService`
6. UI updates, pattern analysis triggered in background

### Modifying CloudKit Schema
1. Update model properties (e.g., add field to `SymptomEntry`)
2. Update `toCKRecord()` method to include new fields
3. Update `fromCKRecord()` method to parse new fields
4. Add Codable `CodingKeys` if needed
5. Update CloudKit dashboard record type
6. Test migration path for existing records

### Creating New ViewModels
1. Mark class `@MainActor`
2. Conform to `ObservableObject`
3. Add `@Published` properties for all UI state
4. Accept service protocols in `init()` for DI
5. Use `Task { await ... }` for async service calls
6. Publish errors to `errorMessage` property

### Background Sync Debugging
- Check `SyncManager.shared.pendingOperations` count
- Verify `lastSyncDate` is recent
- Enable CloudKit dashboard notifications
- Check Background App Refresh in iOS Settings
- Review console for `🔔 Received CloudKit notification` logs

## Important Files

- **belle/belleApp.swift**: App entry point, authentication flow, tab navigation
- **belle/ViewModels/AppViewModel.swift**: Main business logic coordinator
- **belle/ViewModels/Authentication/AuthViewModel.swift**: Authentication state management
- **belle/Services/CloudKitRepository.swift**: Core CloudKit operations with retry logic
- **belle/Services/SyncManager.swift**: Offline queue and background sync orchestration
- **belle/Services/Security/KeychainService.swift**: Secure storage wrapper
- **belle/Models/**: Domain models with CloudKit serialization
