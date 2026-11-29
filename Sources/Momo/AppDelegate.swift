import AppKit
import MomoCore

/// Builds the object graph once and keeps it alive: readings flow sampler -> mood machine -> menu bar and alert.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: StatusItemController?
    private var sampler: MemorySampler?
    private var notifier: PressureNotifier?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let model = PopoverModel()
        let processSource = SystemProcessSource()
        let catalog = ProcessCatalog(protected: ProtectedProcessList(ownUID: getuid(), ownPID: getpid()))
        let processList = ProcessListController(
            source: processSource, catalog: catalog, terminator: ProcessTerminator(), model: model,
            usedBytes: { model.reading?.usedBytes ?? 0 }
        )
        let controller = StatusItemController(model: model, processList: processList, composer: CatComposer(),
                                              renderer: PixelImageRenderer(palette: CatPalette()))

        let loginItem = LoginItem()
        model.opensAtLogin = loginItem.isEnabled
        model.setOpensAtLogin = { enabled in
            loginItem.set(enabled)
            model.opensAtLogin = loginItem.isEnabled
        }
        model.quitMomo = { NSApp.terminate(nil) }

        let notifier = PressureNotifier(source: processSource, catalog: catalog)
        notifier.onOpen = { controller.openPopover() }
        notifier.requestPermission()

        let machine = MoodMachine()
        let sampler = MemorySampler(source: SystemMemoryReader())
        sampler.onReading = { reading in
            let mood = machine.feed(reading)
            controller.show(reading: reading, mood: mood)
            notifier.moodChanged(to: mood, usedBytes: reading.usedBytes)
        }

        controller.start()
        sampler.start()
        statusItem = controller
        self.sampler = sampler
        self.notifier = notifier
    }
}
