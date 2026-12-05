import Foundation
import SceneKit
import UIKit
import Combine

@MainActor
class Body3DModelLoader: ObservableObject {

    // MARK: - Properties

    @Published var isLoading = false
    @Published var loadingProgress: Double = 0.0
    @Published var errorMessage: String?
    @Published var loadedModel: SCNNode?

    private let errorManager = BodyModelErrorManager()
    private var cancellables = Set<AnyCancellable>()

    // Testing mode to bypass device compatibility checks
    var isTestingMode = false

    // Model configuration
    private let modelFilenames = [
        "human_body_male.usdz",
        "human_body_female.usdz",
        "human_body_neutral.usdz"
    ]

    // Static cache to check if USDZ models exist at startup (prevents repeated failed attempts)
    // Uses a closure that captures the filenames array
    private static let hasBundledModels: Bool = {
        let filenames = [
            "human_body_male.usdz",
            "human_body_female.usdz",
            "human_body_neutral.usdz"
        ]
        return filenames.contains { filename in
            Bundle.main.url(forResource: filename.replacingOccurrences(of: ".usdz", with: ""), withExtension: "usdz") != nil
        }
    }()

    private let preferredModel = "human_body_neutral.usdz"
    private var currentModelIdentifier = "default_body_model"

    // Loading strategy
    enum LoadingStrategy {
        case bundled
        case downloaded
        case fallback
    }

    // MARK: - Public Interface

    func loadBodyModel(preferredStrategy: LoadingStrategy = .bundled) async throws -> SCNNode {
        print("🔍 [Body3DModelLoader] Starting loadBodyModel with strategy: \(preferredStrategy)")
        isLoading = true
        errorMessage = nil
        loadingProgress = 0.0

        defer {
            isLoading = false
        }

        // Check device compatibility first (skip in testing mode or when using fallback)
        if !isTestingMode && preferredStrategy != .fallback {
            print("🔍 [Body3DModelLoader] Checking device compatibility...")
            if let compatibilityError = errorManager.checkDeviceCompatibility() {
                print("❌ [Body3DModelLoader] Device compatibility error: \(compatibilityError)")
                // Don't throw - instead try fallback directly
                print("🔄 [Body3DModelLoader] Device check failed, trying fallback strategy")
                errorMessage = nil
                return try await loadBodyModel(preferredStrategy: .fallback)
            }
            print("✅ [Body3DModelLoader] Device compatibility OK")
        } else {
            if isTestingMode {
                print("🧪 [Body3DModelLoader] Testing mode: skipping device compatibility check")
            } else if preferredStrategy == .fallback {
                print("🔄 [Body3DModelLoader] Fallback strategy: skipping device compatibility check")
            }
        }

        // Attempt loading with retry logic
        print("🔍 [Body3DModelLoader] Starting loadWithRetry...")
        do {
            let modelNode = try await loadWithRetry(strategy: preferredStrategy)
            print("✅ [Body3DModelLoader] Model loaded successfully")
            print("🔍 [Body3DModelLoader] Model name: \(modelNode.name ?? "nil")")
            print("🔍 [Body3DModelLoader] Model children: \(modelNode.childNodes.count)")
            loadedModel = modelNode
            currentModelIdentifier = "loaded_model_\(Date().timeIntervalSince1970)"
            return modelNode
        } catch {
            print("❌ [Body3DModelLoader] Load failed: \(error)")
            let bodyModelError = errorManager.handleError(error, context: "3D model loading")
            errorMessage = bodyModelError.localizedDescription

            // Try fallback strategy
            if preferredStrategy != .fallback {
                print("🔄 [Body3DModelLoader] Primary loading failed, trying fallback strategy")
                errorMessage = nil  // Clear error before attempting fallback
                return try await loadBodyModel(preferredStrategy: .fallback)
            }

            throw bodyModelError
        }
    }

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

    func preloadModel() async {
        do {
            _ = try await loadBodyModel()
        } catch {
            print("Preloading failed: \(error.localizedDescription)")
        }
    }

    func retryLoading() async throws {
        errorManager.resetRetryAttempts(for: currentModelIdentifier)
        _ = try await loadBodyModel()
    }

    // MARK: - Private Loading Methods

    private func loadWithRetry(strategy: LoadingStrategy) async throws -> SCNNode {
        // Don't retry if we know USDZ files don't exist (prevents wasted retry attempts)
        if strategy == .bundled && !Self.hasBundledModels {
            print("ℹ️ [Body3DModelLoader] Skipping bundled model load (no USDZ files exist)")
            throw BodyModelError.modelFileNotFound("No bundled 3D models found")
        }

        var attemptCount = 0
        let maxAttempts = 3

        while attemptCount < maxAttempts {
            do {
                let model = try await performLoad(strategy: strategy)
                errorManager.resetRetryAttempts(for: currentModelIdentifier)
                return model
            } catch {
                attemptCount += 1
                errorManager.recordRetryAttempt(for: currentModelIdentifier)
                print("Loading attempt failed: \(error.localizedDescription)")

                // Don't retry if file doesn't exist (immediate failure)
                if case BodyModelError.modelFileNotFound = error {
                    throw error  // Don't retry missing files
                }

                // Add delay before retry (if not the last attempt)
                if attemptCount < maxAttempts {
                    try await Task.sleep(nanoseconds: 1_000_000_000)  // 1 second
                }
            }
        }

        throw BodyModelError.modelLoadingFailed("Maximum retry attempts exceeded", underlying: NSError(domain: "Body3DModelLoader", code: 2, userInfo: [NSLocalizedDescriptionKey: "Maximum retry attempts exceeded"]))
    }

    private func performLoad(strategy: LoadingStrategy) async throws -> SCNNode {
        switch strategy {
        case .bundled:
            return try await loadBundledModel()
        case .downloaded:
            return try await loadDownloadedModel()
        case .fallback:
            return try await createFallbackModel()
        }
    }

    private func loadBundledModel() async throws -> SCNNode {
        print("🔍 [Body3DModelLoader] Attempting to load bundled model: \(preferredModel)")

        // Skip all retry logic if no USDZ files exist in bundle (prevents 18+ failed attempts)
        guard Self.hasBundledModels else {
            print("ℹ️ [Body3DModelLoader] No bundled USDZ models available in app bundle, using fallback directly")
            print("⚠️ [Body3DModelLoader] Expected files: \(modelFilenames.joined(separator: ", "))")
            print("⚠️ [Body3DModelLoader] See docs/SETUP_GUIDE.md for instructions on adding 3D models")
            throw BodyModelError.modelFileNotFound("No bundled 3D models found")
        }

        print("⚠️ [Body3DModelLoader] NOTE: USDZ files must be manually added to the Xcode project")
        updateProgress(0.1)

        // Try preferred model first
        do {
            let modelNode = try loadModelFromBundle(filename: preferredModel)
            print("✅ [Body3DModelLoader] Preferred bundled model loaded successfully")
            updateProgress(1.0)
            return modelNode
        } catch {
            print("⚠️ [Body3DModelLoader] Preferred model not found: \(preferredModel)")
            print("🔄 [Body3DModelLoader] Trying alternative bundled models...")
        }

        // Try other models
        for filename in modelFilenames where filename != preferredModel {
            updateProgress(0.3 + Double(modelFilenames.firstIndex(of: filename) ?? 0) * 0.2)
            print("🔍 [Body3DModelLoader] Trying bundled model: \(filename)")

            do {
                let modelNode = try loadModelFromBundle(filename: filename)
                print("✅ [Body3DModelLoader] Bundled model loaded: \(filename)")
                updateProgress(1.0)
                return modelNode
            } catch {
                print("⚠️ [Body3DModelLoader] Model not found: \(filename)")
            }
        }

        print("❌ [Body3DModelLoader] No bundled models found, using high-quality fallback model")
        throw BodyModelError.modelFileNotFound("No bundled 3D models found")
    }

    private func loadDownloadedModel() async throws -> SCNNode {
        // Check network availability
        if let networkError = errorManager.checkNetworkAvailability() {
            throw networkError
        }

        updateProgress(0.1)

        // In a real implementation, this would download from a server
        // For now, we'll simulate a download and fall back to bundled
        print("Download strategy not implemented, falling back to bundled models")
        return try await loadBundledModel()
    }

    private func createFallbackModel() async throws -> SCNNode {
        print("✅ [Body3DModelLoader] Creating fallback model...")
        updateProgress(0.2)

        // Clear any stale errors before fallback creation
        errorMessage = nil

        // Create geometry synchronously on main actor (faster than background thread + synchronization)
        let bodyGroupNode = SCNNode()
        bodyGroupNode.name = "fallback_body_model"

        // Create main body parts with anatomical proportions
        print("🔍 [Body3DModelLoader] Creating body parts...")

        let torso = createBodyPartGeometry(
            geometry: SCNCapsule(capRadius: 0.25, height: 0.8),
            name: "torso",
            position: SCNVector3(0, 0.2, 0),
            materialColor: UIColor.systemBlue
        )

        let head = createBodyPartGeometry(
            geometry: SCNSphere(radius: 0.12),
            name: "head",
            position: SCNVector3(0, 0.8, 0),
            materialColor: UIColor.systemTeal
        )

        let leftArm = createBodyPartGeometry(
            geometry: SCNCapsule(capRadius: 0.06, height: 0.6),
            name: "left_arm",
            position: SCNVector3(-0.4, 0.3, 0),
            materialColor: UIColor.systemBlue
        )

        let rightArm = createBodyPartGeometry(
            geometry: SCNCapsule(capRadius: 0.06, height: 0.6),
            name: "right_arm",
            position: SCNVector3(0.4, 0.3, 0),
            materialColor: UIColor.systemBlue
        )

        let leftLeg = createBodyPartGeometry(
            geometry: SCNCapsule(capRadius: 0.08, height: 0.8),
            name: "left_leg",
            position: SCNVector3(-0.15, -0.5, 0),
            materialColor: UIColor.systemBlue
        )

        let rightLeg = createBodyPartGeometry(
            geometry: SCNCapsule(capRadius: 0.08, height: 0.8),
            name: "right_leg",
            position: SCNVector3(0.15, -0.5, 0),
            materialColor: UIColor.systemBlue
        )

        // Add all parts to the group
        [torso, head, leftArm, rightArm, leftLeg, rightLeg].forEach { part in
            bodyGroupNode.addChildNode(part)
        }

        // Set up body part detection regions
        setupFallbackBodyPartRegions(bodyGroupNode)

        print("✅ [Body3DModelLoader] Fallback model creation completed successfully")
        print("🔍 [Body3DModelLoader] Final node count: \(bodyGroupNode.childNodes.count)")

        updateProgress(1.0)
        return bodyGroupNode
    }

    private func loadModelFromBundle(filename: String) throws -> SCNNode {
        guard let url = Bundle.main.url(forResource: filename.replacingOccurrences(of: ".usdz", with: ""), withExtension: "usdz") else {
            throw BodyModelError.modelFileNotFound(filename)
        }

        do {
            let scene = try SCNScene(url: url, options: [
                .checkConsistency: true,
                .flattenScene: false
            ])

            guard let modelNode = scene.rootNode.childNodes.first else {
                throw BodyModelError.modelLoadingFailed(filename, underlying: NSError(domain: "SceneKit", code: -1, userInfo: [NSLocalizedDescriptionKey: "No root node found in scene"]))
            }

            // Optimize the loaded model for mobile
            optimizeModelForMobile(modelNode)

            return modelNode
        } catch {
            throw BodyModelError.modelLoadingFailed(filename, underlying: error)
        }
    }

    // MARK: - Helper Methods

    private func createBodyPart(geometry: SCNGeometry, name: String, position: SCNVector3, materialColor: UIColor) -> SCNNode {
        return createBodyPartGeometry(geometry: geometry, name: name, position: position, materialColor: materialColor)
    }

    // Helper method for creating body parts (now runs on main actor)
    private func createBodyPartGeometry(geometry: SCNGeometry, name: String, position: SCNVector3, materialColor: UIColor) -> SCNNode {
        let node = SCNNode(geometry: geometry)

        // Create optimized material for better performance
        let material = SCNMaterial()
        material.diffuse.contents = materialColor
        material.transparency = 1.0  // No transparency for better performance
        material.lightingModel = .constant  // FASTEST - no lighting calculations
        material.isDoubleSided = false  // Only render front faces

        geometry.materials = [material]

        node.position = position
        node.name = name

        return node
    }

    private func setupFallbackBodyPartRegions(_ bodyNode: SCNNode) {
        // Define detailed body part regions for hit testing
        let regions: [(name: String, position: SCNVector3, size: SCNVector3)] = [
            // Head regions
            ("head", SCNVector3(0, 0.8, 0), SCNVector3(0.24, 0.24, 0.24)),
            ("neck", SCNVector3(0, 0.6, 0), SCNVector3(0.1, 0.1, 0.1)),

            // Torso regions
            ("chest", SCNVector3(0, 0.4, 0), SCNVector3(0.5, 0.3, 0.25)),
            ("abdomen", SCNVector3(0, 0.1, 0), SCNVector3(0.4, 0.25, 0.2)),
            ("pelvis", SCNVector3(0, -0.2, 0), SCNVector3(0.3, 0.15, 0.2)),

            // Arm regions
            ("left_shoulder", SCNVector3(-0.25, 0.5, 0), SCNVector3(0.12, 0.12, 0.12)),
            ("right_shoulder", SCNVector3(0.25, 0.5, 0), SCNVector3(0.12, 0.12, 0.12)),
            ("left_arm", SCNVector3(-0.4, 0.3, 0), SCNVector3(0.12, 0.6, 0.12)),
            ("right_arm", SCNVector3(0.4, 0.3, 0), SCNVector3(0.12, 0.6, 0.12)),
            ("left_hand", SCNVector3(-0.5, -0.1, 0), SCNVector3(0.08, 0.08, 0.08)),
            ("right_hand", SCNVector3(0.5, -0.1, 0), SCNVector3(0.08, 0.08, 0.08)),

            // Leg regions
            ("left_hip", SCNVector3(-0.1, -0.25, 0), SCNVector3(0.1, 0.1, 0.1)),
            ("right_hip", SCNVector3(0.1, -0.25, 0), SCNVector3(0.1, 0.1, 0.1)),
            ("left_leg", SCNVector3(-0.15, -0.5, 0), SCNVector3(0.16, 0.8, 0.16)),
            ("right_leg", SCNVector3(0.15, -0.5, 0), SCNVector3(0.16, 0.8, 0.16)),
            ("left_knee", SCNVector3(-0.15, -0.7, 0), SCNVector3(0.1, 0.1, 0.1)),
            ("right_knee", SCNVector3(0.15, -0.7, 0), SCNVector3(0.1, 0.1, 0.1)),
            ("left_foot", SCNVector3(-0.15, -0.95, 0), SCNVector3(0.12, 0.15, 0.25)),
            ("right_foot", SCNVector3(0.15, -0.95, 0), SCNVector3(0.12, 0.15, 0.25)),

            // Back regions
            ("upper_back", SCNVector3(0, 0.4, -0.2), SCNVector3(0.5, 0.3, 0.1)),
            ("lower_back", SCNVector3(0, 0.1, -0.2), SCNVector3(0.4, 0.25, 0.1)),
            ("spine", SCNVector3(0, 0.3, -0.1), SCNVector3(0.1, 0.6, 0.1))
        ]

        for region in regions {
            let boxGeometry = SCNBox(
                width: CGFloat(region.size.x),
                height: CGFloat(region.size.y),
                length: CGFloat(region.size.z),
                chamferRadius: 0.02
            )
            let regionNode = SCNNode(geometry: boxGeometry)

            // Make regions invisible but hittable
            let invisibleMaterial = SCNMaterial()
            invisibleMaterial.diffuse.contents = UIColor.clear
            invisibleMaterial.transparency = 0.01
            boxGeometry.materials = [invisibleMaterial]

            regionNode.position = region.position
            regionNode.name = region.name

            bodyNode.addChildNode(regionNode)
        }
    }

    private func optimizeModelForMobile(_ node: SCNNode) {
        // Apply LOD optimization
        node.geometry?.levelsOfDetail = [
            SCNLevelOfDetail(geometry: node.geometry!, worldSpaceDistance: 10.0),
            SCNLevelOfDetail(geometry: createLowPolyGeometry(from: node.geometry!), worldSpaceDistance: 20.0)
        ]

        // Optimize materials
        node.geometry?.materials.forEach { material in
            // Reduce texture quality if needed
            if let texture = material.diffuse.contents as? UIImage {
                material.diffuse.contents = createOptimizedTexture(from: texture)
            }

            // Disable expensive features
            material.lightingModel = .physicallyBased
            material.isDoubleSided = false
        }

        // Flatten hierarchy for better performance
        node.flattenedClone()
    }

    private func createLowPolyGeometry(from original: SCNGeometry) -> SCNGeometry {
        // Create a simplified version of the geometry
        // This is a placeholder - in a real implementation, you'd use mesh simplification algorithms
        return original.copy() as! SCNGeometry
    }

    private func createOptimizedTexture(from original: UIImage) -> UIImage {
        // Create a texture-optimized version
        let targetSize = CGSize(width: 512, height: 512)

        UIGraphicsBeginImageContextWithOptions(targetSize, false, 0.0)
        original.draw(in: CGRect(origin: .zero, size: targetSize))
        let optimizedTexture = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        return optimizedTexture ?? original
    }

    private func updateProgress(_ progress: Double) {
        loadingProgress = progress
    }

    // MARK: - Memory Management

    func unloadModel() {
        loadedModel?.removeFromParentNode()
        loadedModel = nil
        cancellables.removeAll()

        // Clear error history periodically
        if errorManager.getErrorHistory().count > 100 {
            errorManager.clearErrorHistory()
        }
    }

    deinit {
        // unloadModel is @MainActor, so we can't call it from deinit
        // The cancellables will be cleaned up automatically
    }
}

// MARK: - Extensions

extension Body3DModelLoader.LoadingStrategy: CaseIterable, Equatable {
    static var allCases: [Body3DModelLoader.LoadingStrategy] {
        return [.bundled, .downloaded, .fallback]
    }

    static func == (lhs: Body3DModelLoader.LoadingStrategy, rhs: Body3DModelLoader.LoadingStrategy) -> Bool {
        switch (lhs, rhs) {
        case (.bundled, .bundled), (.downloaded, .downloaded), (.fallback, .fallback):
            return true
        default:
            return false
        }
    }
}