# Known Pitfalls - Belle iOS App

This document details errors Claude has made in this project to avoid repeating them.

## Performance Pitfalls

**❌ Problem**: Retry logic causing 9+ failed loading attempts
- **Root Cause**: Retry loop ran AFTER checking if USDZ files exist
- **Fix Applied**: Check `hasBundledModels` BEFORE retrying
- **Lesson Learned**: Always validate preconditions before retry loops
- **Reference**: `PERFORMANCE_FIX_IMPLEMENTATION.md` (Phase 1, Fix #1)

**❌ Problem**: FPS degraded to 9-10 (should be 25-30+)
- **Root Causes**:
  - Expensive lighting calculations (`.blinn` material)
  - PerformanceMonitor overhead (CADisplayLink + kernel calls)
  - Directional lights rendering
  - Shadow rendering enabled
- **Fix Applied**:
  - Changed material to `.constant` (no lighting)
  - Disabled PerformanceMonitor
  - Simplified to ambient-only lighting
  - Disabled shadow rendering
- **Lesson Learned**: SceneKit performance requires careful resource management
- **Reference**: `PERFORMANCE_FIX_IMPLEMENTATION.md` (Phase 1, Fixes #3, #4, #6, #8)

**❌ Problem**: Model reloading when SwiftUI recreates views
- **Root Cause**: No flag to prevent reload on `makeUIView` recall
- **Fix Applied**: Added `hasLoadedModel` state flag
- **Lesson Learned**: SwiftUI can recreate views; need guards against re-initialization
- **Reference**: `PERFORMANCE_FIX_IMPLEMENTATION.md` (Phase 1, Fix #5)

## Swift Concurrency Pitfalls

**❌ Problem**: Test failures due to MainActor isolation
- **Root Cause**: `Body3DModelLoader` and `BodyPartDetector` not marked `@MainActor`
- **Fix Applied**: Added `@MainActor` to both classes
- **Lesson Learned**: SceneKit/UI manipulation MUST be on main thread
- **Reference**: `TEST_FIX_IMPLEMENTATION_REPORT.md` (Fixes #1, #2)

**❌ Problem**: Test timing issues with async operations
- **Root Cause**: Tests didn't wait for state propagation
- **Fix Applied**: Added explicit `Task.sleep()` delays (50-100ms)
- **Lesson Learned**: Swift Concurrency requires explicit async handling in tests
- **Reference**: `TEST_FIX_IMPLEMENTATION_REPORT.md` (Fixes #3, #4)

**❌ Problem**: MainActor isolation warning for default parameter
- **Root Cause**: `BodyPartSelectionViewModel.init(taxonomy: .shared)` with `.shared` being `@MainActor`
- **Fix Applied**: Split into designated + convenience initializers
- **Lesson Learned**: Default parameters with `@MainActor` values require special handling
- **Reference**: `COMPILER_WARNINGS_AND_RETRY_FIX.md` (Fix #5)

## Error Handling Pitfalls

**❌ Problem**: "Maximum retry attempts exceeded" error
- **Root Cause**: Error severity mapping caused critical errors (0 retries allowed)
- **Fix Applied**: Replaced with simple counter-based retry logic
- **Lesson Learned**: Error severity systems can be complex; simple counters are more reliable
- **Reference**: `COMPILER_WARNINGS_AND_RETRY_FIX.md` (Fix #1)

**❌ Problem**: Stale error message shown when fallback succeeds
- **Root Cause**: `errorMessage` not cleared before attempting fallback
- **Fix Applied**: Added `errorMessage = nil` before fallback attempt
- **Lesson Learned**: Clear error state before recovery attempts
- **Reference**: `ERROR_MESSAGE_FIX_SUMMARY.md`

## Testing Pitfalls

**❌ Problem**: Device compatibility check blocking fallback model in tests
- **Root Cause**: `checkDeviceCompatibility()` threw error during testing
- **Fix Applied**: Added `isTestingMode` flag to bypass check
- **Lesson Learned**: Hardware checks don't make sense in simulator; add testing mode
- **Reference**: `BODY3D_FIX_COMPLETED.md`

**❌ Problem**: Hit testing race conditions
- **Root Cause**: Tests interacted with scenes before rendering completed
- **Fix Applied**: Added 50ms delay for SceneKit rendering in `setUp()`
- **Lesson Learned**: SceneKit rendering is asynchronous; needs explicit wait
- **Reference**: `TEST_FIX_IMPLEMENTATION_REPORT.md` (Fix #4)

## Code Quality Pitfalls

**❌ Problem**: Unnecessary nil coalescing operator
- **Issue**: Used `?? ""` on `localizedDescription` (returns `String`, not `String?`)
- **Fix Applied**: Removed unnecessary operator
- **Lesson Learned**: Understand return types before adding operators
- **Reference**: `COMPILER_WARNINGS_AND_RETRY_FIX.md` (Fix #2)

**❌ Problem**: Unused variables
- **Issue**: Multiple instances of declared but unused variables
- **Fix Applied**: Removed unused variables
- **Lesson Learned**: Clean code means no dead code
- **Reference**: `COMPILER_WARNINGS_AND_RETRY_FIX.md` (Fixes #3, #4)

## Architecture Pitfalls

**❌ Problem**: Inconsistent resilience patterns
- **Issue**: CloudKit has robust retry, EdgeFunction has no retry
- **Status**: IDENTIFIED BUT NOT FIXED
- **Recommendation**: Add retry logic to EdgeFunctionService
- **Reference**: Edge Function agent analysis output

## How to Use This Section

Before making changes:
1. **Check this section first** - see if similar issues have been documented
2. **Review the referenced fix report** - understand root cause and solution
3. **Apply the lesson learned** - avoid repeating the mistake
4. **Add new entries** - when you make a mistake, document it here

When adding new pitfalls:
1. Include **Problem**, **Root Cause**, **Fix Applied**
2. State the **Lesson Learned** clearly
3. **Reference** the documentation or commit that fixed it
4. Use the same format as existing entries for consistency
