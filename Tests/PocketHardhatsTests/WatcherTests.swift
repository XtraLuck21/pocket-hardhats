import Foundation
import XCTest
@testable import PocketHardhats

final class WatcherTests: XCTestCase {
    @MainActor
    func testWALLifecycleAndStopping() async throws {
        let home = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent(".build-qa/watch-\(UUID())")
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }

        var notifications = 0
        let watcher = ActivityWatcher(home: home) { notifications += 1 }
        watcher.start()
        defer { watcher.stop() }

        // Separate operations to detect a watcher stuck on an unlinked inode.
        func expectUpdate(_ event: String, _ operation: () throws -> Void) async throws {
            try await Task.sleep(for: .milliseconds(350))
            let before = notifications
            try operation()
            for _ in 0..<60 where notifications == before {
                try await Task.sleep(for: .milliseconds(40))
            }
            XCTAssertGreaterThan(notifications, before, event)
        }

        for key in ["state_5.sqlite-wal", "thread_history_1.sqlite-wal"] {
            let file = home.appendingPathComponent(key)
            try await expectUpdate("create \(key)") { try Data([0]).write(to: file) }
            try await expectUpdate("append \(key)") {
                let handle = try FileHandle(forWritingTo: file)
                defer { try? handle.close() }
                try handle.seekToEnd()
                try handle.write(contentsOf: Data([1]))
            }
            try await expectUpdate("unlink \(key)") { try FileManager.default.removeItem(at: file) }
            try await expectUpdate("recreate \(key)") { try Data([2]).write(to: file) }
        }
        watcher.stop()
        let stopped = notifications
        try Data([3, 4]).write(to: home.appendingPathComponent("thread_history_1.sqlite-wal"))
        try await Task.sleep(for: .milliseconds(900))
        XCTAssertEqual(notifications, stopped)
        watcher.start()
        try await expectUpdate("restart") {
            try Data([5, 6, 7]).write(to: home.appendingPathComponent("state_5.sqlite-wal"))
        }
    }
}
