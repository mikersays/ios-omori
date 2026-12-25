// Audible sound, and both movie formats, through the game's own players.
const check = (name, passed, detail = "") => say(passed ? "PASS" : "FAIL", name, detail);
await titleReady(); await ok(); // The first touch must unlock the sound.
DataManager.loadGame(1); SceneManager.goto(Scene_Map);
await until("map", () => scene() === "Scene_Map" && $dataMap && $gamePlayer.canMove()); await sleep(1500);
const meter = WebAudio._context.createAnalyser(); WebAudio._masterGainNode.connect(meter);
const peak = async (ms) => {
    const data = new Float32Array(meter.fftSize); let max = 0; const end = performance.now() + ms;
    while (performance.now() < end) { meter.getFloatTimeDomainData(data); for (const v of data) max = Math.max(max, Math.abs(v)); await sleep(20); }
    return +max.toFixed(4);
};
let level = await peak(3000); check("music is not silent", level > 0.001, level);
nwcompat.suspendAudio(); await sleep(300); check("suspend stops the sound", WebAudio._context.state === "suspended");
nwcompat.resumeAudio(); await sleep(300); level = await peak(2000); check("resume brings it back", WebAudio._context.state === "running" && level > 0.001, level);
AudioManager.stopBgm(); AudioManager.stopBgs(); await sleep(500); AudioManager.playSe({ name: "SYS_select", pan: 0, pitch: 100, volume: 90 });
level = await peak(1500); check("sound effect is not silent", level > 0.001, level);
const { VideoPlayer } = window.ysp;
for (const [kind, file] of [["VP8", "whitespace_something.webm"], ["converted VP9", MP4]]) {
    VideoPlayer.loadVideo(file); await until(`${kind} ready`, () => VideoPlayer.isReady(), 15);
    VideoPlayer.newVideo(file, 1); const source = VideoPlayer.getVideoById(1).texture.baseTexture.resource.source;
    VideoPlayer.playVideoById(1); await sleep(1800);
    check(`${kind} movie`, source.currentTime > 1 && source.videoWidth === 640, `${source.currentTime.toFixed(2)} s, ${JSON.stringify(await frames(1))}`);
    VideoPlayer.stopVideoById(1); VideoPlayer.releaseVideo(file);
}
