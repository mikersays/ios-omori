import SwiftUI
import WebKit

@main
struct BridgeSpikeApp: App {
    var body: some Scene {
        WindowGroup { SpikeView().ignoresSafeArea() }
    }
}

struct SpikeView: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(SpikeHandler(), forURLScheme: "omori")
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        let view = WKWebView(frame: .zero, configuration: config)
        view.load(URLRequest(url: URL(string: "omori://game/index.html")!))
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {}
}

/// Serves the test page, the bridge endpoints, and generated media.
///
/// WebKit calls `start` on the main thread while the web process blocks on a
/// synchronous request, so the handler must finish without waiting for JavaScript.
final class SpikeHandler: NSObject, WKURLSchemeHandler {
    private let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        let url = task.request.url!
        let name = url.lastPathComponent
        switch url.path {
        case "/index.html":
            reply(task, Data(spikePage.utf8), "text/html")
        case "/bridge/blob":
            let size = Int(url.query ?? "0") ?? 0
            reply(task, Data((0..<size).map { UInt8(truncatingIfNeeded: $0) }), "application/octet-stream")
        case "/bridge/write":
            let body = task.request.httpBody ?? Data()
            try? body.write(to: documents.appendingPathComponent(name + ".bin"), options: .atomic)
            reply(task, Data("\(body.count)".utf8), "text/plain")
        case "/bridge/report":
            try? (task.request.httpBody ?? Data())
                .write(to: documents.appendingPathComponent("report.json"), options: .atomic)
            reply(task, Data(), "text/plain")
        default:
            let file = Bundle.main.bundleURL.appendingPathComponent("media/\(name)")
            let type = name.hasSuffix("webm") ? "video/webm" : name.hasSuffix("mp4") ? "video/mp4" : "audio/ogg"
            serveMedia(task, file, type)
        }
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}

    private func reply(_ task: WKURLSchemeTask, _ data: Data, _ type: String,
                       status: Int = 200, headers: [String: String] = [:]) {
        var fields = ["Content-Type": type, "Content-Length": "\(data.count)"]
        fields.merge(headers) { $1 }
        task.didReceive(HTTPURLResponse(url: task.request.url!, statusCode: status,
                                        httpVersion: "HTTP/1.1", headerFields: fields)!)
        task.didReceive(data)
        task.didFinish()
    }

    /// Media elements ask for byte ranges and reject a server that ignores them.
    private func serveMedia(_ task: WKURLSchemeTask, _ file: URL, _ type: String) {
        guard let data = try? Data(contentsOf: file) else { return reply(task, Data(), type, status: 404) }
        guard let range = task.request.value(forHTTPHeaderField: "Range"), range.hasPrefix("bytes=") else {
            return reply(task, data, type, headers: ["Accept-Ranges": "bytes"])
        }
        let parts = range.dropFirst(6).split(separator: "-", omittingEmptySubsequences: false)
        let first = Int(parts[0]) ?? 0
        let last = min(parts.count > 1 ? Int(parts[1]) ?? data.count - 1 : data.count - 1, data.count - 1)
        reply(task, data.subdata(in: first..<last + 1), type, status: 206, headers: [
            "Accept-Ranges": "bytes", "Content-Range": "bytes \(first)-\(last)/\(data.count)",
        ])
    }
}
