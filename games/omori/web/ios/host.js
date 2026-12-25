// The iOS replacement for Android's NwCompat.java interface.
//
// Node's file calls are synchronous. WKWebView has no synchronous message call,
// so each call is a synchronous XHR that GameServer.swift answers.
(() => {
    const call = (name, args, body) => {
        const query = args.map((value) => encodeURIComponent(value)).join("&");
        const xhr = new XMLHttpRequest();
        xhr.open("POST", `/__bridge/${name}?${query}`, false);
        xhr.overrideMimeType("text/plain; charset=x-user-defined");
        xhr.send(body === undefined ? null : body);
        return xhr;
    };
    const text = (xhr) => decodeURIComponent(xhr.responseText);
    const check = (xhr, name, path) => {
        if (xhr.status !== 200) throw new Error(`${name} failed: ${path}`);
    };

    globalThis.nwcompat = {
        getNativeInfo: () => text(call("info", [])),
        fsStat: (path) => Number(call("stat", [path]).responseText),
        fsReadDir: (path) => text(call("readdir", [path])),
        fsMkDir: (path) => check(call("mkdir", [path]), "mkdir", path),
        // Returns raw bytes, because Base64 adds a third to every read.
        fsReadBytes(path) {
            const xhr = call("read", [path]);
            if (xhr.status !== 200) return null;
            const source = xhr.responseText;
            const bytes = new Uint8Array(source.length);
            for (let i = 0; i < source.length; i++) bytes[i] = source.charCodeAt(i);
            return bytes;
        },
        // A failed save must reach the game, so writes throw.
        fsWriteFile: (path, data) => check(call("write", [path], data), "write", path),
        fsUnlink: (path) => check(call("unlink", [path]), "unlink", path),
        fsRename: (from, to) => check(call("rename", [from, to]), "rename", from),
    };

    // Forward the log to the app, which writes it to Documents/log.txt.
    for (const level of ["log", "info", "warn", "error"]) {
        const original = console[level];
        console[level] = (...args) => {
            original.apply(console, args);
            const line = args.map((value) => (value instanceof Error ? `${value}\n${value.stack}` : String(value)));
            webkit.messageHandlers.log.postMessage(`${level}: ${line.join(" ")}`);
        };
    }
    addEventListener("error", (e) => console.error(`${e.message} at ${e.filename}:${e.lineno}`));
    addEventListener("unhandledrejection", (e) => console.error("rejection", e.reason));

    // WebKit cannot decode the game's Ogg Vorbis files. This answer makes the
    // game use the Vorbis decoder that it ships with.
    const canPlayType = HTMLMediaElement.prototype.canPlayType;
    HTMLMediaElement.prototype.canPlayType = function (type) {
        return /ogg/.test(type) ? "" : canPlayType.call(this, type);
    };

    // An AudioContext starts suspended, and iOS suspends it again after a call
    // or an alarm. Resume every context at each touch and when the app returns.
    // The game also resumes its context in every frame, so while the app is in
    // the background, resume does nothing.
    const contexts = [];
    let inBackground = false;
    const NativeContext = globalThis.AudioContext;
    globalThis.AudioContext = class extends NativeContext {
        constructor(...args) {
            super(...args);
            contexts.push(this);
        }
        resume() {
            return inBackground ? Promise.resolve() : super.resume();
        }
    };
    nwcompat.resumeAudio = () => {
        inBackground = false;
        for (const context of contexts) if (context.state !== "running") context.resume().catch(() => {});
    };
    nwcompat.suspendAudio = () => {
        inBackground = true;
        for (const context of contexts) context.suspend().catch(() => {});
    };
    for (const type of ["touchend", "pointerup", "keydown"]) {
        addEventListener(type, nwcompat.resumeAudio, { capture: true, passive: true });
    }

    // The game quits through window.close, which a web view ignores.
    window.close = () => webkit.messageHandlers.app.postMessage("quit");
})();
