import SwiftUI

struct AIProviderPicker: View {
    @Environment(\.scenePhase) private var scenePhase
    @Binding var selection: AIProviderChoice
    @Binding var appleAvailability: AppleIntelligenceAvailability
    let requiresImages: Bool

    init(
        selection: Binding<AIProviderChoice>,
        appleAvailability: Binding<AppleIntelligenceAvailability>,
        requiresImages: Bool = false
    ) {
        _selection = selection
        _appleAvailability = appleAvailability
        self.requiresImages = requiresImages
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(AIProviderChoice.allCases) { choice in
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

                Text(AppLocalization.string("Apple Intelligence uses English names. Weight and nutrition are approximate estimates; review them before saving. Data stays on this device."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Button(AppLocalization.string("Check availability again")) { refreshAvailability() }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("provider.checkAvailability")
            } else {
                Text(AppLocalization.string("Gemini receives only the meal input after you tap Analyze. No provider is selected automatically on failure."))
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
        appleAvailability = .current(requiresImages: requiresImages)
    }
}
