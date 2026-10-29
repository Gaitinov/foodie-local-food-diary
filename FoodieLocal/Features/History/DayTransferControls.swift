import SwiftData
import SwiftUI

struct DayTransferControls: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var clipboard: DayMealTransferClipboard

    let entries: [MealEntry]
    let selectedDate: Date

    @State private var isPasteConfirmationPresented = false
    @State private var message: String?

    private var transfer: DayMealTransfer? {
        clipboard.transfer
    }

    private var canPaste: Bool {
        guard let transfer else { return false }
        return !transfer.meals.isEmpty
            && !Calendar.autoupdatingCurrent.isDate(transfer.sourceDate, inSameDayAs: selectedDate)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Button(action: copyDay) {
                    Label(AppLocalization.string("Копировать день"), systemImage: "doc.on.doc")
                        .font(.subheadline.weight(.medium))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(entries.isEmpty)
                .accessibilityIdentifier("history.copy-day")

                Button {
                    isPasteConfirmationPresented = true
                } label: {
                    Label(AppLocalization.string("Вставить день"), systemImage: "doc.on.clipboard")
                        .font(.subheadline.weight(.medium))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(!canPaste)
                .accessibilityIdentifier("history.paste-day")
            }

            if let transfer {
                Text(AppLocalization.dayTransferStatus(
                    count: transfer.meals.count,
                    date: transfer.sourceDate.foodieShortDate
                ))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("history.day-transfer-status")
            }
        }
        .confirmationDialog(
            AppLocalization.string("Добавить скопированные записи?"),
            isPresented: $isPasteConfirmationPresented,
            titleVisibility: .visible
        ) {
            Button(AppLocalization.string("Вставить")) {
                pasteDay()
            }
            Button(AppLocalization.string("Отмена"), role: .cancel) { }
        } message: {
            if let transfer {
                let prompt = AppLocalization.dayTransferPastePrompt(
                    count: transfer.meals.count,
                    date: selectedDate.foodieShortDate
                )
                let message = transfer.containsSavedPhotos
                    ? "\(prompt)\n\n\(AppLocalization.string("Сохранённые фотографии не будут скопированы."))"
                    : prompt
                Text(message)
            }
        }
        .alert(
            AppLocalization.string("Перенос дня"),
            isPresented: Binding(
                get: { message != nil },
                set: { if !$0 { message = nil } }
            )
        ) {
            Button(AppLocalization.string("Понятно"), role: .cancel) { message = nil }
        } message: {
            Text(message ?? "")
        }
    }

    private func copyDay() {
        let copied = DayMealTransfer(entries: entries, sourceDate: selectedDate)
        guard !copied.meals.isEmpty else { return }
        clipboard.transfer = copied
        message = AppLocalization.dayCopied(count: copied.meals.count)
    }

    private func pasteDay() {
        guard let transfer else { return }
        let copiedEntries = transfer.entries(on: selectedDate)
        guard !copiedEntries.isEmpty else {
            message = AppLocalization.string("Выберите другой день для вставки.")
            return
        }

        copiedEntries.forEach(modelContext.insert)
        do {
            try modelContext.save()
            message = AppLocalization.dayPasted(count: copiedEntries.count)
        } catch {
            copiedEntries.forEach(modelContext.delete)
            message = AppLocalization.string("Не удалось вставить записи. Попробуйте ещё раз.")
        }
    }
}
