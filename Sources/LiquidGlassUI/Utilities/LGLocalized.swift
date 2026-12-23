import Foundation

/// Helper for resolving localized component strings from the LiquidGlassUI resource bundle.
///
/// Explicitly resolves preferred localizations against `Locale.preferredLanguages` so
/// command-line and SwiftPM demo executables respect the user's system language even without
/// an `.app` bundle `Info.plist`.
public enum LGStrings {
    private static let localizedBundle: Bundle = {
        let available = Bundle.module.localizations
        let preferred = Bundle.preferredLocalizations(from: available, forPreferences: Locale.preferredLanguages)
        if let match = preferred.first,
           let path = Bundle.module.path(forResource: match, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return bundle
        }
        return .module
    }()

    public static func text(_ key: String, defaultValue: String) -> String {
        localizedBundle.localizedString(forKey: key, value: defaultValue, table: nil)
    }

    public static func formatted(_ key: String, defaultValue: String, _ arguments: CVarArg...) -> String {
        let format = localizedBundle.localizedString(forKey: key, value: defaultValue, table: nil)
        return String(format: format, locale: .current, arguments: arguments)
    }
}
