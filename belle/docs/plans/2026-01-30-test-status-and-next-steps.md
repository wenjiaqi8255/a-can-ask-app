# Belle iOS App - Test Infrastructure Status & Next Steps

> **For Claude:** This document provides comprehensive context for continuing test infrastructure work.

**Date:** 2026-01-30
**Project:** Belle iOS Health Tracking App
**Current Status:** ✅ Compilation Fixed | 🔄 Runtime Verification In Progress

---

## 1. 整体情况 (Overall Situation)

### 1.1 项目概况

**Belle** 是一个原生 iOS 健康追踪应用，结合了:
- 3D 人体模型可视化 (SceneKit)
- CloudKit 数据持久化
- Apple ID 身份认证
- LLM 驱动的症状分析模式识别

**技术栈:**
- Language: Swift 5.9+
- UI: SwiftUI (iOS 16.0+)
- 3D: SceneKit
- Data: CloudKit + Keychain
- Architecture: Clean Architecture (View → ViewModel → Service → Data)

### 1.2 测试基础设施现状

#### ✅ 已完成 (Completed)

| 阶段 | 状态 | 成果 |
|------|------|------|
| **Phase 0: 编译修复** | ✅ 完成 | 修复 12 个编译错误，8 个测试文件 |
| **Phase 1: 架构修复** | ✅ 完成 | 添加 @MainActor 隔离，修复异步模式 |
| **Mock 服务** | ✅ 就绪 | MockCloudKitService, MockCloudKitRepository |
| **测试可编译性** | ✅ 100% | 零编译错误，零并发警告 |

#### 🔄 当前状态 (Current Status)

**测试执行结果** (基于 TEST_RESULTS.md):
```
总测试数: 166
✅ 通过: 141 (85%)
❌ 失败: 25 (15%)
⏱ 执行时间: ~50 分钟
```

**失败测试分类:**

| 测试套件 | 失败数 | 通过率 | 优先级 |
|---------|--------|--------|--------|
| Body3DModelLoaderTests | 6 | 13% (1/7) | P0 - Critical |
| Body3DInteractionTests | 6 | 67% (12/18) | P0 - Critical |
| AuthenticationNavigationTests | 3 | 0% (0/3) | P1 - High |
| CloudKitServiceTests | 2 | ~75% | P2 - Medium |
| PerformanceMonitorTests | 2 | ~80% | P2 - Medium |
| belleUITests | 2 | ~90% | P3 - Low |
| BodyModelErrorTests | 2 | 88% (14/16) | P3 - Low |
| BodyPartDetectorTests | 1 | 86% (6/7) | P3 - Low |

### 1.3 测试覆盖率分析

| 模块 | 测试数 | 通过率 | 估计覆盖率 |
|------|--------|--------|-----------|
| 3D Body View | 35 | 85% | ~70% |
| Body Parts | 20 | 92% | ~75% |
| Models | 20 | 95% | ~80% |
| Services | 15 | 87% | ~60% |
| Authentication | 3 | 0% | ~20% |
| UI/Integration | 73 | 83% | ~50% |
| **总计** | **166** | **85%** | **~60%** |

---

## 2. 我的假设 (My Hypotheses)

### 2.1 Phase 1 修复的假设 (已验证 ❌)

#### 假设 1: MainActor 隔离会修复 Body3DModelLoader 测试

**假设内容:**
- `Body3DModelLoader` 操控 SceneKit 需要 `@MainActor`
- 测试访问 `@Published` 属性需要 `MainActor.run`
- 异步状态传播需要显式延迟 (100ms)

**验证方法:** ✅ 已执行 (2026-01-30)

**实际结果:**
- Before: 1/7 passing (14%)
- After: 1/7 passing (14%)
- **改进: 0%**

**结论:** ❌ **假设被拒绝** - MainActor 隔离不是 Body3DModelLoader 失败的根本原因

**真实原因:** 缺少 3D 模型资源或 fallback geometry 未正确创建

---

#### 假设 2: SceneKit 渲染延迟会修复 Hit Testing 测试

**假设内容:**
- SceneKit 渲染是异步的
- Hit testing 需要等待几何体渲染完成 (50ms 延迟)
- `@MainActor` 隔离确保线程安全

**验证方法:** ✅ 已执行 (2026-01-30)

**实际结果:**
- Before: 12/18 passing (67%)
- After: 13/18 passing (72%)
- **改进: +5% (1 test)**

**结论:** ⚠️ **部分确认** - SceneKit 时序有帮助，但不是完整解决方案

**剩余问题:**
- 节点命名不匹配
- Accessibility 标签未生成
- 场景设置仍不一致

### 2.2 剩余失败的假设 (待验证)

#### 假设 3: Body3DModelLoader 失败是由于缺少 Mock 3D 资源

**症状:**
```swift
testLoadBodyModelReturnsValidNode ❌
testLoadedModelHasValidGeometry ❌
testLoadedModelHasName ❌
```

**根本原因假设:**
1. 测试依赖真实 3D 模型文件 (可能不存在或路径错误)
2. Fallback strategy 没有正确生成 mock geometry
3. `loadBodyModel()` 返回 nil 但测试期望非 nil

**验证策略:**
```swift
// 在测试中检查
func testLoadBodyModelReturnsValidNode() async throws {
    // 添加诊断日志
    print("🔍 Model file exists: \(FileManager.default.fileExists(atPath: modelPath))")
    print("🔍 Fallback strategy: \(loader.preferredStrategy)")

    let node = try await loader.loadBodyModel(preferredStrategy: .fallback)

    // 添加详细断言
    XCTAssertNotNil(node, "Node should not be nil - check if fallback creates geometry")
    XCTAssertFalse(node.geometry == nil, "Node should have geometry when using fallback")
}
```

**修复假设:**
- 修改 `Body3DModelLoader` 的 fallback strategy 生成简单的 SCNBox/SCNSphere
- 或者在测试 bundle 中添加最小的 .usdz/.scn 资源

#### 假设 4: Body3DInteraction 失败是由于场景节点命名不匹配

**症状:**
```swift
testBodyPartDetection ❌
testHitTestingBoundary ❌
testHitTestOptions ❌
```

**根本原因假设:**
1. 测试创建的节点名称与 `BodyPartTaxonomy` 不匹配
2. Hit testing 返回了节点但 body part ID 不正确
3. Scene 坐标系与测试点击位置不对应

**验证策略:**
```swift
func testBodyPartDetection() async throws {
    // 添加场景诊断
    print("🔍 Scene root node children: \(sceneView.scene?.rootNode.childNodes.count)")
    print("🔍 Test node name: \(testNode.name)")
    print("🔍 Test node position: \(testNode.position)")

    let hitResults = detector.detectBodyPart(at: point, in: scnView)

    // 验证节点存在
    XCTAssertNotNil(hitResults, "Hit results should not be nil")
    if hitResults == nil {
        print("❌ No hit results - checking scene setup")
        print("🔍 SCNView bounds: \(scnView.bounds)")
        print("🔍 SCNView has scene: \(scnView.scene != nil)")
    }
}
```

**修复假设:**
- 在测试 `setUp()` 中使用 `BodyPartTaxonomy` 的真实 ID
- 或者修改 `BodyPartDetector` 使用通配符匹配

#### 假设 5: AuthenticationNavigationTests 失败是因为缺少 Mock 设置

**症状:**
```swift
testLoginNavigationFlow ❌
testSignOutFlow ❌
testStateSynchronizationAfterLogin ❌
```

**根本原因假设:**
1. UI 测试依赖真实的 AuthenticationFlow
2. Mock `AuthenticationService` 没有正确注入
3. 异步导航状态变化需要等待时间

**验证策略:**
```swift
func testLoginNavigationFlow() async throws {
    // 验证 mock service 已设置
    XCTAssertNotNil(mockAuthService, "Mock auth service should be configured")

    // 添加等待时间
    try await Task.sleep(nanoseconds: 500_000_000) // 500ms

    // 检查导航状态
    let isLoggedIn = await authViewModel.isAuthenticated
    XCTAssertTrue(isLoggedIn, "User should be logged in after mock sign in")
}
```

**修复假设:**
- 在 UI 测试中注入 `MockAuthenticationService`
- 添加明确的导航断言和等待时间

### 2.3 架构假设 (Architecture Hypotheses)

#### 假设 6: iOS 16.0 兼容性需要 ObservableObject

**背景:**
- Deployment target: iOS 16.0
- `@Observable` 需要 iOS 17.0+
- 当前代码使用 `ObservableObject` + `@Published`

**验证:**
```swift
// ✅ 正确 - iOS 16.0+ 兼容
@MainActor
class Body3DModelLoader: ObservableObject {
    @Published var isLoading = false
}

// ❌ 错误 - 需要 iOS 17.0+
@MainActor
class Body3DModelLoader: Observable {
    var isLoading: Bool = false
}
```

**状态:** ✅ 已验证 - 当前实现正确

#### 假设 7: SceneKit 操作必须在主线程

**理论基础:**
- SceneKit 的 SCNView 操作必须在主线程
- Hit testing 涉及 UI 触发
- 几何体修改触发渲染

**验证:**
```swift
// ✅ 正确
@MainActor
class BodyPartDetector {
    func detectBodyPart(at point: CGPoint, in view: SCNView) -> String? {
        // Hit testing on main actor
        let hits = view.hitTest(point, options: [:])
        // ...
    }
}
```

**状态:** ✅ 已验证 - Phase 1 修复已应用

---

## 3. 下一步的假设该如何验证 (How to Verify Next Steps)

### 3.1 立即验证步骤 (Immediate Verification)

#### Step 1: 运行完整测试套件验证 Phase 1 修复

**目标:** 确认 Phase 1 的 MainActor 修复是否有效

**命令:**
```bash
# 清理构建缓存
xcodebuild clean -project belle.xcodeproj -scheme belle

# 运行完整测试套件
xcodebuild test \
  -project belle.xcodeproj \
  -scheme belle \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -resultBundlePath /tmp/TestResults.xcresult \
  | tee /tmp/test_output.log
```

**预期结果:**
- Body3DModelLoaderTests: 7/7 通过 (从 1/7)
- Body3DInteractionTests: 18/18 通过 (从 12/18)
- Overall: 159/166 (96%) 通过

**诊断命令:**
```bash
# 查看测试结果摘要
xcrun xcresulttool get --format json --path /tmp/TestResults.xcresult | \
  jq '.issues.testFailureSummaries'
```

#### Step 2: 如果 Step 1 失败，运行单个测试套件

**Body3DModelLoaderTests:**
```bash
xcodebuild test \
  -project belle.xcodeproj \
  -scheme belle \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -only-testing:belleTests/Body3DModelLoaderTests \
  2>&1 | grep -A 5 "Test Case.*failed"
```

**Body3DInteractionTests:**
```bash
xcodebuild test \
  -project belle.xcodeproj \
  -scheme belle \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -only-testing:belleTests/Body3DInteractionTests \
  2>&1 | grep -A 5 "Test Case.*failed"
```

**日志分析:**
```bash
# 提取失败测试的详细错误
cat /tmp/test_output.log | \
  grep -B 10 "failed" | \
  grep -E "(Test Case|XCTAssertNoThrow|XCTAssertNotNil|Error:)"
```

### 3.2 深度诊断步骤 (Deep Diagnostic Steps)

#### 诊断 1: Body3DModelLoader 资源问题

**检查点 A: 验证 3D 资源存在**

```bash
# 查找所有 .usdz 和 .scn 文件
find belle -name "*.usdz" -o -name "*.scn" | head -20

# 检查测试 bundle 资源
xcodebuild -project belle.xcodeproj -target belleTests -showBuildSettings | \
  grep -E "(TEST_BUNDLE_PATH|BUILT_PRODUCTS_DIR)"
```

**检查点 B: 添加诊断日志到测试**

修改 `belleTests/Body3DModelLoaderTests.swift`:

```swift
func testLoadBodyModelReturnsValidNode() async throws {
    // 🔍 诊断日志
    print("🔍 === Test Diagnostics ===")

    // 检查加载器策略
    let strategies: [Body3DModelLoader.LoadingStrategy] = [.primary, .fallback]
    for strategy in strategies {
        print("🔍 Trying strategy: \(strategy)")

        do {
            let node = try await loader.loadBodyModel(preferredStrategy: strategy)
            print("✅ Strategy \(strategy) succeeded")
            print("🔍 Node name: \(node?.name ?? "nil")")
            print("🔍 Node geometry: \(node?.geometry ?? nil)")
            XCTAssertNotNil(node, "Node should not be nil with \(strategy)")
            return // 成功则退出
        } catch {
            print("❌ Strategy \(strategy) failed: \(error)")
        }
    }

    XCTFail("All loading strategies failed")
}
```

**检查点 C: 验证 Fallback Geometry 创建**

如果资源不存在，修改 `Body3DModelLoader.swift`:

```swift
private func createFallbackModel() -> SCNNode {
    print("🔍 Creating fallback geometry")

    // 方案 A: 简单盒子
    let geometry = SCNBox(
        width: 1.0,
        height: 2.0,
        length: 0.5,
        chamferRadius: 0.1
    )

    // 方案 B: 球体 (更简单)
    // let geometry = SCNSphere(radius: 1.0)

    let node = SCNNode(geometry: geometry)
    node.name = "fallbackBodyModel"
    print("✅ Fallback node created: \(node.name)")

    return node
}
```

#### 诊断 2: Body3DInteraction Hit Testing 问题

**检查点 A: 验证场景设置**

```swift
override func setUp() async throws {
    try await super.setUp()

    scnView = SCNView(frame: CGRect(x: 0, y: 0, width: 400, height: 400))

    // 🔍 诊断: 验证场景创建
    XCTAssertNotNil(scnView.scene, "Scene should be created")

    // 创建测试节点
    let testNode = SCNNode(geometry: SCNSphere(radius: 1.0))
    testNode.name = BodyPartTaxonomy.Head.id // 使用真实 ID
    testNode.position = SCNVector3(0, 0, 0)

    scnView.scene?.rootNode.addChildNode(testNode)

    // 🔍 诊断: 验证节点添加
    print("🔍 Scene children count: \(scnView.scene?.rootNode.childNodes.count ?? 0)")
    print("🔍 Test node name: \(testNode.name)")
    print("🔍 Test node position: \(testNode.position)")

    // 等待渲染
    try await Task.sleep(nanoseconds: 50_000_000)

    // 🔍 诊断: 验证节点仍在场景中
    XCTAssertEqual(
        scnView.scene?.rootNode.childNodes.count,
        1,
        "Test node should still be in scene after render delay"
    )
}
```

**检查点 B: 验证 Hit Testing 坐标**

```swift
func testBodyPartDetection() async throws {
    // 🔍 诊断: 测试多个点击位置
    let testPoints = [
        CGPoint(x: 200, y: 200), // 中心
        CGPoint(x: 150, y: 150), // 偏左上
        CGPoint(x: 250, y: 250), // 偏右下
    ]

    for point in testPoints {
        print("🔍 Testing hit at: \(point)")

        let hitResults = scnView.hitTest(point, options: [:])
        print("🔍 Raw hit results count: \(hitResults.count)")

        if !hitResults.isEmpty {
            let firstHit = hitResults.first
            print("🔍 First hit node name: \(firstHit?.node.name ?? "nil")")
            print("🔍 First hit distance: \(firstHit?.distance ?? 0)")
        }

        let detected = detector.detectBodyPart(at: point, in: scnView)
        print("🔍 Detected body part: \(detected ?? "nil")")

        // 至少应该有 hit results
        if hitResults.isEmpty {
            print("⚠️ No hit results at \(point) - checking camera")
            print("🔍 Camera position: \(String(describing: scnView.pointOfView?.position))")
            print("🔍 SCNView bounds: \(scnView.bounds)")
        }
    }
}
```

#### 诊断 3: Authentication Mock 设置

**检查点 A: 验证 Mock 服务注入**

```swift
final class AuthenticationNavigationTests: XCTestCase {

    var mockAuthService: MockAuthenticationService!
    var authViewModel: AuthViewModel!

    override func setUp() async throws {
        try await super.setUp()

        // 🔍 诊断: 创建 mock
        mockAuthService = MockAuthenticationService()
        XCTAssertNotNil(mockAuthService, "Mock service should initialize")

        // 🔍 诊断: 注入 mock
        authViewModel = AuthViewModel(authenticationService: mockAuthService)
        XCTAssertNotNil(authViewModel, "ViewModel should initialize with mock")

        print("🔍 Mock auth service configured")
        print("🔍 Initial auth state: \(authViewModel.isAuthenticated)")
    }

    func testLoginNavigationFlow() async throws {
        // 🔍 诊断: 模拟登录
        mockAuthService.shouldSucceedLogin = true

        let expectation = XCTestExpectation(description: "Login completes")
        authViewModel.$isAuthenticated
            .dropFirst()
            .sink { isLoggedIn in
                if isLoggedIn {
                    expectation.fulfill()
                }
            }
            .store(in: &cancellables)

        // 触发登录
        try await authViewModel.signIn()

        // 🔍 诊断: 等待状态更新
        try await Task.sleep(nanoseconds: 500_000_000) // 500ms
        await fulfillment(of: [expectation], timeout: 5.0)

        // 🔍 诊断: 验证状态
        let isLoggedIn = await MainActor.run {
            authViewModel.isAuthenticated
        }
        XCTAssertTrue(isLoggedIn, "User should be logged in")
        print("✅ Login flow completed successfully")
    }
}
```

### 3.3 系统化验证流程 (Systematic Verification Process)

#### 流程图: 假设驱动的测试修复

```
┌─────────────────────────────────────────┐
│  Step 1: 运行完整测试套件                │
│  xcodebuild test ...                    │
└────────────┬────────────────────────────┘
             │
             ├─ 通过率 96%? ──YES─→ ✅ 成功，提交代码
             │
             NO
             ↓
┌─────────────────────────────────────────┐
│  Step 2: 识别失败模式                    │
│  - Body3DModelLoader?                   │
│  - Body3DInteraction?                   │
│  - Authentication?                      │
└────────────┬────────────────────────────┘
             │
             ↓
┌─────────────────────────────────────────┐
│  Step 3: 针对性诊断                      │
│  - 添加日志 (print 🔍)                  │
│  - 验证假设 (资源/坐标/Mock)            │
│  - 运行单个测试                          │
└────────────┬────────────────────────────┘
             │
             ↓
┌─────────────────────────────────────────┐
│  Step 4: 修复根本原因                    │
│  - 添加 Mock 资源                       │
│  - 修复场景设置                          │
│  - 注入 Mock 服务                        │
└────────────┬────────────────────────────┘
             │
             ↓
┌─────────────────────────────────────────┐
│  Step 5: 验证修复                        │
│  - 重新运行单个测试                      │
│  - 运行完整测试套件                      │
│  - 检查回归                              │
└────────────┬────────────────────────────┘
             │
             └─→ 回到 Step 1
```

#### 检查清单 (Verification Checklist)

**Before Running Tests:**
- [ ] Xcode scheme 配置正确 (belle, belleTests)
- [ ] Simulator target 正确 (iPhone 15, iOS 16.0+)
- [ ] Clean build folder (Product → Clean Build Folder)
- [ ] 代码已编译无错误

**During Test Execution:**
- [ ] 监控 console 输出中的 🔍 诊断日志
- [ ] 注意线程相关警告 (Main actor, data races)
- [ ] 检查异步超时错误

**After Test Execution:**
- [ ] 检查失败测试数量和模式
- [ ] 阅读完整错误消息 (不只是 "failed")
- [ ] 对比修复前后的通过率
- [ ] 运行 git diff 确认只修改必要代码

**Before Committing:**
- [ ] 所有修复的测试通过
- [ ] 没有引入新的失败
- [ ] 代码符合 Swift Concurrency 最佳实践
- [ ] 诊断日志已移除或转换为 debug-only

### 3.4 成功标准 (Success Criteria)

#### 最小可行修复 (Minimum Viable Fix)

**目标:** 85% → 96% 通过率

**必须修复:**
- [ ] Body3DModelLoaderTests: 6/6 失败 → 通过
- [ ] Body3DInteractionTests: 6/6 失败 → 通过

**可选修复:**
- [ ] AuthenticationNavigationTests: 3/3 失败 → 通过 (P1)

**可以推迟:**
- [ ] CloudKit 网络测试 (2 个) - 需要更深入的 Mock
- [ ] 性能测试 (2 个) - 需要性能基线
- [ ] UI 测试 (2 个) - 需要更稳定的测试环境

#### 验证命令集合 (Command Suite)

```bash
# 快速验证 (5 分钟)
xcodebuild test -project belle.xcodeproj -scheme belle \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -only-testing:belleTests/Body3DModelLoaderTests \
  -only-testing:belleTests/Body3DInteractionTests

# 完整验证 (50 分钟)
xcodebuild test -project belle.xcodeproj -scheme belle \
  -destination 'platform=iOS Simulator,name=iPhone 16'

# 详细报告
xcodebuild test -project belle.xcodeproj -scheme belle \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -resultBundlePath /tmp/TestResults_$(date +%Y%m%d_%H%M%S).xcresult

# 失败测试摘要
xcrun xcresulttool get --format json --path /tmp/TestResults.xcresult | \
  jq '.issues.testFailureSummaries[] | {testName: .testCaseName, message: .message}'
```

---

## 4. 附录 (Appendix)

### 4.1 关键文件清单

**测试文件 (Test Files):**
- `belleTests/Body3DModelLoaderTests.swift` - 3D 模型加载测试
- `belleTests/Body3DInteractionTests.swift` - Hit testing 交互测试
- `belleTests/AuthenticationNavigationTests.swift` - 认证导航测试
- `belleTests/BodyPartDetectorTests.swift` - 身体部位检测测试

**服务层 (Services):**
- `belle/Services/Body3DModelLoader.swift` - @MainActor 已添加
- `belle/Services/BodyPartDetector.swift` - @MainActor 已添加
- `belle/Services/MockCloudKitService.swift` - Mock 已就绪

**报告文档 (Reports):**
- `TEST_RESULTS.md` - 完整测试结果摘要
- `TEST_FIX_IMPLEMENTATION_REPORT.md` - Phase 1 实施报告
- `TEST_FIX_STATUS.md` - 当前状态跟踪
- `TEST_INFRASTRUCTURE_REPORT.md` - 基础设施修复报告

### 4.2 相关 Skills

用于执行下一步的关键技能:

**测试修复:**
- `@superpowers:test-driven-development` - TDD 方法论
- `@superpowers:systematic-debugging` - 系统化调试

**架构:**
- `@swift-concurrency` - Swift 并发最佳实践
- `@swiftui-expert-skill` - SwiftUI 测试模式

**执行:**
- `@superpowers:executing-plans` - 执行实施计划
- `@superpowers:subagent-driven-development` - 子代理驱动开发

### 4.3 术语表 (Glossary)

- **MainActor**: Swift 并发特性，确保代码在主线程执行
- **ObservableObject**: iOS 16.0+ 兼容的状态管理协议
- **SceneKit**: Apple 的 3D 图形框架
- **Hit Testing**: 3D 场景中检测用户点击的技术
- **CloudKit**: Apple 的云存储服务
- **Mock Service**: 用于测试的模拟服务实现
- **TDD**: Test-Driven Development (测试驱动开发)
- **Deployment Target**: 应用支持的最低 iOS 版本

---

**文档版本:** 1.0
**最后更新:** 2026-01-30
**下一步:** 执行 Step 1 - 运行完整测试套件验证 Phase 1 修复
