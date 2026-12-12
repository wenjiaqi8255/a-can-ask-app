# STATUS — belle（3D Body Health Tracker）

> 接力文件：每段工作结束后更新。重启工作先读这一个文件。
> 三栏：做到哪 / 下一步 / 在等谁。更新：2026-12-13

## demo 模式线（`feat/demo-data`，worktree `~/Downloads/.worktrees/belle-demo`；2026-12-12 已并入 `task/64`，待落 main）

**做到哪**

- `-demoMode`（同时接受 `-demoData`，DEBUG-only）已接入，改动集中在：
  - `belle/ViewModels/Authentication/AuthViewModel.swift`：demo 态注入 `MockAuthenticationService(isSignedIn: true)`；`restoreSession()` 立即把已登录态推给 ViewModel（用户 `mock-user-123`），不触 Apple ID。
  - `belle/belleApp.swift`：demo 态不调用 `registerForRemoteNotifications()`，启动无通知授权弹窗。
  - `belle/ViewModels/AppViewModel.swift` + `belle/Debug/DemoEdgeFunctionService.swift`：demo 态用本地 stub 返回确定性分析文案，不发 vercel LLM 请求；CloudKit 在 DEBUG 下本就是 `MockCloudKitService`（内存种子：3 条症状、2 条模式分析，全部离线，每次启动重置）。
  - `belle/Services/SyncManager.swift`：demo 态 `syncAll()` 与后台同步注册早退，不碰真实 CloudKit。
  - `belle/Views/SettingsView.swift`：Development 区块收进 `#if DEBUG`（发布卫生）。
- 布局修复（commit `e644741`）：`ContentView` 主界面加 `ScrollView`，解决内容超高时顶部标题被裁切、Recent Symptoms 压到 tab bar 下的问题；无效 SF Symbol `head.profile` 改为 `person.crop.circle`。
- 构建通过（2026-12-12）：`xcodebuild -project belle.xcodeproj -scheme belle -configuration Debug -destination 'platform=iOS Simulator,id=DBFE7BE7-7694-491B-AAD2-6D2B2BC82B9D' -derivedDataPath /tmp/belle-dd build`（Xcode 27.2 / iOS 26.5，仅警告，exit 0）。
- 干净安装 + `-demoMode` 启动已实测（2026-12-12，专属模拟器 `belle-demo-verify`，先 uninstall 再 install）：
  - 免登录直达 Track，无 SignInView、无通知授权弹窗、无网络失败弹窗。
  - 控制台输出：`[Demo] background sync disabled`、`🔧 Mock CloudKit service initialized with 3 entries, 2 analyses, and 1 users`、`📊 Mock: Fetched 3 symptom entries for user mock-user-123`、`📊 Mock: Fetched 2 pattern analyses for user mock-user-123`。
  - Track 页滚动后 Recent Symptoms 显示 3 条 mock 记录：Head 6/10、Left_Shoulder 4/10、Right_Knee 7/10。
  - History / Insights / Settings 三个 tab 均可进入。
- 截图已落盘（raw + web）：`~/Downloads/visual-master/screenshots/belle/raw/02-body-3d.png`、`03-symptoms.png`、`04-report-placeholder.png`；清单见 `screenshots/belle/SHOTS.md`。
- 2026-12-12 按主人指示并入主线：`feat/demo-data` 已无冲突合入 `task/64`（由看板落 main），未 push；`feat/demo-data` 分支保留。
- 合并后复验（2026-12-12）：`xcodebuild -project belle.xcodeproj -scheme belle -configuration Debug -destination 'platform=iOS Simulator,id=DBFE7BE7-7694-491B-AAD2-6D2B2BC82B9D' -derivedDataPath /tmp/belle-task64-dd build` 通过（BUILD SUCCEEDED）。
- 合并后 demo 复验（2026-12-12，同一模拟器干净安装）：`-demoMode` 免登录直达 Track；控制台输出 `[Demo] background sync disabled`、`🔧 Mock CloudKit service initialized with 3 entries, 2 analyses, and 1 users`、`📊 Mock: Fetched 3 symptom entries for user mock-user-123`、`📊 Mock: Fetched 2 pattern analyses for user mock-user-123`；Track 页可见 Head 6/10 记录。

**未完成 / 缺口**

- 报告页未实装：Insights tab 仍是 `Text("Insights")` 占位；demo 数据层有 2 条 pattern analysis 但无 UI。`04-report-placeholder.png` 只证明入口可达，不能当报告成品。
- 3D 体型仍为 fallback 几何体（仓库无 USDZ 资产），正式素材截图前需补真实模型。
- 2026-12-12 实测点击 3D 模型躯干未出现选中态/“Confirm Selection”；未确认是 SceneKit 手势还是命中测试问题，本次 demo 验收未包含该交互。
- XCTest 未跑：2026-12-12 复验时宿主 load 500+（其他会话并行），`xcodebuild test` 两次卡在测试会话启动，未产出结果；合并后的构建与 demo 启动已复验。

**下一步**

- [x] 主人审阅 `feat/demo-data`（2026-12-12 批准合入主线，已合入 `task/64`）。
- [ ] 报告页形态（列表 / 趋势图 / 分享卡）拍板后实装 Insights，并重截 04。
- [ ] 补 USDZ 资产后重截 02；排查 3D 模型点选无选中态。
- [ ] 模拟器资源恢复后补跑 XCTest。

**在等谁**

- 主人：定报告页形态。
- 环境：CoreSimulator 高负载，XCTest 待恢复；无 Apple 开发者账号依赖（demo 态 CloudKit 不触网）。

## 工程配置入库线（`task/66`，2026-12-13）

**做到哪**

- 主人批准第 3 项（belle 的 .xcodeproj/Info.plist 强制入库）。commit `515716f` 入库 4 个文件：
  - `belle/belle.xcodeproj/project.pbxproj`
  - `belle/belle.xcodeproj/project.xcworkspace/contents.xcworkspacedata`
  - `belle/belle/Info.plist`
  - `belle/belle/belle.entitlements`（pbxproj 的 `CODE_SIGN_ENTITLEMENTS` 指向它，缺了构建直接失败，故随工程配置一起入库）
- 根 `.gitignore` 只对这 4 个路径加例外；`xcuserdata/`、`.DS_Store` 继续忽略。
- 干净检出构建验证：`git archive HEAD` 导出到空目录（不含本机 xcuserdata），再执行 `xcodebuild -project belle.xcodeproj -scheme belle -configuration Debug -destination 'platform=iOS Simulator,id=DBFE7BE7-7694-491B-AAD2-6D2B2BC82B9D' -derivedDataPath /tmp/belle-clean-verify-dd build` → `** BUILD SUCCEEDED **`（Xcode 27.2 / iOS 26.5）。
- PII/密钥扫描：4 个文件无邮箱、手机号、token、私钥命中；仅含工程必需的 Team ID（`VGF44RC92T`）与 bundle id（`com.wenjiaqi.belle`）。

**落地注意**

- 主工作目录 `~/Downloads/a-can-answer/belle/` 下这 4 个文件目前是未跟踪副本，内容与 `task/66` 提交逐字节一致（`cmp` 已核，SHA-256 相同）。合并 `task/66` 前需先把这 4 个未跟踪路径移走（`mv` 到 `/tmp` 备份，不要 `rm`），否则 `git merge` 会以 "untracked working tree files would be overwritten" 中止。移走后从提交检出即可，内容无损失。

**在等谁**

- 无（等看板落 `task/66`）。