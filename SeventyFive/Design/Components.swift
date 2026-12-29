import SwiftUI

/// The round icon that leads a row. Fills chartreuse when it's done.
struct TaskGlyph: View {
    let systemImage: String
    let isFilled: Bool

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: 17, weight: .semibold))
            .frame(width: 40, height: 40)
            .foregroundStyle(isFilled ? Theme.limeInk : Theme.ink)
            .background(isFilled ? Theme.lime : Theme.surface2, in: Circle())
            .symbolEffect(.bounce, value: isFilled)
    }
}

/// Front / Side / Back.
struct PosePicker: View {
    @Binding var selection: PhotoPose

    var body: some View {
        Picker("Pose", selection: $selection) {
            ForEach(PhotoPose.allCases) { Text($0.rawValue).tag($0) }
        }
        .pickerStyle(.segmented)
    }
}

/// A white glyph on a dark disc, for controls that sit on top of a photo or the camera.
struct OverlayCircleButton: View {
    let systemImage: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(.black.opacity(0.45), in: Circle())
        }
        .accessibilityLabel(label)
    }
}

/// The primary button for work that takes a moment: shows a spinner and ignores taps.
struct BusyButton<Label: View>: View {
    let isBusy: Bool
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    var body: some View {
        Button(action: action) {
            if isBusy {
                ProgressView().tint(Theme.limeInk)
            } else {
                label()
            }
        }
        .buttonStyle(LimeButtonStyle())
        .disabled(isBusy)
    }
}

/// An alert that inverts ink-on-cream rather than turning red, matching the web build.
struct InkBanner: View {
    let title: String
    let systemImage: String
    let text: String
    let actionLabel: String
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: systemImage)
                .font(.headline)
            Text(text)
                .font(.subheadline)
                .opacity(0.8)
            Button(actionLabel, action: action)
                .buttonStyle(LimeButtonStyle(compact: true))
        }
        .foregroundStyle(Theme.bg)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.ink, in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
    }
}

extension View {
    /// Shows `message` in an alert while it's non-nil and `isActive`.
    func errorAlert(_ title: String, message: Binding<String?>, isActive: Bool = true) -> some View {
        alert(title, isPresented: Binding(
            get: { message.wrappedValue != nil && isActive },
            set: { if !$0 { message.wrappedValue = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(message.wrappedValue ?? "")
        }
    }
}
