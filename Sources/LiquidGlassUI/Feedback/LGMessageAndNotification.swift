import LiquidGlassCore
import Observation
import SwiftUI

/// Top-center ephemeral message item.
public struct LGMessageItem: Identifiable, Equatable {
    public let id: UUID
    public let text: String
    public let tone: LGStatusTone

    public init(id: UUID = UUID(), text: String, tone: LGStatusTone = .info) {
        self.id = id
        self.text = text
        self.tone = tone
    }
}

@MainActor
@Observable
public final class LGMessageManager {
    public private(set) var items: [LGMessageItem] = []
    private var tasks: [UUID: Task<Void, Never>] = [:]

    public init() {}

    /// Posts a message and returns its id so callers can `remove(id:)` it early.
    /// A `duration` of `.zero` keeps the message until it is removed explicitly.
    @discardableResult
    public func post(_ text: String, tone: LGStatusTone = .info, duration: Duration = .seconds(2.4)) -> UUID {
        let item = LGMessageItem(text: text, tone: tone)
        items.append(item)
        while items.count > 5 {
            let evicted = items.removeFirst()
            tasks.removeValue(forKey: evicted.id)?.cancel()
        }
        if duration > .zero {
            let id = item.id
            tasks[id] = Task { @MainActor [weak self] in
                do {
                    try await Task.sleep(for: duration)
                } catch {
                    return
                }
                guard !Task.isCancelled else { return }
                self?.remove(id: id)
            }
        }
        return item.id
    }

    public func remove(id: UUID) {
        tasks.removeValue(forKey: id)?.cancel()
        items.removeAll { $0.id == id }
    }
}

private struct LGMessageHostModifier: ViewModifier {
    let manager: LGMessageManager
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                VStack(spacing: LG.Space.xs) {
                    ForEach(manager.items) { item in
                        let tint = theme.statusColor(for: item.tone)
                        HStack(spacing: LG.Space.sm) {
                            Image(systemName: item.tone.lgSymbolName)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(tint)
                            Text(item.text)
                                .font(LG.Font.callout)
                                .foregroundStyle(.primary)
                        }
                        .padding(.horizontal, LG.Space.md)
                        .padding(.vertical, 7)
                        .lgPopoverGlass(radius: 999)
                        .transition(reduceMotion ? .opacity : LGMotion.slideTransition(from: .top))
                    }
                }
                .padding(.top, 18)
                .allowsHitTesting(false)
                .zIndex(LGLayer.toast - 20)
            }
            .animation(reduceMotion ? nil : LG.Motion.panel, value: manager.items.map(\.id))
    }
}

/// Rich corner-stacked notification card.
public struct LGNotificationItem: Identifiable, Equatable {
    public let id: UUID
    public let title: String
    public let body: String
    public var tone: LGStatusTone
    public var timestamp: Date

    public init(
        id: UUID = UUID(),
        title: String,
        body: String,
        tone: LGStatusTone = .info,
        timestamp: Date = .now
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.tone = tone
        self.timestamp = timestamp
    }
}

@MainActor
@Observable
public final class LGNotificationManager {
    public private(set) var items: [LGNotificationItem] = []
    private var tasks: [UUID: Task<Void, Never>] = [:]

    public init() {}

    /// Posts a notification and returns its id so callers can `dismiss(id:)` it early.
    @discardableResult
    public func post(title: String, body: String, tone: LGStatusTone = .info, duration: Duration = .seconds(4.5)) -> UUID {
        let item = LGNotificationItem(title: title, body: body, tone: tone)
        items.append(item)
        while items.count > 5 {
            let evicted = items.removeFirst()
            tasks.removeValue(forKey: evicted.id)?.cancel()
        }
        if duration > .zero {
            let id = item.id
            tasks[id] = Task { @MainActor [weak self] in
                do {
                    try await Task.sleep(for: duration)
                } catch {
                    return
                }
                guard !Task.isCancelled else { return }
                self?.dismiss(id: id)
            }
        }
        return item.id
    }

    public func dismiss(id: UUID) {
        tasks.removeValue(forKey: id)?.cancel()
        items.removeAll { $0.id == id }
    }
}

private struct LGNotificationHostModifier: ViewModifier {
    let manager: LGNotificationManager
    @Environment(\.lgThemeTokens) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .topTrailing) {
                VStack(spacing: LG.Space.sm) {
                    ForEach(manager.items) { item in
                        let tint = theme.statusColor(for: item.tone)
                        HStack(alignment: .top, spacing: LG.Space.sm) {
                            Image(systemName: item.tone.lgSymbolName)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(tint)
                                .padding(.top, 2)
                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Text(item.title).font(LG.Font.callout.weight(.semibold))
                                    Spacer()
                                    Text(item.timestamp, style: .time)
                                        .font(.system(size: 10).monospacedDigit())
                                        .foregroundStyle(.tertiary)
                                }
                                Text(item.body)
                                    .font(LG.Font.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(3)
                            }
                            LGIconButton(systemImage: "xmark", label: LGStrings.text("lg.common.close", defaultValue: "关闭"), tooltip: "", size: 20) {
                                manager.dismiss(id: item.id)
                            }
                        }
                        .padding(LG.Space.md)
                        .frame(maxWidth: 320, alignment: .leading)
                        .lgPopoverGlass(radius: LG.Radius.lg)
                        .transition(reduceMotion ? .opacity : LGMotion.slideTransition(from: .trailing))
                    }
                }
                .padding(LG.Space.lg)
                .zIndex(LGLayer.toast - 25)
            }
            .animation(reduceMotion ? nil : LG.Motion.panel, value: manager.items.map(\.id))
    }
}

public extension View {
    func lgMessageHost(manager: LGMessageManager) -> some View {
        modifier(LGMessageHostModifier(manager: manager))
    }

    func lgNotificationHost(manager: LGNotificationManager) -> some View {
        modifier(LGNotificationHostModifier(manager: manager))
    }
}
