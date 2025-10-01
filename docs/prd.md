# 3D Body Health Tracker Product Requirements Document (PRD)

## Goals and Background Context

### Goals

- Transform abstract health symptoms into concrete, visual data through interactive 3D body interaction
- Enable users with body perception challenges to accurately identify, track, and communicate their physical symptoms
- Provide LLM-powered pattern recognition that reveals correlations users cannot perceive independently
- Create an intuitive health tracking solution that improves communication with healthcare providers
- Establish a scalable platform that can grow from MVP to comprehensive health management system

### Background Context

The 3D Body Health Tracker addresses a critical gap in health monitoring for the 25% of adults who struggle to accurately describe pain location and intensity, with individuals with body perception disorders experiencing 3-5x higher rates of undiagnosed chronic conditions. Traditional health apps rely on text-based input and abstract forms that fail for users who struggle with interoception and body awareness. By leveraging cutting-edge 3D visualization technology combined with LLM intelligence, we can create a solution that makes the invisible visible - translating internal physical sensations into external, communicable data that enhances both personal health awareness and clinical communication.

### Change Log

| Date | Version | Description | Author |
|------|---------|-------------|---------|
| 2025-10-01 | 1.0 | Initial PRD creation based on project brief and architecture | John (PM) |

## Requirements

### Functional

**FR1:** Users must be able to interact with a 3D human body model and select specific body parts by tapping
**FR2:** Users must be able to input pain levels using a simple 1-10 scale when a body part is selected
**FR3:** The system must call a secure edge function that forwards body part and pain level data to the SiliconFlow LLM API for analysis
**FR4:** Users must receive LLM-generated insights about their symptoms and potential patterns from the edge function response
**FR5:** The app must store all symptom entries with LLM analysis in CloudKit for persistent storage
**FR6:** Users must be able to view their symptom history with basic visualization of patterns over time
**FR7:** Users must authenticate using Apple ID for secure data association and synchronization
**FR8:** The app must automatically sync data across user's iOS devices using CloudKit
**FR9:** Users must be able to view simple trend analysis showing pain frequency and intensity patterns
**FR10:** The app must handle offline scenarios and sync when connectivity is restored
**FR11:** The edge function must manage API key security and implement request validation before calling SiliconFlow API

### Non Functional

**NFR1:** 3D model loading and interaction must complete within 2 seconds on iPhone 12 and newer devices
**NFR2:** Edge function responses (including LLM processing) must be received and displayed within 6 seconds of user input
**NFR3:** App crash rate must remain below 1% of user sessions
**NFR4:** All user data must be encrypted at rest using CloudKit's built-in encryption
**NFR5:** App must maintain 60fps performance during 3D model interaction
**NFR6:** Edge function must implement retry logic and rate limiting for LLM API calls
**NFR7:** App must support iOS 15+ for maximum device compatibility while maintaining 3D performance
**NFR8:** CloudKit operations must handle network failures gracefully with user-friendly error messages
**NFR9:** User data must remain private and not be shared with third parties without explicit consent
**NFR10:** App must meet Apple App Store guidelines for health and medical applications
**NFR11:** Edge function must not expose API keys in client-side code or responses
**NFR12:** All LLM API communication must be routed through secure edge functions with request validation

## User Interface Design Goals

### Overall UX Vision

The 3D Body Health Tracker will provide an intuitive, visually-guided experience that makes health tracking accessible to users with varying levels of body awareness and health literacy. The interface prioritizes simplicity, clarity, and emotional comfort - using calming colors, smooth animations, and clear visual feedback to reduce anxiety around health monitoring. The 3D body model serves as the primary interaction paradigm, eliminating the need for complex medical terminology or abstract forms while the LLM insights are presented in conversational, easy-to-understand language that empowers users rather than overwhelming them.

### Key Interaction Paradigms

- **Direct 3D Manipulation:** Users tap directly on the 3D body model to select areas of discomfort, making abstract physical sensations concrete and locatable
- **Progressive Disclosure:** Information is revealed gradually - starting with simple body part selection, then pain level, followed by insights - preventing cognitive overload
- **Visual Pattern Recognition:** Trends and patterns are displayed through simple charts and visualizations rather than raw data tables
- **Conversational Interface:** LLM insights are presented in a friendly, accessible tone that feels like a helpful health companion
- **Guided Discovery:** The app provides gentle prompts and suggestions to help users identify patterns they might miss on their own

### Core Screens and Views

- **3D Body Interaction Screen:** Main interface with rotatable 3D human body model that responds to touch and highlights selected regions
- **Pain Level Input Modal:** Simple slider or button interface for 1-10 pain intensity selection with visual feedback
- **LLM Insights Screen:** Displays AI-generated analysis and pattern recognition in an easy-to-read, conversational format
- **Symptom History Timeline:** Visual timeline showing previous entries with pain intensity visualization
- **Pattern Analysis Dashboard:** Simple charts showing frequency trends, common problematic areas, and temporal patterns
- **Settings & Preferences:** User profile, notification preferences, and app configuration options
- **Onboarding Flow:** Introduction to 3D interaction and pain level scale for first-time users

### Accessibility: WCAG AA

The app will meet WCAG AA accessibility standards including high contrast support, voiceover compatibility, adjustable text sizes, and clear focus indicators. Special attention will be given to motor accessibility for users who may have difficulty with precise touch interactions.

### Branding

Clean, medical-yet-approachable aesthetic with a calming color palette (soft blues, greens, neutral tones). The 3D body models should be anatomical but not graphic - more like educational illustrations. Typography should be clean and legible with appropriate sizing for health information. Visual style should feel professional and trustworthy while remaining warm and supportive.

### Target Device and Platforms: iPhone Only

Focused exclusively on iOS (iPhone) platform to optimize for the 3D performance requirements and maintain MVP simplicity. iPad support can be added in future iterations.

## Technical Assumptions

### Repository Structure: Monorepo

Single iOS Xcode project containing all source code, 3D assets, and configuration. This monorepo approach simplifies dependency management for a native iOS application and ensures all components work together seamlessly.

### Service Architecture

**CRITICAL DECISION** - Native iOS application with CloudKit backend and secure edge functions for LLM API proxy. This hybrid approach leverages Apple's ecosystem for data persistence while maintaining security through edge functions that prevent API key exposure and provide centralized request management.

### Testing Requirements

**CRITICAL DECISION** - Full Testing Pyramid including unit tests for business logic, integration tests for CloudKit and edge function communication, and UI automation tests for critical user journeys. Additional performance testing for 3D rendering and LLM response times.

### Additional Technical Assumptions and Requests

- **Language & Framework:** Swift 5.9+ with SwiftUI for native iOS development to ensure optimal 3D performance and Apple ecosystem integration
- **3D Engine:** SceneKit for 3D body model rendering and interaction - Apple's native framework providing best performance on iOS devices
- **Data Storage:** CloudKit for user data persistence and automatic synchronization across devices
- **Authentication:** Sign in with Apple for secure, privacy-first user authentication
- **LLM Integration:** Secure edge functions (Vercel/Cloudflare Workers) as proxy to SiliconFlow API to prevent API key exposure
- **Edge Function Language:** TypeScript/JavaScript for compatibility with major edge function platforms
- **Deployment:** Apple App Store for distribution with TestFlight for beta testing
- **CI/CD:** GitHub Actions for automated testing and build processes
- **Performance Monitoring:** Xcode Instruments and Crashlytics for performance and crash reporting
- **Asset Management:** Optimized 3D models with LOD (Level of Detail) for smooth performance across device range
- **Network:** URLSession with Combine framework for reactive networking and error handling
- **Caching:** In-memory caching for LLM responses and URLSession caching for repeated requests
- **Error Handling:** Comprehensive error states with user-friendly messages and retry mechanisms
- **Privacy:** Full compliance with Apple's privacy guidelines and App Store health app requirements
- **Security:** API keys and sensitive data stored securely, never exposed in client-side code

## Epic List

### Epic 1: Foundation & Core Infrastructure
Establish the iOS project structure, CloudKit integration, and basic authentication while delivering the initial 3D body interaction capability.

### Epic 2: LLM Integration & Symptom Analysis
Implement secure edge function communication with SiliconFlow API, pain level input interface, and initial LLM-powered symptom insights generation.

### Epic 3: Data Visualization & Pattern Recognition
Create symptom history timeline, basic pattern analysis charts, and user-friendly visualization of health trends over time.

### Epic 4: Polish & Optimization
Implement comprehensive error handling, performance optimization for 3D rendering, and final user experience refinements for App Store submission.

## Epic 1: Foundation & Core Infrastructure

Establish the complete technical foundation for the 3D Body Health Tracker, including project setup, authentication system, CloudKit data models, and the initial interactive 3D body model with basic touch interaction. This epic delivers the core infrastructure while providing users with their first taste of the innovative 3D health tracking experience.

### Story 1.1: Project Setup & Configuration
As a developer, I want to set up the iOS project with all necessary dependencies and configurations, so that the development team has a solid foundation for building the app.

#### Acceptance Criteria
1: Xcode project created with Swift 5.9+ and iOS 15+ deployment target
2: SceneKit and CloudKit capabilities enabled in project settings
3: Package dependencies configured for networking and error handling
4: Git repository initialized with proper .gitignore for iOS projects
5: Basic project structure created with Views, Models, Services, and ViewModels folders
6: Build configurations set up for Debug, Release, and Testing environments
7: Info.plist configured with necessary permissions and app metadata

### Story 1.2: Apple ID Authentication System
As a user, I want to sign in with my Apple ID, so that my health data is securely associated with my identity and syncs across my devices.

#### Acceptance Criteria
1: Sign in with Apple button implemented on launch screen
2: Authentication flow handles successful sign-in and provides user ID
3: Authentication state persisted across app launches using Keychain
4: User session management with proper sign-out functionality
5: Error handling for authentication failures with user-friendly messages
6: Authentication state accessible throughout the app via dependency injection
7: Mock authentication system available for testing purposes

### Story 1.3: CloudKit Data Models & Service Layer
As a user, I want my health data to be automatically saved and synced, so that I never lose my symptom history and can access it from any iOS device.

#### Acceptance Criteria
1: CloudKit container configured and connected to project
2: SymptomEntry record type defined with bodyPart, painLevel, timestamp, llmAnalysis, and userID fields
3: User record type defined with id, createdAt, preferredLanguage, and notificationsEnabled fields
4: CloudKit service layer implemented with save, fetch, and sync methods
5: Proper error handling for CloudKit operations with retry logic
6: Background sync configured for automatic data synchronization
7: Unit tests written for CloudKit service layer with mock responses

### Story 1.4: Basic 3D Body Model Integration
As a user, I want to see and interact with a 3D human body model, so that I can visually identify where I'm experiencing discomfort.

#### Acceptance Criteria
1: SceneKit 3D view integrated into main SwiftUI interface
2: Human body 3D model loaded and displayed with proper lighting and camera positioning
3: Touch gesture detection implemented for identifying body part taps
4: Basic body part highlighting when user taps on different regions
5: Camera controls implemented for rotating and zooming the 3D model
6: Performance optimized to maintain 60fps on iPhone 12 and newer devices
7: Fallback placeholder implemented for 3D model loading failures

### Story 1.5: Body Part Selection System
As a user, I want to select different body parts and see visual feedback, so that I can precisely indicate where I'm experiencing symptoms.

#### Acceptance Criteria
1: Body part mapping system created linking 3D model regions to identifiable body parts
2: Visual feedback system implemented for selected body parts (highlighting, color changes)
3: Body part selection state managed through ViewModel architecture
4: Selection persistence allows user to see current selection when returning to screen
5: Clear selection button provided to reset current selection
6: Accessibility support with VoiceOver announcements for body part selections
7: Error handling for invalid or ambiguous body part selections

## Epic 2: LLM Integration & Symptom Analysis

Implement the complete LLM-powered symptom analysis pipeline including secure edge function communication, pain level input interface, and AI-generated insights delivery. This epic delivers the core intelligence of the app, transforming simple body part selections and pain levels into meaningful health insights.

### Story 2.1: Edge Function Development
As a developer, I want to create secure edge functions that proxy requests to the SiliconFlow API, so that API keys remain secure and requests can be centrally managed.

#### Acceptance Criteria
1: Edge function project created with TypeScript/JavaScript for LLM API proxy
2: Request validation implemented to ensure proper data formatting and rate limiting
3: SiliconFlow API integration with GLM-4-32B model for symptom analysis
4: API key securely stored in edge function environment variables
5: Error handling implemented for API failures with appropriate error codes
6: Request/response logging for monitoring and debugging purposes
7: Unit tests written for edge function logic with mocked API responses
8: Edge function deployed to Vercel or Cloudflare Workers with custom domain

### Story 2.2: iOS LLM Service Integration
As a user, I want the app to analyze my symptoms and provide insights, so that I can understand patterns and potential causes of my discomfort.

#### Acceptance Criteria
1: iOS networking service created for communicating with edge functions
2: Request formatting implemented to send body part and pain level data to LLM
3: Response parsing implemented to extract insights from LLM analysis
4: Retry logic implemented for failed requests with exponential backoff
5: Request timeout handling with user-friendly error messages
6: In-memory caching implemented for repeated symptom analysis requests
7: Mock service implementation for testing without API calls
8: Error handling covers network failures, API errors, and malformed responses

### Story 2.3: Pain Level Input Interface
As a user, I want to input my pain level using a simple 1-10 scale, so that the LLM has context about the severity of my symptoms.

#### Acceptance Criteria
1: Modal view created for pain level input after body part selection
2: Visual pain scale implemented with numbered buttons (1-10) or slider interface
3: Real-time visual feedback showing selected pain level with color coding (green to red)
4: Pain level selection state managed through ViewModel
5: Submit button enabled only when pain level is selected
6: Cancel option to return to body selection without saving
7: Accessibility support with VoiceOver for pain level selection
8: Haptic feedback implemented for pain level selection

### Story 2.4: Symptom Entry Creation Workflow
As a user, I want to complete a full symptom entry workflow from body selection to saving insights, so that I can track my health patterns over time.

#### Acceptance Criteria
1: End-to-end workflow connecting body selection → pain level → LLM analysis → saving
2: Loading states implemented during LLM processing with progress indicators
3: Symptom entry creation combines body part, pain level, timestamp, and LLM analysis
4: Entry saved to CloudKit with proper user association
5: Success confirmation displayed after successful entry creation
6: Error handling for workflow failures with ability to retry or cancel
7: Workflow state persists through app backgrounding and foregrounding
8: Analytics tracking implemented for workflow completion rates

### Story 2.5: LLM Insights Display System
As a user, I want to see the AI-generated insights in a clear, readable format, so that I can understand what my symptoms might indicate and what patterns to watch for.

#### Acceptance Criteria
1: Dedicated insights view created to display LLM analysis results
2: Typography and formatting optimized for readability of medical information
3: Insights categorized into sections (possible causes, patterns, suggestions)
4: Option to save insights to favorites or share with healthcare providers
5: Timestamp displayed showing when analysis was generated
6: Error state displayed when insights are unavailable
7: Accessibility support with dynamic type sizing and high contrast modes
8: Option to regenerate insights if user wants different perspective

## Epic 3: Data Visualization & Pattern Recognition

Create comprehensive data visualization and pattern analysis features that help users understand their health trends over time. This epic transforms raw symptom data into actionable insights through intuitive charts, timelines, and pattern recognition.

### Story 3.1: Symptom History Timeline
As a user, I want to see a timeline of all my symptom entries, so that I can track how my symptoms have evolved over time.

#### Acceptance Criteria
1: Timeline view created showing chronological symptom entries
2: Each entry displays body part, pain level, date, and brief insight preview
3: Filtering options by date range, body part, or pain level severity
4: Scrolling implementation for long histories with performance optimization
5: Tap-to-expand functionality for viewing full insights of individual entries
6: Search functionality to find specific entries by keywords or body parts
7: Export functionality for sharing history with healthcare providers
8: Empty state displayed for new users with helpful getting-started guidance

### Story 3.2: Pain Intensity Visualization Charts
As a user, I want to see charts showing my pain levels over time, so that I can identify trends and improvements in my condition.

#### Acceptance Criteria
1: Line chart created showing pain intensity trends over selected time period
2: Multiple body parts can be displayed on same chart for comparison
3: Color coding used to differentiate between different body parts
4: Interactive chart with tap-to-show details for specific data points
5: Time period selection (1 week, 1 month, 3 months, 6 months, 1 year)
6: Average pain line displayed to show overall trend
7: Highlighting of pain spikes or significant changes
8: Accessibility support with chart descriptions and data table alternatives

### Story 3.3: Body Part Frequency Analysis
As a user, I want to see which body parts I report most frequently, so that I can focus on chronic problem areas.

#### Acceptance Criteria
1: Bar chart or heatmap showing frequency of symptom reports by body part
2: Color intensity indicates frequency or severity of reported symptoms
3: Clickable body parts filter the timeline to show only related entries
4: Most problematic areas highlighted with statistical significance
5: Comparison views showing current period vs. previous period
6: Export functionality for body part frequency reports
7: Insights generated about changing patterns over time
8: Empty state handling for users with limited data

### Story 3.4: Pattern Recognition Dashboard
As a user, I want the app to automatically identify patterns in my symptoms, so that I can discover correlations I might not notice myself.

#### Acceptance Criteria
1: Dashboard displaying automatically detected patterns and correlations
2: Time-based patterns (e.g., "headaches more common in mornings")
3: Activity correlations (e.g., "neck pain after long work sessions")
4. Severity trends showing improvement or worsening of conditions
5: Pattern confidence scores to indicate reliability of insights
6: Option to confirm or dismiss suggested patterns
7: Historical pattern tracking showing how patterns evolve
8: Notification system for significant new pattern discoveries

### Story 3.5: Data Export & Sharing Features
As a user, I want to export my health data for sharing with healthcare providers, so that my doctors can understand my symptom history and patterns.

#### Acceptance Criteria
1: PDF report generation including symptom history, charts, and patterns
2: Data export in CSV format for spreadsheet analysis
3: Email sharing functionality with secure attachment handling
4: Print-friendly layout for medical documentation
5: Date range selection for targeted data exports
6. Privacy controls allowing selective data sharing
7: Healthcare provider template for professional medical communication
8: Export preview showing exactly what will be shared before sending

## Epic 4: Polish & Optimization

Implement comprehensive error handling, performance optimization, accessibility improvements, and final user experience refinements to prepare the app for App Store submission. This epic ensures the app meets quality standards and delivers a polished, professional experience.

### Story 4.1: Comprehensive Error Handling
As a user, I want the app to handle errors gracefully and help me recover from problems, so that technical issues don't interrupt my health tracking.

#### Acceptance Criteria
1: Network error handling with retry mechanisms and offline mode support
2: CloudKit sync error handling with conflict resolution strategies
3: LLM API failure handling with fallback responses and user notifications
4: 3D model loading error handling with retry and fallback options
5: Graceful degradation when features are unavailable
6: User-friendly error messages with suggested actions
7: Error reporting system for debugging and improvement
8: Recovery workflows for common error scenarios

### Story 4.2: Performance Optimization
As a user, I want the app to be fast and responsive, so that I can quickly record symptoms and view insights without waiting.

#### Acceptance Criteria
1: 3D model optimization with LOD (Level of Detail) for smooth rendering
2: Image and asset compression to reduce app download size
3: Memory usage optimization to prevent crashes on older devices
4: Startup time optimization to meet App Store guidelines
5: Background processing for data sync and analysis
6: Caching strategies to reduce network requests and improve responsiveness
7: Performance monitoring and analytics implementation
8: Battery usage optimization for minimal impact on device battery life

### Story 4.3: Accessibility Enhancements
As a user with accessibility needs, I want the app to be fully usable with assistive technologies, so that I can track my health regardless of my abilities.

#### Acceptance Criteria
1: VoiceOver navigation support for all screens and interactions
2: Dynamic type support with scalable text sizes
3: High contrast mode support for users with visual impairments
4: Motor accessibility features for users with difficulty with precise touch
5: Closed captions or visual indicators for audio feedback
6: Reduced motion options for users sensitive to animations
7: Color blind friendly design with patterns and icons in addition to colors
8: Accessibility audit completed with WCAG AA compliance verification

### Story 4.4: User Experience Polish
As a user, I want the app to feel polished and professional, so that I trust it with my health information and enjoy using it daily.

#### Acceptance Criteria
1: Smooth animations and transitions between screens
2: Consistent design language and visual hierarchy throughout app
3: Loading states and progress indicators for all async operations
4: Empty states and onboarding guidance for new users
5: Success celebrations and positive reinforcement for health tracking
6: Intuitive navigation with clear back buttons and menu organization
7: Contextual help and tooltips for complex features
8: Final testing on various iPhone models and screen sizes

### Story 4.5: App Store Preparation
As a developer, I want to prepare the app for App Store submission, so that it meets all requirements and can be successfully published.

#### Acceptance Criteria
1: App Store metadata prepared including description, keywords, and screenshots
2: Privacy policy and terms of service created and implemented
3: App Store Review Guidelines compliance verification
4: Health app specific requirements and disclaimers implemented
5: Beta testing setup with TestFlight for external user feedback
6: App signing and distribution certificates configured
7: App Store Connect setup with version management
8: Final quality assurance testing completed with no critical bugs

## Next Steps

### UX Expert Prompt
Create detailed UX specifications and design system for the 3D Body Health Tracker, focusing on accessibility for users with body perception disorders, intuitive 3D interaction patterns, and clear presentation of complex health insights. Use the PRD as input and deliver comprehensive wireframes, interaction patterns, and visual design guidelines.

### Architect Prompt
Implement the technical architecture for the 3D Body Health Tracker based on the PRD requirements, including SceneKit 3D integration, CloudKit data persistence, secure edge function development for LLM API communication, and comprehensive testing strategy. Focus on performance optimization for 3D rendering and secure handling of health data.