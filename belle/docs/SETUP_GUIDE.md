# Belle iOS App - Developer Setup Guide

This guide provides step-by-step instructions for setting up the Belle iOS app development environment, including CloudKit configuration and 3D model integration.

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [CloudKit Setup](#cloudkit-setup)
3. [3D Model Integration](#3d-model-integration)
4. [Testing CloudKit](#testing-cloudkit)
5. [Performance Profiling](#performance-profiling)
6. [Troubleshooting](#troubleshooting)

---

## Prerequisites

- Xcode 15.0+
- iOS 17.0+ deployment target
- Apple Developer Account (free or paid)
- macOS 14.0+ (Sonoma or later)
- iPhone, iPad, or iOS Simulator for testing

### Initial Setup

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd belle
   ```

2. **Open the project**
   ```bash
   open belle.xcodeproj
   ```

3. **Verify Xcode settings**
   - Target SDK: iOS 17.0+
   - Bundle Identifier: `com.wenjiaqi.belle`
   - Team: Select your Apple Developer account

---

## CloudKit Setup

CloudKit is required for data persistence and synchronization across devices.

### Step 1: Enable CloudKit in Xcode

1. Select the `belle` project in the Project Navigator
2. Select the `belle` target
3. Go to the **Signing & Capabilities** tab
4. Click **+ Capability**
5. Add **iCloud** capability
6. Check the box for **CloudKit**
7. Ensure the container configuration is added to your entitlements file

### Step 2: Create CloudKit Container

1. **Sign in to CloudKit Dashboard**
   - Go to [https://icloud.developer.apple.com](https://icloud.developer.apple.com)
   - Sign in with your Apple Developer account

2. **Create a new container**
   - Click **Containers** in the left sidebar
   - Click the **+** button (or "Add Container")
   - Enter Container ID: `iCloud.com.wenjiaqi.belle`
   - Container Type: **Private Database**
   - Click **Create**

3. **Select Development Environment**
   - For initial development, use the **Development** environment
   - The Development environment doesn't count toward CloudKit quotas
   - Before App Store submission, you'll need to configure **Production**

4. **Wait for Provisioning**
   - Container creation may take 2-5 minutes
   - You'll receive an email when provisioning is complete
   - The container status will change from "Provisioning" to "Active"

### Step 3: Configure Record Types

In the CloudKit Dashboard, create the following record types:

#### SymptomEntry Record Type

| Field Name | Type | Required | Notes |
|-----------|------|----------|-------|
| id | String/UUID | ✅ | Primary key |
| bodyPart | String | ✅ | Body part name |
| painLevel | Int | ✅ | 1-10 scale |
| timestamp | Date/DateTime | ✅ | Entry timestamp |
| llmAnalysis | String | ✅ | AI analysis text |
| userID | String | ✅ | User identifier |

**Index Configuration:**
- Queryable: `userID`, `timestamp`
- Sortable: `timestamp` (descending)

#### PatternAnalysis Record Type

| Field Name | Type | Required | Notes |
|-----------|------|----------|-------|
| id | String/UUID | ✅ | Primary key |
| userID | String | ✅ | User identifier |
| pattern | String | ✅ | Pattern description |
| confidence | Double | ✅ | 0.0-1.0 range |
| timeframe | String | ✅ | Time period |
| relatedBodyParts | String[List] | ✅ | Array of body parts |
| createdAt | Date/DateTime | ✅ | Creation timestamp |

**Index Configuration:**
- Queryable: `userID`, `createdAt`
- Sortable: `createdAt` (descending)

#### User Record Type

| Field Name | Type | Required | Notes |
|-----------|------|----------|-------|
| id | String | ✅ | Primary key (Apple ID) |
| createdAt | Date/DateTime | ✅ | Account creation |
| preferredLanguage | String | ❌ | e.g., "en-US" |
| notificationsEnabled | Int/Bool | ❌ | 0 or 1 |

### Step 4: Verify Entitlements

Your `belle/belle.entitlements` file should contain:

```xml
<key>com.apple.developer.icloud-container-identifiers</key>
<array>
    <string>iCloud.com.wenjiaqi.belle</string>
</array>
<key>com.apple.developer.icloud-services</key>
<array>
    <string>CloudKit</string>
</array>
```

### Step 5: Test CloudKit Connection

Build and run the app on a physical device (CloudKit doesn't work in simulator):

```bash
# Build for device
xcodebuild -project belle.xcodeproj -scheme belle -configuration Debug build

# Or run from Xcode with a physical device connected
```

Check the Xcode console for:
```
☁️ [CloudKitService] Initialized with container: iCloud.com.wenjiaqi.belle
✅ [CloudKitService] Account status: 0 (available)
```

If you see `❌ CloudKit Container Configuration Error`, see [Troubleshooting](#troubleshooting).

---

## 3D Model Integration

The Belle app uses USDZ (Universal Scene Description) 3D body models for anatomical visualization.

### Option A: Use Real USDZ Models (Recommended for Production)

#### Step 1: Obtain USDZ Files

**Option 1: Download Free Models**
- [Sketchfab - Anatomical Models](https://sketchfab.com/search?q=anatomical&type=models)
- [TurboSquid - Human Anatomy](https://www.turbosquid.com/Search/3D-Models/human-anatomy)
- [Free3D - Medical Models](https://www.free3d.com/3d-models/medical)

**Option 2: Create Custom Models**
- Use [Blender](https://www.blender.org/) to create custom anatomical models
- Export as USDZ using [Reality Converter](https://developer.apple.com/documentation/realitykit/creating_usdz_files/) or [xcrun](https://developer.apple.com/documentation/arkit/creating_3d_content_for_usdz_augmented_reality)

#### Step 2: Convert to USDZ Format

If you have OBJ/FBX files, convert them to USDZ:

```bash
# Using Reality Converter (macOS app)
# Or command line:
xcrun usdz_converter input.obj output.usdz
```

#### Step 3: Add Models to Xcode Project

1. Create a `Resources` folder in your project (if it doesn't exist):
   ```bash
   mkdir -p belle/Resources
   ```

2. Copy USDZ files to the Resources folder:
   ```bash
   cp ~/Downloads/human_body_male.usdz belle/Resources/
   cp ~/Downloads/human_body_female.usdz belle/Resources/
   cp ~/Downloads/human_body_neutral.usdz belle/Resources/
   ```

3. **Add files to Xcode project**
   - In Xcode, right-click on `belle` folder
   - Select **Add Files to "belle"...**
   - Navigate to and select the USDZ files
   - ✅ Check **"Copy items if needed"**
   - ✅ Check **"Add to target: belle"**
   - Click **Add**

4. **Verify Target Membership**
   - Select the USDZ files in Xcode
   - In the File Inspector (⌘⌥1)
   - Ensure **"Target Membership: belle"** is checked

#### Step 4: Verify Model Loading

Build and run the app. Check console for:

```
✅ [Body3DModelLoader] Preferred bundled model loaded successfully
🔍 [Body3DModelLoader] Model name: (null)
🔍 [Body3DModelLoader] Model children: 15
```

### Option B: Use Fallback Model (Current Implementation)

The app includes a procedural fallback model created with SceneKit primitives. This is functional for development and testing.

**Pros:**
- No external dependencies
- Fast loading
- Consistent appearance
- Works offline

**Cons:**
- Simplified anatomy (cylinders and spheres)
- Less realistic than USDZ models
- Limited detail

The fallback model includes:
- 6 main body parts (torso, head, arms, legs)
- 22 invisible hit-test regions for detailed body part detection
- Medical illustration styling with blue/teal colors

---

## Testing CloudKit

### Prerequisites for Testing

- **Physical device required** - CloudKit doesn't work in iOS Simulator
- **iCloud signed in** - Device Settings → Apple ID → iCloud
- **Network connection** - Wi-Fi or cellular

### Manual Testing Steps

#### Test 1: Account Status Check

```swift
let cloudKitService = CloudKitService()
let isAvailable = try await cloudKitService.checkAccountStatus()
print("CloudKit available: \(isAvailable)")
```

Expected output: `CloudKit available: true`

#### Test 2: Save Symptom Entry

```swift
let entry = SymptomEntry(
    id: UUID(),
    bodyPart: "head",
    painLevel: 5,
    timestamp: Date(),
    llmAnalysis: "Test analysis",
    userID: "test-user-id"
)

try await cloudKitService.saveSymptomEntry(entry)
print("✅ Entry saved to CloudKit")
```

Expected output: `✅ SymptomEntry saved successfully to CloudKit`

#### Test 3: Fetch Symptom Entries

```swift
let entries = try await cloudKitService.fetchSymptomEntries(for: "test-user-id")
print("✅ Fetched \(entries.count) entries")
```

Expected output: `✅ Fetched 1 entries`

#### Test 4: CloudKit Dashboard Verification

1. Go to [CloudKit Dashboard](https://icloud.developer.apple.com)
2. Select your container: `iCloud.com.wenjiaqi.belle`
3. Click **Data** → **Development** → **Private Database**
4. Click on **SymptomEntry** record type
5. Verify your test entry appears in the list

### Automated Testing

The app includes mock services for testing without CloudKit:

```swift
// In belle/belleApp.swift
#if DEBUG
let cloudKitService = MockCloudKitService()
#else
let cloudKitService = CloudKitService()
#endif
```

The mock service provides in-memory data for development.

---

## Performance Profiling

### Tools

- **Instruments** - Built-in Xcode profiling tool
- **PerformanceMonitor** - Custom performance tracking in the app

### Profiling 3D Rendering

#### Step 1: Build for Release

```bash
xcodebuild -project belle.xcodeproj -scheme belle \
  -configuration Release \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  build
```

#### Step 2: Launch Instruments

```bash
# Open Instruments
open -a Instruments

# Or from Xcode: Product → Profile (⌘I)
```

#### Step 3: Select Profile Template

Choose **Time Profiler** for CPU analysis or **Core Animation** for rendering performance.

#### Step 4: Record Performance

1. Click the red **Record** button
2. Navigate to the 3D body view in the app
3. Rotate and interact with the model
4. Click **Stop** after 30-60 seconds

#### Step 5: Analyze Results

Look for:
- **High CPU usage** in `SCNView` rendering
- **Frame drops** (below 60 FPS)
- **Memory allocations** during model loading
- **Expensive calls** on the main thread

### Performance Optimization Tips

1. **Reduce geometry complexity** - Use USDZ models with <50k polygons
2. **Disable expensive rendering features** - Antialiasing, shadows
3. **Use LOD (Level of Detail)** - Simplify distant objects
4. **Optimize materials** - Reduce transparency, use simple lighting
5. **Texture compression** - Use PVR or ASTC formats

---

## Troubleshooting

### Issue: "Bad Container" Error

**Error Message:**
```
❌ Failed to set up CloudKit subscriptions: <CKError: "Bad Container" (5/1014);
"Couldn't get container configuration from the server for container
'iCloud.com.wenjiaqi.belle'">
```

**Cause:** CloudKit container not configured in Apple Developer Portal

**Solution:**
1. Follow [CloudKit Setup](#cloudkit-setup) steps
2. Verify container ID matches exactly: `iCloud.com.wenjiaqi.belle`
3. Wait 2-5 minutes for container provisioning
4. Clean build folder: `Product → Clean Build Folder (⇧⌘K)`
5. Rebuild and run

### Issue: "No iCloud Account"

**Error Message:**
```
❌ No iCloud account found. Please sign in to iCloud in Settings.
```

**Cause:** Device not signed into iCloud

**Solution:**
1. Open iOS Settings → Apple ID → iCloud
2. Sign in with Apple ID
3. Enable iCloud Drive
4. Restart the app

### Issue: USDZ Models Not Loading

**Error Message:**
```
⚠️ [Body3DModelLoader] Model not found: human_body_male.usdz
❌ [Body3DModelLoader] No bundled models found, will use fallback
```

**Cause:** USDZ files not in app bundle or target membership incorrect

**Solution:**
1. Verify files are in Xcode project navigator
2. Check target membership: Select file → File Inspector → Target Membership
3. Verify build phases: Target → Build Phases → Copy Bundle Resources
4. Clean and rebuild

### Issue: Low FPS (<30)

**Symptoms:**
- Choppy animations
- Frame drops when rotating 3D model
- Performance warnings in console

**Solutions:**
1. **Reduce PerformanceMonitor overhead** (already implemented)
   - `preferredFramesPerSecond` reduced from 30 to 10
   - Memory checks reduced from every 30 to every 60 frames

2. **Optimize SceneKit rendering**
   - Use `.transparency = 1.0` (no transparency calculation)
   - Use `.lightingModel = .blinn` (more efficient)
   - Disable antialiasing: `sceneView.antialiasingMode = .none`

3. **Profile with Instruments**
   - Identify bottlenecks
   - Optimize geometry creation (move to background thread)
   - Reduce scene complexity

### Issue: CloudKit "Request Rate Limited"

**Error Message:**
```
❌ CloudKit request rate limited. Please try again later.
```

**Cause:** Too many requests in short time period

**Solution:**
1. Implement request throttling
2. Use batch operations instead of individual saves
3. Cache data locally
4. Reduce sync frequency

---

## Next Steps

### For Development

1. **Set up CloudKit** - Follow [CloudKit Setup](#cloudkit-setup)
2. **Test mock services** - Verify functionality with `MockCloudKitService`
3. **Add USDZ models** - Optional, see [3D Model Integration](#3d-model-integration)
4. **Profile performance** - Use Instruments before committing changes

### For Production

1. **Create Production CloudKit container**
   - Select **Production** environment in CloudKit Dashboard
   - Test with production data
   - Verify no quota issues

2. **Add real USDZ models**
   - Source or create anatomical models
   - Convert to USDZ format
   - Test on target devices

3. **Performance optimization**
   - Profile on low-end devices (iPhone SE, iPad mini)
   - Implement progressive loading
   - Add LOD system

4. **Security and privacy**
   - Review CloudKit data types
   - Implement data minimization
   - Add user consent flows
   - Test with Apple's App Review guidelines

---

## Additional Resources

### Apple Documentation

- [CloudKit Overview](https://developer.apple.com/library/archive/documentation/DataManagement/Conceptual/CloudKitQuickStart/)
- [SceneKit Documentation](https://developer.apple.com/documentation/scenekit)
- [Creating USDZ Files](https://developer.apple.com/documentation/arkit/creating_3d_content_for_usdz_augmented_reality)
- [Performance Tips](https://developer.apple.com/documentation/xcode/improving-your-app-s-performance)

### Tools

- [CloudKit Dashboard](https://icloud.developer.apple.com)
- [Reality Converter](https://apps.apple.com/us/app/reality-converter/id1510162518)
- [Blender](https://www.blender.org/) - 3D model creation
- [USDZ Converter](https://developer.apple.com/documentation/realitykit/creating_usdz_files/)

### Community Resources

- [Stack Overflow - CloudKit Tag](https://stackoverflow.com/questions/tagged/cloudkit)
- [Hacking with Swift - CloudKit Tutorial](https://www.hackingwithswift.com/quick-start/swift-data/how-to-configure-cloudkit-sync-in-swiftdata)
- [WWDC Videos - CloudKit](https://developer.apple.com/videos/search?q=cloudkit)

---

## Support

If you encounter issues not covered in this guide:

1. **Check the logs** - Use `Console.app` to view device logs
2. **Search GitHub Issues** - Check for similar reported issues
3. **Create a new issue** - Include error messages, steps to reproduce, and device info
4. **Apple Developer Forums** - Search [CloudKit forums](https://developer.apple.com/forums/)

---

**Last Updated:** 2025-01-31
**App Version:** 1.0
**iOS Target:** 17.0+
