# STATUS — belle（3D Body Health Tracker）

> 接力文件：每段工作结束后更新。重启工作先读这一个文件。
> 三栏：做到哪 / 下一步 / 在等谁。更新：2026-12-12

## demo 模式线（`feat/demo-data`，worktree `~/Downloads/.worktrees/belle-demo`）

**做到哪**

- `-demoMode`（同时接受 `-demoData`，DEBUG-only）已接入，改动集中在：
  - `belle/ViewModels/Authentication/AuthViewModel.swift`：demo 态注入 `MockAuthenticationService(isSignedIn: true)`；`restoreSession()` 立即把已登录态推给 ViewModel（用户 `mock-user-123`），不触 Apple ID。
  - `belle/belleApp.swift`：demo 态不调用 `registerForRemoteNotifications()`，启动无通知授权弹窗。
  - `belle/ViewModels/AppViewModel.swift` + `belle/Debug/DemoEdgeFunctionService.swift`：demo 态用本地 stub 返回确定性分析文案，不发 vercel LLM 请求；CloudKit 在 DEBUG 下本就是 `MockCloudKitService`（内存种子：3 条症状、2 条模式分析，全部离线，每次启动重置）。
  - `belle/Services/SyncManager.swift`：demo 态 `syncAll()` 与后台同步注册早退，不碰真实 CloudKit。
  - `belle/Views/SettingsView.swift`：Development 区块收进 `#if DEBUG`（发布卫生）。
- 构建通过：`xcodebuild -project belle.xcodeproj -scheme belle -configuration Debug -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath .dd build`（Xcode 27.2 / iOS 26.5，仅警告）。
- 干净安装通过：`xcrun simctl install <UDID> .dd/Build/Products/Debug-iphonesimulator/belle.app`。
- `-demoMode` 启动通过（进程级已核实）：控制台输出
  `[Demo] background sync disabled`、
  `🔧 Mock CloudKit service initialized with 3 entries, 2 analyses, and 1 users`、
  `📊 Mock: Fetched 3 symptom entries for user mock-user-123`、
  `📊 Mock: Fetched 2 pattern analyses for user mock-user-123`；
  无登录墙、无网络错误、无权限弹窗日志。
- 未完成：本机模拟器栈在验证期间发生 `launchd_sim`/SpringBoard 崩溃（宿主 swap 20.9G/21.5G、磁盘余 5.6G），且共享模拟器上另一会话正在跑 Mabot UI 测试，belle 被切到后台；主界面/症状记录/报告三张实机截图未能落盘。**不要把这部分标成已验证。**

**下一步**

- [ ] 宿主资源恢复后，在独占模拟器上重跑并截图：
  ```bash
  cd ~/Downloads/.worktrees/belle-demo/belle
  xcodebuild -project belle.xcodeproj -scheme belle -configuration Debug \
    -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath .dd -quiet build
  xcrun simctl boot <干净的模拟器 UDID>
  xcrun simctl install <UDID> .dd/Build/Products/Debug-iphonesimulator/belle.app
  xcrun simctl launch <UDID> com.wenjiaqi.belle -demoMode
  ```
  预期：免登录直达 MainTabView；Track 页 3D 体型 + Recent Symptoms 有 3 条 mock 记录。
- [ ] 截图存 `~/Downloads/visual-master/screenshots/belle/raw/`：主界面/3D 体型、症状记录、报告（当前 main 的 Insights Tab 仍是 `Text("Insights")` 占位，报告页未实装；截图时如实记录这个缺口）。
- [ ] `feat/demo-data` 合并到 main 后，再执行计划 §6 Task 6 的 belle 全套重截。

**在等谁**

- 等主人审阅后决定是否把 `feat/demo-data` 合入 main。本分支只做本地提交，不 push、不合并主干。
- 模拟器/宿主资源由环境方恢复（无 Apple 开发者账号依赖；CloudKit 在 demo 态不触网）。