import Foundation

enum AIProviderChoice: String, CaseIterable, Identifiable {
    case gemini
    case appleIntelligence

    static let defaultsKey = "photoAIProvider"
    var id: String { rawValue }

    static var defaultChoice: Self {
        defaultChoice(requiresImages: false)
    }

    static func defaultChoice(requiresImages: Bool) -> Self {
        defaultChoice(for: AppleIntelligenceAvailability.current(requiresImages: requiresImages))
    }

    static func defaultChoice(for availability: AppleIntelligenceAvailability) -> Self {
        availability == .available ? .appleIntelligence : .gemini
    }

    var title: String {
        switch self {
        case .gemini: "Gemini"
        case .appleIntelligence: "Apple Intelligence"
        }
    }

    var subtitle: String {
        switch self {
        case .gemini: AppLocalization.string("Cloud analysis · API key required")
        case .appleIntelligence: AppLocalization.string("On-device recognition · no API key")
        }
    }

    func makeProvider() -> any AIProvider {
        switch self {
        case .gemini: GeminiProvider()
        case .appleIntelligence: AppleIntelligenceProvider()
        }
    }
}
