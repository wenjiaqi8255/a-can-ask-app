# Architecture - Belle iOS App

## Layer Architecture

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

## Key Design Patterns

### Protocol-Oriented Design
All services use protocol abstractions for testability and dependency injection. When adding new services, always create a `*Protocol` interface first.

**Example**:
```swift
protocol CloudKitServiceProtocol {
    func save(_ entry: SymptomEntry) async throws
    func fetchEntries() async throws -> [SymptomEntry]
}
```

### Repository Pattern
CloudKit operations are abstracted through `CloudKitRepositoryProtocol`, with the concrete `CloudKitRepository` handling record conversion and retry logic.

**Benefits**:
- Swappable data sources (mock vs real CloudKit)
- Centralized error handling
- Retry logic in one place

### Mock Services
Debug builds use mock services (`MockCloudKitService`, `MockAuthenticationService`) for development without CloudKit dependencies.

**Usage**:
```swift
#if DEBUG
let cloudKitService: CloudKitServiceProtocol = MockCloudKitService()
#else
let cloudKitService: CloudKitServiceProtocol = CloudKitRepository()
#endif
```

### Singleton Pattern
`SyncManager.shared` coordinates background synchronization and offline queue management.

## Core Models

### SymptomEntry (`belle/Models/SymptomEntry.swift`)
Represents a single symptom tracking event.

**Required fields**:
- `bodyPart: String` - Which body part
- `painLevel: Int` - 1-10 scale
- `llmAnalysis: String` - AI-generated insights
- `userID: String` - Apple ID user identifier

**CloudKit integration**:
- Includes `cloudKitRecordID` for synchronization
- Implements `toCKRecord()` and `fromCKRecord()` for serialization
- Computed properties: `isValidPainLevel`, `painSeverity`

### User (`belle/Models/User.swift`)
User profile linked to Apple ID.

**Properties**:
- `preferredLanguage: String` - UI language
- `notificationsEnabled: Bool` - Push notification preference
- Created on first sign-in, persisted in Keychain

### PatternAnalysis (`belle/Models/PatternAnalysis.swift`)
LLM-generated insights from symptom history.

**Fields**:
- `pattern: String` - Pattern description
- `confidence: Double` - 0.0-1.0 confidence score
- `timeframe: String` - Analysis timeframe
- `relatedBodyParts: [String]` - Related body parts
- Generated after every 3+ symptom entries

## Service Layer Architecture

### Authentication Flow

```
SignInView → AuthViewModel → AuthenticationService
    ↓                    ↓                    ↓
UI Display          State Management    AppleID ASAuthorization
                         ↓                    ↓
                   KeychainService      Credential Storage
```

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

### Data Synchronization

```
AppViewModel → CloudKitService → CloudKitRepository
    ↓               ↓                      ↓
Business Logic  Protocol Wrapper    CKDatabase Operations
                     ↓                      ↓
                SyncManager         CloudKit Private DB
```

**Components**:
- `AppViewModel`: Main business logic coordinator
- `CloudKitService`: Protocol wrapper for CloudKit operations
- `CloudKitRepository`: Concrete implementation with retry logic
- `SyncManager`: Offline queue and background sync orchestration

**Offline-First Design**:
- `SyncManager` maintains a queue of `PendingOperation` objects
- Failed operations stored in Keychain
- Retried during background sync (every 15 minutes via `BGAppRefreshTask`)

### 3D Body Interaction (Planned)

```
3DBodyView → BodyPartDetector → GestureHandler
     ↓              ↓                 ↓
SceneKit    Hit Testing      Touch/Rotate Events
```

## CloudKit Schema

### SymptomEntry Record Type
- `id` (String/UUID)
- `bodyPart` (String)
- `painLevel` (Int)
- `timestamp` (Date/DateTime)
- `llmAnalysis` (String)
- `userID` (String)

### PatternAnalysis Record Type
- `id` (String/UUID)
- `userID` (String)
- `pattern` (String)
- `confidence` (Double)
- `timeframe` (String)
- `relatedBodyParts` (String[List])
- `createdAt` (Date/DateTime)

### User Record Type
- `id` (String)
- `createdAt` (Date/DateTime)
- `preferredLanguage` (String)
- `notificationsEnabled` (Int/Bool)

## State Management Patterns

### ViewModel Communication
- ViewModels expose `@Published` properties for SwiftUI observation
- Services marked `ObservableObject` but ViewModels use polling/Combine for state sync
- `AuthViewModel` uses timer-based polling (0.5s interval, 100ms debounce)

### Dependency Injection
- ViewModels accept optional protocol parameters in `init()`
- If `nil`, default concrete implementations created (mock for DEBUG, real for RELEASE)
- Example: `AppViewModel(cloudKitService: mockService)` for testing

## Critical Implementation Details

### CloudKit Record Conversion
Models implement `toCKRecord()` and static `fromCKRecord()` methods for bidirectional CloudKit serialization.

**Important**: The `cloudKitRecordID` property is excluded from Codable to prevent duplication issues.

### Main Actor Isolation
All ViewModels are marked `@MainActor` to ensure UI updates on the main thread.

When calling async service methods from ViewModels:
```swift
Task {
    await service.save(entry)
}
```

### Keychain Security
All sensitive data stored using `KeychainService`, not UserDefaults.

Keychain keys use reverse-domain notation:
- `com.belle.auth.credential`
- `com.belle.auth.user`
- `com.belle.sync.pendingOperations`

### Error Handling
Services throw domain-specific errors:
- `CloudKitError` - CloudKit operation failures
- `AuthenticationError` - Authentication failures
- `SyncError` - Synchronization failures

ViewModels catch these and publish to `@Published var errorMessage: String?`.

## Testing Strategy

### Unit Tests
Located in `belleTests/`, test:
- Model validation
- Service logic
- State management
- No CloudKit dependencies (use mocks)

### UI Tests
`AuthenticationNavigationTests.swift` verifies:
- Sign-in flow
- Navigation transitions

### Mock Data
All models include `static let mock*` properties:
- `SymptomEntry.mockEntries`
- `PatternAnalysis.mockPatterns`
- For preview/testing

### Test Setup
Mock services simulate:
- Network delays
- Failure conditions
- Edge case testing
