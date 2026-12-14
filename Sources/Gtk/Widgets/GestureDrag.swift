import CGtk

/// Recognizes drags: the pointer pressed and moved. Written by hand (the
/// generated bindings don't include it yet), in the generated classes' style.
///
/// `drag-begin` reports where the drag started; `drag-update` and
/// `drag-end` report how far the pointer has moved from there.
open class GestureDrag: GestureSingle {
    public convenience init() {
        self.init(gtk_gesture_drag_new())
    }

    open override func registerSignals() {
        super.registerSignals()

        let begin: @convention(c) (UnsafeMutableRawPointer, Double, Double, UnsafeMutableRawPointer) -> Void = { _, x, y, data in
            SignalBox2<Double, Double>.run(data, x, y)
        }
        addSignal(name: "drag-begin", handler: gCallback(begin)) { [weak self] (x: Double, y: Double) in
            guard let self else { return }
            self.dragBegin?(self, x, y)
        }

        let update: @convention(c) (UnsafeMutableRawPointer, Double, Double, UnsafeMutableRawPointer) -> Void = { _, x, y, data in
            SignalBox2<Double, Double>.run(data, x, y)
        }
        addSignal(name: "drag-update", handler: gCallback(update)) { [weak self] (x: Double, y: Double) in
            guard let self else { return }
            self.dragUpdate?(self, x, y)
        }

        let end: @convention(c) (UnsafeMutableRawPointer, Double, Double, UnsafeMutableRawPointer) -> Void = { _, x, y, data in
            SignalBox2<Double, Double>.run(data, x, y)
        }
        addSignal(name: "drag-end", handler: gCallback(end)) { [weak self] (x: Double, y: Double) in
            guard let self else { return }
            self.dragEnd?(self, x, y)
        }
    }

    /// The drag started at (x, y), in the widget's coordinates.
    public var dragBegin: ((GestureDrag, Double, Double) -> Void)?
    /// The pointer has moved (x, y) from where the drag started.
    public var dragUpdate: ((GestureDrag, Double, Double) -> Void)?
    /// The drag ended (x, y) from where it started.
    public var dragEnd: ((GestureDrag, Double, Double) -> Void)?
}
