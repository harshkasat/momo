import Foundation
import MomoCore

/// Reads memory every few seconds, and at once whenever the kernel signals a pressure change (Observer).
/// Three sysctls per tick: cheap enough to run all the time.
@MainActor
final class MemorySampler {
    var onReading: (MemoryReading) -> Void = { _ in }

    private let source: any MemoryReadingSource
    private let interval: TimeInterval
    private var timer: Timer?
    private var pressureSource: (any DispatchSourceMemoryPressure)?

    init(source: any MemoryReadingSource, interval: TimeInterval = 5) {
        self.source = source
        self.interval = interval
    }

    func start() {
        sample()
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.sample() }
        }
        timer.tolerance = 1
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer

        let pressure = DispatchSource.makeMemoryPressureSource(eventMask: [.normal, .warning, .critical], queue: .main)
        pressure.setEventHandler { [weak self] in
            MainActor.assumeIsolated { self?.sample() }
        }
        pressure.resume()
        pressureSource = pressure
    }

    private func sample() {
        onReading(source.read())
    }
}
