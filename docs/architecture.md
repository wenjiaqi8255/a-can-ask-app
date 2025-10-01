# 3D Body Health Tracker Fullstack Architecture Document

This document outlines the complete fullstack architecture for 3D Body Health Tracker, including backend systems, frontend implementation, and their integration. It serves as the single source of truth for AI-driven development, ensuring consistency across the entire technology stack.

This unified approach combines what would traditionally be separate backend and frontend architecture documents, streamlining the development process for modern fullstack applications where these concerns are increasingly intertwined.

## Starter Template or Existing Project

**Status:** Greenfield iOS Native Project
**Template:** None - custom Swift/SwiftUI project
**Rationale:** Native iOS development is required for optimal 3D performance and LLM integration. No existing templates match the specific requirements of 3D body interaction with LLM-powered symptom analysis.

## Change Log

| Date | Version | Description | Author |
|------|---------|-------------|---------|
| 2025-10-01 | 1.0 | Initial fullstack architecture creation | Winston (Architect) |
| 2025-10-01 | 1.1 | Updated to use secure edge functions for LLM API integration | Winston (Architect) |

# High Level Architecture

## Technical Summary

The 3D Body Health Tracker is a native iOS application leveraging SceneKit for 3D body model rendering and interaction, integrated with SiliconFlow's GLM-4-32B LLM API through secure edge functions for intelligent symptom analysis. The architecture follows a mobile-first approach with CloudKit for data persistence and synchronization, ensuring optimal performance for 3D graphics while maintaining user privacy through Apple's secure ecosystem and API key protection via edge functions. This simplified stack focuses on rapid MVP delivery with a clean user flow: body part selection → pain level input → secure edge function routing → LLM analysis → pattern visualization.

## Platform and Infrastructure Choice

**Platform:** Apple iOS Native Ecosystem
**Key Services:** CloudKit (data sync), SceneKit (3D rendering), Edge Functions (LLM API proxy), SiliconFlow API (LLM), HealthKit (future integration)
**Deployment Host and Regions:** Apple App Store (global), Edge Functions (Vercel/Cloudflare Workers), CloudKit automatically handles regional data storage

**Rationale:** Native iOS development provides the best 3D graphics performance and seamless integration with Apple's health ecosystem. CloudKit offers free, secure data synchronization that works perfectly for MVP user scale without requiring backend infrastructure management. Edge functions provide API key security and centralized request management while maintaining low latency for LLM integration.

## Repository Structure

**Structure:** Single Repository (iOS App)
**Monorepo Tool:** Not applicable - native iOS project
**Package Organization:** Standard Xcode project structure with feature-based modules

## High Level Architecture Diagram

```mermaid
graph TB
    subgraph "iOS Device"
        User[User] --> App[3D Body Health App]
        App --> SceneKit[SceneKit 3D Engine]
        App --> EdgeService[Edge Function Client]
        App --> CloudKit[CloudKit Client]
        App --> UI[SwiftUI Views]
    end

    subgraph "Edge Functions"
        EdgeService --> EdgeFunction[LLM Proxy Function]
        EdgeFunction --> SiliconFlow[api.siliconflow.com]
        SiliconFlow --> GLM4[GLM-4-32B Model]
    end

    subgraph "Apple Cloud Services"
        CloudKit --> CloudKitDB[CloudKit Database]
        CloudKit --> CloudKitSync[CloudKit Sync]
    end

    CloudKitDB --> CloudKitSync
    CloudKitSync --> CloudKit
```

## Architectural Patterns

- **MVVM Architecture:** Clean separation of SwiftUI views and business logic - _Rationale:_ Native iOS pattern with perfect SwiftUI integration
- **Repository Pattern:** Abstract CloudKit data access - _Rationale:_ Enables testing and future migration flexibility
- **Service Layer Pattern:** LLM communication encapsulation - _Rationale:_ Centralizes API logic and enables testing
- **Observer Pattern:** Reactive UI updates with SwiftUI + Combine - _Rationale:_ Native reactive programming for iOS
- **Factory Pattern:** 3D model creation and configuration - _Rationale:_ Consistent 3D asset management and configuration

# Tech Stack

## Technology Stack Table

| Category | Technology | Version | Purpose | Rationale |
|----------|------------|---------|---------|-----------|
| Frontend Language | Swift | 5.9+ | iOS app development | Native performance, best 3D support |
| Frontend Framework | SwiftUI | iOS 15+ | Modern UI framework | Declarative UI, perfect for health apps |
| UI Component Library | Native SwiftUI | iOS 15+ | UI components | Native look and feel, accessibility |
| State Management | Combine + ObservableObject | iOS 15+ | Reactive state management | Native iOS reactive programming |
| Edge Function Language | TypeScript | Latest | LLM API proxy | Secure API key handling, request validation |
| Edge Function Platform | Vercel/Cloudflare | Latest | Edge deployment | Global distribution, low latency |
| Backend Framework | CloudKit | Native | Data persistence | Free, secure, Apple ecosystem |
| API Style | REST | HTTP/1.1 | Edge function communication | Simple, reliable, widely supported |
| Database | CloudKit | Native | User data storage | Automatic sync, security, scalability |
| Cache | URLSession Cache | Native | API response caching | Built-in iOS caching, reduces costs |
| File Storage | CloudKit | Native | User data backup | Integrated with database, automatic sync |
| Authentication | Apple ID | Sign In with Apple | User authentication | Privacy-focused, no password management |
| Frontend Testing | XCTest | iOS 15+ | Unit and integration tests | Native iOS testing framework |
| Edge Function Testing | Jest + Supertest | Latest | Edge function testing | Comprehensive API testing |
| E2E Testing | XCUITest | iOS 15+ | UI automation tests | Native iOS UI testing |
| Build Tool | Xcode | 15+ | iOS app building | Official iOS development environment |
| Edge Build Tool | npm/vercel CLI | Latest | Edge function deployment | Automated edge deployment |
| IaC Tool | Terraform (Optional) | Latest | Edge infrastructure | Infrastructure as code for edge functions |
| CI/CD | GitHub Actions | Latest | Automated testing/building | Free, integrates with GitHub |
| Monitoring | Xcode Metrics + Edge Monitoring | Native | App performance monitoring | Built-in iOS + edge platform metrics |
| Logging | os_log + Edge Logs | Native | System logging | Native iOS + edge function logging |
| CSS Framework | Not applicable | N/A | Styling | SwiftUI uses declarative styling |

# Data Models

## SymptomEntry

**Purpose:** Represents a single symptom entry recorded by the user when they tap on a body part and provide pain level.

**Key Attributes:**
- id: UUID - Unique identifier for the entry
- bodyPart: String - The body part selected (e.g., "head", "left_shoulder", "right_knee")
- painLevel: Int - Pain intensity level (1-10 scale)
- timestamp: Date - When the entry was created
- llmAnalysis: String - LLM-generated insights about this entry
- userID: String - Apple ID user identifier

### TypeScript Interface

```typescript
interface SymptomEntry {
  id: string;
  bodyPart: string;
  painLevel: number;
  timestamp: Date;
  llmAnalysis: string;
  userID: string;
}
```

### Relationships

- Belongs to one User (via userID)
- May be part of multiple PatternAnalyses

## PatternAnalysis

**Purpose:** Stores LLM-generated patterns and insights discovered across multiple symptom entries over time.

**Key Attributes:**
- id: UUID - Unique identifier for the analysis
- userID: String - User this analysis belongs to
- pattern: String - Description of the discovered pattern
- confidence: Double - LLM confidence score (0.0-1.0)
- timeframe: String - Time period this pattern covers
- relatedBodyParts: [String] - Body parts involved in this pattern
- createdAt: Date - When this analysis was generated

### TypeScript Interface

```typescript
interface PatternAnalysis {
  id: string;
  userID: string;
  pattern: string;
  confidence: number;
  timeframe: string;
  relatedBodyParts: string[];
  createdAt: Date;
}
```

### Relationships

- Belongs to one User (via userID)
- Relates to multiple SymptomEntries

## User

**Purpose:** Minimal user profile for data association and app settings.

**Key Attributes:**
- id: String - Apple ID user identifier
- createdAt: Date - When user account was created
- preferredLanguage: String - User's preferred language for LLM responses
- notificationsEnabled: Bool - Whether user wants pattern notifications

### TypeScript Interface

```typescript
interface User {
  id: string;
  createdAt: Date;
  preferredLanguage: string;
  notificationsEnabled: boolean;
}
```

### Relationships

- Has many SymptomEntries
- Has many PatternAnalyses

# API Specification

## REST API Specification

```yaml
openapi: 3.0.0
info:
  title: 3D Body Health Tracker LLM API
  version: 1.0.0
  description: API for LLM-powered symptom analysis and pattern recognition
servers:
  - url: https://api.siliconflow.com/v1
    description: SiliconFlow API endpoint
```

## Edge Function API Specification

### Edge Function for LLM Integration

- **Purpose:** Secure proxy for LLM API communication with request validation and rate limiting
- **Documentation:** Custom edge function implementation
- **Base URL:** Deployed on Vercel or Cloudflare Workers
- **Authentication:** None required (API keys secured in edge environment)
- **Rate Limits:** Custom implementation for cost control

**Edge Function Endpoints:**
- `POST /api/analyze-symptom` - Analyze symptoms using SiliconFlow GLM-4 API

**External API Integration (via Edge Functions)**

### SiliconFlow GLM-4 API

- **Purpose:** LLM-powered symptom analysis and pattern recognition
- **Documentation:** https://siliconflow.cn/docs
- **Base URL(s):** https://api.siliconflow.com/v1/chat/completions
- **Authentication:** API Key stored securely in edge function environment
- **Rate Limits:** Managed through edge function implementation

**Integration Notes:**
- Edge function validates all requests before forwarding to SiliconFlow API
- Use structured prompts to ensure consistent JSON responses
- Implement request timeout of 6 seconds total (edge + LLM processing)
- Cache common analysis patterns in edge function to reduce API costs
- Handle rate limiting gracefully with retry logic in edge function
- API keys never exposed to client-side code

# Components

## 3D Body View Component

**Responsibility:** Render and handle interaction with 3D human body model, detect body part taps, and provide visual feedback.

**Key Interfaces:**
- `onBodyPartTapped(bodyPart: String)` - Delegate method for part selection
- `highlightBodyPart(bodyPart: String)` - Visual feedback for selection
- `resetSelection()` - Clear current selection

**Dependencies:** SceneKit, 3D body model assets

**Technology Stack:** SceneKit, SwiftUI, touch gesture handling

## Edge Function Service Component

**Responsibility:** Communicate with secure edge functions, format symptom data for analysis, and parse LLM responses.

**Key Interfaces:**
- `analyzeSymptom(bodyPart: String, painLevel: Int, history: [SymptomEntry])` - Get LLM analysis via edge function
- `generatePatternAnalysis(entries: [SymptomEntry])` - Identify patterns over time via edge function

**Dependencies:** URLSession, JSON parsing, error handling, edge function client

**Technology Stack:** Swift Combine, async/await, networking, edge function integration

## Data Sync Component

**Responsibility:** Manage CloudKit operations, handle offline scenarios, and ensure data consistency across devices.

**Key Interfaces:**
- `saveSymptomEntry(entry: SymptomEntry)` - Persist new entry
- `fetchUserEntries(userID: String)` - Retrieve user's symptom history
- `syncPendingChanges()` - Process offline changes

**Dependencies:** CloudKit framework, network monitoring

**Technology Stack:** CloudKit, Combine, background tasks

## Pattern Visualization Component

**Responsibility:** Display symptom patterns and insights identified by the LLM in an accessible, visual format.

**Key Interfaces:**
- `showPattern(pattern: PatternAnalysis)` - Display pattern visualization
- `updateTimelineView(entries: [SymptomEntry])` - Refresh timeline display

**Dependencies:** SwiftUI charts, animation frameworks

**Technology Stack:** SwiftUI Charts, Core Animation, accessibility APIs

# Core Workflows

## User Symptom Entry Flow

```mermaid
sequenceDiagram
    participant User
    participant App
    participant SceneKit as 3D View
    participant Edge as Edge Function
    participant LLM as SiliconFlow API
    participant CloudKit as CloudKit DB

    User->>SceneKit: Tap on body part
    SceneKit->>App: bodyPartSelected("left_shoulder")
    App->>User: Show pain level selector
    User->>App: Select pain level (7)
    App->>CloudKit: Fetch recent symptom history
    CloudKit-->>App: Return historical entries
    App->>Edge: POST /api/analyze-symptom
    Edge->>Edge: Validate request & format
    Edge->>LLM: Forward to SiliconFlow API
    LLM-->>Edge: Return LLM analysis
    Edge-->>App: Return analysis insights
    App->>CloudKit: Save symptom entry with analysis
    CloudKit-->>App: Confirm saved
    App->>User: Display insights and patterns
```

# Database Schema

## CloudKit Data Model

### SymptomEntry Record Type

```swift
struct SymptomEntryRecord: CKRecord {
    static let recordType = "SymptomEntry"

    // Fields
    let id: CKRecord.ID
    let bodyPart: String
    let painLevel: Int
    let timestamp: Date
    let llmAnalysis: String
    let userID: String

    // Indexes for efficient queries
    static let userIDIndex = "userID"
    static let timestampIndex = "timestamp"
    static let bodyPartIndex = "bodyPart"
}
```

### PatternAnalysis Record Type

```swift
struct PatternAnalysisRecord: CKRecord {
    static let recordType = "PatternAnalysis"

    // Fields
    let id: CKRecord.ID
    let userID: String
    let pattern: String
    let confidence: Double
    let timeframe: String
    let relatedBodyParts: [String]
    let createdAt: Date

    // Indexes
    static let userIDIndex = "userID"
    static let createdAtIndex = "createdAt"
}
```

### User Record Type

```swift
struct UserRecord: CKRecord {
    static let recordType = "User"

    // Fields
    let id: CKRecord.ID (matches Apple ID)
    let createdAt: Date
    let preferredLanguage: String
    let notificationsEnabled: Bool
}
```

# Frontend Architecture

## Component Architecture

### Component Organization

```
BodyHealthTracker/
├── Views/
│   ├── 3DBodyView.swift           # Main 3D interaction view
│   ├── SymptomEntryView.swift     # Pain level input interface
│   ├── PatternInsightsView.swift  # Pattern visualization
│   └── SettingsView.swift         # User preferences
├── Models/
│   ├── SymptomEntry.swift         # Data model
│   ├── PatternAnalysis.swift      # Pattern model
│   └── User.swift                 # User model
├── Services/
│   ├── EdgeFunctionService.swift  # Edge function communication
│   ├── CloudKitService.swift      # Data persistence
│   └── PatternRecognitionService.swift # Analysis logic
├── ViewModels/
│   ├── SymptomEntryViewModel.swift
│   ├── PatternInsightsViewModel.swift
│   └── SettingsViewModel.swift
└── Resources/
    ├── 3DModels/                  # SceneKit 3D assets
    └── Localization/              # Multi-language support
```

### Component Template

```swift
import SwiftUI
import Combine

@MainActor
class SymptomEntryViewModel: ObservableObject {
    @Published var selectedBodyPart: String?
    @Published var painLevel: Int = 5
    @Published var isLoading = false
    @Published var analysisResult: String?
    @Published var errorMessage: String?

    private let edgeFunctionService: EdgeFunctionService
    private let cloudKitService: CloudKitService
    private var cancellables = Set<AnyCancellable>()

    init(edgeFunctionService: EdgeFunctionService, cloudKitService: CloudKitService) {
        self.edgeFunctionService = edgeFunctionService
        self.cloudKitService = cloudKitService
    }

    func submitSymptomEntry() async {
        // Implementation
    }
}
```

## State Management Architecture

### State Structure

```swift
class AppState: ObservableObject {
    @Published var currentUser: User?
    @Published var symptomHistory: [SymptomEntry] = []
    @Published var patterns: [PatternAnalysis] = []
    @Published var selectedBodyPart: String?
    @Published var isAnalyzing = false

    // Derived computed properties
    var recentSymptoms: [SymptomEntry] {
        symptomHistory.filter { $0.timestamp > Date().addingTimeInterval(-7*24*3600) }
    }

    var mostProblematicAreas: [(bodyPart: String, count: Int)] {
        // Calculate most frequently reported areas
    }
}
```

### State Management Patterns

- **ObservableObject:** ViewModels that manage reactive state
- **@Published:** Automatic UI updates when state changes
- **@StateObject:** View-specific state ownership
- **@EnvironmentObject:** Shared app-wide state
- **Combine:** Asynchronous data flow and error handling

## Routing Architecture

### Route Organization

```
NavigationStack {
    3DBodyView (main screen)
    ├── SymptomEntryView (modal)
    ├── PatternInsightsView (push)
    ├── SettingsView (push)
    └── OnboardingView (first launch)
}
```

### Protected Route Pattern

```swift
struct MainAppView: View {
    @StateObject private var appState = AppState()
    @StateObject private var authManager = AuthManager()

    var body: some View {
        Group {
            if authManager.isAuthenticated {
                ContentView()
                    .environmentObject(appState)
            } else {
                LoginView()
                    .environmentObject(authManager)
            }
        }
    }
}
```

## Frontend Services Layer

### Edge Function Client Setup

```swift
import Foundation
import Combine

class EdgeFunctionService: ObservableObject {
    private let baseURL: URL
    private let session = URLSession.shared

    init(baseURL: String = "https://your-app.vercel.app") {
        self.baseURL = URL(string: baseURL)!
    }

    func analyzeSymptom(bodyPart: String, painLevel: Int, history: [SymptomEntry]) async throws -> String {
        let endpoint = baseURL.appending(path: "/api/analyze-symptom")

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let requestBody = SymptomAnalysisRequest(
            bodyPart: bodyPart,
            painLevel: painLevel,
            history: history.map { entry in
                SymptomHistoryEntry(
                    bodyPart: entry.bodyPart,
                    painLevel: entry.painLevel,
                    timestamp: entry.timestamp
                )
            }
        )

        request.httpBody = try JSONEncoder().encode(requestBody)

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw EdgeFunctionError.invalidResponse
        }

        let analysisResponse = try JSONDecoder().decode(AnalysisResponse.self, from: data)
        return analysisResponse.analysis
    }
}
```

### Edge Function Implementation (TypeScript)

```typescript
// api/analyze-symptom.ts
import { NextRequest, NextResponse } from 'next/server'

interface SymptomRequest {
  bodyPart: string
  painLevel: number
  history: Array<{
    bodyPart: string
    painLevel: number
    timestamp: string
  }>
}

interface AnalysisResponse {
  analysis: string
  confidence: number
  timestamp: string
}

export async function POST(request: NextRequest) {
  try {
    const body: SymptomRequest = await request.json()

    // Validate request
    if (!body.bodyPart || !body.painLevel || body.painLevel < 1 || body.painLevel > 10) {
      return NextResponse.json(
        { error: 'Invalid request parameters' },
        { status: 400 }
      )
    }

    // Format prompt for LLM
    const prompt = createAnalysisPrompt(body.bodyPart, body.painLevel, body.history)

    // Call SiliconFlow API
    const llmResponse = await callSiliconFlowAPI(prompt)

    // Return response
    return NextResponse.json({
      analysis: llmResponse.choices[0]?.message?.content || 'Unable to analyze symptom at this time',
      confidence: 0.85,
      timestamp: new Date().toISOString()
    } as AnalysisResponse)

  } catch (error) {
    console.error('Edge function error:', error)
    return NextResponse.json(
      { error: 'Internal server error' },
      { status: 500 }
    )
  }
}

function createAnalysisPrompt(bodyPart: string, painLevel: number, history: any[]): string {
  const recentHistory = history.slice(-10).map(entry =>
    `${entry.bodyPart}: pain level ${entry.painLevel} on ${new Date(entry.timestamp).toLocaleDateString()}`
  ).join('\n')

  return `Analyze this health symptom entry and provide insights:

Current symptom: ${bodyPart} with pain level ${painLevel}/10

Recent history:
${recentHistory.length > 0 ? recentHistory : 'No recent symptoms recorded'}

Please provide:
1. Possible causes or triggers for this pain level in this body part
2. Any patterns you notice compared to recent history
3. Simple suggestions for monitoring or relief

Keep the response concise and helpful. Format as plain text.`
}

async function callSiliconFlowAPI(prompt: string) {
  const response = await fetch('https://api.siliconflow.com/v1/chat/completions', {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${process.env.SILICONFLOW_API_KEY}`,
      'Content-Type': 'application/json'
    },
    body: JSON.stringify({
      model: 'THUDM/GLM-4-32B-0414',
      messages: [
        { role: 'system', content: 'You are a helpful health pattern analysis assistant.' },
        { role: 'user', content: prompt }
      ],
      max_tokens: 500
    })
  })

  if (!response.ok) {
    throw new Error(`SiliconFlow API error: ${response.statusText}`)
  }

  return response.json()
}
```

# Backend Architecture

## Service Architecture

The 3D Body Health Tracker uses a hybrid architecture combining native iOS with secure edge functions:

1. **CloudKit:** Database and synchronization for user data
2. **Edge Functions:** Secure proxy for LLM API communication with request validation and rate limiting
3. **SiliconFlow API:** External LLM service for symptom analysis (called only from edge functions)
4. **Optional Future Backend:** For advanced features and healthcare integrations

This approach provides API key security, request validation, and centralized cost management while maintaining low latency for users.

## Database Architecture

### Schema Design

CloudKit handles the database schema design. Key considerations:

- **Query Optimization:** Index on userID, timestamp, and bodyPart for fast lookups
- **Data Limits:** Keep individual records under 1MB (CloudKit limit)
- **Privacy:** All data is encrypted by default
- **Sync Strategy:** Use CloudKit subscription for real-time updates

### Data Access Layer

```swift
protocol CloudKitRepository {
    func fetchSymptomEntries(for userID: String) async throws -> [SymptomEntry]
    func saveSymptomEntry(_ entry: SymptomEntry) async throws
    func fetchPatternAnalyses(for userID: String) async throws -> [PatternAnalysis]
    func savePatternAnalysis(_ analysis: PatternAnalysis) async throws
}

class CloudKitSymptomRepository: CloudKitRepository {
    private let container = CKContainer(identifier: "icloud.com.bodyhealthtracker")
    private let privateDatabase: CKDatabase

    init() {
        self.privateDatabase = container.privateCloudDatabase
    }

    func saveSymptomEntry(_ entry: SymptomEntry) async throws {
        let record = CKRecord(recordType: "SymptomEntry", recordID: CKRecord.ID(recordName: entry.id))
        record["bodyPart"] = entry.bodyPart
        record["painLevel"] = entry.painLevel
        record["timestamp"] = entry.timestamp
        record["llmAnalysis"] = entry.llmAnalysis
        record["userID"] = entry.userID

        try await privateDatabase.save(record)
    }

    // Other implementations...
}
```

# Development Workflow

## Local Development Setup

### Prerequisites

```bash
# Install Xcode
xcode-select --install

# Check iOS SDK
xcrun simctl list devices

# Verify Swift version
swift --version
```

### Initial Setup

```bash
# Clone repository
git clone <repository-url>
cd 3d-body-health-tracker

# Open in Xcode
open BodyHealthTracker.xcodeproj

# Set up CloudKit container
# 1. Go to Apple Developer Portal
# 2. Create CloudKit container
# 3. Add container identifier to Xcode project
# 4. Configure capabilities

# Set up Edge Functions
# 1. Create edge function project (Vercel/Cloudflare Workers)
# 2. Deploy edge functions with SiliconFlow API key
# 3. Configure edge function URL in iOS app

# Set up LLM API key
# 1. Get API key from SiliconFlow
# 2. Add to edge function environment variables (never in iOS app)
```

### Development Commands

```bash
# Start all services (simulator)
xcodebuild -scheme BodyHealthTracker -destination 'platform=iOS Simulator,name=iPhone 15 Pro'

# Run tests
xcodebuild test -scheme BodyHealthTracker -destination 'platform=iOS Simulator,name=iPhone 15 Pro'

# Build for device
xcodebuild -scheme BodyHealthTracker -destination 'generic/platform=iOS' -configuration Release
```

## Environment Configuration

### Required Environment Variables

```bash
# Xcode Build Settings
EDGE_FUNCTION_BASE_URL=https://your-app.vercel.app
CLOUDKIT_CONTAINER_ID=icloud.com.bodyhealthtracker

# For testing (in scheme environment variables)
MOCK_EDGE_FUNCTION_RESPONSES=true
CLOUDKIT_DEVELOPMENT_ENVIRONMENT=true
EDGE_FUNCTION_BASE_URL=http://localhost:3000
```

# Deployment Architecture

## Deployment Strategy

**Frontend Deployment:**
- **Platform:** Apple App Store
- **Build Command:** xcodebuild -scheme BodyHealthTracker -configuration Release
- **Output Directory:** Build/Products/Release-iphoneos/
- **CDN/Edge:** App Store automatic distribution

**Edge Function Deployment:**
- **Platform:** Vercel or Cloudflare Workers
- **Build Command:** npm run build
- **Deployment Method:** Git-based deployment with environment variables

**Backend Deployment:**
- **Platform:** CloudKit (managed by Apple)
- **Build Command:** Not applicable
- **Deployment Method:** Automatic through CloudKit

## CI/CD Pipeline

```yaml
name: CI/CD Pipeline

on:
  push:
    branches: [ main, develop ]
  pull_request:
    branches: [ main ]

jobs:
  test:
    runs-on: macos-latest
    steps:
    - uses: actions/checkout@v3
    - name: Select Xcode
      run: sudo xcode-select -switch /Applications/Xcode.app/Contents/Developer
    - name: Run Tests
      run: xcodebuild test -scheme BodyHealthTracker -destination 'platform=iOS Simulator,name=iPhone 15 Pro'

  build:
    needs: test
    runs-on: macos-latest
    if: github.ref == 'refs/heads/main'
    steps:
    - uses: actions/checkout@v3
    - name: Build Archive
      run: xcodebuild archive -scheme BodyHealthTracker -archivePath $PWD/build.xcarchive
    - name: Export IPA
      run: xcodebuild -exportArchive -archivePath $PWD/build.xcarchive -exportPath $PWD/build -exportOptionsPlist ExportOptions.plist
```

## Environments

| Environment | Frontend URL | Edge Function URL | CloudKit | Purpose |
|-------------|--------------|------------------|---------|---------|
| Development | iOS Simulator | localhost:3000 | CloudKit Development | Local development |
| Staging | TestFlight | staging-edge-url | CloudKit Development | Beta testing |
| Production | App Store | production-edge-url | CloudKit Production | Live environment |

# Security and Performance

## Security Requirements

**Frontend Security:**
- CSP Headers: Not applicable (native app)
- XSS Prevention: Native iOS security model
- Secure Storage: Keychain for API keys, CloudKit for user data

**Backend Security:**
- Input Validation: Request validation in edge functions before LLM API calls
- Rate Limiting: Custom rate limiting in edge functions + SiliconFlow API limits
- API Key Security: API keys stored only in edge function environment, never in client
- CORS Policy: Configured appropriately for edge function endpoints

**Authentication Security:**
- Token Storage: Keychain Services for edge function URLs if needed
- Session Management: Apple ID authentication
- Password Policy: Not applicable (Apple ID manages)

## Performance Optimization

**Frontend Performance:**
- Bundle Size Target: <50MB app download size
- Loading Strategy: Lazy loading of 3D models, progressive mesh loading
- Caching Strategy: URLSession caching, in-memory LLM response cache

**Backend Performance:**
- Response Time Target: <6 seconds total (edge function + LLM processing)
- Edge Function Optimization: Minimal processing overhead, efficient request validation
- Database Optimization: CloudKit automatic optimization
- Caching Strategy: 24-hour cache in edge function for repeated LLM analyses

# Testing Strategy

## Testing Pyramid

```
    E2E Tests
    /        \
Integration Tests
/            \
Frontend Unit  Edge Function Tests
```

## Test Organization

### Frontend Tests

```
Tests/
├── UnitTests/
│   ├── ViewModels/
│   │   ├── SymptomEntryViewModelTests.swift
│   │   └── PatternInsightsViewModelTests.swift
│   ├── Services/
│   │   ├── EdgeFunctionServiceTests.swift
│   │   └── CloudKitServiceTests.swift
│   └── Models/
│       ├── SymptomEntryTests.swift
│       └── PatternAnalysisTests.swift
├── IntegrationTests/
│   ├── EdgeFunctionIntegrationTests.swift
│   └── CloudKitIntegrationTests.swift
└── UITests/
    ├── SymptomEntryFlowTests.swift
    └── PatternVisualizationTests.swift
```

### Edge Function Tests

```
EdgeFunctionTests/
├── UnitTests/
│   ├── requestValidation.test.ts
│   ├── promptCreation.test.ts
│   └── errorHandling.test.ts
├── IntegrationTests/
│   ├── siliconFlowAPI.test.ts
│   └── endToEndAnalysis.test.ts
└── MockServices/
    ├── MockSiliconFlowAPI.ts
    └── testUtils.ts
```

### E2E Tests

```
E2ETests/
├── UserJourneyTests.swift
├── DataSyncTests.swift
└── PerformanceTests.swift
```

## Test Examples

### Frontend Component Test

```swift
import XCTest
import Combine
@testable import BodyHealthTracker

class SymptomEntryViewModelTests: XCTestCase {
    var sut: SymptomEntryViewModel!
    var mockEdgeFunctionService: MockEdgeFunctionService!
    var mockCloudKitService: MockCloudKitService!

    override func setUp() {
        super.setUp()
        mockEdgeFunctionService = MockEdgeFunctionService()
        mockCloudKitService = MockCloudKitService()
        sut = SymptomEntryViewModel(edgeFunctionService: mockEdgeFunctionService, cloudKitService: mockCloudKitService)
    }

    func testSubmitSymptomEntry_Success() async throws {
        // Given
        sut.selectedBodyPart = "head"
        sut.painLevel = 7
        mockEdgeFunctionService.mockAnalysis = "Analysis result"

        // When
        await sut.submitSymptomEntry()

        // Then
        XCTAssertEqual(sut.analysisResult, "Analysis result")
        XCTAssertFalse(sut.isLoading)
        XCTAssertNil(sut.errorMessage)
    }
}
```

### Edge Function Service Test

```swift
import XCTest
@testable import BodyHealthTracker

class EdgeFunctionServiceTests: XCTestCase {
    var sut: EdgeFunctionService!

    override func setUp() {
        super.setUp()
        sut = EdgeFunctionService(baseURL: "https://test-edge-function.vercel.app")
    }

    func testAnalyzeSymptom_ValidResponse() async throws {
        // Given
        let bodyPart = "head"
        let painLevel = 7
        let history = []

        // When
        let result = try await sut.analyzeSymptom(bodyPart: bodyPart, painLevel: painLevel, history: history)

        // Then
        XCTAssertFalse(result.isEmpty)
        XCTAssertTrue(result.contains("pain") || result.contains("symptom"))
    }
}
```

### Edge Function Unit Test (TypeScript)

```typescript
// __tests__/api/analyze-symptom.test.ts
import { POST } from '../api/analyze-symptom/route'

describe('/api/analyze-symptom', () => {
  it('should validate request parameters', async () => {
    const request = new Request('http://localhost:3000/api/analyze-symptom', {
      method: 'POST',
      body: JSON.stringify({ bodyPart: '', painLevel: 11 })
    })

    const response = await POST(request)
    expect(response.status).toBe(400)

    const data = await response.json()
    expect(data.error).toBe('Invalid request parameters')
  })

  it('should return analysis for valid request', async () => {
    const request = new Request('http://localhost:3000/api/analyze-symptom', {
      method: 'POST',
      body: JSON.stringify({
        bodyPart: 'head',
        painLevel: 7,
        history: []
      })
    })

    const response = await POST(request)
    expect(response.status).toBe(200)

    const data = await response.json()
    expect(data.analysis).toBeDefined()
    expect(data.confidence).toBeGreaterThan(0)
    expect(data.timestamp).toBeDefined()
  })
})
```

### E2E Test

```swift
import XCTest

class SymptomEntryFlowTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        app = XCUIApplication()
        app.launch()
    }

    func testCompleteSymptomEntryFlow() {
        // Given
        let body3DView = app.otherElements["3DBodyView"]

        // When
        body3DView.tap()

        let painSlider = app.sliders["painLevelSlider"]
        painSlider.adjust(toNormalizedSliderPosition: 0.7)

        let submitButton = app.buttons["submitSymptomButton"]
        submitButton.tap()

        // Then
        let insightsView = app.otherElements["PatternInsightsView"]
        XCTAssertTrue(insightsView.waitForExistence(timeout: 10))
    }
}
```

# Coding Standards

## Critical Fullstack Rules

- **Type Safety:** Always use Swift's strong typing, avoid `Any` and `AnyObject` when possible
- **Async/Await:** Use modern Swift concurrency instead of completion handlers
- **Error Handling:** All async functions must throw and handle errors properly
- **Memory Management:** Use weak references for delegates to avoid retain cycles
- **API Keys:** Never hardcode API keys - store only in edge function environment variables, never in client code
- **CloudKit Operations:** Always handle network errors and offline scenarios
- **LLM Prompts:** Centralize prompt templates in edge function for consistency and security
- **3D Performance:** Optimize SceneKit models for mobile performance (polygon count, texture size)

## Naming Conventions

| Element | Frontend | Backend | Example |
|---------|----------|---------|---------|
| Classes | PascalCase | - | `SymptomEntryViewModel` |
| Structs | PascalCase | - | `SymptomEntry` |
| Functions | camelCase | - | `submitSymptomEntry()` |
| Variables | camelCase | - | `selectedBodyPart` |
| Constants | UPPER_SNAKE_CASE | - | `API_BASE_URL` |
| File Names | PascalCase | - | `SymptomEntryView.swift` |

# Error Handling Strategy

## Error Flow

```mermaid
sequenceDiagram
    participant User
    participant UI as SwiftUI View
    participant VM as ViewModel
    participant EdgeService as Edge Function Service
    participant Edge as Edge Function
    participant LLM as SiliconFlow API

    User->>UI: Submit symptom
    UI->>VM: submitSymptomEntry()
    VM->>EdgeService: analyzeSymptom()
    EdgeService->>Edge: HTTP Request
    Edge->>Edge: Validate Request
    Edge->>LLM: Forward to LLM API
    LLM-->>Edge: LLM Response
    Edge-->>EdgeService: Processed Response
    EdgeService-->>VM: Thrown Error (if any)
    VM->>VM: Handle and format error
    VM-->>UI: Update @Published errorMessage
    UI-->>User: Show error alert
```

## Error Response Format

```swift
enum AppError: LocalizedError {
    case networkError(underlying: Error)
    case edgeFunctionError(message: String)
    case cloudKitError(underlying: Error)
    case validationError(message: String)
    case unknownError

    var errorDescription: String? {
        switch self {
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .edgeFunctionError(let message):
            return "Analysis service error: \(message)"
        case .cloudKitError(let error):
            return "Data sync error: \(error.localizedDescription)"
        case .validationError(let message):
            return "Validation error: \(message)"
        case .unknownError:
            return "An unexpected error occurred"
        }
    }
}
```

## Frontend Error Handling

```swift
extension SymptomEntryViewModel {
    func submitSymptomEntry() async {
        isLoading = true
        errorMessage = nil

        do {
            guard let bodyPart = selectedBodyPart else {
                throw AppError.validationError(message: "Please select a body part")
            }

            let history = try await cloudKitService.fetchSymptomEntries(for: currentUser?.id ?? "")
            let analysis = try await edgeFunctionService.analyzeSymptom(
                bodyPart: bodyPart,
                painLevel: painLevel,
                history: history
            )

            let entry = SymptomEntry(
                bodyPart: bodyPart,
                painLevel: painLevel,
                llmAnalysis: analysis,
                userID: currentUser?.id ?? ""
            )

            try await cloudKitService.saveSymptomEntry(entry)

            // Update UI state
            analysisResult = analysis
            selectedBodyPart = nil

        } catch {
            self.errorMessage = (error as? AppError)?.errorDescription ?? error.localizedDescription
        }

        isLoading = false
    }
}
```

## Edge Function Error Handling

```swift
extension EdgeFunctionService {
    func analyzeSymptom(bodyPart: String, painLevel: Int, history: [SymptomEntry]) async throws -> String {
        do {
            let response = try await performEdgeFunctionRequest(bodyPart: bodyPart, painLevel: painLevel, history: history)
            return response.analysis
        } catch let error as URLError {
            throw AppError.networkError(underlying: error)
        } catch let error as DecodingError {
            throw AppError.edgeFunctionError(message: "Invalid response format")
        } catch EdgeFunctionError.invalidResponse {
            throw AppError.edgeFunctionError(message: "Invalid edge function response")
        } catch {
            // Log the actual error for debugging
            print("Edge Function Service Error: \(error)")
            throw AppError.edgeFunctionError(message: "Unable to analyze symptom at this time")
        }
    }
}
```

## Edge Function Error Handling (TypeScript)

```typescript
// Edge function error handling with structured responses
class EdgeFunctionError extends Error {
  constructor(
    message: string,
    public code: string,
    public statusCode: number = 500
  ) {
    super(message)
    this.name = 'EdgeFunctionError'
  }
}

// Custom error types
export const ERROR_CODES = {
  VALIDATION_ERROR: 'VALIDATION_ERROR',
  LLM_API_ERROR: 'LLM_API_ERROR',
  RATE_LIMIT_ERROR: 'RATE_LIMIT_ERROR',
  INTERNAL_ERROR: 'INTERNAL_ERROR'
} as const

// Error handling wrapper
async function safeLLMCall(prompt: string): Promise<any> {
  try {
    const response = await callSiliconFlowAPI(prompt)

    if (!response.choices || response.choices.length === 0) {
      throw new EdgeFunctionError(
        'No analysis available',
        ERROR_CODES.LLM_API_ERROR,
        502
      )
    }

    return response
  } catch (error) {
    console.error('LLM API Error:', error)

    if (error.status === 429) {
      throw new EdgeFunctionError(
        'Service temporarily unavailable - please try again',
        ERROR_CODES.RATE_LIMIT_ERROR,
        429
      )
    }

    throw new EdgeFunctionError(
      'Analysis service temporarily unavailable',
      ERROR_CODES.LLM_API_ERROR,
      502
    )
  }
}
```

# Monitoring and Observability

## Monitoring Stack

- **Frontend Monitoring:** Xcode Metrics, Crashlytics (via Firebase)
- **Edge Function Monitoring:** Vercel/Cloudflare analytics, custom edge metrics
- **LLM API Monitoring:** SiliconFlow API dashboard, cost tracking
- **CloudKit Monitoring:** CloudKit usage metrics, sync success rates
- **Error Tracking:** Xcode crash reports, edge function error logging, custom error tracking
- **Performance Monitoring:** Instruments for 3D performance, edge function response times, network monitoring

## Key Metrics

**Frontend Metrics:**
- 3D model rendering performance (fps)
- Edge function response times
- App launch time
- Memory usage
- User interaction completion rates

**Edge Function Metrics:**
- Request/response latency breakdown
- Error rates by error type
- Rate limiting statistics
- LLM API call frequency and costs
- Request validation success rates

**Backend Metrics:**
- CloudKit sync success rates
- Data storage usage
- Error rates by category
- User engagement patterns

---

This architecture provides a solid foundation for building the 3D Body Health Tracker MVP while maintaining flexibility for future enhancements. The native iOS approach ensures optimal performance for 3D graphics, while CloudKit provides a scalable backend solution without requiring infrastructure management. The edge function layer provides secure API key management, request validation, and centralized cost control while maintaining low latency for users. This hybrid architecture balances security, performance, and scalability for the MVP and beyond.