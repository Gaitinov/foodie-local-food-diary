import SwiftUI

struct AddMealSheet: View {
    @Environment(\.dismiss) private var dismiss

    let targetDate: Date
    let onManualMealCreated: ((MealEntry) -> Void)?

    init(
        targetDate: Date = .now,
        onManualMealCreated: ((MealEntry) -> Void)? = nil
    ) {
        self.targetDate = targetDate
        self.onManualMealCreated = onManualMealCreated
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
#if os(macOS)
                MobileMacNavigationBar(title: "Добавить еду", onClose: { dismiss() })
#endif

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
#if os(iOS)
                        Text("Добавить еду")
                            .font(.title.bold())
#endif

                        Text(AppLocalization.string("Use Apple Intelligence or Gemini for a photo or description, or enter the meal manually offline."))
                            .foregroundStyle(.secondary)

                        VStack(spacing: 12) {
                            NavigationLink {
                                FavoriteFoodsView(targetDate: targetDate) {
                                    dismiss()
                                }
                            } label: {
                                AddMealOptionLabel(
                                    title: "Избранные продукты",
                                    subtitle: "Быстро добавить продукт с привычной порцией",
                                    systemImage: "star.fill"
                                )
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("add-meal.favorites")

                            NavigationLink {
                                PhotoMealView(targetDate: targetDate) {
                                    dismiss()
                                }
                            } label: {
                                AddMealOptionLabel(
                                    title: "Фото",
                                    subtitle: "Распознать блюдо и проверить результат",
                                    systemImage: "camera.fill"
                                )
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("add-meal.photo")

                            NavigationLink {
                                TextMealView(targetDate: targetDate) {
                                    dismiss()
                                }
                            } label: {
                                AddMealOptionLabel(
                                    title: "Описание",
                                    subtitle: "Опишите, что вы съели",
                                    systemImage: "pencil.and.scribble"
                                )
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("add-meal.description")

                            NavigationLink {
                                ManualMealView(
                                    targetDate: targetDate,
                                    onManualMealCreated: onManualMealCreated
                                ) {
                                    dismiss()
                                }
                            } label: {
                                AddMealOptionLabel(
                                    title: "Вручную",
                                    subtitle: "Введите данные самостоятельно",
                                    systemImage: "keyboard"
                                )
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("add-meal.manual")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(24)
                }
            }
#if os(iOS)
            .navigationTitle("Новая запись")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") {
                        dismiss()
                    }
                }
            }
#endif
        }
#if os(macOS)
        .frame(width: MobileMacLayout.windowWidth, height: MobileMacLayout.windowHeight)
#endif
        .presentationDragIndicator(.visible)
    }

}

private struct AddMealOptionLabel: View {
    let title: String
    let subtitle: String
    let systemImage: String

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: systemImage)
                .font(.title2)
                .foregroundStyle(.orange)
                .frame(width: 48, height: 48)
                .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(AppLocalization.string(title))
                    .font(.headline)
                Text(AppLocalization.string(subtitle))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
            Image(systemName: "chevron.right")
                .foregroundStyle(.tertiary)
        }
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(.quaternary, lineWidth: 1)
        }
    }
}

#Preview {
    AddMealSheet()
        .modelContainer(PreviewData.container)
}
