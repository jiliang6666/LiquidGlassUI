import SwiftUI

/// Frosted password / secret input matching `LGSearchField` height, surface, and focus ring,
/// with an inline reveal/hide toggle.
public struct LGSecureField: View {
    public let placeholder: String
    @Binding public var text: String
    public var identifier: String
    public var onSubmit: () -> Void
    public var height: CGFloat?
    public var cornerRadius: CGFloat?
    public var tint: Color?

    @State private var revealed = false
    @FocusState private var focused: Bool
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.isEnabled) private var isEnabled

    public init(
        placeholder: String,
        text: Binding<String>,
        identifier: String = "lg.secureField",
        onSubmit: @escaping () -> Void = {},
        height: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        tint: Color? = nil
    ) {
        self.placeholder = placeholder
        _text = text
        self.identifier = identifier
        self.onSubmit = onSubmit
        self.height = height
        self.cornerRadius = cornerRadius
        self.tint = tint
    }

    private var plainField: some View {
        let field = TextField(placeholder, text: $text)
        #if os(iOS)
        return field.autocorrectionDisabled().textInputAutocapitalization(.never)
        #else
        return field
        #endif
    }

    public var body: some View {
        let toggleLabel = revealed
            ? LGStrings.text("lg.password.hide", defaultValue: "隐藏密码")
            : LGStrings.text("lg.password.show", defaultValue: "显示密码")
        let effectiveHeight = overrides.resolvedControlHeight(
            explicit: height,
            fallback: config.scaledSpace(LG.Layout.controlHeight)
        )
        let defaultInsets = EdgeInsets(
            top: 0,
            leading: config.scaledSpace(11),
            bottom: 0,
            trailing: 6
        )
        let insets = overrides.resolvedContentInsets(fallback: defaultInsets)
        let effectiveTint = tint ?? overrides.tint

        return HStack(spacing: LG.Space.sm) {
            Group {
                if revealed {
                    plainField
                } else {
                    SecureField(placeholder, text: $text)
                }
            }
            .textFieldStyle(.plain)
            .font(.system(size: config.scaledFont(13), design: config.fontDesign))
            .focused($focused)
            .onSubmit(onSubmit)
            .accessibilityLabel(placeholder)
            .accessibilityIdentifier(identifier)

            LGIconButton(
                systemImage: revealed ? "eye.slash" : "eye",
                label: toggleLabel,
                size: 24,
                action: {
                    let wasFocused = focused
                    revealed.toggle()
                    // Swapping SecureField/TextField drops focus; restore it so the caret stays usable.
                    if wasFocused {
                        Task { @MainActor in focused = true }
                    }
                }
            )
        }
        .padding(insets)
        .frame(minHeight: effectiveHeight)
        .contentShape(Rectangle())
        .onTapGesture { if isEnabled { focused = true } }
        .lgControlSurface(
            active: focused && isEnabled,
            cornerRadius: LG.Radius.sm,
            cornerRadiusOverride: cornerRadius,
            tint: effectiveTint
        )
        .opacity(isEnabled ? 1 : 0.55)
        .onChange(of: focused) { _, isFocused in
            // Auto-hide the revealed secret when the field loses focus.
            if !isFocused && revealed {
                Task { @MainActor in
                    if !focused { revealed = false }
                }
            }
        }
    }
}

/// Frosted multi-line text editor with placeholder overlay, single focus ring, and optional char counter.
public struct LGTextEditor: View {
    public let placeholder: String
    @Binding public var text: String
    public var minHeight: CGFloat
    public var maxHeight: CGFloat?
    public var maxLength: Int?
    public var cornerRadius: CGFloat?
    public var tint: Color?

    @FocusState private var focused: Bool
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.isEnabled) private var isEnabled

    public init(
        placeholder: String = "",
        text: Binding<String>,
        minHeight: CGFloat = 96,
        maxHeight: CGFloat? = nil,
        maxLength: Int? = nil,
        cornerRadius: CGFloat? = nil,
        tint: Color? = nil
    ) {
        self.placeholder = placeholder
        _text = text
        self.minHeight = minHeight
        self.maxHeight = maxHeight
        self.maxLength = maxLength
        self.cornerRadius = cornerRadius
        self.tint = tint
    }

    public var body: some View {
        #if os(iOS)
        let baseBodySize: CGFloat = 14
        #else
        let baseBodySize: CGFloat = 13
        #endif
        let editorFont = Font.system(size: config.scaledFont(baseBodySize), design: config.fontDesign)
        let editorInsets = overrides.resolvedContentInsets(
            fallback: EdgeInsets(
                top: config.scaledSpace(6),
                leading: config.scaledSpace(8),
                bottom: config.scaledSpace(6),
                trailing: config.scaledSpace(8)
            )
        )
        let placeholderInsets = EdgeInsets(
            top: editorInsets.top + 4,
            leading: editorInsets.leading + 4,
            bottom: editorInsets.bottom + 4,
            trailing: editorInsets.trailing + 4
        )
        let effectiveTint = tint ?? overrides.tint

        return VStack(alignment: .trailing, spacing: config.scaledSpace(LG.Space.xxs)) {
            ZStack(alignment: .topLeading) {
                if text.isEmpty && !placeholder.isEmpty {
                    Text(placeholder)
                        .font(editorFont)
                        .foregroundStyle(Color.primary.opacity(0.4))
                        .padding(placeholderInsets)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $text)
                    .font(editorFont)
                    .scrollContentBackground(.hidden)
                    .padding(editorInsets)
                    .focused($focused)
                    .onChange(of: text) { _, next in
                        if let maxLength, next.count > maxLength {
                            text = String(next.prefix(maxLength))
                        }
                    }
            }
            .frame(minHeight: minHeight, maxHeight: maxHeight)
            .lgControlSurface(
                active: focused && isEnabled,
                cornerRadius: LG.Radius.sm,
                cornerRadiusOverride: cornerRadius,
                tint: effectiveTint
            )
            .opacity(isEnabled ? 1 : 0.55)

            if let maxLength {
                Text("\(text.count) / \(maxLength)")
                    .font(.system(size: config.scaledFont(10), weight: .medium, design: config.fontDesign).monospacedDigit())
                    .foregroundStyle(text.count >= maxLength ? theme.warning : .secondary)
            }
        }
    }
}
