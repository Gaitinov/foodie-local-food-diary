import SwiftUI

struct AIProviderPicker: View {
    @Environment(\.scenePhase) private var scenePhase
    @Binding var selection: PhotoAIProviderChoice
    @Binding var appleAvailability: AppleIntelligenceAvailability

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(PhotoAIProviderChoice.allCases) { choice in
                Button {
                    selection = choice
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: selection == choice ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(selection == choice ? Color.orange : .secondary)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(choice.title).font(.subheadline.weight(.semibold))
                            Text(choice.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                    .background(selection == choice ? Color.orange.opacity(0.1) : .clear,
                                in: RoundedRectangle(cornerRadius: 12))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("provider.\(choice.rawValue)")
                .accessibilityAddTraits(selection == choice ? .isSelected : [])
            }

            if selection == .appleIntelligence {
                Label(appleAvailability.message,
                      systemImage: appleAvailability == .available ? "checkmark.circle" : "info.circle")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("Apple recognition uses English names. Calories, weight and macros must be entered manually. Photos stay on this device.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Button("Check availability again") { refreshAvailability() }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("provider.checkAvailability")
            } else {
                Text("Gemini receives the selected photo only when you tap Analyze meal. No provider is selected automatically on failure.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onAppear { refreshAvailability() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refreshAvailability() }
        }
    }

    private func refreshAvailability() {
        appleAvailability = .current
    }
}
