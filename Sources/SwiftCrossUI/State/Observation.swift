// Our fork of the observation polyfill, on every platform: it runs its own
// observation (not the standard library's), which SwiftCrossUI keeps per
// view (see ObservationScope). Observe models with
// `@ObservationPolyfill.Observable`.
@_exported import ObservationPolyfill
