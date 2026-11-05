// tvOS 16 diagnostics: capture uncaught exceptions / fatal signals and playback
// errors to Library/Caches/CrashLogs so sideloaded (TrollStore) builds can be
// debugged without a system crash report. Swift 6 concurrency safe (statics only).

import Foundation
import Darwin
import SwiftUI

public enum CrashTrapLogger {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var _currentContext: String = "App Launch"

    public static var currentContext: String {
        get {
            lock.lock()
            defer { lock.unlock() }
            return _currentContext
        }
        set {
            lock.lock()
            _currentContext = newValue
            lock.unlock()
        }
    }

    public static var logDirectoryURL: URL? {
        guard let cacheDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else {
            return nil
        }
        let dir = cacheDir.appendingPathComponent("CrashLogs", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    public static func install() {
        NSSetUncaughtExceptionHandler { exception in
            let symbols = exception.callStackSymbols.joined(separator: "\n")
            let report = """
            [UNCAUGHT EXCEPTION] \(ISO8601DateFormatter().string(from: Date()))
            Name: \(exception.name.rawValue)
            Reason: \(exception.reason ?? "nil")
            Context: \(CrashTrapLogger.currentContext)
            CallStack:
            \(symbols)
            """
            CrashTrapLogger.writeSync(report, prefix: "crash_exception")
        }

        let signals: [Int32] = [SIGABRT, SIGSEGV, SIGBUS, SIGILL, SIGTRAP, SIGFPE]
        for sig in signals {
            signal(sig) { signalNumber in
                let symbols = Thread.callStackSymbols.joined(separator: "\n")
                let report = """
                [FATAL SIGNAL \(signalNumber)] \(ISO8601DateFormatter().string(from: Date()))
                Context: \(CrashTrapLogger.currentContext)
                CallStack:
                \(symbols)
                """
                CrashTrapLogger.writeSync(report, prefix: "crash_sig\(signalNumber)")
                signal(signalNumber, SIG_DFL)
                raise(signalNumber)
            }
        }
    }

    public static func logPlaybackError(_ error: Error?, videoID: String, formatDescription: String) {
        let nsError = error as NSError?
        let report = """
        [PLAYBACK ERROR] \(ISO8601DateFormatter().string(from: Date()))
        VideoID: \(videoID)
        Format: \(formatDescription)
        Domain: \(nsError?.domain ?? "unknown") (Code: \(nsError?.code ?? -1))
        Description: \(error?.localizedDescription ?? "none")
        Underlying: \(String(describing: nsError?.userInfo[NSUnderlyingErrorKey]))
        """
        writeSync(report, prefix: "playback_err")
    }

    public static func listLogs() -> [URL] {
        guard let dir = logDirectoryURL,
              let files = try? FileManager.default.contentsOfDirectory(
                  at: dir,
                  includingPropertiesForKeys: [.creationDateKey],
                  options: [.skipsHiddenFiles]
              ) else {
            return []
        }
        return files.sorted { $0.lastPathComponent > $1.lastPathComponent }
    }

    public static func clearLogs() {
        for url in listLogs() {
            try? FileManager.default.removeItem(at: url)
        }
    }

    private static func writeSync(_ text: String, prefix: String) {
        guard let dir = logDirectoryURL else { return }
        let timestamp = Int(Date().timeIntervalSince1970)
        let fileURL = dir.appendingPathComponent("\(prefix)_\(timestamp).log")
        try? text.write(to: fileURL, atomically: true, encoding: .utf8)
    }
}

/// Simple on-device log viewer. Kept toolbar-free for tvOS compatibility.
public struct CrashLogViewerSheet: View {
    @State private var logs: [URL] = []
    @State private var selectedLogContent: String = "Select a log file."

    public init() {}

    public var body: some View {
        HStack(spacing: 24) {
            VStack(alignment: .leading, spacing: 12) {
                Text("tvOS 16 Crash & Player Logs")
                    .font(.headline)
                List(logs, id: \.self) { url in
                    Button(url.lastPathComponent) {
                        selectedLogContent = (try? String(contentsOf: url, encoding: .utf8)) ?? "Read failed"
                    }
                }
                Button("Delete All", role: .destructive) {
                    CrashTrapLogger.clearLogs()
                    logs = []
                    selectedLogContent = "Deleted."
                }
            }
            .frame(maxWidth: 480)

            ScrollView {
                Text(selectedLogContent)
                    .font(.system(.caption, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
        }
        .padding()
        .onAppear {
            logs = CrashTrapLogger.listLogs()
            if let first = logs.first {
                selectedLogContent = (try? String(contentsOf: first, encoding: .utf8)) ?? ""
            }
        }
    }
}
