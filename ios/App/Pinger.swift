import Foundation
import Network

/// TCP-connect latency probe (mirrors the Android TCP ping). WireGuard is UDP/local, so
/// callers skip it. The lock prevents a connection callback and the timeout callback
/// from resuming the same checked continuation twice.
enum Pinger {
    static func tcp(host rawHost: String, port: Int, timeout: TimeInterval = 3) async -> Int {
        let host = rawHost.split(separator: "/").first.map(String.init) ?? rawHost
        guard !host.isEmpty, let nwPort = NWEndpoint.Port(rawValue: UInt16(port)) else { return -1 }

        return await withCheckedContinuation { cont in
            let conn = NWConnection(host: NWEndpoint.Host(host), port: nwPort, using: .tcp)
            let start = Date()
            let finishLock = NSLock()
            var finished = false

            func finish(_ ms: Int) {
                finishLock.lock()
                let shouldFinish = !finished
                if shouldFinish { finished = true }
                finishLock.unlock()

                guard shouldFinish else { return }
                conn.cancel()
                cont.resume(returning: ms)
            }

            conn.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    finish(Int(Date().timeIntervalSince(start) * 1000))
                case .failed, .cancelled:
                    finish(-1)
                default:
                    break
                }
            }

            conn.start(queue: .global(qos: .utility))
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + timeout) {
                finish(-1)
            }
        }
    }
}
