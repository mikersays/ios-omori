/// Measures each capability that the port needs, then posts one JSON report.
let spikePage = #"""
<!DOCTYPE html><meta charset="utf-8"><body style="background:#222;color:#fff;font:14px monospace"><pre id="out">running</pre>
<script>
const report = {};
function sync(method, path, body) {
  const xhr = new XMLHttpRequest();
  xhr.open(method, path, false);
  // Synchronous requests cannot set responseType, so bytes travel as text.
  xhr.overrideMimeType("text/plain; charset=x-user-defined");
  xhr.send(body);
  return xhr;
}
function bytes(text) {
  const out = new Uint8Array(text.length);
  for (let i = 0; i < text.length; i++) out[i] = text.charCodeAt(i) & 255;
  return out;
}
function time(count, run) {
  const start = performance.now();
  for (let i = 0; i < count; i++) run();
  return +((performance.now() - start) / count).toFixed(3);
}
async function attempt(name, run) {
  try { report[name] = await run(); } catch (e) { report[name] = "ERROR " + e; }
}
function play(file) {
  return new Promise((resolve) => {
    const video = document.createElement("video");
    video.muted = true; video.playsInline = true; video.src = file;
    const done = (state) => resolve({ state, time: video.currentTime, width: video.videoWidth, error: video.error && video.error.message });
    video.ontimeupdate = () => { if (video.currentTime > 0.3) done("playing"); };
    video.onerror = () => done("error");
    setTimeout(() => done("timeout"), 8000);
    document.body.appendChild(video);
    video.play().catch(() => {});
  });
}
(async () => {
  await attempt("userAgent", () => navigator.userAgent);
  await attempt("syncSmallMs", () => time(200, () => sync("GET", "/bridge/blob?16")));
  await attempt("sync1MBMs", () => time(5, () => bytes(sync("GET", "/bridge/blob?1048576").responseText)));
  await attempt("binaryExact", () => bytes(sync("GET", "/bridge/blob?65536").responseText).every((b, i) => b === (i & 255)));
  await attempt("writeBuffer", () => sync("POST", "/bridge/write", new Uint8Array(300000).fill(200)).responseText);
  await attempt("missingStatus", () => sync("GET", "/missing.ogg").status);
  await attempt("webgl2", () => !!document.createElement("canvas").getContext("webgl2"));
  await attempt("secureContext", () => isSecureContext);
  await attempt("gamepadApi", () => typeof navigator.getGamepads);
  await attempt("audioStateBeforeTouch", () => { window.ac = new AudioContext(); return ac.state; });
  await attempt("decodeOgg", async () => {
    const data = await (await fetch("/tone.ogg")).arrayBuffer();
    const audio = await ac.decodeAudioData(data);
    return { seconds: audio.duration, rate: audio.sampleRate };
  });
  await attempt("vp8vorbis", () => play("/vp8.webm"));
  await attempt("vp9opus", () => play("/vp9.webm"));
  await attempt("h264aac", () => play("/h264.mp4"));
  document.getElementById("out").textContent = JSON.stringify(report, null, 1);
  sync("POST", "/bridge/report", JSON.stringify(report));
})();
</script>
"""#
