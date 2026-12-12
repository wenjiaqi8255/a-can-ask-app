#if DEBUG
import Foundation

/// DEBUG-only demo 开关。规范名 `-demoData`；`-demoMode` 为本文档之前已有的历史名，一并接受。
enum DemoModeConfig {
    static let launchArgs = ["-demoData", "-demoMode"]

    static var isActive: Bool {
        let arguments = ProcessInfo.processInfo.arguments
        return launchArgs.contains { arguments.contains($0) }
    }
}
#endif