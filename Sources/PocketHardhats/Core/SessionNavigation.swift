import AppKit
import CryptoKit

/// A snapshot of the user's click. No data from a later refresh belongs to this request.
struct SessionLink {
    let url: URL
    let tokens: [String]

    static func destination(for session: CrewSession) -> URL? {
        guard let root = session.workers.first, root.id == session.id,
              !root.isSubagent,
              let uuid = UUID(uuidString: root.id),
              uuid.uuidString.lowercased() == root.id.lowercased() else { return nil }
        return URL(string: "codex://threads/\(root.id)")
    }

    init?(session: CrewSession, clicked: String) {
        guard let url = Self.destination(for: session),
              let root = session.workers.first,
              session.workers.allSatisfy({ $0.projectKey == root.projectKey }),
              session.workers.contains(where: { $0.id == clicked }) else { return nil }
        self.url = url
        // A child row is a shortcut only. It cannot acknowledge its supervisor.
        if clicked == root.id, root.ready, let token = root.readyToken {
            tokens = [token]
        } else {
            tokens = []
        }
    }
}

enum CodexLauncher {
    @MainActor
    static func open(_ url: URL) async -> Bool {
        let workspace = NSWorkspace.shared
        let bundleID = "com.openai.codex"
        // Send thread identifiers only to a registered Codex client, even if
        // another app has become the system default for this URL scheme.
        let handlers = workspace.urlsForApplications(toOpen: url).filter {
            Bundle(url: $0)?.bundleIdentifier == bundleID
        }
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
        let current = running.compactMap(\.bundleURL).first { handlers.contains($0) }
        guard let app = current ?? handlers.first else { return false }
        do {
            let client = try await workspace.open([url], withApplicationAt: app,
                                                  configuration: NSWorkspace.OpenConfiguration())
            return client.bundleIdentifier == bundleID
        } catch {
            return false
        }
    }
}

/// Local acknowledgements never write Codex read receipts or retain raw identifiers.
struct ReadyReceipts {
    static let key = "PocketHardhats.viewedTurns.v1"
    private var ordered: [String]
    private var tokens: Set<String>

    static func token(thread: String, turn: String) -> String {
        Data(SHA256.hash(data: Data((thread + "\0" + turn).utf8))).base64EncodedString()
    }

    init(defaults: UserDefaults?) {
        ordered = Array((defaults?.stringArray(forKey: Self.key) ?? []).suffix(512))
        tokens = Set(ordered)
    }

    mutating func acknowledge(_ viewed: [String], defaults: UserDefaults?) {
        guard !viewed.isEmpty else { return }
        for token in viewed where tokens.insert(token).inserted { ordered.append(token) }
        if ordered.count > 512 {
            ordered.removeFirst(ordered.count - 512)
            tokens = Set(ordered)
        }
        defaults?.set(ordered, forKey: Self.key)
    }

    func applying(to source: Snapshot) -> Snapshot {
        guard !tokens.isEmpty else { return source }
        var result = source
        for index in result.workers.indices {
            if let token = result.workers[index].readyToken, tokens.contains(token) {
                result.workers[index].isReady = false
            }
        }
        return result
    }
}
