import SwiftUI

#if os(macOS)
import AppKit

enum MobileMacLayout {
    static let windowWidth: CGFloat = 390
    static var windowHeight: CGFloat {
        let availableHeight = NSScreen.main?.visibleFrame.height ?? 584
        return min(560, max(360, availableHeight - 24))
    }
}

/// Keeps the native macOS window at a phone-like size, including after macOS
/// restores a previously oversized window frame for the same bundle ID.
struct MobileMacWindowConfigurator: NSViewRepresentable {
    let contentSize: CGSize

    func makeNSView(context: Context) -> NSView {
        NSView(frame: .zero)
    }

    func updateNSView(_ view: NSView, context: Context) {
        guard let window = view.window else { return }

        let targetContentSize = NSSize(width: contentSize.width, height: contentSize.height)
        let currentContentSize = window.contentRect(forFrameRect: window.frame).size
        if abs(currentContentSize.width - targetContentSize.width) > 0.5
            || abs(currentContentSize.height - targetContentSize.height) > 0.5 {
            window.setContentSize(targetContentSize)
        }

        let fixedFrameSize = window.frame.size
        if window.minSize != fixedFrameSize {
            window.minSize = fixedFrameSize
        }
        if window.maxSize != fixedFrameSize {
            window.maxSize = fixedFrameSize
        }

        guard let visibleFrame = (window.screen ?? NSScreen.main)?.visibleFrame else { return }

        var origin = window.frame.origin
        origin.x = min(max(origin.x, visibleFrame.minX), visibleFrame.maxX - fixedFrameSize.width)
        origin.y = min(max(origin.y, visibleFrame.minY), visibleFrame.maxY - fixedFrameSize.height)
        if origin != window.frame.origin {
            window.setFrameOrigin(origin)
        }
    }
}

struct MobileMacNavigationBar: View {
    let title: String
    var onBack: (() -> Void)? = nil
    var onClose: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 12) {
            if let onBack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.body.weight(.semibold))
                        .frame(width: 32, height: 32)
                        .background(Color(nsColor: .controlBackgroundColor), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(AppLocalization.string("Назад"))
            }

            Text(AppLocalization.string(title))
                .font(.headline)
                .lineLimit(1)

            Spacer(minLength: 0)

            if let onClose {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.body.weight(.semibold))
                        .frame(width: 32, height: 32)
                        .background(Color(nsColor: .controlBackgroundColor), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(AppLocalization.string("Закрыть"))
            } else if onBack != nil {
                Color.clear.frame(width: 32, height: 32)
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 52)
        .background(Color(nsColor: .windowBackgroundColor))
        .overlay(alignment: .bottom) {
            Divider()
                .opacity(0.45)
        }
    }
}

struct MobileMacTextField: View {
    @Binding var text: String
    let placeholder: String

    var body: some View {
        TextField(AppLocalization.string(placeholder), text: $text)
            .textFieldStyle(.plain)
            .padding(.horizontal, 12)
            .frame(height: 42)
            .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(.quaternary, lineWidth: 1)
            }
    }
}

struct MobileMacDateField: View {
    @Binding var date: Date
    @State private var isPickerPresented = false

    var body: some View {
        Button {
            isPickerPresented = true
        } label: {
            HStack(spacing: 10) {
                Text("\(date.foodieShortDate) · \(date.foodieTime)")
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 8)
                Image(systemName: "calendar")
                    .foregroundStyle(.orange)
            }
            .padding(.horizontal, 12)
            .frame(height: 42)
            .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(.quaternary, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(AppLocalization.string("Дата и время"))
        .accessibilityValue("\(date.foodieShortDate), \(date.foodieTime)")
        .sheet(isPresented: $isPickerPresented) {
            VStack(spacing: 16) {
                Text("Дата и время")
                    .font(.headline)

                DatePicker(
                    "Дата и время",
                    selection: $date,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .datePickerStyle(.graphical)

                Button("Готово") {
                    isPickerPresented = false
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(24)
            .frame(width: 340, height: 360)
        }
    }
}

struct MobileMacDayField: View {
    @Binding var date: Date
    @State private var isPickerPresented = false

    var body: some View {
        Button {
            isPickerPresented = true
        } label: {
            HStack(spacing: 10) {
                Text(date.foodieShortDate)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Image(systemName: "calendar")
                    .foregroundStyle(.orange)
            }
            .padding(.horizontal, 12)
            .frame(height: 42)
            .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(.quaternary, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(AppLocalization.string("Выбрать день истории"))
        .accessibilityValue(date.foodieShortDate)
        .sheet(isPresented: $isPickerPresented) {
            VStack(spacing: 16) {
                Text("Выбрать день")
                    .font(.headline)

                DatePicker("День", selection: $date, displayedComponents: .date)
                    .datePickerStyle(.graphical)

                Button("Готово") {
                    isPickerPresented = false
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(24)
            .frame(width: 340, height: 360)
        }
    }
}

struct MobileMacMealTypePicker: View {
    @Binding var selection: MealType
    @State private var isPickerPresented = false

    var body: some View {
        Button {
            isPickerPresented = true
        } label: {
            HStack(spacing: 10) {
                Text(selection.title)
                Spacer(minLength: 8)
                Image(systemName: "chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .frame(height: 42)
            .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(.quaternary, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(AppLocalization.string("Тип приёма пищи"))
        .accessibilityValue(selection.title)
        .sheet(isPresented: $isPickerPresented) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Тип приёма пищи")
                    .font(.headline)

                ForEach(MealType.allCases) { type in
                    Button {
                        selection = type
                        isPickerPresented = false
                    } label: {
                        HStack {
                            Text(type.title)
                            Spacer()
                            if selection == type {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.orange)
                            }
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 42)
                        .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(24)
            .frame(width: 320, height: 300)
        }
    }
}

struct MobileMacPrimaryButton: View {
    @Environment(\.isEnabled) private var isEnabled
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(AppLocalization.string(title))
                .font(.headline)
                .foregroundStyle(isEnabled ? .black : .secondary)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(
                    isEnabled ? Color.orange : Color.gray.opacity(0.25),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(AppLocalization.string(title))
    }
}
#endif
