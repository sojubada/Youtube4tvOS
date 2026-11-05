// tvOS 16 backport compatibility layer.
//
// Several SwiftUI APIs used across the app were introduced in tvOS 17 / iOS 17 /
// macOS 14. This file provides drop-in replacements that use the native API where
// available and a tvOS 16-compatible fallback otherwise. Call sites are rewritten
// mechanically (e.g. `.onChange` -> `.compatOnChange`, `ContentUnavailableView` ->
// `CompatContentUnavailableView`, `.focusEffectDisabled()` -> `.compatFocusEffectDisabled()`).
//
// These wrappers only concern *compilation / API availability*. Perception's
// `WithPerceptionTracking` (runtime observation on tvOS 16) is a separate concern.

import SwiftUI

// MARK: - onChange(of:initial:_:) backport

public extension View {
    /// Backport of the tvOS 17 two-parameter `onChange(of:initial:_:)`.
    @ViewBuilder
    func compatOnChange<V: Equatable>(
        of value: V,
        initial: Bool = false,
        _ action: @escaping (_ oldValue: V, _ newValue: V) -> Void
    ) -> some View {
        if #available(tvOS 17.0, iOS 17.0, macOS 14.0, *) {
            self.onChange(of: value, initial: initial, action)
        } else {
            self.modifier(LegacyTwoArgOnChangeModifier(value: value, initial: initial, action: action))
        }
    }

    /// Backport of the tvOS 17 zero-parameter `onChange(of:initial:_:)`.
    @ViewBuilder
    func compatOnChange<V: Equatable>(
        of value: V,
        initial: Bool = false,
        _ action: @escaping () -> Void
    ) -> some View {
        if #available(tvOS 17.0, iOS 17.0, macOS 14.0, *) {
            self.onChange(of: value, initial: initial, action)
        } else {
            self.modifier(LegacyZeroArgOnChangeModifier(value: value, initial: initial, action: action))
        }
    }
}

private struct LegacyTwoArgOnChangeModifier<V: Equatable>: ViewModifier {
    let value: V
    let initial: Bool
    let action: (V, V) -> Void
    @State private var oldValue: V

    init(value: V, initial: Bool, action: @escaping (V, V) -> Void) {
        self.value = value
        self.initial = initial
        self.action = action
        self._oldValue = State(initialValue: value)
    }

    func body(content: Content) -> some View {
        content
            .onAppear {
                if initial { action(value, value) }
            }
            .onChange(of: value) { newValue in
                let previous = oldValue
                oldValue = newValue
                action(previous, newValue)
            }
    }
}

private struct LegacyZeroArgOnChangeModifier<V: Equatable>: ViewModifier {
    let value: V
    let initial: Bool
    let action: () -> Void

    func body(content: Content) -> some View {
        content
            .onAppear {
                if initial { action() }
            }
            .onChange(of: value) { _ in
                action()
            }
    }
}

// MARK: - focusEffectDisabled() backport

public extension View {
    /// Backport of tvOS 17 `focusEffectDisabled(_:)`. No-op on tvOS 16.
    @ViewBuilder
    func compatFocusEffectDisabled(_ disabled: Bool = true) -> some View {
        if #available(tvOS 17.0, iOS 17.0, macOS 14.0, *) {
            self.focusEffectDisabled(disabled)
        } else {
            self
        }
    }
}

// MARK: - ContentUnavailableView backport

/// Default label layout used by the string-based convenience initializers,
/// mirroring the system `ContentUnavailableView` icon + title arrangement.
public struct CompatContentUnavailableLabel: View {
    let title: Text
    let systemImage: String

    public var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 44))
                .foregroundStyle(.secondary)
            title
                .font(.title3.weight(.semibold))
        }
    }
}

/// Backport of tvOS 17 `ContentUnavailableView`.
public struct CompatContentUnavailableView<Label: View, Description: View, Actions: View>: View {
    private let label: Label
    private let description: Description
    private let actions: Actions

    public init(
        @ViewBuilder label: () -> Label,
        @ViewBuilder description: () -> Description = { EmptyView() },
        @ViewBuilder actions: () -> Actions = { EmptyView() }
    ) {
        self.label = label()
        self.description = description()
        self.actions = actions()
    }

    public var body: some View {
        VStack(spacing: 16) {
            label
            description
                .font(.callout)
                .foregroundStyle(.secondary)
            actions
                .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .multilineTextAlignment(.center)
        .padding(32)
    }
}

// String-based convenience initializers (mirror the system overloads so call sites
// using `CompatContentUnavailableView("Title", systemImage:, description:)` compile
// unchanged). The `LocalizedStringKey` and `StringProtocol` pair resolves exactly as
// the system API does: string literals bind to the non-generic `LocalizedStringKey`
// overload, `String` values (e.g. `String(localized:)`) bind to the generic one.
public extension CompatContentUnavailableView
where Label == CompatContentUnavailableLabel, Description == Text, Actions == EmptyView {
    init(_ title: LocalizedStringKey, systemImage: String, description: Text? = nil) {
        self.init(
            label: { CompatContentUnavailableLabel(title: Text(title), systemImage: systemImage) },
            description: { description ?? Text(verbatim: "") }
        )
    }

    init<S: StringProtocol>(_ title: S, systemImage: String, description: Text? = nil) {
        self.init(
            label: { CompatContentUnavailableLabel(title: Text(title), systemImage: systemImage) },
            description: { description ?? Text(verbatim: "") }
        )
    }
}
