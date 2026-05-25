//
//  OfflineQueue.swift
//  Lingoria — code sample
//
//  Tracks pending network writes that couldn't be delivered (offline,
//  Supabase down, transient 5xx) and retries them when connectivity comes
//  back. Intentionally tiny — only used for the kinds of operations where
//  last-write-wins makes sense: profile upserts, progress pushes.
//
//  Storage is a single UserDefaults key with a `[Kind: Date]` map. The
//  payload is rebuilt from current AppState when the retry fires, so we
//  never sit on stale JSON. This makes the queue effectively a "dirty flag
//  per kind" rather than a persisted operation log.
//

import Foundation
import Network

@MainActor
enum OfflineQueue {
    enum Kind: String, CaseIterable, Codable {
        case progressPush
        case profileUpsert
    }

    private static let key = "lingoria.offlineQueue.v1"

    /// Marks the given kind as needing retry. Idempotent.
    static func mark(_ kind: Kind) {
        var pending = load()
        pending[kind.rawValue] = Date()
        save(pending)
    }

    /// Clears the dirty flag for a kind (call after a successful push).
    static func clear(_ kind: Kind) {
        var pending = load()
        pending.removeValue(forKey: kind.rawValue)
        save(pending)
    }

    /// Returns the kinds that currently need to be retried.
    static func pending() -> Set<Kind> {
        Set(load().keys.compactMap { Kind(rawValue: $0) })
    }

    private static func load() -> [String: Date] {
        guard let data = UserDefaults.standard.data(forKey: key) else { return [:] }
        return (try? JSONDecoder().decode([String: Date].self, from: data)) ?? [:]
    }

    private static func save(_ pending: [String: Date]) {
        if pending.isEmpty {
            UserDefaults.standard.removeObject(forKey: key)
            return
        }
        guard let data = try? JSONEncoder().encode(pending) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}

/// Continuous reachability monitor. Hands "we just came back online" events
/// to the listener so the caller can drain `OfflineQueue.pending()`.
@MainActor
final class ReachabilityWatcher {
    static let shared = ReachabilityWatcher()
    private var monitor: NWPathMonitor?
    private var queue = DispatchQueue(label: "lingoria.reachability")
    private var lastStatus: NWPath.Status = .requiresConnection
    private var onlineHandler: (@MainActor () -> Void)?

    private init() {}

    func start(onOnline: @MainActor @escaping () -> Void) {
        // Always adopt the latest handler — a second `start` call must not
        // silently drop the new closure.
        onlineHandler = onOnline
        if monitor != nil { return }
        let m = NWPathMonitor()
        monitor = m
        m.pathUpdateHandler = { [weak self] path in
            Task { @MainActor in
                guard let self else { return }
                let was = self.lastStatus
                self.lastStatus = path.status
                if was != .satisfied && path.status == .satisfied {
                    self.onlineHandler?()
                }
            }
        }
        m.start(queue: queue)
    }

    /// Stops monitoring and releases the handler. A subsequent `start` call
    /// spins up a fresh `NWPathMonitor`.
    func stop() {
        monitor?.cancel()
        monitor = nil
        onlineHandler = nil
    }
}
