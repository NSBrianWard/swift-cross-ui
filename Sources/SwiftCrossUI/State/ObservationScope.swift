import Foundation
@_spi(SwiftCrossUI) import ObservationPolyfillCore

#if canImport(Darwin)
    import Darwin
#elseif canImport(Glibc)
    import Glibc
#elseif os(Windows)
    import WinSDK
#endif

/// Lets a view graph node track only what *it* reads.
///
/// Observation keeps the access list being recorded in a thread-local slot,
/// and when a nested `withObservationTracking` ends, it merges what it
/// recorded into the enclosing one. A node lays out its children inside its
/// own tracking, so every node ended up observing everything its
/// descendants read, and any change laid the window out again from the top.
/// Clearing the slot while a node tracks (and putting it back afterwards)
/// keeps each node's reads to itself: a change then updates only the nodes
/// that read it, which lay themselves out again (and their ancestors only if
/// their size changed).
///
/// The slot isn't public API. It's found and checked once; where it can't be
/// (an unknown runtime), nodes keep the merged behaviour.
@MainActor
enum ObservationScope {
    /// How the slot is reached, if it is.
    private enum Access {
        #if canImport(Darwin)
            /// Darwin keeps it in a reserved pthread key
            /// (`__PTK_FRAMEWORK_SWIFT_KEY6`).
            case pthreadKey(pthread_key_t)
        #endif
        /// Our fork of the observation polyfill, where it runs on its own
        /// (Windows, Linux): its slot is ours.
        case polyfill
        /// The runtime's own accessors, where they're exported.
        case functions(
            get: @convention(c) () -> UnsafeMutableRawPointer?,
            set: @convention(c) (UnsafeMutableRawPointer?) -> Void
        )
    }

    private static let access: Access? = {
        let found = findAccess()
        let mode: String
        switch found {
            case nil: mode = "merged into ancestors (no thread-local slot found)"
            #if canImport(Darwin)
                case .pthreadKey: mode = "per view (pthread key)"
            #endif
            case .polyfill: mode = "per view (observation polyfill)"
            case .functions: mode = "per view (runtime functions)"
        }
        FileHandle.standardError.write(Data("SwiftCrossUI: observation tracked \(mode)\n".utf8))
        return found
    }()

    /// Whether nodes track only their own reads (for logging and tests).
    static var isIsolating: Bool { access != nil }

    /// Clears the slot, returning what was in it for ``restore(_:)``.
    static func detach() -> UnsafeMutableRawPointer? {
        guard let access else { return nil }
        let saved = get(access)
        if saved != nil { set(access, nil) }
        return saved
    }

    static func restore(_ saved: UnsafeMutableRawPointer?) {
        guard let access, saved != nil else { return }
        set(access, saved)
    }

    private static func get(_ access: Access) -> UnsafeMutableRawPointer? {
        switch access {
            #if canImport(Darwin)
                case .pthreadKey(let key): return pthread_getspecific(key)
            #endif
            case .polyfill:
                let saved = _ObservationPolyfillScope.detach()
                _ObservationPolyfillScope.restore(saved)
                return saved
            case .functions(let get, _): return get()
        }
    }

    private static func set(_ access: Access, _ value: UnsafeMutableRawPointer?) {
        switch access {
            #if canImport(Darwin)
                case .pthreadKey(let key): _ = pthread_setspecific(key, value)
            #endif
            case .polyfill:
                if value == nil {
                    _ = _ObservationPolyfillScope.detach()
                } else {
                    _ObservationPolyfillScope.restore(value)
                }
            case .functions(_, let set): set(value)
        }
    }

    private static func findAccess() -> Access? {
        if ProcessInfo.processInfo.environment["SCUI_MERGED_OBSERVATION"] != nil {
            return nil
        }
        var candidates: [Access] = []
        // Our fork of the polyfill runs its own observation on every
        // platform; the standard library's slot (a reserved pthread key on
        // Darwin, or exported accessors) is only for apps that observe with
        // the standard `@Observable`.
        if _ObservationPolyfillScope.isStandalone { candidates.append(.polyfill) }
        if let functions = exportedFunctions() { candidates.append(functions) }
        #if canImport(Darwin)
            candidates.append(.pthreadKey(106))
        #endif
        // The right slot is empty outside tracking, set inside it, and set
        // to something else inside a nested tracking.
        for candidate in candidates where get(candidate) == nil {
            var outer: UnsafeMutableRawPointer?
            var inner: UnsafeMutableRawPointer?
            ObservationPolyfillCore.withObservationTracking {
                outer = get(candidate)
                ObservationPolyfillCore.withObservationTracking {
                    inner = get(candidate)
                } onChange: {}
            } onChange: {}
            if outer != nil, inner != nil, outer != inner, get(candidate) == nil {
                return candidate
            }
        }
        return nil
    }

    /// `_swift_observation_tls_get`/`set`, if the runtime exports them.
    private static func exportedFunctions() -> Access? {
        typealias Get = @convention(c) () -> UnsafeMutableRawPointer?
        typealias Set = @convention(c) (UnsafeMutableRawPointer?) -> Void
        #if os(Windows)
            guard let module = GetModuleHandleA("swiftObservation.dll"),
                  let get = GetProcAddress(module, "_swift_observation_tls_get"),
                  let set = GetProcAddress(module, "_swift_observation_tls_set")
            else { return nil }
            return .functions(
                get: unsafeBitCast(get, to: Get.self),
                set: unsafeBitCast(set, to: Set.self)
            )
        #else
            let handle = dlopen(nil, RTLD_NOW)
            guard let get = dlsym(handle, "_swift_observation_tls_get"),
                  let set = dlsym(handle, "_swift_observation_tls_set")
            else { return nil }
            return .functions(
                get: unsafeBitCast(get, to: Get.self),
                set: unsafeBitCast(set, to: Set.self)
            )
        #endif
    }
}
