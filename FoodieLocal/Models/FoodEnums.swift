import Foundation

enum MealType: String, CaseIterable, Codable, Identifiable {
    case breakfast
    case lunch
    case dinner
    case snack

    var id: String { rawValue }

    var title: String {
        switch self {
        case .breakfast:
            AppLocalization.string("Breakfast")
        case .lunch:
            AppLocalization.string("Lunch")
        case .dinner:
            AppLocalization.string("Dinner")
        case .snack:
            AppLocalization.string("Snack")
        }
    }

    var systemImage: String {
        switch self {
        case .breakfast:
            "sunrise.fill"
        case .lunch:
            "sun.max.fill"
        case .dinner:
            "moon.stars.fill"
        case .snack:
            "fork.knife"
        }
    }

    var sortOrder: Int {
        switch self {
        case .breakfast:
            0
        case .lunch:
            1
        case .dinner:
            2
        case .snack:
            3
        }
    }
}

enum EntrySource: String, Codable, CaseIterable, Identifiable {
    case manual
    case photoAI
    case textAI

    var id: String { rawValue }
}

enum AIConfidence: String, Codable, CaseIterable, Identifiable {
    case low
    case medium
    case high

    var id: String { rawValue }
}
