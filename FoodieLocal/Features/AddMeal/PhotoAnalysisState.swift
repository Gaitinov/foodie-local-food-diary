import Combine
import Foundation

@MainActor
final class PhotoAnalysisState: ObservableObject {
    struct Failure: Equatable {
        let id = UUID()
        let message: String
    }

    @Published var form = MealDraftEditorState.empty
    @Published private(set) var uncertainties: [String] = []
    @Published private(set) var draftProviderName: String?
    @Published private(set) var isAnalyzing = false
    @Published private(set) var failure: Failure?

    private var requestTask: Task<Void, Never>?
    private var requestID: UUID?

    var isDraftReady: Bool { draftProviderName != nil }

    @discardableResult
    func analyze(data: Data, mimeType: String, provider: any AIProvider) -> Task<Void, Never> {
        startAnalysis(providerName: provider.displayName) {
            try await provider.analyzeMealPhoto(data: data, mimeType: mimeType)
        }
    }

    @discardableResult
    func analyze(description: String, provider: any AIProvider) -> Task<Void, Never> {
        startAnalysis(providerName: provider.displayName) {
            try await provider.analyzeMealDescription(text: description)
        }
    }

    @discardableResult
    private func startAnalysis(
        providerName: String,
        _ operation: @escaping () async throws -> MealDraft
    ) -> Task<Void, Never> {
        resetDraft()
        let id = UUID()
        requestID = id
        isAnalyzing = true
        let task = Task { [weak self] in
            do {
                let draft = try await operation()
                try Task.checkCancellation()
                try draft.validate()
                guard let self, self.requestID == id else { return }
                var form = MealDraftEditorState(draft: draft)
                form.recalculateNutritionFromComponents()
                self.form = form
                self.uncertainties = draft.uncertainties
                self.draftProviderName = providerName
            } catch {
                guard let self, self.requestID == id else { return }
                if !Task.isCancelled, !(error is CancellationError) {
                    self.failure = Failure(message: error.localizedDescription)
                }
            }
            guard let self, self.requestID == id else { return }
            self.isAnalyzing = false
            self.requestTask = nil
            self.requestID = nil
        }
        requestTask = task
        return task
    }

    func cancel() {
        requestID = nil
        requestTask?.cancel()
        requestTask = nil
        isAnalyzing = false
    }

    func resetDraft() {
        cancel()
        form = .empty
        uncertainties = []
        draftProviderName = nil
        failure = nil
    }
}
