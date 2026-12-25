import LiquidGlassCore
import SwiftUI

/// Unified single-line glass input supporting prefix/suffix slots, clear button, counter, and validation tone.
public struct LGInput<Prefix: View, Suffix: View>: View {
    public enum Size: Sendable {
        case small
        case regular
        case large

        var controlSize: LGControlSize {
            switch self {
            case .small: .small
            case .regular: .regular
            case .large: .large
            }
        }

        var height: CGFloat {
            controlSize.inputHeight
        }

        var fontSize: CGFloat {
            Self.fontSize(for: controlSize)
        }

        static func fontSize(for controlSize: LGControlSize) -> CGFloat {
            switch controlSize {
            case .small: 11.5
            case .regular: 13
            case .large: 14
            }
        }
    }

    public let placeholder: String
    @Binding public var text: String
    public var size: Size
    public var isClearable: Bool
    public var isReadOnly: Bool
    public var maxLength: Int?
    public var validationTone: LGStatusTone?
    public var onSubmit: () -> Void
    public var controlSize: LGControlSize?
    public var height: CGFloat?
    public var cornerRadius: CGFloat?
    public var tint: Color?
    @ViewBuilder public var prefix: () -> Prefix
    @ViewBuilder public var suffix: () -> Suffix

    @FocusState private var focused: Bool
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.isEnabled) private var isEnabled
    var focusChangeHandler: ((Bool) -> Void)?

    public init(
        placeholder: String = "",
        text: Binding<String>,
        size: Size = .regular,
        isClearable: Bool = true,
        isReadOnly: Bool = false,
        maxLength: Int? = nil,
        validationTone: LGStatusTone? = nil,
        onSubmit: @escaping () -> Void = {},
        controlSize: LGControlSize? = nil,
        height: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        tint: Color? = nil,
        @ViewBuilder prefix: @escaping () -> Prefix,
        @ViewBuilder suffix: @escaping () -> Suffix
    ) {
        self.placeholder = placeholder
        _text = text
        self.size = size
        self.isClearable = isClearable
        self.isReadOnly = isReadOnly
        self.maxLength = maxLength
        self.validationTone = validationTone
        self.onSubmit = onSubmit
        self.controlSize = controlSize
        self.height = height
        self.cornerRadius = cornerRadius
        self.tint = tint
        self.prefix = prefix
        self.suffix = suffix
    }

    public var body: some View {
        let toneColor = validationTone.map(theme.statusColor(for:))
        let effectiveControlSize = overrides.resolvedControlSize(explicit: controlSize, fallback: size.controlSize)
        let effectiveHeight = overrides.resolvedControlHeight(
            explicit: height,
            fallback: config.scaledSpace(effectiveControlSize.inputHeight)
        )
        let effectiveRadius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.sm, config: config)
        let effectiveTint = tint ?? overrides.tint
        let defaultInsets = EdgeInsets(
            top: 0,
            leading: config.scaledSpace(11),
            bottom: 0,
            trailing: config.scaledSpace(11)
        )
        let insets = overrides.resolvedContentInsets(fallback: defaultInsets)

        return HStack(spacing: LG.Space.sm) {
            prefix()
                .foregroundStyle(.secondary)

            TextField(
                placeholder,
                text: Binding(
                    get: { text },
                    set: { next in
                        guard !isReadOnly else { return }
                        text = next
                    }
                )
            )
            .textFieldStyle(.plain)
            .font(.system(size: config.scaledFont(Size.fontSize(for: effectiveControlSize)), design: config.fontDesign))
            .focused($focused)
            .onSubmit(onSubmit)
            .accessibilityLabel(placeholder)
            .onChange(of: text) { _, next in
                if let maxLength, next.count > maxLength {
                    text = String(next.prefix(maxLength))
                }
            }
            .onChange(of: focused) { _, value in focusChangeHandler?(value) }

            if isClearable && !text.isEmpty && !isReadOnly && isEnabled {
                LGIconButton(
                    systemImage: "xmark.circle.fill",
                    label: LGStrings.text("lg.common.clear", defaultValue: "清除"),
                    tooltip: "",
                    size: 18
                ) {
                    text = ""
                    focused = true
                }
            }

            if let maxLength {
                Text("\(text.count)/\(maxLength)")
                    .font(.system(size: 10).monospacedDigit())
                    .foregroundStyle(text.count >= maxLength ? theme.warning : Color.primary.opacity(0.45))
                    .accessibilityHidden(true)
            }

            suffix()
                .foregroundStyle(.secondary)
        }
        .padding(insets)
        .frame(minHeight: effectiveHeight)
        .contentShape(Rectangle())
        .onTapGesture { if isEnabled { focused = true } }
        .lgControlSurface(
            active: focused && isEnabled && validationTone == nil,
            cornerRadius: LG.Radius.sm,
            cornerRadiusOverride: cornerRadius,
            tint: effectiveTint
        )
        .overlay {
            if let toneColor {
                RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous)
                    .strokeBorder(toneColor, lineWidth: config.borderWidth(focused ? 1.25 : 0.9))
                    .allowsHitTesting(false)
            }
        }
        .opacity(isEnabled ? 1 : 0.55)
    }

    /// Reports keyboard-focus changes of the inner text field (used by composite controls).
    func lgOnFocusChange(_ handler: @escaping (Bool) -> Void) -> LGInput {
        var copy = self
        copy.focusChangeHandler = handler
        return copy
    }
}

public extension LGInput where Prefix == EmptyView, Suffix == EmptyView {
    init(
        placeholder: String = "",
        text: Binding<String>,
        size: Size = .regular,
        isClearable: Bool = true,
        isReadOnly: Bool = false,
        maxLength: Int? = nil,
        validationTone: LGStatusTone? = nil,
        onSubmit: @escaping () -> Void = {},
        controlSize: LGControlSize? = nil,
        height: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        tint: Color? = nil
    ) {
        self.init(
            placeholder: placeholder,
            text: text,
            size: size,
            isClearable: isClearable,
            isReadOnly: isReadOnly,
            maxLength: maxLength,
            validationTone: validationTone,
            onSubmit: onSubmit,
            controlSize: controlSize,
            height: height,
            cornerRadius: cornerRadius,
            tint: tint,
            prefix: { EmptyView() },
            suffix: { EmptyView() }
        )
    }
}

public extension LGInput where Suffix == EmptyView {
    init(
        placeholder: String = "",
        text: Binding<String>,
        size: Size = .regular,
        isClearable: Bool = true,
        isReadOnly: Bool = false,
        maxLength: Int? = nil,
        validationTone: LGStatusTone? = nil,
        onSubmit: @escaping () -> Void = {},
        controlSize: LGControlSize? = nil,
        height: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        tint: Color? = nil,
        @ViewBuilder prefix: @escaping () -> Prefix
    ) {
        self.init(
            placeholder: placeholder,
            text: text,
            size: size,
            isClearable: isClearable,
            isReadOnly: isReadOnly,
            maxLength: maxLength,
            validationTone: validationTone,
            onSubmit: onSubmit,
            controlSize: controlSize,
            height: height,
            cornerRadius: cornerRadius,
            tint: tint,
            prefix: prefix,
            suffix: { EmptyView() }
        )
    }
}

public extension LGInput where Prefix == EmptyView {
    init(
        placeholder: String = "",
        text: Binding<String>,
        size: Size = .regular,
        isClearable: Bool = true,
        isReadOnly: Bool = false,
        maxLength: Int? = nil,
        validationTone: LGStatusTone? = nil,
        onSubmit: @escaping () -> Void = {},
        controlSize: LGControlSize? = nil,
        height: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        tint: Color? = nil,
        @ViewBuilder suffix: @escaping () -> Suffix
    ) {
        self.init(
            placeholder: placeholder,
            text: text,
            size: size,
            isClearable: isClearable,
            isReadOnly: isReadOnly,
            maxLength: maxLength,
            validationTone: validationTone,
            onSubmit: onSubmit,
            controlSize: controlSize,
            height: height,
            cornerRadius: cornerRadius,
            tint: tint,
            prefix: { EmptyView() },
            suffix: suffix
        )
    }
}

/// Segmented OTP / verification code input with auto-advance, paste distribution, and shake feedback.
public struct LGInputOTP: View {
    @Binding public var code: String
    public let length: Int
    public var isSecure: Bool
    public var errorTrigger: Int
    public var cellSize: CGSize?
    public var cornerRadius: CGFloat?
    public var tint: Color?
    public var onComplete: ((String) -> Void)?

    @FocusState private var fieldFocused: Bool
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.isEnabled) private var isEnabled

    public init(
        code: Binding<String>,
        length: Int = 6,
        isSecure: Bool = false,
        errorTrigger: Int = 0,
        cellSize: CGSize? = nil,
        cornerRadius: CGFloat? = nil,
        tint: Color? = nil,
        onComplete: ((String) -> Void)? = nil
    ) {
        _code = code
        self.length = max(2, min(10, length))
        self.isSecure = isSecure
        self.errorTrigger = errorTrigger
        self.cellSize = cellSize
        self.cornerRadius = cornerRadius
        self.tint = tint
        self.onComplete = onComplete
    }

    /// Keeps ASCII letters and digits only, truncated to `length`.
    static func sanitized(_ raw: String, length: Int) -> String {
        String(raw.filter { $0.isASCII && ($0.isLetter || $0.isNumber) }.prefix(length))
    }

    private var characters: [String] {
        let arr = Array(code.prefix(length)).map(String.init)
        return (0..<length).map { $0 < arr.count ? arr[$0] : "" }
    }

    public var body: some View {
        ZStack {
            hiddenField
            HStack(spacing: config.scaledSpace(LG.Space.sm)) {
                ForEach(0..<length, id: \.self) { idx in
                    cell(idx)
                }
            }
            .accessibilityHidden(true)
            .lgShake(trigger: errorTrigger)
        }
        .opacity(isEnabled ? 1 : 0.45)
        .onChange(of: code) { old, new in
            let cleaned = Self.sanitized(new, length: length)
            if cleaned != new { code = cleaned }
            if cleaned.count == length, old.count != length {
                onComplete?(cleaned)
            }
        }
    }

    private var hiddenField: some View {
        let field = TextField("", text: $code)
            .textFieldStyle(.plain)
            .focused($fieldFocused)
            .opacity(0.01)
            .frame(width: 1, height: 1)
            .accessibilityLabel(LGStrings.formatted("lg.otp.label", defaultValue: "验证码输入框，共 %lld 位", length))
            .accessibilityValue(code)
        #if os(iOS)
        return field
            .keyboardType(.asciiCapable)
            .textContentType(.oneTimeCode)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
        #else
        return field
        #endif
    }

    private func cell(_ idx: Int) -> some View {
        let isActive = fieldFocused && min(code.count, length - 1) == idx
        let char = characters[idx]
        let radius = overrides.resolvedCornerRadius(explicit: cornerRadius, base: LG.Radius.sm, config: config)
        let hasRadiusOverride = cornerRadius != nil || overrides.cornerRadius != nil
        let cellWidth: CGFloat = {
            let fallback = config.scaledSpace(40)
            guard let raw = cellSize?.width, raw.isFinite else { return fallback }
            return max(16, raw)
        }()
        let cellHeight = overrides.resolvedControlHeight(
            explicit: cellSize?.height,
            fallback: config.scaledSpace(46)
        )
        let effectiveTint = tint ?? overrides.tint

        return ZStack {
            Text(char.isEmpty ? "" : (isSecure ? "●" : char))
                .font(.system(size: config.scaledFont(18), weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundStyle(.primary)
                .contentTransition(.identity)
        }
        .frame(width: cellWidth, height: cellHeight)
        .modifier(LGOTPCellBackground(baseRadius: LG.Radius.sm, effectiveRadius: radius, useOverride: hasRadiusOverride))
        .lgInputFocusRing(cornerRadius: radius, lineWidth: config.borderWidth(1.25), isFocused: isActive, tint: effectiveTint)
        .contentShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .onTapGesture {
            if isEnabled { fieldFocused = true }
        }
    }
}

private struct LGOTPCellBackground: ViewModifier {
    let baseRadius: CGFloat
    let effectiveRadius: CGFloat
    let useOverride: Bool
    @Environment(\.colorScheme) private var scheme
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        if !useOverride {
            content.lgSubtleFill(radius: baseRadius)
        } else {
            let usesGlass = theme.usesDynamicGlass(reduceTransparency: reduceTransparency)
            let t = LGAppearancePreferences.clampedAdjustment(theme.cardTransparency)
            let shape = RoundedRectangle(cornerRadius: effectiveRadius, style: .continuous)
            content.background {
                if usesGlass {
                    shape
                        .fill(
                            scheme == .dark
                                ? AnyShapeStyle(Color.white.opacity(0.11 - 0.06 * t))
                                : AnyShapeStyle(
                                    LinearGradient(
                                        colors: [
                                            Color.white.opacity(0.38 - 0.22 * t),
                                            theme.windowBase.opacity(0.26 - 0.16 * t),
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                        )
                        .overlay {
                            shape.strokeBorder(
                                scheme == .dark
                                    ? AnyShapeStyle(Color.white.opacity(0.16))
                                    : AnyShapeStyle(
                                        LinearGradient(
                                            colors: [.white.opacity(0.60), .black.opacity(0.10)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    ),
                                lineWidth: config.borderWidth(0.6)
                            )
                        }
                } else {
                    shape
                        .fill(theme.windowBase.opacity(reduceTransparency ? 1 : (0.62 - 0.36 * t)))
                        .overlay { shape.strokeBorder(theme.border.opacity(0.3), lineWidth: config.borderWidth(0.5)) }
                }
            }
        }
    }
}

/// Tag-entry input allowing users to press Enter or comma to append removable chips.
public struct LGInputTag: View {
    @Binding public var tags: [String]
    public var placeholder: String?
    public var maxTags: Int?
    public var height: CGFloat?
    public var cornerRadius: CGFloat?
    public var tint: Color?

    @State private var draft = ""
    @FocusState private var focused: Bool
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides
    @Environment(\.isEnabled) private var isEnabled

    public init(
        tags: Binding<[String]>,
        placeholder: String? = nil,
        maxTags: Int? = nil,
        height: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        tint: Color? = nil
    ) {
        _tags = tags
        self.placeholder = placeholder
        self.maxTags = maxTags
        self.height = height
        self.cornerRadius = cornerRadius
        self.tint = tint
    }

    private static let separators = CharacterSet(charactersIn: ",，;；\n")

    /// Splits pasted or typed text into trimmed, non-empty tag candidates.
    static func candidates(from text: String) -> [String] {
        text.components(separatedBy: separators)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private var canAddMore: Bool { maxTags.map { tags.count < $0 } ?? true }

    public var body: some View {
        let effectiveHeight = overrides.resolvedControlHeight(
            explicit: height,
            fallback: config.scaledSpace(36)
        )
        let effectiveTint = tint ?? overrides.tint
        let defaultInsets = EdgeInsets(
            top: config.scaledSpace(7),
            leading: config.scaledSpace(10),
            bottom: config.scaledSpace(7),
            trailing: config.scaledSpace(10)
        )
        let insets = overrides.resolvedContentInsets(fallback: defaultInsets)

        return LGFlowLayout(horizontalSpacing: 6, verticalSpacing: 6) {
            ForEach(Array(tags.enumerated()), id: \.offset) { index, tag in
                LGTag(tag, tint: tint, onRemove: {
                    if tags.indices.contains(index) { tags.remove(at: index) }
                })
            }

            if canAddMore {
                TextField(
                    placeholder ?? LGStrings.text("lg.tags.placeholder", defaultValue: "输入后按回车添加标签…"),
                    text: $draft
                )
                .textFieldStyle(.plain)
                .font(.system(size: config.scaledFont(12), design: config.fontDesign))
                .frame(minWidth: 110, maxWidth: 220)
                .focused($focused)
                .onSubmit {
                    commitDraft()
                    focused = true
                }
                .onChange(of: draft) { _, next in
                    if next.rangeOfCharacter(from: Self.separators) != nil {
                        commitDraft()
                    }
                }
                .onChange(of: focused) { _, isFocused in
                    if !isFocused { commitDraft() }
                }
                .onKeyPress(.delete) {
                    guard draft.isEmpty, !tags.isEmpty else { return .ignored }
                    tags.removeLast()
                    return .handled
                }
            }
        }
        .padding(insets)
        .frame(maxWidth: .infinity, minHeight: effectiveHeight, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture { if isEnabled { focused = true } }
        .lgControlSurface(
            active: focused && isEnabled,
            cornerRadius: LG.Radius.sm,
            cornerRadiusOverride: cornerRadius,
            tint: effectiveTint
        )
    }

    private func commitDraft() {
        let items = Self.candidates(from: draft)
        draft = ""
        for item in items where !tags.contains(item) {
            guard canAddMore else { break }
            tags.append(item)
        }
    }
}

/// Text input with live glass suggestion dropdown (`Autocomplete`).
public struct LGAutocomplete: View {
    public let placeholder: String?
    @Binding public var text: String
    public let suggestions: [String]
    public var maxSuggestions: Int
    public var height: CGFloat?
    public var cornerRadius: CGFloat?
    public var tint: Color?
    public var onSelect: ((String) -> Void)?

    @State private var isFocused = false
    @State private var showSuggestions = false
    @State private var suppressNextTextChange = false
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        placeholder: String? = nil,
        text: Binding<String>,
        suggestions: [String],
        maxSuggestions: Int = 6,
        height: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        tint: Color? = nil,
        onSelect: ((String) -> Void)? = nil
    ) {
        self.placeholder = placeholder
        _text = text
        self.suggestions = suggestions
        self.maxSuggestions = max(1, maxSuggestions)
        self.height = height
        self.cornerRadius = cornerRadius
        self.tint = tint
        self.onSelect = onSelect
    }

    /// Case-insensitive match list excluding an exact match of the current query.
    static func filtered(_ suggestions: [String], query: String, limit: Int) -> [String] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return Array(suggestions.prefix(limit)) }
        return Array(suggestions.filter { $0.localizedCaseInsensitiveContains(q) && $0 != q }.prefix(limit))
    }

    private var filtered: [String] { Self.filtered(suggestions, query: text, limit: maxSuggestions) }

    public var body: some View {
        let effectiveTint = tint ?? overrides.tint
        let rowHoverFill = effectiveTint?.opacity(theme.isDark ? 0.16 : 0.10) ?? theme.selectionFill.opacity(0.58)

        return VStack(alignment: .leading, spacing: 4) {
            LGInput(
                placeholder: placeholder ?? LGStrings.text("lg.autocomplete.placeholder", defaultValue: "输入关键词…"),
                text: $text,
                onSubmit: { showSuggestions = false },
                height: height,
                cornerRadius: cornerRadius,
                tint: tint,
                prefix: {
                    Image(systemName: "sparkle.magnifyingglass").font(.system(size: 12))
                }
            )
            .lgOnFocusChange { active in
                isFocused = active
                showSuggestions = active && !filtered.isEmpty
            }
            .onChange(of: text) { _, _ in
                if suppressNextTextChange {
                    suppressNextTextChange = false
                    return
                }
                showSuggestions = isFocused && !filtered.isEmpty
            }

            if showSuggestions && !filtered.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(filtered, id: \.self) { item in
                        LGFocusButton(cornerRadius: LG.Radius.xs, interaction: .row, liftsOnHover: false, action: {
                            suppressNextTextChange = true
                            text = item
                            showSuggestions = false
                            onSelect?(item)
                        }) { hovered in
                            Text(item)
                                .font(.system(size: config.scaledFont(12), design: config.fontDesign))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, config.scaledSpace(10))
                                .padding(.vertical, config.scaledSpace(6))
                                .background(hovered ? rowHoverFill : .clear, in: RoundedRectangle(cornerRadius: LG.Radius.xs, style: .continuous))
                                .contentShape(Rectangle())
                        }
                    }
                }
                .padding(5)
                .lgPopoverGlass(radius: LG.Radius.md)
                .transition(LGMotion.scaleFadeTransition)
            }
        }
    }
}

/// Multi-line input recognizing `@` triggers and offering floating mention suggestions.
public struct LGMentionInput: View {
    public let placeholder: String?
    @Binding public var text: String
    public let candidates: [String]
    public var triggerPrefix: Character
    public var minHeight: CGFloat?
    public var cornerRadius: CGFloat?
    public var tint: Color?

    @State private var activeQuery: String?
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        placeholder: String? = nil,
        text: Binding<String>,
        candidates: [String],
        triggerPrefix: Character = "@",
        minHeight: CGFloat? = nil,
        cornerRadius: CGFloat? = nil,
        tint: Color? = nil
    ) {
        self.placeholder = placeholder
        _text = text
        self.candidates = candidates
        self.triggerPrefix = triggerPrefix
        self.minHeight = minHeight
        self.cornerRadius = cornerRadius
        self.tint = tint
    }

    private var matches: [String] {
        guard let q = activeQuery else { return [] }
        if q.isEmpty { return Array(candidates.prefix(5)) }
        return Array(candidates.filter { $0.localizedCaseInsensitiveContains(q) }.prefix(5))
    }

    /// Returns the in-progress mention query when the last trigger sits at the start or after whitespace.
    static func activeQuery(in text: String, trigger: Character) -> String? {
        guard let idx = text.lastIndex(of: trigger) else { return nil }
        if idx != text.startIndex {
            let before = text[text.index(before: idx)]
            guard before.isWhitespace else { return nil }
        }
        let tail = text[text.index(after: idx)...]
        guard !tail.contains(where: { $0.isWhitespace }) else { return nil }
        return String(tail)
    }

    public var body: some View {
        let effectiveMinHeight: CGFloat = {
            guard let raw = minHeight, raw.isFinite else { return 84 }
            return max(44, raw)
        }()

        return VStack(alignment: .leading, spacing: config.scaledSpace(6)) {
            LGTextEditor(
                placeholder: placeholder ?? LGStrings.formatted("lg.mention.placeholder", defaultValue: "输入内容，使用 %@ 提及成员…", String(triggerPrefix)),
                text: $text,
                minHeight: effectiveMinHeight,
                cornerRadius: cornerRadius,
                tint: tint
            )
            .onAppear {
                activeQuery = Self.activeQuery(in: text, trigger: triggerPrefix)
            }
            .onChange(of: text) { _, next in
                activeQuery = Self.activeQuery(in: next, trigger: triggerPrefix)
            }

            if !matches.isEmpty {
                HStack(spacing: config.scaledSpace(6)) {
                    Text(LGStrings.formatted("lg.mention.suggest", defaultValue: "%@ 建议", String(triggerPrefix)))
                        .font(.system(size: config.scaledFont(10.5), weight: .semibold, design: config.fontDesign))
                        .foregroundStyle(.secondary)
                    ForEach(matches, id: \.self) { name in
                        LGPillButton(name, tone: .accent, tint: tint) {
                            if let idx = text.lastIndex(of: triggerPrefix) {
                                text = String(text[...idx]) + name + " "
                            }
                            activeQuery = nil
                        }
                    }
                }
                .padding(.horizontal, config.scaledSpace(8))
                .padding(.vertical, config.scaledSpace(6))
                .lgPanelGlass(radius: LG.Radius.sm)
                .transition(.opacity)
            }
        }
    }
}

/// Label alignment mode shared across `LGForm` and `LGFormItem`.
public enum LGFormLabelPosition: Sendable {
    case leading(width: CGFloat = 120)
    case top
}

/// Declarative form container coordinating label alignment and inline validation.
public struct LGForm<Content: View>: View {
    public typealias LabelPosition = LGFormLabelPosition

    public var labelPosition: LGFormLabelPosition
    public var spacing: CGFloat
    @ViewBuilder public var content: () -> Content

    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        labelPosition: LGFormLabelPosition = .leading(),
        spacing: CGFloat = LG.Space.md,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.labelPosition = labelPosition
        self.spacing = spacing
        self.content = content
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: config.scaledSpace(spacing)) {
            content()
        }
        .environment(\.lgFormLabelPosition, labelPosition)
    }
}

private struct LGFormLabelPositionKey: EnvironmentKey {
    static let defaultValue: LGFormLabelPosition = .leading()
}

private extension EnvironmentValues {
    var lgFormLabelPosition: LGFormLabelPosition {
        get { self[LGFormLabelPositionKey.self] }
        set { self[LGFormLabelPositionKey.self] = newValue }
    }
}

/// Form field wrapper adding label, required indicator, helper text, and animated validation error.
public struct LGFormItem<Control: View>: View {
    public let label: String
    public var required: Bool
    public var helperText: String?
    public var errorMessage: String?
    @ViewBuilder public var control: () -> Control

    @Environment(\.lgFormLabelPosition) private var position
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.lgComponentConfig) private var config
    @Environment(\.lgOverrides) private var overrides

    public init(
        _ label: String,
        required: Bool = false,
        helperText: String? = nil,
        errorMessage: String? = nil,
        @ViewBuilder control: @escaping () -> Control
    ) {
        self.label = label
        self.required = required
        self.helperText = helperText
        self.errorMessage = errorMessage
        self.control = control
    }

    public var body: some View {
        #if os(iOS)
        let baseCalloutSize: CGFloat = 13
        #else
        let baseCalloutSize: CGFloat = 12
        #endif
        let labelTopPadding = overrides.controlHeight.map {
            max(0, (overrides.resolvedControlHeight(explicit: $0, fallback: config.scaledSpace(LG.Layout.controlHeight)) - config.scaledFont(16)) / 2)
        } ?? config.scaledSpace(8)

        let labelView = HStack(spacing: 3) {
            if required {
                Text("*").foregroundStyle(theme.danger)
            }
            Text(label)
                .font(.system(size: config.scaledFont(baseCalloutSize), weight: .medium, design: config.fontDesign))
                .foregroundStyle(.primary)
        }

        let fieldBlock = VStack(alignment: .leading, spacing: config.scaledSpace(4)) {
            control()
            if let errorMessage, !errorMessage.isEmpty {
                Label(errorMessage, systemImage: "exclamationmark.circle.fill")
                    .font(.system(size: config.scaledFont(11), design: config.fontDesign))
                    .foregroundStyle(theme.danger)
                    .transition(.opacity)
            } else if let helperText, !helperText.isEmpty {
                Text(helperText)
                    .font(.system(size: config.scaledFont(11), design: config.fontDesign))
                    .foregroundStyle(.secondary)
            }
        }

        switch position {
        case .leading(let width):
            HStack(alignment: .top, spacing: config.scaledSpace(LG.Space.md)) {
                labelView
                    .frame(width: width, alignment: .trailing)
                    .padding(.top, labelTopPadding)
                fieldBlock.frame(maxWidth: .infinity, alignment: .leading)
            }
        case .top:
            VStack(alignment: .leading, spacing: config.scaledSpace(6)) {
                labelView
                fieldBlock
            }
        }
    }
}
