import Foundation
import Combine
import UIKit

protocol SessionManagerProtocol: ObservableObject {
    var isSessionActive: Bool { get }
    var sessionExpiryDate: Date? { get }
    var sessionTimeout: TimeInterval { get set }

    func startSession(for userId: String) async
    func extendSession() async
    func endSession() async
    func checkSessionValidity() async -> Bool
}

class SessionManager: SessionManagerProtocol, ObservableObject {

    @Published var isSessionActive: Bool = false
    @Published var sessionExpiryDate: Date?
    @Published var sessionTimeout: TimeInterval = 30 * 60 // 30 minutes default

    private let keychainService: KeychainServiceProtocol
    private var sessionExpiryTimer: Timer?
    private var cancellables = Set<AnyCancellable>()

    // Key constants
    private let sessionKey = "com.belle.session.data"

    init(keychainService: KeychainServiceProtocol = KeychainService()) {
        self.keychainService = keychainService
        setupSessionMonitoring()
    }

    func startSession(for userId: String) async {
        let newExpiryDate = Date().addingTimeInterval(sessionTimeout)

        let sessionData = SessionData(
            userId: userId,
            startTime: Date(),
            expiryDate: newExpiryDate,
            lastActivity: Date()
        )

        do {
            try keychainService.store(sessionData, forKey: sessionKey)
            await updateSessionState(sessionData)
        } catch {
            print("Failed to store session data: \(error)")
        }
    }

    func extendSession() async {
        guard isSessionActive else { return }

        let newExpiryDate = Date().addingTimeInterval(sessionTimeout)

        if let existingData: SessionData = try? keychainService.retrieve(SessionData.self, forKey: sessionKey) {
            let updatedData = SessionData(
                userId: existingData.userId,
                startTime: existingData.startTime,
                expiryDate: newExpiryDate,
                lastActivity: Date()
            )

            do {
                try keychainService.store(updatedData, forKey: sessionKey)
                await updateSessionState(updatedData)
            } catch {
                print("Failed to extend session: \(error)")
            }
        }
    }

    func endSession() async {
        do {
            try keychainService.delete(forKey: sessionKey)
            await clearSessionState()
        } catch {
            print("Failed to end session: \(error)")
        }
    }

    func checkSessionValidity() async -> Bool {
        guard let sessionData: SessionData = try? keychainService.retrieve(SessionData.self, forKey: sessionKey) else {
            await clearSessionState()
            return false
        }

        if Date() > sessionData.expiryDate {
            await clearSessionState()
            return false
        }

        // Session is valid, update state
        await updateSessionState(sessionData)
        return true
    }

    private func updateSessionState(_ sessionData: SessionData) async {
        isSessionActive = true
        sessionExpiryDate = sessionData.expiryDate

        // Setup session expiry timer
        sessionExpiryTimer?.invalidate()
        let timeUntilExpiry = sessionData.expiryDate.timeIntervalSince(Date())
        sessionExpiryTimer = Timer.scheduledTimer(withTimeInterval: timeUntilExpiry, repeats: false) { [weak self] _ in
            Task { @MainActor in
                guard let self = self else { return }
                // Check if this timer callback is still valid
                if let sessionData: SessionData = try? self.keychainService.retrieve(SessionData.self, forKey: self.sessionKey) {
                    if Date() >= sessionData.expiryDate {
                        await self.clearSessionState()
                    }
                }
            }
        }
    }

    private func clearSessionState() async {
        isSessionActive = false
        sessionExpiryDate = nil
        sessionExpiryTimer?.invalidate()
        sessionExpiryTimer = nil
    }

    private func setupSessionMonitoring() {
        // Monitor for app state changes to handle session restoration
        NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                _ = await self?.checkSessionValidity()
            }
        }
    }
}

// MARK: - Supporting Types

struct SessionData: Codable {
    let userId: String
    let startTime: Date
    let expiryDate: Date
    let lastActivity: Date
}

extension SessionData {
    var timeRemaining: TimeInterval {
        expiryDate.timeIntervalSince(Date())
    }

    var isActive: Bool {
        Date() < expiryDate
    }
}