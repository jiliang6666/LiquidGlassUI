import SwiftUI
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

/// Cross-platform clipboard copy button morphing briefly to a confirmation checkmark.
public struct LGCopyButton: View {
    public let value: String
    public var showsLabel: Bool
    public var tint: Color?

    @State private var copied = false
    @State private var resetTask: Task<Void, Never>?
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgOverrides) private var overrides

    public init(_ value: String, showsLabel: Bool = false, tint: Color? = nil) {
        self.value = value
        self.showsLabel = showsLabel
        self.tint = tint
    }

    public var body: some View {
        let labelText = copied
            ? LGStrings.text("lg.copy.done", defaultValue: "已复制")
            : LGStrings.text("lg.copy.label", defaultValue: "复制")
        let symbol = copied ? "checkmark" : "doc.on.doc"
        let resolvedTint = copied ? theme.success : overrides.resolvedTint(explicit: tint, fallback: theme.icon)

        Group {
            if showsLabel {
                LGPillButton(labelText, systemImage: symbol, tone: copied ? .positive : .neutral, action: copy)
            } else {
                LGIconButton(systemImage: symbol, label: labelText, tooltip: labelText, tint: resolvedTint, size: 24, action: copy)
            }
        }
        .onDisappear { resetTask?.cancel() }
    }

    private func copy() {
        #if canImport(AppKit)
        let board = NSPasteboard.general
        board.clearContents()
        board.setString(value, forType: .string)
        #elseif canImport(UIKit)
        UIPasteboard.general.string = value
        #endif

        copied = true
        resetTask?.cancel()
        resetTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            copied = false
        }
    }
}

/// Aligned key-value metadata row with optional monospaced typography and inline copy action.
public struct LGKeyValueRow: View {
    public let label: String
    public let value: String
    public var labelWidth: CGFloat
    public var monospaced: Bool
    public var copyable: Bool
    public var tint: Color?

    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        label: String,
        value: String,
        labelWidth: CGFloat = 112,
        monospaced: Bool = false,
        copyable: Bool = false,
        tint: Color? = nil
    ) {
        self.label = label
        self.value = value
        self.labelWidth = labelWidth
        self.monospaced = monospaced
        self.copyable = copyable
        self.tint = tint
    }

    public var body: some View {
        let vPad = config.scaledSpace(3)
        let contentInsets = overrides.resolvedContentInsets(fallback: EdgeInsets(top: vPad, leading: 0, bottom: vPad, trailing: 0))
        HStack(alignment: .firstTextBaseline, spacing: LG.Space.md) {
            Text(label)
                .font(.system(size: config.scaledFont(12), design: config.fontDesign))
                .foregroundStyle(.secondary)
                .frame(width: labelWidth, alignment: .leading)

            Text(value)
                .font(
                    monospaced
                        ? .system(size: config.scaledFont(12), design: .monospaced)
                        : .system(size: config.scaledFont(13), design: config.fontDesign)
                )
                .foregroundStyle(.primary)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)

            if copyable {
                LGCopyButton(value, tint: tint)
            }
        }
        .padding(contentInsets)
    }
}
