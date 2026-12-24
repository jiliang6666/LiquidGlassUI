import Foundation
import LiquidGlassCore

/// CLI exporting LiquidGlassCore design tokens and palettes as `tokens.json` and `liquid-glass.css`
/// so web apps and HTML/CSS workspace plugins share the exact same aesthetic system.
@main
struct LGExportTokens {
    enum OutputFormat: String {
        case json
        case css
        case both
    }

    static func main() throws {
        let args = Array(CommandLine.arguments.dropFirst())
        var format: OutputFormat?
        var outputDirectory: URL?
        var paletteFilter: String = "all"

        var index = 0
        while index < args.count {
            let arg = args[index]
            switch arg {
            case "--format":
                index += 1
                guard index < args.count, let parsed = OutputFormat(rawValue: args[index].lowercased()) else {
                    throw CLIError.invalidArgument("Expected --format json|css|both")
                }
                format = parsed
            case "--output", "-o":
                index += 1
                guard index < args.count else {
                    throw CLIError.invalidArgument("Expected directory path after --output")
                }
                outputDirectory = URL(fileURLWithPath: args[index], isDirectory: true)
            case "--palette":
                index += 1
                guard index < args.count else {
                    throw CLIError.invalidArgument("Expected palette ID or 'all' after --palette")
                }
                paletteFilter = args[index]
            case "--help", "-h":
                printUsage()
                return
            default:
                throw CLIError.invalidArgument("Unknown option: \(arg)")
            }
            index += 1
        }

        let palettes: [LGPalette]
        if paletteFilter == "all" {
            palettes = LGPaletteCatalog.all
        } else if let found = LGPaletteCatalog.palette(id: paletteFilter) {
            palettes = [found]
        } else {
            throw CLIError.invalidArgument("Unknown palette ID: \(paletteFilter)")
        }

        let resolvedFormat = format ?? (outputDirectory == nil ? .css : .both)
        let jsonData = try encodeJSON(palettes: palettes)
        let cssText = renderCSS(palettes: palettes)

        if let outputDirectory {
            try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
            if resolvedFormat == .json || resolvedFormat == .both {
                try jsonData.write(to: outputDirectory.appendingPathComponent("tokens.json"), options: .atomic)
            }
            if resolvedFormat == .css || resolvedFormat == .both {
                try Data(cssText.utf8).write(to: outputDirectory.appendingPathComponent("liquid-glass.css"), options: .atomic)
            }
            print("Exported \(resolvedFormat.rawValue) tokens to \(outputDirectory.path)")
        } else {
            switch resolvedFormat {
            case .json:
                FileHandle.standardOutput.write(jsonData)
                FileHandle.standardOutput.write(Data("\n".utf8))
            case .css:
                FileHandle.standardOutput.write(Data(cssText.utf8))
            case .both:
                throw CLIError.invalidArgument("--output <dir> is required when --format both")
            }
        }
    }

    private enum CLIError: LocalizedError {
        case invalidArgument(String)
        var errorDescription: String? {
            switch self {
            case .invalidArgument(let message): message
            }
        }
    }

    private static func printUsage() {
        print("""
        Usage: lg-export-tokens [--format json|css|both] [--palette <id|all>] [--output <dir>]

        Exports LiquidGlassUI design metrics and resolved light/dark color palettes for web and plugin UIs.
        """)
    }

    private struct TokenExportDocument: Encodable {
        let schemaVersion: Int
        let defaultPalette: String
        let space: [String: Double]
        let radius: [String: Double]
        let motionSeconds: [String: Double]
        let palettes: [PaletteExport]
    }

    private struct PaletteExport: Encodable {
        let id: String
        let name: String
        let subtitle: String
        let light: [String: String]
        let dark: [String: String]
    }

    private static func colorMap(for theme: LGResolvedTheme) -> [String: String] {
        [
            "windowBase": theme.windowBase.hex,
            "pigmentPrimary": theme.pigmentPrimary.hex,
            "pigmentSecondary": theme.pigmentSecondary.hex,
            "pigmentCompanion": theme.pigmentCompanion.hex,
            "cardTint": theme.cardTint.hex,
            "accent": theme.accent.hex,
            "accentSecondary": theme.accentSecondary.hex,
            "highlight": theme.highlight.hex,
            "chartTertiary": theme.chartTertiary.hex,
            "chartQuaternary": theme.chartQuaternary.hex,
            "selectionFill": theme.selectionFill.hex,
            "selectionStroke": theme.selectionStroke.hex,
            "icon": theme.icon.hex,
            "border": theme.border.hex,
            "focusRing": theme.focusRing.hex,
            "info": theme.info.hex,
            "success": theme.success.hex,
            "warning": theme.warning.hex,
            "danger": theme.danger.hex,
        ]
    }

    private static func encodeJSON(palettes: [LGPalette]) throws -> Data {
        let exported = palettes.map { palette in
            let prefs = LGAppearancePreferences(paletteID: palette.id)
            return PaletteExport(
                id: palette.id,
                name: palette.name,
                subtitle: palette.subtitle,
                light: colorMap(for: LGThemeResolver.resolve(prefs, isDark: false)),
                dark: colorMap(for: LGThemeResolver.resolve(prefs, isDark: true))
            )
        }
        let doc = TokenExportDocument(
            schemaVersion: LGAppearancePreferences.currentSchemaVersion,
            defaultPalette: LGPaletteCatalog.defaultID,
            space: [
                "xxs": LGDesignMetrics.Space.xxs,
                "xs": LGDesignMetrics.Space.xs,
                "sm": LGDesignMetrics.Space.sm,
                "md": LGDesignMetrics.Space.md,
                "lg": LGDesignMetrics.Space.lg,
                "xl": LGDesignMetrics.Space.xl,
                "xxl": LGDesignMetrics.Space.xxl,
            ],
            radius: [
                "xs": LGDesignMetrics.Radius.xs,
                "sm": LGDesignMetrics.Radius.sm,
                "md": LGDesignMetrics.Radius.md,
                "lg": LGDesignMetrics.Radius.lg,
                "xl": LGDesignMetrics.Radius.xl,
            ],
            motionSeconds: [
                "focusRing": LGDesignMetrics.Motion.focusRing,
                "hover": LGDesignMetrics.Motion.hover,
                "selection": LGDesignMetrics.Motion.selection,
                "content": LGDesignMetrics.Motion.content,
                "panel": LGDesignMetrics.Motion.panel,
                "driftCycle": LGDesignMetrics.Motion.driftCycle,
            ],
            palettes: exported
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(doc)
    }

    private static func cssVariables(for theme: LGResolvedTheme) -> String {
        let map = colorMap(for: theme)
        let order = [
            "windowBase", "pigmentPrimary", "pigmentSecondary", "pigmentCompanion", "cardTint",
            "accent", "accentSecondary", "highlight", "chartTertiary", "chartQuaternary",
            "selectionFill", "selectionStroke",
            "icon", "border", "focusRing", "info", "success", "warning", "danger",
        ]
        return order.compactMap { key in
            guard let hex = map[key] else { return nil }
            let kebab = key.reduce(into: "") { result, char in
                if char.isUppercase {
                    result.append("-")
                    result.append(char.lowercased())
                } else {
                    result.append(char)
                }
            }
            return "  --lg-\(kebab): \(hex);"
        }.joined(separator: "\n")
    }

    private static func renderCSS(palettes: [LGPalette]) -> String {
        let defaultPalette = palettes.first(where: { $0.id == LGPaletteCatalog.defaultID }) ?? palettes[0]
        let defaultLight = LGThemeResolver.resolve(LGAppearancePreferences(paletteID: defaultPalette.id), isDark: false)
        let defaultDark = LGThemeResolver.resolve(LGAppearancePreferences(paletteID: defaultPalette.id), isDark: true)

        var sections: [String] = []
        sections.append("""
        /* Generated by lg-export-tokens — do not edit manually. */
        :root {
          --lg-space-xxs: \(Int(LGDesignMetrics.Space.xxs))px;
          --lg-space-xs: \(Int(LGDesignMetrics.Space.xs))px;
          --lg-space-sm: \(Int(LGDesignMetrics.Space.sm))px;
          --lg-space-md: \(Int(LGDesignMetrics.Space.md))px;
          --lg-space-lg: \(Int(LGDesignMetrics.Space.lg))px;
          --lg-space-xl: \(Int(LGDesignMetrics.Space.xl))px;
          --lg-space-xxl: \(Int(LGDesignMetrics.Space.xxl))px;
          --lg-radius-xs: \(Int(LGDesignMetrics.Radius.xs))px;
          --lg-radius-sm: \(Int(LGDesignMetrics.Radius.sm))px;
          --lg-radius-md: \(Int(LGDesignMetrics.Radius.md))px;
          --lg-radius-lg: \(Int(LGDesignMetrics.Radius.lg))px;
          --lg-radius-xl: \(Int(LGDesignMetrics.Radius.xl))px;
          --lg-motion-focus-ring: \(LGDesignMetrics.Motion.focusRing)s;
          --lg-motion-hover: \(LGDesignMetrics.Motion.hover)s;
          --lg-motion-selection: \(LGDesignMetrics.Motion.selection)s;
          --lg-motion-content: \(LGDesignMetrics.Motion.content)s;
          --lg-motion-panel: \(LGDesignMetrics.Motion.panel)s;
        \(cssVariables(for: defaultLight))
        }

        @media (prefers-color-scheme: dark) {
          :root:not([data-lg-mode="light"]) {
        \(cssVariables(for: defaultDark))
          }
        }
        """)

        for palette in palettes {
            let prefs = LGAppearancePreferences(paletteID: palette.id)
            let light = LGThemeResolver.resolve(prefs, isDark: false)
            let dark = LGThemeResolver.resolve(prefs, isDark: true)
            sections.append("""
            [data-lg-theme="\(palette.id)"] {
            \(cssVariables(for: light))
            }
            [data-lg-theme="\(palette.id)"][data-lg-mode="dark"] {
            \(cssVariables(for: dark))
            }
            """)
        }

        sections.append("""
        .lg-card {
          background: linear-gradient(180deg, color-mix(in srgb, var(--lg-window-base) 82%, white 18%), color-mix(in srgb, var(--lg-window-base) 74%, transparent));
          border: 0.5px solid color-mix(in srgb, var(--lg-border) 65%, white 35%);
          border-radius: var(--lg-radius-lg);
          box-shadow: 0 2px 6px rgba(0, 0, 0, 0.08);
        }

        .lg-panel-glass {
          background: rgba(255, 255, 255, 0.14);
          border: 0.65px solid rgba(255, 255, 255, 0.35);
          border-radius: var(--lg-radius-lg);
        }

        .lg-subtle-fill {
          background: color-mix(in srgb, var(--lg-window-base) 56%, transparent);
          border: 0.5px solid color-mix(in srgb, var(--lg-border) 35%, transparent);
          border-radius: var(--lg-radius-sm);
        }

        .lg-floating-glass {
          background: color-mix(in srgb, var(--lg-window-base) 64%, transparent);
          backdrop-filter: blur(22px) saturate(140%);
          -webkit-backdrop-filter: blur(22px) saturate(140%);
          border: 0.65px solid rgba(255, 255, 255, 0.45);
          border-radius: 9999px;
          box-shadow: 0 8px 24px rgba(0, 0, 0, 0.12);
        }

        .lg-focus-ring:focus-visible {
          outline: none;
          box-shadow:
            0 0 0 1px color-mix(in srgb, var(--lg-accent) 34%, transparent),
            0 0 10px color-mix(in srgb, var(--lg-accent) 22%, transparent);
        }

        [data-lg-glass="false"] .lg-focus-ring:focus-visible {
          outline: 1.5px solid var(--lg-focus-ring);
          outline-offset: 0;
          box-shadow: none;
        }

        @media (prefers-reduced-transparency: reduce) {
          .lg-card,
          .lg-panel-glass,
          .lg-subtle-fill,
          .lg-floating-glass {
            background: var(--lg-window-base);
            backdrop-filter: none;
            -webkit-backdrop-filter: none;
          }
        }

        @media (prefers-reduced-motion: reduce) {
          * {
            animation-duration: 0.001ms !important;
            transition-duration: 0.001ms !important;
          }
        }
        """)

        return sections.joined(separator: "\n\n") + "\n"
    }
}
