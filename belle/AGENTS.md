# AGENTS — belle（3D Body Health Tracker）

> 本仓库是 `a-can-answer` 仓库里的 `belle/` 项目目录。跨项目协作与截图库在
> `~/Downloads/visual-master/`（入口 `AGENTS.md`；belle 截图清单
> `screenshots/belle/SHOTS.md`）。

## 先读什么

- 接力状态：`STATUS.md`（做到哪 / 下一步 / 在等谁）。
- 构建与架构：`CLAUDE.md`、`docs/`。

## 构建与运行（模拟器）

```bash
cd ~/Downloads/.worktrees/belle-demo/belle   # 或 ~/Downloads/a-can-answer/belle
xcodebuild -project belle.xcodeproj -scheme belle -configuration Debug \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath .dd -quiet build
xcrun simctl install <UDID> .dd/Build/Products/Debug-iphonesimulator/belle.app
xcrun simctl launch <UDID> com.wenjiaqi.belle -demoMode
```

- Bundle ID：`com.wenjiaqi.belle`。
- 共享模拟器可能被其他项目占用；验证/截图用独占设备，并在 `simctl` 命令里显式传
  UDID（`simctl io booted` 在多设备启动时会指错对象）。

## demo 模式（DEBUG-only）

- 启动参数：`-demoMode`（规范名）、`-demoData`（别名，供 `tools/capture.sh <app> demo`）。
- 行为：Mock 登录（`mock-user-123`）、MockCloudKit 内存种子（3 条症状 + 2 条模式分析）、
  `DemoEdgeFunctionService` 零网络、`SyncManager` 硬禁、跳过通知授权。
- 全部 demo 代码在 `#if DEBUG` 内；Release 行为不变。
- 禁止：在 demo/自动化流程里登录真实 Apple ID、真实 CloudKit 或真实 LLM 端点；
  截图前不要往 mock 数据里写任何真实个人信息。

## 当前已知缺口

- `MainTabView` 的 History / Insights 仍是占位 `Text`，尚无独立「报告」页；
  截图时不要把占位页描述成已实装功能。