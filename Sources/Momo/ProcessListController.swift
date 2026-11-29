import AppKit
import MomoCore

/// Where one row is in the quit flow.
enum RowPhase: Equatable {
    case idle
    case quitting(since: Date)
    /// Still running after `stubbornAfter`; the row offers Force quit.
    case stubborn
    case confirmingForce
}

/// Scans processes every 2 s while the popover is open and runs the quit flow for each row.
@MainActor
final class ProcessListController {
    private let source: any ProcessSource
    private let catalog: ProcessCatalog
    private let terminator: ProcessTerminator
    private let model: PopoverModel
    private let usedBytes: () -> UInt64
    private let stubbornAfter: TimeInterval = 8

    private var timer: Timer?
    /// What each quit row weighed when the cross was pressed, to report "Freed X GB" once it is gone.
    private var pendingFree: [String: UInt64] = [:]

    init(source: any ProcessSource, catalog: ProcessCatalog, terminator: ProcessTerminator, model: PopoverModel,
         usedBytes: @escaping () -> UInt64) {
        self.source = source
        self.catalog = catalog
        self.terminator = terminator
        self.model = model
        self.usedBytes = usedBytes
        model.actions = RowActions(
            quit: { [weak self] row in self?.quit(row) },
            forceQuit: { [weak self] row in self?.askForce(row) },
            confirmForce: { [weak self] row in self?.confirmForce(row) },
            cancelForce: { [weak self] row in self?.model.phases[row.id] = .stubborn }
        )
    }

    func start() {
        model.freedBytes = 0
        scan()
        guard timer == nil else { return }
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.scan() }
        }
        timer.tolerance = 0.5
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func scan() {
        let result = catalog.catalog(source.snapshot(), usedBytes: usedBytes())
        let present = Set(result.rows.map(\.id))

        // A row that was quitting and is gone has freed its memory.
        for (id, bytes) in pendingFree where !present.contains(id) {
            model.freedBytes += bytes
            pendingFree[id] = nil
            model.phases[id] = nil
        }
        // Quitting for too long: offer Force quit.
        for (id, phase) in model.phases {
            if case .quitting(let since) = phase, Date().timeIntervalSince(since) >= stubbornAfter, present.contains(id) {
                model.phases[id] = .stubborn
            }
        }
        model.rows = result.rows
        model.systemOtherBytes = result.systemOtherBytes
    }

    private func quit(_ row: ProcessGroup) {
        guard terminator.quit(row) else { return }
        pendingFree[row.id] = row.footprintBytes
        model.phases[row.id] = .quitting(since: Date())
    }

    private func askForce(_ row: ProcessGroup) {
        model.phases[row.id] = .confirmingForce
    }

    private func confirmForce(_ row: ProcessGroup) {
        terminator.forceQuit(row)
        model.phases[row.id] = .quitting(since: Date())
    }
}
