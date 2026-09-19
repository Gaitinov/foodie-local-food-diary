import PhotosUI
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

struct PhotoMealView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let provider: any AIProvider
    let onSaved: () -> Void

    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImageData: Data?
    @State private var selectedMimeType: String?
    @State private var form = MealDraftEditorState.empty
    @State private var uncertainties: [String] = []
    @State private var isDraftReady = false
    @State private var isAnalyzing = false
    @State private var errorMessage: String?
    @State private var isErrorPresented = false
    @State private var isSaveConfirmationPresented = false
    @State private var mealType: MealType = .lunch
    @State private var consumedAt = Date.now
#if os(macOS)
    @State private var isFileImporterPresented = false
#endif

    init(
        provider: (any AIProvider)? = nil,
        onSaved: @escaping () -> Void = {}
    ) {
        self.provider = provider ?? GeminiProvider()
        self.onSaved = onSaved
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
#if os(macOS)
                MobileMacNavigationBar(title: "По фото", onBack: { dismiss() })
#endif

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        photoSection

                        if isDraftReady {
                            draftSection
                        } else {
                            analyzeSection
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                    .padding(.bottom, 24)
#if os(macOS)
                    .frame(width: 390, alignment: .topLeading)
#endif
                }
#if os(macOS)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if isDraftReady {
                        MobileMacPrimaryButton(title: "Подтвердить и сохранить") {
                            save()
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.thinMaterial)
                    }
                }
#endif
            }
#if os(iOS)
            .navigationTitle("По фото")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        save()
                    }
                    .fontWeight(.semibold)
                    .disabled(!isDraftReady || isAnalyzing)
                }
            }
#endif
        }
        .onChange(of: selectedItem) { _, item in
            loadPhoto(from: item)
        }
        .alert("Не удалось выполнить действие", isPresented: $isErrorPresented) {
            Button("Понятно", role: .cancel) {}
        } message: {
            Text(errorMessage ?? AppLocalization.string("Попробуйте ещё раз."))
        }
        .alert("Запись сохранена", isPresented: $isSaveConfirmationPresented) {
            Button("Готово") {
                onSaved()
            }
        } message: {
            Text("Проверьте запись в дневнике или истории.")
        }
#if os(macOS)
        .fileImporter(
            isPresented: $isFileImporterPresented,
            allowedContentTypes: [.image],
            allowsMultipleSelection: false,
            onCompletion: handleFileImport
        )
#endif
#if os(macOS)
        .frame(width: MobileMacLayout.windowWidth, height: MobileMacLayout.windowHeight)
#endif
    }

    private var photoSection: some View {
        formSection("1. Фото") {
            VStack(alignment: .leading, spacing: 12) {
                if let selectedImageData {
                    MealPhotoPreview(data: selectedImageData)
                        .frame(maxWidth: .infinity)
                        .frame(height: 180)
                } else {
                    ContentUnavailableView(
                        "Фото не выбрано",
                        systemImage: "photo",
                        description: photoSelectionDescription
                    )
                    .frame(maxWidth: .infinity)
                    .frame(height: 150)
                }

                PhotosPicker(selection: $selectedItem, matching: .images) {
                    Label(
                        AppLocalization.string(selectedImageData == nil ? "Выбрать фото" : "Заменить фото"),
                        systemImage: "photo.on.rectangle"
                    )
                    .frame(maxWidth: .infinity)
                }
#if os(macOS)
                .buttonStyle(.borderedProminent)
#endif
                .accessibilityLabel(
                    AppLocalization.string(
                        selectedImageData == nil ? "Выбрать фото блюда" : "Заменить фото блюда"
                    )
                )

#if os(macOS)
                Button {
                    isFileImporterPresented = true
                } label: {
                    Label("Выбрать файл на Mac", systemImage: "folder")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .accessibilityLabel("Выбрать файл изображения на Mac")
#endif
            }
        }
    }

    private var analyzeSection: some View {
        formSection("2. Распознавание") {
            VStack(alignment: .leading, spacing: 10) {
                Text("Gemini сформирует черновик. Запись не сохранится, пока вы не проверите и не подтвердите результат.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    analyze()
                } label: {
                    HStack {
                        if isAnalyzing {
                            ProgressView()
                                .controlSize(.small)
                        }
                        Text(AppLocalization.string(isAnalyzing ? "Анализируем…" : "Распознать блюдо"))
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedImageData == nil || selectedMimeType == nil || isAnalyzing)
                .accessibilityHint("Отправляет выбранное фото в Gemini и создаёт редактируемый черновик")
            }
        }
    }

    private var draftSection: some View {
        formSection("3. Проверьте и исправьте") {
            VStack(alignment: .leading, spacing: 14) {
                Text("Результат приблизительный. Исправьте значения перед сохранением.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                mealDraftField("Название блюда", text: $form.name)
                mealDraftField("Вес порции, г", text: $form.weight)
                nutritionField("Калории", text: $form.calories, unit: "ккал")
                nutritionField("Белки", text: $form.protein, unit: "г")
                nutritionField("Жиры", text: $form.fat, unit: "г")
                nutritionField("Углеводы", text: $form.carbs, unit: "г")

                mealTypeField
                consumedAtField

                if !form.components.isEmpty {
                    Text("Компоненты")
                        .font(.headline)
                        .padding(.top, 4)

                    ForEach($form.components) { $component in
                        componentEditor($component)
                    }
                }

                Button {
                    form.components.append(.empty)
                } label: {
                    Label("Добавить компонент", systemImage: "plus.circle")
                }
                .buttonStyle(.borderless)

                Text("Заметка")
                    .font(.headline)
                TextEditor(text: $form.notes)
                    .frame(minHeight: 70)
                    .padding(8)
                    .background(fieldBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                if !uncertainties.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Что осталось неопределённым")
                            .font(.headline)
                        ForEach(uncertainties, id: \.self) { uncertainty in
                            Label(uncertainty, systemImage: "info.circle")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

            }
        }
    }

    @ViewBuilder
    private func componentEditor(_ component: Binding<MealComponentEditorState>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(
                    component.wrappedValue.name.isEmpty
                        ? AppLocalization.string("Новый компонент")
                        : component.wrappedValue.name
                )
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Button("Удалить", role: .destructive) {
                    form.components.removeAll { $0.id == component.wrappedValue.id }
                }
                .buttonStyle(.borderless)
            }

            mealDraftField("Название", text: component.name)
            nutritionField("Вес", text: component.estimatedGrams, unit: "г")
            nutritionField("Калории", text: component.calories, unit: "ккал")
            nutritionField("Белки", text: component.proteinGrams, unit: "г")
            nutritionField("Жиры", text: component.fatGrams, unit: "г")
            nutritionField("Углеводы", text: component.carbsGrams, unit: "г")
        }
        .padding(12)
        .background(fieldBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    @ViewBuilder
    private var mealTypeField: some View {
#if os(macOS)
        MobileMacMealTypePicker(selection: $mealType)
#else
        Picker("Тип приёма пищи", selection: $mealType) {
            ForEach(MealType.allCases) { type in
                Text(type.title).tag(type)
            }
        }
#endif
    }

    @ViewBuilder
    private var consumedAtField: some View {
#if os(macOS)
        MobileMacDateField(date: $consumedAt)
#else
        DatePicker("Дата и время", selection: $consumedAt, displayedComponents: [.date, .hourAndMinute])
#endif
    }

    @ViewBuilder
    private func mealDraftField(_ title: String, text: Binding<String>) -> some View {
#if os(macOS)
        VStack(alignment: .leading, spacing: 6) {
            Text(AppLocalization.string(title))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            MobileMacTextField(text: text, placeholder: title)
                .accessibilityLabel(AppLocalization.string(title))
        }
#else
        TextField(AppLocalization.string(title), text: text)
            .textInputAutocapitalization(.sentences)
#endif
    }

    @ViewBuilder
    private func nutritionField(_ title: String, text: Binding<String>, unit: String) -> some View {
#if os(macOS)
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 6) {
                Text(AppLocalization.string(title))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                MobileMacTextField(text: text, placeholder: title)
                    .accessibilityLabel(AppLocalization.string(title))
            }
            Text(AppLocalization.string(unit))
                .foregroundStyle(.secondary)
                .frame(minWidth: 30, alignment: .trailing)
        }
#else
        HStack {
            TextField(AppLocalization.string(title), text: text)
#if os(iOS)
                .keyboardType(.decimalPad)
#endif
            Text(AppLocalization.string(unit))
                .foregroundStyle(.secondary)
        }
#endif
    }

    @ViewBuilder
    private func formSection<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(AppLocalization.string(title))
                .font(.headline)
            content()
        }
        .padding(16)
#if os(macOS)
        .frame(width: 358, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
#else
        .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.quaternary, lineWidth: 1)
        }
#endif
    }

    private var fieldBackground: some ShapeStyle {
#if os(macOS)
        Color(nsColor: .textBackgroundColor)
#else
        Color(uiColor: .secondarySystemBackground)
#endif
    }

    private var photoSelectionDescription: Text {
#if os(macOS)
        Text("Выберите снимок из медиатеки или файл на Mac.")
#else
        Text("Выберите снимок блюда из медиатеки.")
#endif
    }

    private func loadPhoto(from item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            do {
                guard let data = try await item.loadTransferable(type: Data.self),
                      let mimeType = MealImageData.mimeType(for: data) else {
                    throw AIProviderError.invalidImage
                }
                await MainActor.run {
                    applyLoadedPhoto(data: data, mimeType: mimeType)
                }
            } catch {
                await MainActor.run {
                    present(error)
                }
            }
        }
    }

#if os(macOS)
    private func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            loadPhoto(from: url)
        case .failure(let error):
            if let cocoaError = error as? CocoaError, cocoaError.code == .userCancelled {
                return
            }
            present(error)
        }
    }

    private func loadPhoto(from url: URL) {
        let hasSecurityScopedAccess = url.startAccessingSecurityScopedResource()

        Task {
            defer {
                if hasSecurityScopedAccess {
                    url.stopAccessingSecurityScopedResource()
                }
            }

            do {
                let data = try await Task.detached(priority: .userInitiated) {
                    try Data(contentsOf: url, options: [.mappedIfSafe])
                }.value

                guard let mimeType = MealImageData.mimeType(for: data) else {
                    throw AIProviderError.invalidImage
                }

                await MainActor.run {
                    applyLoadedPhoto(data: data, mimeType: mimeType)
                }
            } catch {
                await MainActor.run {
                    present(error)
                }
            }
        }
    }
#endif

    private func applyLoadedPhoto(data: Data, mimeType: String) {
        selectedImageData = data
        selectedMimeType = mimeType
        form = .empty
        uncertainties = []
        isDraftReady = false
        errorMessage = nil
    }

    private func analyze() {
        guard let data = selectedImageData, let mimeType = selectedMimeType else { return }
        isAnalyzing = true
        errorMessage = nil

        Task {
            do {
                let draft = try await provider.analyzeMealPhoto(data: data, mimeType: mimeType)
                await MainActor.run {
                    form = MealDraftEditorState(draft: draft)
                    uncertainties = draft.uncertainties
                    isDraftReady = true
                    isAnalyzing = false
                }
            } catch {
                await MainActor.run {
                    isAnalyzing = false
                    present(error)
                }
            }
        }
    }

    private func save() {
        guard let data = selectedImageData, let mimeType = selectedMimeType else {
            present(AIProviderError.invalidImage)
            return
        }

        do {
            let draft = try form.makeDraft()
            guard draft.calories != nil else {
                throw MealDraftError.missingCalories
            }

            let photoStore = MealPhotoStore()
            let meal = try MealEntryFactory.makePhotoAIEntry(
                from: draft,
                mealType: mealType,
                consumedAt: consumedAt,
                imageLocalPath: nil,
                providerName: provider.displayName
            )
            let imageLocalPath = try photoStore.save(data: data, mimeType: mimeType)
            meal.imageLocalPath = imageLocalPath

            modelContext.insert(meal)
            do {
                try modelContext.save()
                isSaveConfirmationPresented = true
            } catch {
                modelContext.delete(meal)
                try? photoStore.remove(relativePath: imageLocalPath)
                throw error
            }
        } catch {
            present(error)
        }
    }

    private func present(_ error: Error) {
        errorMessage = error.localizedDescription
        isErrorPresented = true
    }
}

private struct MealPhotoPreview: View {
    let data: Data

    var body: some View {
#if os(iOS)
        if let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        } else {
            placeholder
        }
#elseif os(macOS)
        if let image = NSImage(data: data) {
            Image(nsImage: image)
                .resizable()
                .scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        } else {
            placeholder
        }
#endif
    }

    private var placeholder: some View {
        Image(systemName: "photo")
            .font(.largeTitle)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

#Preview {
    NavigationStack {
        PhotoMealView()
    }
    .modelContainer(PreviewData.container)
}
