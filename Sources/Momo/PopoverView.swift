import SwiftUI
import MomoCore

/// What a row's buttons do. Set by `ProcessListController`.
struct RowActions {
    var quit: (ProcessGroup) -> Void = { _ in }
    var forceQuit: (ProcessGroup) -> Void = { _ in }
    var confirmForce: (ProcessGroup) -> Void = { _ in }
    var cancelForce: (ProcessGroup) -> Void = { _ in }
}

/// What the popover shows. Owned by the controllers; the view only reads it.
@MainActor
@Observable
final class PopoverModel {
    var mood: Mood = .happy
    var scene: NSImage?
    var reading: MemoryReading?
    var debugOverride: Mood?
    var rows: [ProcessGroup] = []
    var systemOtherBytes: UInt64 = 0
    var phases: [String: RowPhase] = [:]
    var freedBytes: UInt64 = 0
    var opensAtLogin = false
    @ObservationIgnored var actions = RowActions()
    @ObservationIgnored var setOpensAtLogin: (Bool) -> Void = { _ in }
    @ObservationIgnored var quitMomo: () -> Void = {}
}

extension Mood {
    /// Matches the monitor in the scene: teal when calm, amber when tight, red when angry.
    var tint: Color {
        switch self {
        case .happy: Color(red: 0x1F / 255, green: 0xB5 / 255, blue: 0xA3 / 255)
        case .sigh: Color(red: 0xF0 / 255, green: 0xA0 / 255, blue: 0x20 / 255)
        case .angry: Color(red: 0xE2 / 255, green: 0x46 / 255, blue: 0x3A / 255)
        }
    }
}

enum ByteText {
    static func gb(_ bytes: UInt64) -> String {
        String(format: "%.1f GB", Double(bytes) / Double(1 << 30))
    }

    /// Under 1 GB reads better in MB.
    static func size(_ bytes: UInt64) -> String {
        bytes >= 1 << 30 ? gb(bytes) : "\(bytes >> 20) MB"
    }
}

/// The popover's content. macOS 26 popovers are already Liquid Glass, so the content adds no material of its own.
struct PopoverView: View {
    let model: PopoverModel

    var body: some View {
        VStack(spacing: 14) {
            if let scene = model.scene {
                Image(nsImage: scene)
                    .interpolation(.none)
                    .accessibilityLabel("Momo the cat at a desk")
            }
            Text(model.mood.statusLine)
                .font(.title3.weight(.semibold))
            if let reading = model.reading {
                MemoryMeter(reading: reading, tint: model.mood.tint)
            }
            if model.freedBytes > 0 {
                Label("Freed \(ByteText.gb(model.freedBytes))", systemImage: "checkmark.circle.fill")
                    .font(.callout.weight(.medium))
                    .foregroundStyle(Mood.happy.tint)
            }
            // The list scrolls inside a fixed height, so the popover always fits under the menu bar.
            ScrollView {
                ProcessList(model: model)
            }
            .scrollIndicators(.automatic)
            .frame(height: Self.listHeight(rows: model.rows.count + (model.systemOtherBytes > 0 ? 1 : 0)))
            if let override = model.debugOverride {
                Text("Debug mood: \(override.rawValue). Option-click the cat to change.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Divider()
            HStack {
                Toggle("Open at login", isOn: Binding(get: { model.opensAtLogin },
                                                       set: { model.setOpensAtLogin($0) }))
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .font(.caption)
                Spacer()
                Button("Quit Momo") { model.quitMomo() }
                    .buttonStyle(.plain)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(20)
        .frame(width: 360)
    }

    /// About 5 rows show at once; more scroll.
    private static let rowHeight: CGFloat = 44
    private static func listHeight(rows: Int) -> CGFloat {
        min(CGFloat(max(rows, 1)) * rowHeight, rowHeight * 5.5)
    }
}

/// "6.2 of 16 GB used" with a bar, and swap underneath.
struct MemoryMeter: View {
    let reading: MemoryReading
    let tint: Color

    /// The bar fills with what macOS counts as taken: 100% minus its free percent, the number the mood uses.
    /// "Used" GB would mislead: it includes cache macOS can drop in a moment.
    private var fraction: Double {
        min(1, max(0, Double(100 - reading.freePercent) / 100))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text("Memory").font(.callout.weight(.medium))
                Spacer()
                Text("\(reading.freePercent)% free")
                    .font(.callout)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            // A drawn bar: macOS ignores the tint on a linear ProgressView and paints it grey.
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(.quaternary)
                    Capsule().fill(tint).frame(width: proxy.size.width * fraction)
                }
            }
            .frame(height: 6)
            .animation(.easeOut(duration: 0.4), value: fraction)
            .accessibilityElement()
            .accessibilityLabel("Memory")
            .accessibilityValue("\(reading.freePercent) percent free")
            Text("Swap \(ByteText.gb(reading.swapUsedBytes))")
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
    }
}

struct ProcessList: View {
    let model: PopoverModel

    var body: some View {
        VStack(spacing: 2) {
            ForEach(model.rows) { row in
                ProcessRow(row: row, phase: model.phases[row.id] ?? .idle, actions: model.actions)
            }
            if model.systemOtherBytes > 0 {
                SystemRow(bytes: model.systemOtherBytes)
            }
        }
        .animation(.easeOut(duration: 0.25), value: model.rows.map(\.id))
    }
}

struct ProcessRow: View {
    let row: ProcessGroup
    let phase: RowPhase
    let actions: RowActions

    private var subtitle: String? {
        if row.closesProcesses > 0 { return "Closes \(row.closesProcesses) more with it" }
        if let via = row.viaApp { return "via \(via)" }
        if row.helperCount > 0 { return "\(row.helperCount) helpers" }
        return nil
    }

    var body: some View {
        HStack(spacing: 10) {
            AppIcon(row: row)
            VStack(alignment: .leading, spacing: 1) {
                Text(row.name).font(.callout).lineLimit(1)
                if let subtitle {
                    Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            trailing
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 8)
        .transition(.opacity.combined(with: .move(edge: .trailing)))
    }

    @ViewBuilder private var trailing: some View {
        switch phase {
        case .idle:
            Text(ByteText.size(row.footprintBytes)).font(.callout).monospacedDigit().foregroundStyle(.secondary)
            if row.isProtected {
                Image(systemName: "lock.fill")
                    .foregroundStyle(.tertiary)
                    .frame(width: 22)
                    .help("macOS needs this one")
                    .accessibilityLabel("Protected")
            } else {
                Button { actions.quit(row) } label: {
                    Image(systemName: "xmark.circle.fill").font(.system(size: 16)).foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .frame(width: 22)
                .accessibilityLabel("Quit \(row.name)")
            }
        case .quitting:
            ProgressView().controlSize(.small)
            Text("Quitting…").font(.caption).foregroundStyle(.secondary)
        case .stubborn:
            Text("Still open").font(.caption).foregroundStyle(.secondary)
            Button("Force quit") { actions.forceQuit(row) }
                .controlSize(.small)
        case .confirmingForce:
            Button("Cancel") { actions.cancelForce(row) }
                .controlSize(.small)
            Button("Force quit", role: .destructive) { actions.confirmForce(row) }
                .controlSize(.small)
                .help("Unsaved work in \(row.name) is lost")
        }
    }
}

/// The app's own icon, or a terminal symbol for a loose process.
struct AppIcon: View {
    let row: ProcessGroup

    var body: some View {
        Group {
            if let bundle = row.bundlePath {
                Image(nsImage: NSWorkspace.shared.icon(forFile: bundle))
                    .resizable()
            } else {
                Image(systemName: "terminal")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 26, height: 26)
                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            }
        }
        .frame(width: 26, height: 26)
        .accessibilityHidden(true)
    }
}

struct SystemRow: View {
    let bytes: UInt64

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "gearshape.2")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 26, height: 26)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text("System and other").font(.callout)
                Text("Kept by macOS").font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Text("about \(ByteText.size(bytes))").font(.callout).monospacedDigit().foregroundStyle(.secondary)
            Image(systemName: "lock.fill").foregroundStyle(.tertiary).frame(width: 22).accessibilityLabel("Protected")
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 8)
    }
}
