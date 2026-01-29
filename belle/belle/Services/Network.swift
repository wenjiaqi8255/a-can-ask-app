import Foundation
import Network

class Network {
    static let shared = Network()

    private let monitor: NWPathMonitor
    private let queue = DispatchQueue(label: "NetworkMonitor")

    var path: NWPath {
        return monitor.currentPath
    }

    var isConnected: Bool {
        return path.status == .satisfied
    }

    var connectionType: NWInterface.InterfaceType? {
        return path.availableInterfaces.first?.type
    }

    private init() {
        monitor = NWPathMonitor()
        monitor.start(queue: queue)
    }

    deinit {
        monitor.cancel()
    }

    func startMonitoring(on queue: DispatchQueue = DispatchQueue.main) {
        monitor.pathUpdateHandler = { path in
            // Handle path updates
        }
        monitor.start(queue: queue)
    }

    func stopMonitoring() {
        monitor.cancel()
    }
}