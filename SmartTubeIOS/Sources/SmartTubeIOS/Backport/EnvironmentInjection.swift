// tvOS 16 backport: environment dependency injection.
//
// SwiftUI's object-based environment APIs — `@Environment(SomeType.self)` and
// `.environment(object)` — require the type to conform to the Observation
// framework's `Observable`, which is tvOS 17+. Once the stores are migrated to
// swift-perception's `@Perceptible`, they no longer satisfy that constraint, so
// those APIs break on *every* platform, not just tvOS 16.
//
// This file replaces them with explicit `EnvironmentKey`s (available since iOS 13 /
// tvOS 13):
//   - read:   `@Environment(SettingsStore.self)` -> `@Environment(\.settingsStore)`
//   - inject: `.environment(store)`              -> `.provide(store)`
//
// `.provide(_:)` is overloaded per store type, so the compiler routes each injected
// value to the correct key by its static type; call sites need no type annotation.
//
// Default values trap if a store is read without being injected — this matches the
// runtime behavior of the Observation-based API (which also crashes on a missing
// object), and never fires in practice because the app injects all stores at the root.

import SwiftUI
import SmartTubeIOSCore

// MARK: - Keys

private struct SettingsStoreKey: EnvironmentKey {
    static var defaultValue: SettingsStore { fatalError("SettingsStore not injected") }
}
private struct AuthServiceKey: EnvironmentKey {
    static var defaultValue: AuthService { fatalError("AuthService not injected") }
}
private struct PlayerRouterKey: EnvironmentKey {
    static var defaultValue: PlayerRouter { fatalError("PlayerRouter not injected") }
}
private struct PlayerStateStoreKey: EnvironmentKey {
    static var defaultValue: PlayerStateStore { fatalError("PlayerStateStore not injected") }
}
private struct TOSPlayerStateStoreKey: EnvironmentKey {
    static var defaultValue: TOSPlayerStateStore { fatalError("TOSPlayerStateStore not injected") }
}
private struct VideoDownloadServiceKey: EnvironmentKey {
    static var defaultValue: VideoDownloadService { fatalError("VideoDownloadService not injected") }
}
private struct BrowseViewModelKey: EnvironmentKey {
    static var defaultValue: BrowseViewModel { fatalError("BrowseViewModel not injected") }
}
private struct SearchViewModelKey: EnvironmentKey {
    static var defaultValue: SearchViewModel { fatalError("SearchViewModel not injected") }
}
private struct DownloadStoreKey: EnvironmentKey {
    static var defaultValue: DownloadStore { fatalError("DownloadStore not injected") }
}

// MARK: - EnvironmentValues accessors

public extension EnvironmentValues {
    var settingsStore: SettingsStore {
        get { self[SettingsStoreKey.self] }
        set { self[SettingsStoreKey.self] = newValue }
    }
    var authService: AuthService {
        get { self[AuthServiceKey.self] }
        set { self[AuthServiceKey.self] = newValue }
    }
    var playerRouter: PlayerRouter {
        get { self[PlayerRouterKey.self] }
        set { self[PlayerRouterKey.self] = newValue }
    }
    var playerStateStore: PlayerStateStore {
        get { self[PlayerStateStoreKey.self] }
        set { self[PlayerStateStoreKey.self] = newValue }
    }
    var tosPlayerStateStore: TOSPlayerStateStore {
        get { self[TOSPlayerStateStoreKey.self] }
        set { self[TOSPlayerStateStoreKey.self] = newValue }
    }
    var videoDownloadService: VideoDownloadService {
        get { self[VideoDownloadServiceKey.self] }
        set { self[VideoDownloadServiceKey.self] = newValue }
    }
    var browseViewModel: BrowseViewModel {
        get { self[BrowseViewModelKey.self] }
        set { self[BrowseViewModelKey.self] = newValue }
    }
    var searchViewModel: SearchViewModel {
        get { self[SearchViewModelKey.self] }
        set { self[SearchViewModelKey.self] = newValue }
    }
    var downloadStore: DownloadStore {
        get { self[DownloadStoreKey.self] }
        set { self[DownloadStoreKey.self] = newValue }
    }
}

// MARK: - Injection helpers (overloaded by store type)

public extension View {
    func provide(_ value: SettingsStore) -> some View { environment(\.settingsStore, value) }
    func provide(_ value: AuthService) -> some View { environment(\.authService, value) }
    func provide(_ value: PlayerRouter) -> some View { environment(\.playerRouter, value) }
    func provide(_ value: PlayerStateStore) -> some View { environment(\.playerStateStore, value) }
    func provide(_ value: TOSPlayerStateStore) -> some View { environment(\.tosPlayerStateStore, value) }
    func provide(_ value: VideoDownloadService) -> some View { environment(\.videoDownloadService, value) }
    func provide(_ value: BrowseViewModel) -> some View { environment(\.browseViewModel, value) }
    func provide(_ value: SearchViewModel) -> some View { environment(\.searchViewModel, value) }
    func provide(_ value: DownloadStore) -> some View { environment(\.downloadStore, value) }
}
