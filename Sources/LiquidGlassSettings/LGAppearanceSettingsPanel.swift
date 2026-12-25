import LiquidGlassCore
import LiquidGlassUI
import SwiftUI
#if canImport(AppKit)
import AppKit
#endif

/// Complete drop-in appearance configurator with mode picker, palette gallery, throttled sliders,
/// live floating glass preview, and optional host-defined custom color slots.
public struct LGAppearanceSettingsPanel: View {
    @Binding public var selection: LGAppearanceSelection
    public let systemColorScheme: ColorScheme
    public var warningMessage: String?
    public var isEditable: Bool
    public var sliderStyle: LGSliderStyle
    public var customColorSlots: [LGCustomColorDescriptor]
    public var supportsDynamicGlass: Bool
    public let onChange: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.lgFocusVisible) private var focusVisible
    @FocusState private var focusedColor: String?
    @State private var advancedExpanded = false
    @State private var showExpertRoles = false
    #if canImport(AppKit)
    @State private var increaseContrast = NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
    #else
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    #endif

    private let columns = [
        GridItem(.flexible(), spacing: LG.Space.md),
        GridItem(.flexible(), spacing: LG.Space.md),
    ]

    public init(
        selection: Binding<LGAppearanceSelection>,
        systemColorScheme: ColorScheme,
        warningMessage: String? = nil,
        isEditable: Bool = true,
        sliderStyle: LGSliderStyle = .glass,
        customColorSlots: [LGCustomColorDescriptor] = [],
        supportsDynamicGlass: Bool = LGAppearancePreferences.supportsDynamicGlass,
        onChange: @escaping () -> Void = {}
    ) {
        _selection = selection
        self.systemColorScheme = systemColorScheme
        self.warningMessage = warningMessage
        self.isEditable = isEditable
        self.sliderStyle = sliderStyle
        self.customColorSlots = customColorSlots
        self.supportsDynamicGlass = supportsDynamicGlass
        self.onChange = onChange
    }

    private var previewDark: Bool {
        switch selection.mode {
        case .dark: true
        case .light: false
        case .system: systemColorScheme == .dark
        }
    }

    private var resolvedIncreaseContrast: Bool {
        #if canImport(AppKit)
        increaseContrast
        #else
        colorSchemeContrast == .increased
        #endif
    }

    private var appearanceKey: String { previewDark ? "dark" : "light" }

    private var previewTokens: LGThemeTokens {
        LGThemeTokens(
            resolved: LGThemeResolver.resolve(
                selection.preferences,
                isDark: previewDark,
                increaseContrast: resolvedIncreaseContrast,
                supportsDynamicGlass: supportsDynamicGlass,
                customColorDescriptors: customColorSlots
            ),
            backgroundMotion: false,
            dynamicGlass: supportsDynamicGlass ? selection.preferences.dynamicGlass : false,
            supportsDynamicGlass: supportsDynamicGlass
        )
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: LG.Space.lg) {
            modePicker
            palettePicker
            adjustControl("背景浓淡", "circle.lefthalf.filled", \.backgroundIntensity, 0.2...0.8, "清淡留白", "色彩浓郁")
            adjustControl("光感", "sun.max", \.backgroundGlow, 0.2...1.0, "柔和", "明亮")
            transparencyCards
            adjustControl("浅淡", "paintpalette", \.colorSoftness, 0...1, "深沉", "浅淡")
            motionControl
            dynamicGlassControl
            preview
            advancedControls

            if let warningMessage, !warningMessage.isEmpty {
                LGNotice(message: warningMessage, tone: .info)
            }
        }
        .disabled(!isEditable)
        .environment(\.lgBackgroundGlow, selection.preferences.backgroundGlow)
        #if canImport(AppKit)
        .onReceive(
            NSWorkspace.shared.notificationCenter.publisher(
                for: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification
            )
        ) { _ in
            increaseContrast = NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
        }
        #endif
    }

    private var modePicker: some View {
        VStack(alignment: .leading, spacing: LG.Space.md) {
            LGSectionHeader(title: "显示方式", systemImage: "circle.lefthalf.filled")
            HStack(spacing: LG.Space.sm) {
                modeCard("跟随系统", subtitle: "自动切换", icon: "desktopcomputer", value: .system)
                modeCard("浅色", subtitle: "明亮清晰", icon: "sun.max.fill", value: .light)
                modeCard("深色", subtitle: "柔和护眼", icon: "moon.fill", value: .dark)
            }
        }
    }

    private func modeCard(_ title: String, subtitle: String, icon: String, value: LGAppearanceMode) -> some View {
        let selected = selection.mode == value
        return LGFocusButton(
            cornerRadius: LG.Radius.md,
            interaction: .card,
            selected: selected,
            customStyle: LGSettingsChoiceButtonStyle(),
            action: {
                selection.mode = value
                onChange()
            }
        ) { _ in
            VStack(alignment: .leading, spacing: LG.Space.sm) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(selected ? previewTokens.accent : .secondary)
                    Spacer(minLength: 0)
                    if selected {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(previewTokens.accent)
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(LG.Font.body.weight(.semibold))
                    Text(subtitle).font(.caption2).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(LG.Space.md)
            .background(
                selected ? previewTokens.accent.opacity(0.10) : Color.primary.opacity(0.035),
                in: RoundedRectangle(cornerRadius: LG.Radius.md, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: LG.Radius.md, style: .continuous)
                    .strokeBorder(
                        selected ? previewTokens.accent.opacity(0.55) : Color.primary.opacity(0.08),
                        lineWidth: selected ? 1.5 : 1
                    )
            }
        }
        .accessibilityLabel("\(title)，\(subtitle)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var palettePicker: some View {
        let prefs = selection.preferences
        let currentAppearance = appearanceKey
        return VStack(alignment: .leading, spacing: LG.Space.md) {
            LGSectionHeader(title: "组合色系", systemImage: "paintpalette")
            LazyVGrid(columns: columns, alignment: .leading, spacing: LG.Space.md) {
                ForEach(LGPaletteCatalog.all) { palette in
                    let selected = prefs.paletteID == palette.id
                    let paletteOverrides = prefs.overrides[palette.id]?[currentAppearance] ?? [:]
                    LGFocusButton(
                        cornerRadius: LG.Radius.md,
                        interaction: .card,
                        selected: selected,
                        customStyle: LGSettingsChoiceButtonStyle(),
                        action: {
                            selection.preferences.paletteID = palette.id
                            onChange()
                        }
                    ) { _ in
                        LGPaletteGalleryCard(
                            palette: palette,
                            selected: selected,
                            previewDark: previewDark,
                            increaseContrast: resolvedIncreaseContrast,
                            backgroundIntensity: prefs.backgroundIntensity,
                            colorSoftness: prefs.colorSoftness,
                            paletteOverrides: paletteOverrides
                        )
                        .equatable()
                    }
                    .accessibilityLabel("\(palette.name)，\(palette.subtitle)")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }

    private struct ColorRoleSpec: Identifiable {
        let role: String
        let title: String
        let usage: String
        var id: String { role }
    }

    private var coreRoles: [ColorRoleSpec] {
        [
            .init(role: "primary", title: "主光晕色", usage: "窗口背景主光晕与流动基底"),
            .init(role: "secondary", title: "次光晕色", usage: "窗口背景次级流动光晕"),
            .init(role: "paper", title: "画布纸底", usage: "窗口底板与高对比基底"),
            .init(role: "cardTint", title: "卡片基底", usage: "玻璃卡片与面板表面微染"),
            .init(role: "accent", title: "交互强调色", usage: "主按钮、导航激活、滑块与折线主序列"),
            .init(role: "highlight", title: "点缀高光色", usage: "评分星标、精选角标与活动环高光"),
        ]
    }

    private var expertSurfaceAndControlRoles: [ColorRoleSpec] {
        [
            .init(role: "companion", title: "辅色光斑", usage: "背景环境点缀光斑"),
            .init(role: "accentSecondary", title: "次强调色", usage: "渐变过渡、次级标签与图表第二序列"),
            .init(role: "icon", title: "图标", usage: "导航图标、控件前缀与工具栏图标"),
            .init(role: "selection", title: "选中填充", usage: "列表行、色卡与选项选中底色"),
            .init(role: "selectionStroke", title: "选中描边", usage: "选中态胶囊与卡片外框描边"),
            .init(role: "focus", title: "焦点环", usage: "键盘聚焦高亮环与输入框激活描边"),
            .init(role: "border", title: "边线", usage: "卡片发丝边框、分割线与图表网格"),
        ]
    }

    private var chartRoles: [ColorRoleSpec] {
        [
            .init(role: "chartTertiary", title: "图表三色", usage: "多序列图表第三色、散点与活动环"),
            .init(role: "chartQuaternary", title: "图表四色", usage: "多序列图表第四色、多选标签与扩展维度"),
        ]
    }

    private var statusRoles: [ColorRoleSpec] {
        [
            .init(role: "info", title: "信息", usage: "信息提示条、通知与中性状态胶囊"),
            .init(role: "success", title: "成功", usage: "正向趋势、完成进度与成功反馈"),
            .init(role: "warning", title: "警告", usage: "警戒阈值、倒计时提醒与警告状态"),
            .init(role: "danger", title: "错误", usage: "危险操作、异常状态与负向跌幅"),
        ]
    }

    private var customRoleSpecs: [ColorRoleSpec] {
        customColorSlots.map {
            ColorRoleSpec(role: $0.overrideRole, title: $0.title, usage: "自定义语义标签与徽章")
        }
    }

    private func adjustControl(
        _ title: String,
        _ icon: String,
        _ keyPath: WritableKeyPath<LGAppearancePreferences, Double>,
        _ range: ClosedRange<Double>,
        _ low: String,
        _ high: String
    ) -> some View {
        VStack(alignment: .leading, spacing: LG.Space.sm) {
            HStack {
                LGSectionHeader(title: title, systemImage: icon)
                Spacer()
                Text("\(Int((selection.preferences[keyPath: keyPath] * 100).rounded()))%")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            LGThrottledSlider(
                value: selection.preferences[keyPath: keyPath],
                range: range,
                style: sliderStyle
            ) { value in
                selection.preferences[keyPath: keyPath] = value
                onChange()
            }
            .accessibilityLabel(title)
            HStack {
                Text(low).font(.caption2).foregroundStyle(.secondary)
                Spacer()
                Text(high).font(.caption2).foregroundStyle(.secondary)
            }
        }
    }

    private var transparencyCards: some View {
        let glassActive = supportsDynamicGlass && selection.preferences.dynamicGlass && !reduceTransparency
        return HStack(alignment: .top, spacing: LG.Space.md) {
            transparencyCard(
                title: "背景透明度",
                icon: "macwindow",
                subtitle: glassActive ? "窗口 · 弹框 · 顶栏" : "需开启动态玻璃且未开启减少透明度",
                keyPath: \.backgroundTransparency,
                isEnabled: glassActive
            )
            transparencyCard(
                title: "卡片透明度",
                icon: "square.on.square.dashed",
                subtitle: reduceTransparency ? "系统已开启减少透明度" : "卡片 · 填充块 · 搜索框",
                keyPath: \.cardTransparency,
                isEnabled: !reduceTransparency
            )
        }
    }

    private func transparencyCard(
        title: String,
        icon: String,
        subtitle: String,
        keyPath: WritableKeyPath<LGAppearancePreferences, Double>,
        isEnabled: Bool
    ) -> some View {
        LGSettingsSectionCard {
            VStack(alignment: .leading, spacing: LG.Space.sm) {
                HStack(spacing: LG.Space.xs) {
                    LGSectionHeader(title: title, systemImage: icon)
                    Spacer(minLength: 4)
                    Text("\(Int((selection.preferences[keyPath: keyPath] * 100).rounded()))%")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                LGThrottledSlider(
                    value: selection.preferences[keyPath: keyPath],
                    range: 0...1,
                    style: sliderStyle
                ) { value in
                    selection.preferences[keyPath: keyPath] = value
                    onChange()
                }
                .accessibilityLabel(title)
                .accessibilityHint(subtitle)
                HStack {
                    Text("厚实").font(.caption2).foregroundStyle(.secondary)
                    Spacer()
                    Text("通透").font(.caption2).foregroundStyle(.secondary)
                }
            }
            .padding(LG.Space.xxs)
        }
        .opacity(isEnabled ? 1 : 0.55)
        .disabled(!isEnabled)
    }

    private var motionControl: some View {
        LGSettingsToggleRow(
            title: "缓慢流动背景",
            detail: reduceMotion ? "系统已开启减弱动态效果，背景保持静止" : "开启后在活动窗口中缓慢漂移",
            layout: .compact,
            isOn: Binding(
                get: { selection.preferences.backgroundMotion },
                set: { value in
                    selection.preferences.backgroundMotion = value
                    onChange()
                }
            )
        )
        .lgSubtleFill(radius: LG.Radius.md)
    }

    private var dynamicGlassControl: some View {
        let detail: String = {
            if !supportsDynamicGlass {
                return "需要 OS 26 或更高版本，当前环境使用高对比回退底板"
            }
            if reduceTransparency {
                return "系统已开启减少透明度，悬浮控件暂时使用高对比度底板"
            }
            return "让窗口、弹框与卡片透出背景色彩，并为悬浮控件启用动态玻璃"
        }()

        return LGSettingsToggleRow(
            title: "动态玻璃",
            detail: detail,
            layout: .compact,
            isOn: Binding(
                get: { supportsDynamicGlass ? selection.preferences.dynamicGlass : false },
                set: { value in
                    guard supportsDynamicGlass else { return }
                    selection.preferences.dynamicGlass = value
                    onChange()
                }
            )
        )
        .lgSubtleFill(radius: LG.Radius.md)
        .disabled(!supportsDynamicGlass)
    }

    private var preview: some View {
        let tokens = previewTokens
        let activeGlass = tokens.usesDynamicGlass(reduceTransparency: reduceTransparency)
        return VStack(alignment: .leading, spacing: LG.Space.md) {
            LGSectionHeader(title: "效果预览", systemImage: "rectangle.on.rectangle")
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(tokens.accent)
                    Text("选中项目")
                        .font(LG.Font.callout)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(tokens.selectionFill, in: Capsule())
                        .overlay(Capsule().strokeBorder(tokens.selectionStroke, lineWidth: 1))
                    Spacer()
                    Text("主要操作")
                        .font(LG.Font.callout)
                        .foregroundStyle(
                            LGButtonGlassSurface.prominentForeground(
                                tint: nil,
                                theme: tokens,
                                isDark: previewDark,
                                reduceTransparency: reduceTransparency
                            )
                        )
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background {
                            LGButtonGlassSurface(
                                kind: .prominent,
                                cornerRadius: LG.Radius.sm,
                                theme: tokens,
                                isDark: previewDark,
                                reduceTransparency: reduceTransparency
                            )
                        }
                }

                HStack(spacing: 14) {
                    Label("信息", systemImage: LGStatusTone.info.lgSymbolName).foregroundStyle(tokens.info)
                    Label("成功", systemImage: LGStatusTone.success.lgSymbolName).foregroundStyle(tokens.success)
                    Label("警告", systemImage: LGStatusTone.warning.lgSymbolName).foregroundStyle(tokens.warning)
                    Label("错误", systemImage: LGStatusTone.danger.lgSymbolName).foregroundStyle(tokens.danger)
                }
                .font(LG.Font.caption)

                floatingGlassPreview(tokens: tokens, activeGlass: activeGlass)
            }
            .padding(LG.Space.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .lgCard(radius: LG.Radius.md)
            .environment(\.lgThemeTokens, tokens)
            .environment(\.colorScheme, previewDark ? .dark : .light)
        }
    }

    private func floatingGlassPreview(tokens: LGThemeTokens, activeGlass: Bool) -> some View {
        ZStack {
            LinearGradient(
                colors: [
                    tokens.pigmentPrimary.opacity(0.85),
                    tokens.accent.opacity(0.88),
                    tokens.pigmentSecondary.opacity(0.85),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            HStack(spacing: 18) {
                Circle()
                    .fill(tokens.accentSecondary.opacity(0.75))
                    .frame(width: 48, height: 48)
                    .offset(x: -8, y: 10)
                RoundedRectangle(cornerRadius: LG.Radius.xs, style: .continuous)
                    .fill(.white.opacity(0.32))
                    .frame(width: 72, height: 34)
                    .rotationEffect(.degrees(-8))
                Circle()
                    .fill(tokens.pigmentCompanion.opacity(0.82))
                    .frame(width: 42, height: 42)
                    .offset(x: 10, y: -8)
            }
            .blur(radius: 1)

            LGGlassEffectContainer(spacing: 10) {
                HStack(spacing: 10) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .lgFloatingGlass(in: Circle())

                    HStack(spacing: 6) {
                        Image(systemName: "sparkles.rectangle.stack")
                            .font(.system(size: 11, weight: .semibold))
                        Text(activeGlass ? "悬浮控件 · 动态玻璃" : "悬浮控件 · 实底回退")
                            .font(LG.Font.caption.weight(.medium))
                    }
                    .foregroundStyle(.white.opacity(0.95))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .lgFloatingGlass()

                    Spacer(minLength: 0)

                    Image(systemName: "heart.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(tokens.accent)
                        .frame(width: 28, height: 28)
                        .lgFloatingGlass(in: Circle())
                }
                .padding(.horizontal, 12)
            }
        }
        .frame(height: 52)
        .clipShape(RoundedRectangle(cornerRadius: LG.Radius.sm, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: LG.Radius.sm, style: .continuous)
                .strokeBorder(tokens.border.opacity(0.8), lineWidth: 0.8)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(activeGlass ? "悬浮控件预览：当前为动态玻璃效果" : "悬浮控件预览：当前为实底回退效果")
    }

    private var advancedControls: some View {
        VStack(alignment: .leading, spacing: 0) {
            LGFocusButton(
                cornerRadius: LG.Radius.sm,
                interaction: .feature,
                liftsOnHover: false,
                action: {
                    withAnimation(reduceMotion ? nil : LG.Motion.content) { advancedExpanded.toggle() }
                }
            ) { _ in
                HStack(spacing: 8) {
                    Image(systemName: advancedExpanded ? "chevron.down" : "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .accessibilityHidden(true)
                    Text("高级调色（当前\(previewDark ? "深色" : "浅色")外观）")
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .contentShape(Rectangle())
            }
            .accessibilityValue(advancedExpanded ? "已展开" : "已收起")

            if advancedExpanded {
                let resolved = previewTokens.resolved
                let activePalette = resolved.palette
                VStack(alignment: .leading, spacing: LG.Space.lg) {
                    colorGroup("核心语义色", roles: coreRoles, palette: activePalette, resolved: resolved)
                    if !customRoleSpecs.isEmpty {
                        colorGroup("自定义语义色", roles: customRoleSpecs, palette: activePalette, resolved: resolved)
                    }

                    LGFocusButton(
                        cornerRadius: LG.Radius.sm,
                        interaction: .row,
                        liftsOnHover: false,
                        action: {
                            withAnimation(reduceMotion ? nil : LG.Motion.content) {
                                showExpertRoles.toggle()
                            }
                        }
                    ) { hovered in
                        HStack(spacing: 6) {
                            Image(systemName: showExpertRoles ? "chevron.down" : "chevron.right")
                                .font(.system(size: 10, weight: .semibold))
                                .accessibilityHidden(true)
                            Text(showExpertRoles ? "收起更多细分角色" : "显示更多细分角色")
                                .font(LG.Font.caption.weight(.medium))
                            Spacer(minLength: 0)
                        }
                        .foregroundStyle(hovered ? Color.primary : .secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            hovered ? resolved.selectionFill.color.opacity(0.58) : .clear,
                            in: RoundedRectangle(cornerRadius: LG.Radius.sm, style: .continuous)
                        )
                        .contentShape(Rectangle())
                    }
                    .accessibilityValue(showExpertRoles ? "已展开" : "已收起")

                    if showExpertRoles {
                        colorGroup("衍生与交互细分", roles: expertSurfaceAndControlRoles, palette: activePalette, resolved: resolved)
                        colorGroup("数据与图表", roles: chartRoles, palette: activePalette, resolved: resolved)
                        colorGroup("状态语义", roles: statusRoles, palette: activePalette, resolved: resolved)
                    }

                    HStack(spacing: LG.Space.sm) {
                        LGFocusButton(kind: .bordered, size: .small, action: resetCurrentPalette) { _ in
                            Text("恢复此色系默认配色")
                        }
                        LGFocusButton(kind: .bordered, size: .small, action: resetAllAppearance) { _ in
                            Text("恢复所有外观")
                        }
                    }
                }
                .padding(.top, LG.Space.md)
            }
        }
        .font(LG.Font.callout)
    }

    private func resetCurrentPalette() {
        var value = selection
        value.preferences.overrides.removeValue(forKey: value.preferences.paletteID)
        selection = value
        onChange()
    }

    private func resetOverride(for role: String) {
        var value = selection
        let paletteID = value.preferences.paletteID
        guard var paletteOverrides = value.preferences.overrides[paletteID],
              var currentOverrides = paletteOverrides[appearanceKey]
        else { return }
        currentOverrides.removeValue(forKey: role)
        if currentOverrides.isEmpty {
            paletteOverrides.removeValue(forKey: appearanceKey)
        } else {
            paletteOverrides[appearanceKey] = currentOverrides
        }
        if paletteOverrides.isEmpty {
            value.preferences.overrides.removeValue(forKey: paletteID)
        } else {
            value.preferences.overrides[paletteID] = paletteOverrides
        }
        selection = value
        onChange()
    }

    private func hasOverride(for role: String, paletteID: String) -> Bool {
        selection.preferences.overrides[paletteID]?[appearanceKey]?[role] != nil
    }

    private func resetAllAppearance() {
        selection = .defaults
        onChange()
    }

    private func colorGroup(_ title: String, roles: [ColorRoleSpec], palette: LGPalette, resolved: LGResolvedTheme) -> some View {
        let prefs = selection.preferences
        return VStack(alignment: .leading, spacing: LG.Space.sm) {
            Text(title).font(.subheadline.weight(.semibold))
            LazyVGrid(columns: columns, alignment: .leading, spacing: LG.Space.sm) {
                ForEach(roles) { item in
                    let overridden = hasOverride(for: item.role, paletteID: palette.id)
                    HStack(spacing: LG.Space.xs) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.title)
                                .font(LG.Font.caption.weight(.medium))
                                .foregroundStyle(.primary)
                            Text(item.usage)
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: LG.Space.sm)
                        if overridden {
                            LGFocusButton(
                                cornerRadius: LG.Radius.xs,
                                accessibilityText: "恢复\(item.title)默认颜色",
                                interaction: .row,
                                liftsOnHover: false,
                                scalesCornerRadius: false,
                                action: { resetOverride(for: item.role) }
                            ) { hovered in
                                Text("↺")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(hovered ? Color.primary : .secondary)
                                    .frame(width: 22, height: 22)
                                    .background(
                                        hovered ? resolved.selectionFill.color.opacity(0.58) : .clear,
                                        in: RoundedRectangle(cornerRadius: LG.Radius.xs, style: .continuous)
                                    )
                                    .contentShape(RoundedRectangle(cornerRadius: LG.Radius.xs, style: .continuous))
                            }
                            .lgTooltip("恢复「\(item.title)」默认颜色")
                        }
                        ColorPicker(item.title, selection: overrideBinding(item.role, palette: palette, resolved: resolved, prefs: prefs))
                            .labelsHidden()
                            .focused($focusedColor, equals: item.role)
                            .focusEffectDisabled()
                            .lgInputFocusRing(cornerRadius: LG.Radius.xs, isFocused: focusedColor == item.role && focusVisible)
                    }
                }
            }
        }
    }

    private func overrideBinding(
        _ role: String,
        palette: LGPalette,
        resolved: LGResolvedTheme,
        prefs: LGAppearancePreferences
    ) -> Binding<Color> {
        Binding(
            get: { colorFor(role, palette: palette, resolved: resolved, prefs: prefs).color },
            set: { newColor in
                guard let value = LGColor(color: newColor) else { return }
                var next = selection
                var paletteOverrides = next.preferences.overrides[next.preferences.paletteID] ?? [:]
                var currentOverrides = paletteOverrides[appearanceKey] ?? [:]
                currentOverrides[role] = value.hex
                paletteOverrides[appearanceKey] = currentOverrides
                next.preferences.overrides[next.preferences.paletteID] = paletteOverrides
                selection = next
                onChange()
            }
        )
    }

    private func colorFor(_ role: String) -> LGColor {
        let palette = LGPaletteCatalog.palette(id: selection.preferences.paletteID)
            ?? LGPaletteCatalog.palette(id: LGPaletteCatalog.defaultID)!
        let prefs = selection.preferences
        let resolved = LGThemeResolver.resolve(
            prefs,
            isDark: previewDark,
            increaseContrast: resolvedIncreaseContrast,
            supportsDynamicGlass: supportsDynamicGlass,
            customColorDescriptors: customColorSlots
        )
        return colorFor(role, palette: palette, resolved: resolved, prefs: prefs)
    }

    private func colorFor(
        _ role: String,
        palette: LGPalette,
        resolved: LGResolvedTheme,
        prefs: LGAppearancePreferences
    ) -> LGColor {
        if let hex = prefs.overrides[palette.id]?[appearanceKey]?[role], let parsed = LGColor(hex: hex) {
            return parsed
        }
        switch role {
        case "primary": return palette.primary
        case "secondary": return palette.secondary
        case "companion": return palette.companions.first ?? palette.paper
        case "paper": return palette.paper
        case "cardTint": return resolved.cardTint
        case "accent": return resolved.accent
        case "accentSecondary": return resolved.accentSecondary
        case "highlight": return resolved.highlight
        case "chartTertiary": return resolved.chartTertiary
        case "chartQuaternary": return resolved.chartQuaternary
        case "icon": return resolved.icon
        case "selection": return resolved.selectionFill
        case "selectionStroke": return resolved.selectionStroke
        case "focus": return resolved.focusRing
        case "border": return resolved.border
        case "info": return resolved.info
        case "success": return resolved.success
        case "warning": return resolved.warning
        case "danger": return resolved.danger
        default:
            if let slot = customColorSlots.first(where: { $0.overrideRole == role || $0.key == role }) {
                return resolved.customColor(for: slot.key) ?? slot.fallback
            }
            return palette.primary
        }
    }
}

/// Equatable palette gallery card displaying a lightweight pigment preview and 6 signature swatches.
/// Isolates each card from unrelated slider drags (glow/transparency) and sibling hover updates.
private struct LGPaletteGalleryCard: View, Equatable {
    let palette: LGPalette
    let selected: Bool
    let previewDark: Bool
    let increaseContrast: Bool
    let backgroundIntensity: Double
    let colorSoftness: Double
    let paletteOverrides: [String: String]

    var body: some View {
        let appearanceKey = previewDark ? "dark" : "light"
        let prefs = LGAppearancePreferences(
            paletteID: palette.id,
            backgroundIntensity: backgroundIntensity,
            backgroundMotion: false,
            dynamicGlass: false,
            colorSoftness: colorSoftness,
            overrides: paletteOverrides.isEmpty ? [:] : [palette.id: [appearanceKey: paletteOverrides]]
        )
        let resolved = LGThemeResolver.resolve(
            prefs,
            isDark: previewDark,
            increaseContrast: increaseContrast,
            supportsDynamicGlass: false
        )
        let tokens = LGThemeTokens(
            resolved: resolved,
            backgroundMotion: false,
            dynamicGlass: false,
            supportsDynamicGlass: false
        )

        let swatches: [LGPaletteSwatchItem] = [
            .init(
                id: "primary",
                title: "主光晕色",
                usage: "窗口背景主光晕与流动基底",
                color: swatchColor("primary", fallback: palette.primary).color
            ),
            .init(
                id: "secondary",
                title: "次光晕色",
                usage: "窗口背景次级流动光晕",
                color: swatchColor("secondary", fallback: palette.secondary).color
            ),
            .init(
                id: "companion",
                title: "点缀光斑",
                usage: "背景环境点缀光斑",
                color: swatchColor("companion", fallback: palette.companions.first ?? palette.paper).color
            ),
            .init(
                id: "paper",
                title: "画布纸底",
                usage: "窗口底板与高对比基底",
                color: swatchColor("paper", fallback: palette.paper).color
            ),
            .init(
                id: "accent",
                title: "交互强调色",
                usage: "主按钮、导航激活与滑块主色",
                color: swatchColor("accent", fallback: resolved.accent).color
            ),
            .init(
                id: "highlight",
                title: "点缀高光色",
                usage: "评分星标、精选角标与活动环高光",
                color: swatchColor("highlight", fallback: resolved.highlight).color
            ),
        ]

        VStack(alignment: .leading, spacing: LG.Space.sm) {
            ZStack(alignment: .topTrailing) {
                LGPalettePreviewBackdrop(tokens: tokens)
                    .clipShape(RoundedRectangle(cornerRadius: LG.Radius.sm, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: LG.Radius.sm, style: .continuous)
                            .strokeBorder(tokens.border, lineWidth: 0.8)
                    }
                    .frame(height: 68)
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(tokens.accent)
                        .padding(7)
                }
            }

            HStack(alignment: .firstTextBaseline) {
                Text(palette.name)
                    .font(LG.Font.callout.weight(selected ? .semibold : .medium))
                    .foregroundStyle(.primary)
                Spacer(minLength: 4)
                Text(palette.subtitle)
                    .font(LG.Font.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            LGPaletteSwatchBar(items: swatches, isDark: previewDark)
                .padding(.top, 2)
        }
        .padding(8)
        .background(
            selected ? tokens.selectionFill : .clear,
            in: RoundedRectangle(cornerRadius: LG.Radius.md, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: LG.Radius.md, style: .continuous)
                .strokeBorder(
                    selected ? tokens.selectionStroke : Color.primary.opacity(0.08),
                    lineWidth: selected ? 1.5 : 1
                )
        }
        .contentShape(RoundedRectangle(cornerRadius: LG.Radius.md, style: .continuous))
    }

    private func swatchColor(_ role: String, fallback: LGColor) -> LGColor {
        if let hex = paletteOverrides[role], let parsed = LGColor(hex: hex) {
            return parsed
        }
        return fallback
    }
}

/// Lightweight pure-SwiftUI miniature pigment preview for palette gallery cards.
/// Avoids instantiating 14 AppKit `LGPigmentCanvasView` + `CIGaussianBlur` offscreen textures
/// and local scroll monitors for 68pt thumbnail previews.
private struct LGPalettePreviewBackdrop: View {
    let tokens: LGThemeTokens

    var body: some View {
        ZStack {
            tokens.windowBase
            RadialGradient(
                colors: [tokens.pigmentPrimary.opacity(min(1, tokens.primaryAlpha * 1.9)), .clear],
                center: UnitPoint(x: 0.14, y: 0.16),
                startRadius: 2,
                endRadius: 96
            )
            RadialGradient(
                colors: [tokens.pigmentSecondary.opacity(min(1, tokens.secondaryAlpha * 1.9)), .clear],
                center: UnitPoint(x: 0.88, y: 0.42),
                startRadius: 2,
                endRadius: 88
            )
            RadialGradient(
                colors: [tokens.pigmentCompanion.opacity(min(1, tokens.companionAlpha * 1.9)), .clear],
                center: UnitPoint(x: 0.34, y: 0.96),
                startRadius: 2,
                endRadius: 84
            )
        }
        .accessibilityHidden(true)
    }
}

private struct LGPaletteSwatchItem: Identifiable, Equatable {
    let id: String
    let title: String
    let usage: String
    let color: Color
}

/// Zero-NSView swatch dot strip with instant pure-SwiftUI hover tooltip identifying each color's target modules.
private struct LGPaletteSwatchBar: View {
    let items: [LGPaletteSwatchItem]
    let isDark: Bool

    @State private var hoveredItem: LGPaletteSwatchItem?

    var body: some View {
        HStack(spacing: 6) {
            ForEach(items) { item in
                let isHovered = hoveredItem?.id == item.id
                Circle()
                    .fill(item.color)
                    .frame(width: 11, height: 11)
                    .scaleEffect(isHovered ? 1.28 : 1.0)
                    .overlay {
                        Circle()
                            .strokeBorder(
                                isHovered
                                    ? Color.primary.opacity(0.65)
                                    : Color.primary.opacity(isDark ? 0.28 : 0.16),
                                lineWidth: isHovered ? 1.0 : 0.6
                            )
                    }
                    .contentShape(Circle().inset(by: -3))
                    .onHover { hovering in
                        if hovering {
                            if hoveredItem?.id != item.id {
                                hoveredItem = item
                            }
                        } else if hoveredItem?.id == item.id {
                            hoveredItem = nil
                        }
                    }
                    .accessibilityLabel("\(item.title)：\(item.usage)")
            }
            Spacer(minLength: 0)
        }
        .overlay(alignment: .topLeading) {
            if let hoveredItem {
                HStack(spacing: 5) {
                    Circle()
                        .fill(hoveredItem.color)
                        .frame(width: 7, height: 7)
                    Text("\(hoveredItem.title) · \(hoveredItem.usage)")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .lgPopoverGlass(radius: 8)
                .fixedSize()
                .offset(y: -28)
                .allowsHitTesting(false)
                .transition(.opacity)
                .zIndex(LGLayer.floating)
            }
        }
    }
}
