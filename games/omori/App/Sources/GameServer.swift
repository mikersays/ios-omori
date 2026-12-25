import Foundation
import WebKit

/// Serves the page, the game's files, and the file bridge from one origin.
///
/// JavaScript sees two folders. `/game` is the read-only bundle, except for
/// `/game/save`, which is Documents/save. `/data` is Documents/data.
final class GameServer: NSObject, WKURLSchemeHandler {
    static let scheme = "omori"

    private let bundle = Bundle.main.bundleURL
    private lazy var web = bundle.appendingPathComponent("web")
    private lazy var game = bundle.appendingPathComponent("game/www")
    private let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    private let files = FileManager.default
    private let queue = DispatchQueue(label: "omori.files", qos: .userInitiated, attributes: .concurrent)
    private var active: Set<ObjectIdentifier> = []

    /// Real paths by lowercase path. The game was written for file systems that
    /// ignore case, but storage on a device does not.
    private lazy var index: [String: String] = {
        var result: [String: String] = [:]
        for case let path as String in files.enumerator(atPath: game.path) ?? .init() {
            result[Self.fold(path)] = path
        }
        return result
    }()

    private let logQueue = DispatchQueue(label: "omori.log")
    private lazy var logHandle: FileHandle? = {
        let url = documents.appendingPathComponent("log.txt")
        files.createFile(atPath: url.path, contents: nil)
        return try? FileHandle(forWritingTo: url)
    }()

    override init() {
        super.init()
        for name in ["save", "data"] {
            try? files.createDirectory(at: documents.appendingPathComponent(name), withIntermediateDirectories: true)
        }
        _ = index
    }

    func log(_ line: String) {
        logQueue.async { try? self.logHandle?.write(contentsOf: Data((line + "\n").utf8)) }
    }

    private static func fold(_ path: String) -> String {
        path.precomposedStringWithCanonicalMapping.lowercased()
    }

    // MARK: Requests

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        let url = task.request.url!
        if url.path.hasPrefix("/__bridge/") {
            // JavaScript is blocked on this call, so answer it at once.
            let (status, data) = bridge(url, body: task.request.httpBody ?? Data())
            send(task, status, data, ["Content-Type": "application/octet-stream"])
            return
        }
        let id = ObjectIdentifier(task)
        let range = task.request.value(forHTTPHeaderField: "Range")
        active.insert(id)
        queue.async {
            let (status, data, headers) = self.file(url.path, range: range)
            DispatchQueue.main.async {
                // WebKit raises an exception for a reply to a stopped task.
                guard self.active.remove(id) != nil else { return }
                self.send(task, status, data, headers)
            }
        }
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {
        active.remove(ObjectIdentifier(task))
    }

    private func send(_ task: WKURLSchemeTask, _ status: Int, _ data: Data, _ headers: [String: String]) {
        var fields = headers
        fields["Content-Length"] = "\(data.count)"
        fields["Cache-Control"] = "no-store"
        task.didReceive(HTTPURLResponse(url: task.request.url!, statusCode: status,
                                        httpVersion: "HTTP/1.1", headerFields: fields)!)
        task.didReceive(data)
        task.didFinish()
    }

    // MARK: Page and game files

    private func file(_ urlPath: String, range: String?) -> (Int, Data, [String: String]) {
        let path = String(urlPath.drop { $0 == "/" })
        var url = web.appendingPathComponent(path)
        if path.contains("..") || !files.fileExists(atPath: url.path) {
            // prepare-game.mjs puts an .mp4 beside each movie WebKit cannot play.
            let mp4 = path.hasSuffix(".webm") ? index[Self.fold(String(path.dropLast(5)) + ".mp4")] : nil
            guard let real = mp4 ?? index[Self.fold(path)] else {
                log("server: 404 \(path)")
                return (404, Data(), ["Content-Type": "text/plain"])
            }
            url = game.appendingPathComponent(real)
        }
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else {
            return (404, Data(), ["Content-Type": "text/plain"])
        }
        var headers = ["Content-Type": Self.mimeType(url.pathExtension), "Accept-Ranges": "bytes"]
        guard let range, range.hasPrefix("bytes="), !data.isEmpty else { return (200, data, headers) }
        let parts = range.dropFirst(6).split(separator: "-", omittingEmptySubsequences: false).map { Int($0) }
        let first = parts.first.flatMap { $0 } ?? 0
        let last = min((parts.count > 1 ? parts[1] : nil) ?? data.count - 1, data.count - 1)
        guard first <= last else { return (416, Data(), ["Content-Range": "bytes */\(data.count)"]) }
        headers["Content-Range"] = "bytes \(first)-\(last)/\(data.count)"
        return (206, data.subdata(in: first..<last + 1), headers)
    }

    private static func mimeType(_ fileExtension: String) -> String {
        switch fileExtension.lowercased() {
        case "html": "text/html; charset=utf-8"
        case "js": "text/javascript; charset=utf-8"
        case "css": "text/css; charset=utf-8"
        case "json": "application/json"
        case "png": "image/png"
        case "jpg": "image/jpeg"
        case "ttf": "font/ttf"
        case "webm": "video/webm"
        case "mp4": "video/mp4"
        default: "application/octet-stream"
        }
    }

    // MARK: File bridge

    private enum Place {
        case bundled(URL)
        case writable(URL)
    }

    private func resolve(_ raw: String) -> Place? {
        let absolute = raw.hasPrefix("/") ? raw : "/game/" + raw
        let parts = absolute.split(separator: "/").map(String.init).filter { $0 != "." }
        guard !parts.contains(".."), let root = parts.first else { return nil }
        let rest = parts.dropFirst()
        if root == "data" || (root == "game" && rest.first == "save") {
            let relative = root == "data" ? parts : Array(rest)
            return .writable(relative.reduce(documents) { $0.appendingPathComponent($1) })
        }
        guard root == "game" else { return nil }
        let relative = rest.joined(separator: "/")
        return .bundled(game.appendingPathComponent(index[Self.fold(relative)] ?? relative))
    }

    private func bridge(_ url: URL, body: Data) -> (Int, Data) {
        let args = (url.query(percentEncoded: true) ?? "").split(separator: "&", omittingEmptySubsequences: false)
            .map { String($0).removingPercentEncoding ?? "" }
        let name = url.lastPathComponent
        if name == "info" { return (200, info()) }
        guard let place = args.first.flatMap(resolve) else { return (400, Data()) }

        let location: URL
        let writable: Bool
        switch place {
        case .bundled(let value): (location, writable) = (value, false)
        case .writable(let value): (location, writable) = (value, true)
        }

        switch name {
        case "stat":
            var isFolder: ObjCBool = false
            let exists = files.fileExists(atPath: location.path, isDirectory: &isFolder)
            return (200, Data((exists ? (isFolder.boolValue ? "2" : "1") : "-1").utf8))
        case "readdir":
            let names = (try? files.contentsOfDirectory(atPath: location.path)) ?? []
            return (200, Self.encode(names.joined(separator: ":")))
        case "read":
            guard let data = try? Data(contentsOf: location) else { return (404, Data()) }
            return (200, data)
        default:
            break
        }

        guard writable else {
            log("bridge: refused \(name) in the bundle: \(location.lastPathComponent)")
            return (403, Data())
        }
        do {
            switch name {
            case "mkdir":
                try files.createDirectory(at: location, withIntermediateDirectories: true)
            case "write":
                try files.createDirectory(at: location.deletingLastPathComponent(), withIntermediateDirectories: true)
                // Atomic: an interrupted save leaves the old file whole.
                try body.write(to: location, options: .atomic)
            case "unlink":
                if files.fileExists(atPath: location.path) { try files.removeItem(at: location) }
            case "rename":
                guard args.count > 1, case .writable(let target)? = resolve(args[1]) else { return (400, Data()) }
                // Node replaces an existing target, but moveItem refuses to.
                if files.fileExists(atPath: target.path) {
                    _ = try files.replaceItemAt(target, withItemAt: location)
                } else {
                    try files.moveItem(at: location, to: target)
                }
            default:
                return (404, Data())
            }
            return (200, Data())
        } catch {
            log("bridge: \(name) failed: \(error.localizedDescription)")
            return (500, Data())
        }
    }

    /// The bridge reads responses as single bytes, so text travels as ASCII.
    private static func encode(_ text: String) -> Data {
        Data((text.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "").utf8)
    }

    private func info() -> Data {
        let key = (try? String(contentsOf: bundle.appendingPathComponent("game/key.txt"), encoding: .utf8)) ?? ""
        let values = [
            "gameDirectory": "/game", "dataDirectory": "/data", "key": key,
            "webViewPackage": "WKWebView", "webViewVersion": ProcessInfo.processInfo.operatingSystemVersionString,
            "hostVersion": "1.0",
        ]
        let json = (try? JSONSerialization.data(withJSONObject: values)) ?? Data("{}".utf8)
        return Self.encode(String(decoding: json, as: UTF8.self))
    }
}
