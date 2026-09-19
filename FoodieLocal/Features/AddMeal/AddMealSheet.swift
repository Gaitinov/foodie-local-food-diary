import SwiftUI

struct AddMealSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showUnavailableAlert = false
    @State private var unavailableMode = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
#if os(macOS)
                MobileMacNavigationBar(title: "Добавить еду", onClose: { dismiss() })
#endif

#if os(iOS)
                Text("Добавить еду")
                    .font(.title.bold())
#endif

                Text("Choose photo recognition with Apple Intelligence or Gemini, or enter your meal manually offline.")
                    .foregroundStyle(.secondary)

                VStack(spacing: 12) {
                    NavigationLink {
                        PhotoMealView {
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

                    unavailableButton(
                        title: "Описание",
                        subtitle: "Опишите, что вы съели",
                        systemImage: "pencil.and.scribble"
                    )

                    NavigationLink {
                        ManualMealView {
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
                }

                Spacer()
            }
#if os(iOS)
            .padding(24)
            .navigationTitle("Новая запись")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") {
                        dismiss()
                    }
                }
            }
#else
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
#endif
            .alert("Режим пока недоступен", isPresented: $showUnavailableAlert) {
                Button("Понятно", role: .cancel) {}
            } message: {
                Text(AppLocalization.unavailableModeMessage(modeKey: unavailableMode))
            }
        }
#if os(macOS)
        .frame(width: MobileMacLayout.windowWidth, height: MobileMacLayout.windowHeight)
#endif
        .presentationDragIndicator(.visible)
    }

    private func unavailableButton(title: String, subtitle: String, systemImage: String) -> some View {
        Button {
            unavailableMode = title
            showUnavailableAlert = true
        } label: {
            AddMealOptionLabel(title: title, subtitle: subtitle, systemImage: systemImage)
                .opacity(0.55)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Режим будет доступен на следующем этапе")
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
