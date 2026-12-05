# Performance Fix Implementation - Phase 1 Complete

**Date**: 2026-01-31
**Status**: ✅ BUILD SUCCEEDED - Ready for Testing

## Problem Summary

The app was experiencing severe performance issues:
- **FPS**: 9-10 FPS (should be 25-30+)
- **Loading**: 3x retry loops causing 9+ failed attempts
- **Memory**: 133.5 MB usage
- **PerformanceMonitor overhead**: CADisplayLink + kernel calls adding CPU load

## Phase 1 Fixes Implemented (All Critical)

### 1. ✅ Fixed Retry Loop Logic (Body3DModelLoader.swift:124-146)

**What was wrong:**
- The retry loop was running **after** checking if USDZ files exist
- This caused 3 failed attempts × 3 retries = 9 wasted failures
- Each attempt had 1-second delays

**What was fixed:**
```swift
private func loadWithRetry(strategy: LoadingStrategy) async throws -> SCNNode {
    // Check BEFORE retrying if USDZ files don't exist
    if strategy == .bundled && !Self.hasBundledModels {
        print("ℹ️ [Body3DModelLoader] Skipping bundled model load (no USDZ files exist)")
        throw BodyModelError.modelFileNotFound("No bundled 3D models found")
    }

    // Only retry network errors, NOT "file not found" errors
    if case BodyModelError.modelFileNotFound = error {
        throw error  // Don't retry missing files
    }
}
```

**Impact:** Should eliminate 9+ failed loading attempts on every launch

---

### 2. ✅ Added Direct Loading Path (Body3DModelLoader.swift:108-119)

**What was added:**
```swift
/// Direct loading path that bypasses retry loops when USDZ files don't exist
/// This is the optimal path when no bundled models are available
func loadBodyModelDirect() async throws -> SCNNode {
    print("🚀 [Body3DModelLoader] Direct loading: skipping bundled model checks")

    // If no USDZ files exist, go straight to fallback
    guard Self.hasBundledModels else {
        print("ℹ️ [Body3DModelLoader] No USDZ files, using fallback directly")
        return try await createFallbackModel()
    }

    // Otherwise try normal loading
    return try await loadBodyModel(preferredStrategy: .bundled)
}
```

**Impact:** Skips all retry logic when USDZ files don't exist

---

### 3. ✅ Changed Material Lighting Model (Body3DModelLoader.swift:319-337)

**What was changed:**
```swift
// BEFORE: Expensive lighting calculations
material.lightingModel = .blinn  // Requires specular, ambient, shininess calculations

// AFTER: No lighting calculations (fastest)
material.lightingModel = .constant  // No lighting, just shows color
material.isDoubleSided = false  // Only render front faces
```

**Impact:** Eliminates per-vertex/per-fragment lighting calculations

---

### 4. ✅ Simplified Lighting (SceneKitView.swift:72-81)

**What was changed:**
```swift
// BEFORE: Ambient + Key directional light
let ambientLight = SCNNode()
ambientLight.light!.color = UIColor(white: 0.4, alpha: 1.0)

let keyLight = SCNNode()
keyLight.light!.type = .directional
keyLight.light!.color = UIColor(white: 0.8, alpha: 1.0)

// AFTER: Ambient only (brighter)
let ambientLight = SCNNode()
ambientLight.light!.color = UIColor(white: 0.7, alpha: 1.0)
// REMOVED: Directional lights
```

**Impact:** No expensive directional lighting calculations

---

### 5. ✅ Prevented SwiftUI View Recreation (SceneKitView.swift:14, 47-51)

**What was added:**
```swift
@State private var hasLoadedModel = false  // NEW: Prevent reloads

func makeUIView(context: Context) -> SCNView {
    // ... setup code ...

    // Only load if not already loaded
    if !hasLoadedModel {
        loadBodyModelAsync(scnView, context: context)
        hasLoadedModel = true
    }

    return scnView
}
```

**Impact:** Prevents model reloading when SwiftUI recreates views

---

### 6. ✅ Disabled PerformanceMonitor (SceneKitView.swift:94-142)

**What was changed:**
```swift
// BEFORE: PerformanceMonitor running at 10 FPS
// - CADisplayLink callbacks every 100ms
// - Mach kernel calls for memory stats
// - FPS calculations every second

// AFTER: Completely disabled
print("⚠️ PerformanceMonitor DISABLED for testing (remove overhead)")
// All monitoring code commented out
```

**Impact:** Eliminates CADisplayLink overhead + kernel call overhead

---

### 7. ✅ Updated Load Call (SceneKitView.swift:172-185)

**What was changed:**
```swift
// BEFORE: Normal loading with retry loops
let modelNode = try await modelLoader.loadBodyModel()

// AFTER: Direct loading bypasses retries
let modelNode = try await modelLoader.loadBodyModelDirect()
```

**Impact:** Uses optimized loading path

---

### 8. ✅ Added Node Optimizations (SceneKitView.swift:188-204)

**What was added:**
```swift
private func addModelToScene(_ modelNode: SCNNode, scnView: SCNView) {
    // ... existing code ...

    // Apply rendering optimizations to all nodes
    modelNode.enumerateChildNodes { node, _ in
        node.castsShadow = false  // Disable shadow rendering
        node.geometry?.subdivisionLevel = 0  // No subdivision for performance
    }

    scnView.scene?.rootNode.addChildNode(modelNode)
    print("✅ Model added to scene with \(modelNode.childNodes.count) nodes (optimized)")
}
```

**Impact:** Disables expensive shadow rendering and geometry subdivision

---

## Expected Results

After these fixes, we should see:

### Loading Performance
- ✅ **Only 1 loading attempt** (not 3)
- ✅ **No "Maximum retry" errors**
- ✅ **Direct to fallback** when no USDZ files exist
- ✅ **App loads in <2 seconds** (not struggling)

### Rendering Performance
- ✅ **FPS returns to 25-30** (currently 9-10)
- ✅ **No CADisplayLink overhead**
- ✅ **No lighting calculations** (`.constant` material)
- ✅ **No directional lights**
- ✅ **No shadow rendering**

### Memory
- ✅ **Memory usage reduced** (from 133.5 MB)

---

## Files Modified

1. **belle/Services/Body3DModelLoader.swift**
   - Modified `loadWithRetry()` to check `hasBundledModels` BEFORE retrying
   - Added `loadBodyModelDirect()` method
   - Changed material lighting model to `.constant`

2. **belle/Views/SceneKitView.swift**
   - Added `hasLoadedModel` flag to prevent reloads
   - Simplified lighting to ambient only
   - Disabled PerformanceMonitor temporarily
   - Added node optimizations (no shadows, no subdivision)
   - Updated to use `loadBodyModelDirect()`

---

## Testing Instructions

### 1. Build and Run
```bash
xcodebuild -project belle.xcodeproj -scheme belle -configuration Debug build
```

### 2. Check Console Logs
Look for:
- ✅ `🚀 [Body3DModelLoader] Direct loading: skipping bundled model checks`
- ✅ `ℹ️ [Body3DModelLoader] No USDZ files, using fallback directly`
- ✅ `✅ Using ambient-only lighting for maximum performance`
- ✅ `⚠️ PerformanceMonitor DISABLED for testing (remove overhead)`
- ✅ `✅ Model added to scene with X nodes (optimized)`

### 3. What Should NOT Appear
- ❌ `Loading attempt failed: 3D model file 'No bundled 3D models found' not found`
- ❌ `❌ [Body3DModelLoader] Load failed: Maximum retry attempts exceeded`
- ❌ Multiple retry attempts

### 4. Performance Validation
- FPS should be **25-30** (not 9-10)
- Model should load **instantly** (no 3-second delays)
- No stuttering or lag

---

## Phase 2 (If Still Slow)

If FPS is still below 25, we can:

1. **Reduce node count** - Remove some hit test regions (currently 28 nodes)
2. **Profile with Instruments** - Find actual bottleneck
3. **Consider RealityKit** - SceneKit is in maintenance mode

---

## Success Criteria

- [x] Build succeeds
- [ ] Only 1 model loading attempt (verified in logs)
- [ ] FPS returns to 25-30 (need testing)
- [ ] No "Maximum retry" errors (need testing)
- [ ] App loads in <2 seconds (need testing)

---

## References

- Original issue analysis: `CRITICAL_PERFORMANCE_ISSUE.md`
- Body3DModelLoader: `belle/Services/Body3DModelLoader.swift:124-146`
- SceneKitView: `belle/Views/SceneKitView.swift:72-81`
- SceneKit deprecation: [WWDC 2025 Viewing Guide](https://useyourloaf.com/blog/wwdc-2025-viewing-guide/)
