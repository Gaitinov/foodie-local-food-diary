import Foundation

protocol AIProvider {
    var displayName: String { get }

    func analyzeMealPhoto(data: Data, mimeType: String) async throws -> MealDraft
}

protocol AIHTTPTransport {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

extension URLSession: AIHTTPTransport {}

enum AIProviderError: LocalizedError, Equatable {
    case apiKeyMissing
    case invalidImage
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
            return "Добавьте Gemini API key в настройках приложения."
        case .invalidImage:
            return "Не удалось определить формат изображения. Выберите другое фото."
        case .imageTooLarge:
            return "Фото слишком большое для inline-запроса Gemini. Выберите фото меньшего размера."
        case .invalidEndpoint:
            return "Не удалось подготовить адрес Gemini API."
        case let .requestFailed(statusCode, message):
            if let message, !message.isEmpty {
                return "Gemini API вернул ошибку \(statusCode): \(message)"
            }
            return "Gemini API вернул ошибку \(statusCode). Проверьте ключ и доступность модели."
        case .emptyResponse:
            return "Gemini не вернул результат анализа."
        case .invalidResponse:
            return "Gemini вернул ответ в неожиданном формате."
        case .responseDecodingFailed:
            return "Не удалось разобрать JSON-результат Gemini."
        case .transportFailed:
            return "Не удалось связаться с Gemini. Проверьте интернет-соединение."
        case .requestTimedOut:
            return "Gemini не ответил вовремя. Проверьте интернет-соединение и попробуйте ещё раз."
        case .keychainUnavailable:
            return "Не удалось прочитать Gemini API key из защищённого хранилища."
        }
    }
}
