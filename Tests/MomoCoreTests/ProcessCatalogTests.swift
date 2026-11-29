import Testing
@testable import MomoCore

private let me: UInt32 = 501
private let mb: UInt64 = 1 << 20

private func proc(_ pid: Int32, parent: Int32, _ path: String, mbytes: UInt64?, uid: UInt32 = me,
                  title: String? = nil) -> ProcessSnapshot {
    ProcessSnapshot(pid: pid, parentPID: parent, uid: uid, path: path, title: title,
                    footprintBytes: mbytes.map { $0 * mb })
}

struct ProcessCatalogTests {
    let catalog = ProcessCatalog(protected: ProtectedProcessList(ownUID: me, ownPID: 999))

    let snapshots = [
        proc(1, parent: 0, "/sbin/launchd", mbytes: nil, uid: 0),
        proc(10, parent: 1, "/Applications/Arc.app/Contents/MacOS/Arc", mbytes: 500),
        proc(11, parent: 10, "/Applications/Arc.app/Contents/Frameworks/ArcCore.framework/Helpers/Browser Helper.app/Contents/MacOS/Browser Helper", mbytes: 400),
        proc(12, parent: 10, "/Applications/Arc.app/Contents/Frameworks/ArcCore.framework/Helpers/Browser Helper.app/Contents/MacOS/Browser Helper", mbytes: 300),
        proc(20, parent: 1, "/Applications/Ghostty.app/Contents/MacOS/ghostty", mbytes: 300),
        proc(21, parent: 20, "/usr/bin/login", mbytes: nil, uid: 0),
        proc(22, parent: 21, "/bin/zsh", mbytes: 5),
        proc(23, parent: 22, "/opt/homebrew/bin/node", mbytes: 5000, title: "next-server (v16.4.1)"),
        proc(30, parent: 1, "/System/Library/CoreServices/Spotlight.app/Contents/MacOS/Spotlight", mbytes: 800),
        proc(40, parent: 1, "/usr/libexec/WindowServer", mbytes: nil, uid: 88),
        proc(999, parent: 1, "/Users/me/Developer/momo/build/Momo.app/Contents/MacOS/Momo", mbytes: 10),
    ]

    @Test func helpersJoinTheirApp() {
        let arc = catalog.catalog(snapshots, usedBytes: 0).rows.first { $0.name == "Arc" }
        #expect(arc?.footprintBytes == 1200 * mb)
        #expect(arc?.helperCount == 2)
    }

    @Test func devServerIsItsOwnRowInsideItsTerminal() {
        let result = catalog.catalog(snapshots, usedBytes: 0)
        #expect(result.rows.first?.name == "next-server (v16.4.1)")
        #expect(result.rows.first?.viaApp == "Ghostty")
        // ghostty closes the dev server and the shell along with it.
        #expect(result.rows.first { $0.name == "Ghostty" }?.closesProcesses == 2)
    }

    @Test func systemProcessesAndMomoItselfAreProtected() {
        let rows = catalog.catalog(snapshots, usedBytes: 0).rows
        #expect(rows.first { $0.name == "Spotlight" }?.isProtected == true)
        #expect(rows.first { $0.name == "Momo" }?.isProtected == true)
        #expect(rows.first { $0.name == "Arc" }?.isProtected == false)
    }

    @Test func processWithNoAppAboveNamesWhatStartedIt() {
        let daemon = proc(60, parent: 1, "/opt/homebrew/bin/multica", mbytes: 50)
        let agent = proc(61, parent: 60, "/Users/me/.local/share/claude/versions/2.1.331", mbytes: 400)
        let rows = catalog.catalog([daemon, agent], usedBytes: 0).rows
        #expect(rows.first { $0.name == "claude" }?.viaApp == "multica")
    }

    @Test func versionNamedBinaryTakesItsToolName() {
        let p = proc(50, parent: 1, "/Users/me/.local/share/claude/versions/2.1.331", mbytes: 100,
                     title: "/Users/me/.local/share/claude/versions/2.1.331")
        #expect(ProcessCatalog.looseName(p) == "claude")
    }

    @Test func unreadableMemoryIsReportedAsSystemAndOther() {
        // Readable total: 500 + 400 + 300 + 300 + 5 + 5000 + 800 + 10 = 7315 MB.
        let result = catalog.catalog(snapshots, usedBytes: 9000 * mb)
        #expect(result.systemOtherBytes == 1685 * mb)
    }
}
