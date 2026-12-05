//
//  BodyPart.swift
//  belle
//
//  Created by Claude on 2026/01/29.
//

import Foundation

// MARK: - BodyPartRegion

enum BodyPartRegion: CaseIterable, Equatable {
    case head
    case torso
    case arms
    case legs

    var displayName: String {
        switch self {
        case .head: return "Head"
        case .torso: return "Torso"
        case .arms: return "Arms"
        case .legs: return "Legs"
        }
    }
}

// MARK: - BodyPartCategory

enum BodyPartCategory: Equatable {
    case primary
    case secondary
    case detail
}

// MARK: - BodyPart Model

struct BodyPart: Identifiable, Equatable {
    let id: String
    let name: String
    let localizedName: String?
    let region: BodyPartRegion
    let category: BodyPartCategory
    let relatedParts: [String]?

    init(
        id: String,
        name: String,
        localizedName: String? = nil,
        region: BodyPartRegion,
        category: BodyPartCategory,
        relatedParts: [String]? = nil
    ) {
        self.id = id
        self.name = name
        self.localizedName = localizedName
        self.region = region
        self.category = category
        self.relatedParts = relatedParts
    }

    var localizedDescription: String {
        localizedName ?? name
    }
}

// MARK: - BodyPartTaxonomy

class BodyPartTaxonomy {

    nonisolated(unsafe) static let shared = BodyPartTaxonomy()

    private var bodyParts: [BodyPart] = []
    private var currentLanguage: SupportedLanguage = .english

    private init() {
        setupBodyParts()
    }

    // MARK: - Public API

    var allBodyParts: [BodyPart] {
        return bodyParts
    }

    func bodyPart(forID id: String) -> BodyPart? {
        // Case-insensitive search
        return bodyParts.first { $0.id.lowercased() == id.lowercased() }
    }

    func bodyParts(inRegion region: BodyPartRegion) -> [BodyPart] {
        return bodyParts.filter { $0.region == region }
    }

    func relatedParts(forID id: String) -> [BodyPart]? {
        guard let part = bodyPart(forID: id),
              let relatedIDs = part.relatedParts else {
            return nil
        }

        return relatedIDs.compactMap { bodyPart(forID: $0) }
    }

    func isValidBodyPartID(_ id: String) -> Bool {
        return !id.isEmpty && bodyPart(forID: id) != nil
    }

    func setLanguage(_ language: SupportedLanguage) {
        currentLanguage = language
        // In a real implementation, this would reload body parts with new localized names
    }

    // MARK: - Setup

    private func setupBodyParts() {
        // Head region
        bodyParts.append(contentsOf: [
            BodyPart(id: "head", name: "Head", localizedName: localizedString(for: "head"), region: .head, category: .primary, relatedParts: ["neck", "face"]),
            BodyPart(id: "face", name: "Face", localizedName: localizedString(for: "face"), region: .head, category: .secondary, relatedParts: ["head"]),
            BodyPart(id: "neck", name: "Neck", localizedName: localizedString(for: "neck"), region: .head, category: .secondary, relatedParts: ["head", "shoulders"]),
            BodyPart(id: "scalp", name: "Scalp", localizedName: localizedString(for: "scalp"), region: .head, category: .detail, relatedParts: ["head"]),
            BodyPart(id: "jaw", name: "Jaw", localizedName: localizedString(for: "jaw"), region: .head, category: .detail, relatedParts: ["face", "head"]),
        ])

        // Torso region
        bodyParts.append(contentsOf: [
            BodyPart(id: "chest", name: "Chest", localizedName: localizedString(for: "chest"), region: .torso, category: .primary, relatedParts: ["abdomen", "back"]),
            BodyPart(id: "abdomen", name: "Abdomen", localizedName: localizedString(for: "abdomen"), region: .torso, category: .primary, relatedParts: ["chest"]),
            BodyPart(id: "back", name: "Back", localizedName: localizedString(for: "back"), region: .torso, category: .primary, relatedParts: ["spine", "shoulders"]),
            BodyPart(id: "spine", name: "Spine", localizedName: localizedString(for: "spine"), region: .torso, category: .secondary, relatedParts: ["back"]),
            BodyPart(id: "shoulders", name: "Shoulders", localizedName: localizedString(for: "shoulders"), region: .torso, category: .secondary, relatedParts: ["back", "arms"]),
            BodyPart(id: "hips", name: "Hips", localizedName: localizedString(for: "hips"), region: .torso, category: .secondary, relatedParts: ["legs", "abdomen"]),
        ])

        // Arms region
        bodyParts.append(contentsOf: [
            BodyPart(id: "left_arm", name: "Left Arm", localizedName: localizedString(for: "left_arm"), region: .arms, category: .primary, relatedParts: ["left_elbow", "left_wrist"]),
            BodyPart(id: "right_arm", name: "Right Arm", localizedName: localizedString(for: "right_arm"), region: .arms, category: .primary, relatedParts: ["right_elbow", "right_wrist"]),
            BodyPart(id: "left_elbow", name: "Left Elbow", localizedName: localizedString(for: "left_elbow"), region: .arms, category: .secondary, relatedParts: ["left_arm", "left_forearm"]),
            BodyPart(id: "right_elbow", name: "Right Elbow", localizedName: localizedString(for: "right_elbow"), region: .arms, category: .secondary, relatedParts: ["right_arm", "right_forearm"]),
            BodyPart(id: "left_forearm", name: "Left Forearm", localizedName: localizedString(for: "left_forearm"), region: .arms, category: .secondary, relatedParts: ["left_elbow", "left_wrist"]),
            BodyPart(id: "right_forearm", name: "Right Forearm", localizedName: localizedString(for: "right_forearm"), region: .arms, category: .secondary, relatedParts: ["right_elbow", "right_wrist"]),
            BodyPart(id: "left_wrist", name: "Left Wrist", localizedName: localizedString(for: "left_wrist"), region: .arms, category: .detail, relatedParts: ["left_forearm", "left_hand"]),
            BodyPart(id: "right_wrist", name: "Right Wrist", localizedName: localizedString(for: "right_wrist"), region: .arms, category: .detail, relatedParts: ["right_forearm", "right_hand"]),
            BodyPart(id: "left_hand", name: "Left Hand", localizedName: localizedString(for: "left_hand"), region: .arms, category: .detail, relatedParts: ["left_wrist"]),
            BodyPart(id: "right_hand", name: "Right Hand", localizedName: localizedString(for: "right_hand"), region: .arms, category: .detail, relatedParts: ["right_wrist"]),
        ])

        // Legs region
        bodyParts.append(contentsOf: [
            BodyPart(id: "left_thigh", name: "Left Thigh", localizedName: localizedString(for: "left_thigh"), region: .legs, category: .primary, relatedParts: ["left_knee"]),
            BodyPart(id: "right_thigh", name: "Right Thigh", localizedName: localizedString(for: "right_thigh"), region: .legs, category: .primary, relatedParts: ["right_knee"]),
            BodyPart(id: "left_knee", name: "Left Knee", localizedName: localizedString(for: "left_knee"), region: .legs, category: .secondary, relatedParts: ["left_thigh", "left_calf"]),
            BodyPart(id: "right_knee", name: "Right Knee", localizedName: localizedString(for: "right_knee"), region: .legs, category: .secondary, relatedParts: ["right_thigh", "right_calf"]),
            BodyPart(id: "left_calf", name: "Left Calf", localizedName: localizedString(for: "left_calf"), region: .legs, category: .secondary, relatedParts: ["left_knee", "left_ankle"]),
            BodyPart(id: "right_calf", name: "Right Calf", localizedName: localizedString(for: "right_calf"), region: .legs, category: .secondary, relatedParts: ["right_knee", "right_ankle"]),
            BodyPart(id: "left_ankle", name: "Left Ankle", localizedName: localizedString(for: "left_ankle"), region: .legs, category: .detail, relatedParts: ["left_calf", "left_foot"]),
            BodyPart(id: "right_ankle", name: "Right Ankle", localizedName: localizedString(for: "right_ankle"), region: .legs, category: .detail, relatedParts: ["right_calf", "right_foot"]),
            BodyPart(id: "left_foot", name: "Left Foot", localizedName: localizedString(for: "left_foot"), region: .legs, category: .detail, relatedParts: ["left_ankle"]),
            BodyPart(id: "right_foot", name: "Right Foot", localizedName: localizedString(for: "right_foot"), region: .legs, category: .detail, relatedParts: ["right_ankle"]),
        ])
    }

    private func localizedString(for key: String) -> String? {
        // In a real implementation, this would use NSLocalizedString
        // For now, provide Chinese translations for common parts
        let chineseTranslations: [String: String] = [
            "head": "头部",
            "face": "脸部",
            "neck": "颈部",
            "scalp": "头皮",
            "jaw": "下颚",
            "chest": "胸部",
            "abdomen": "腹部",
            "back": "背部",
            "spine": "脊柱",
            "shoulders": "肩膀",
            "hips": "臀部",
            "left_arm": "左臂",
            "right_arm": "右臂",
            "left_elbow": "左肘",
            "right_elbow": "右肘",
            "left_forearm": "左前臂",
            "right_forearm": "右前臂",
            "left_wrist": "左手腕",
            "right_wrist": "右手腕",
            "left_hand": "左手",
            "right_hand": "右手",
            "left_thigh": "左大腿",
            "right_thigh": "右大腿",
            "left_knee": "左膝",
            "right_knee": "右膝",
            "left_calf": "左小腿",
            "right_calf": "右小腿",
            "left_ankle": "左脚踝",
            "right_ankle": "右脚踝",
            "left_foot": "左脚",
            "right_foot": "右脚",
        ]

        return chineseTranslations[key]
    }
}

// MARK: - SupportedLanguage

enum SupportedLanguage {
    case english
    case chinese
    case spanish
}
