import Foundation
import ObservationPolyfillCore

/// This protocol can be adopted by classes responsible for handling part of the stateful hierarchy. It makes
/// it easy to automatically update the view when observable models change.
///
/// The most important rule: Every computation of a `body` property MUST be performed inside a call to
/// ``observe(with:_:)``. For example:
///
///     let body = self.observe(in: backend) { view.body }
///     // Use `body`
///
/// Then, ``viewModelDidChange(backend:)`` will automatically be called the next time a view
/// model conforming to `Observable` and used inside the `body` computation changes.
///
/// - Important: `self` MUST only be used to observe a single view because
/// ``viewModelDidChange(backend:)`` will only be called for the most recent call to
/// ``observe(with:_:)`` in order to prevent duplicate view updates.
@MainActor
protocol ModelObserver: AnyObject, Sendable {
    /// Used by the ``ModelObserver`` protocol to prevent duplicate view updates.
    var currentViewModelObservationID: UUID? { get set }

    /// This method is called at most once after a call to `observe()` if an object conforming to
    /// `Observable` used in the `computation` closure of the last call to ``observe(with:_:)``
    /// has changed.
    ///
    /// When this method has been called, it will not be called again until the next call to
    /// ``observe(with:_:)``.
    ///
    /// - Parameter backend: The backend passed to the last call to ``observe(with:_:)``.
    func viewModelDidChange<Backend: BaseAppBackend>(backend: Backend)

    /// How deep the observer is in the view graph. Scenes and the app are
    /// above every view (-1). See ``ModelUpdateQueue``.
    var observationDepth: Int { get }
}

/// Runs the updates caused by a model change together, outermost observer
/// first.
///
/// A node observes everything read while computing its layout, including
/// what its descendants read (nested observation tracking merges into the
/// enclosing scope). So one change notifies a view *and every ancestor*,
/// and the notifications arrive innermost first: each ancestor then redid
/// the layout its descendant had just done, re-laying out the window once
/// per level. Updating the outermost first re-renders the descendants,
/// which renews their observations, so their own pending updates are
/// skipped (their observation IDs no longer match).
@MainActor
enum ModelUpdateQueue {
    private static var pending: [(depth: Int, order: Int, label: String, update: () -> Void)] = []
    private static var isScheduled = false

    /// The depth given to view graph nodes created now: a node's children
    /// are created while it sets this to its own depth plus one.
    static var depthForNewNodes = 0

    static func enqueue<Backend: BaseAppBackend>(
        depth: Int,
        backend: Backend,
        label: @autoclosure () -> String = "",
        _ update: @escaping () -> Void
    ) {
        pending.append((depth, pending.count, UpdateStats.isEnabled ? label() : "", update))
        guard !isScheduled else { return }
        isScheduled = true
        // Runs after the other updates queued by the same change.
        backend.runInMainThread { flush() }
    }

    private static func flush() {
        isScheduled = false
        let batch = pending.sorted { ($0.depth, $0.order) < ($1.depth, $1.order) }
        pending = []
        UpdateStats.measure("model update (\(batch.count) queued)") {
            for item in batch {
                guard UpdateStats.isEnabled else { item.update(); continue }
                let before = UpdateStats.laidOut
                item.update()
                if UpdateStats.laidOut != before {
                    UpdateStats.note("  depth \(item.depth): \(UpdateStats.laidOut - before) laid out from \(item.label)")
                }
            }
        }
    }
}

extension ModelObserver {
    /// Performs a computation and tracks accesses to properties of objects conforming to
    /// `Observable` inside the computation. The next time one of those properties changes,
    /// ``viewModelDidChange(backend:)`` will be called.
    ///
    /// If this method is called multiple times, only the last call will be tracked. The reason is that view
    /// updates may be caused by other triggers. If all of those would be tracked, view updates would
    /// multiply.
    ///
    /// - Parameters:
    ///   - backend: The backend used to schedule calls to
    ///     ``viewModelDidChange(backend:)`` on the main thread. A strong reference will be
    ///     held until that call has been made.
    ///   - computation: The computation to be tracked. Usually, accesses to a view's `body`
    ///     property will be encapsulated in this closure.
    /// - Returns: The result of the computation.
    func observe<Backend: BaseAppBackend, Result>(
        with backend: Backend,
        _ computation: () -> Result
    ) -> Result {
        let observationTrackingID = UUID()
        self.currentViewModelObservationID = observationTrackingID
        // Track only this observer's own reads, not merged into whatever
        // encloses it (see ObservationScope).
        let enclosing = ObservationScope.detach()
        defer { ObservationScope.restore(enclosing) }
        return ObservationPolyfillCore.withObservationTracking {
            computation()
        } onChange: { [backend, weak self] in
            backend.runInMainThread {
                guard let self else { return }
                ModelUpdateQueue.enqueue(
                    depth: self.observationDepth,
                    backend: backend,
                    label: String(describing: type(of: self)).prefix(160).description
                ) {
                    [weak self] in
                    guard
                        self?.currentViewModelObservationID == observationTrackingID
                    else { return }
                    self?.viewModelDidChange(backend: backend)
                }
            }
        }
    }
}
