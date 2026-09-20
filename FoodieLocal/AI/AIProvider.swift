import Foundation

protocol AIProvider {
    var displayName: String { get }

    func analyzeMealPhoto(data: Data, mimeType: String) async throws -> MealDraft
    func analyzeMealDescription(text: String) async throws -> MealDraft
}

protocol AIHTTPTransport {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

extension URLSession: AIHTTPTransport {}

enum AIProviderError: LocalizedError, Equatable {
    case apiKeyMissing
    case invalidImage
    case invalidDescription
    case imageTooLarge
    case invalidEndpoint
    case requestFailed(statusCode: Int, message: String?)
    case emptyResponse
    case invalidResponse
    case responseDecodingFailed
    case transportFailed
    case requestTimedOut
    case keychainUnavailable

    var errorDescription: String? {
        switch self {
        case .apiKeyMissing:
            return AppLocalization.string("Add a Gemini API key in Settings.")
        case .invalidImage:
            return AppLocalization.string("The image format could not be detected. Choose another photo.")
        case .invalidDescription:
            return AppLocalization.string("Describe what you ate before starting the analysis.")
        case .imageTooLarge:
            return AppLocalization.string("The photo is too large for a Gemini inline request. Choose a smaller photo.")
        case .invalidEndpoint:
            return AppLocalization.string("Could not prepare the Gemini API URL.")
        case let .requestFailed(statusCode, message):
            if let message, !message.isEmpty {
                return AppLocalization.format("Gemini API returned error %ld: %@", statusCode, message)
            }
            return AppLocalization.format(
                "Gemini API returned error %ld. Check your key and model availability.",
                statusCode
            )
        case .emptyResponse:
            return AppLocalization.string("Gemini did not return an analysis result.")
        case .invalidResponse:
            return AppLocalization.string("Gemini returned an unexpected response format.")
        case .responseDecodingFailed:
            return AppLocalization.string("The Gemini JSON result could not be decoded.")
        case .transportFailed:
            return AppLocalization.string("Could not connect to Gemini. Check your internet connection.")
        case .requestTimedOut:
            return AppLocalization.string("Gemini did not respond in time. Check your internet connection and try again.")
        case .keychainUnavailable:
            return AppLocalization.string("Could not read the Gemini API key from secure storage.")
        }
    }
}
