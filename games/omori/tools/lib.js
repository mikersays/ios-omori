// Helpers for the scripts that tools/sim-test.sh runs in the page.
const sleep = (ms) => new Promise((done) => setTimeout(done, ms));
const say = (...args) => console.log("TEST", ...args);
const until = async (name, test, seconds = 20) => {
    const end = performance.now() + seconds * 1000;
    while (performance.now() < end) {
        try { if (test()) return; } catch {}
        await sleep(50);
    }
    throw new Error(`timeout: ${name}; scene ${SceneManager._scene?.constructor.name}`);
};
const scene = () => SceneManager._scene?.constructor.name;
// Send the pointer events that a finger sends, to the visible control.
const press = async (pad, id, ms = 90) => {
    const button = document.querySelector(`#pad-${pad} #${id}`);
    const box = button.getBoundingClientRect();
    const at = { bubbles: true, pointerId: 7, pressure: 0.5, clientX: box.x + box.width / 2, clientY: box.y + box.height / 2 };
    button.dispatchEvent(new PointerEvent("pointerdown", at));
    await sleep(ms);
    button.dispatchEvent(new PointerEvent("pointerup", at));
    await sleep(90);
};
const ok = () => press("right", "down");
const cancel = () => press("right", "right");
// Push the joystick, as a thumb does: touch, drag, hold, release.
const stick = (type, x, y, id = 3) => document.querySelector(".joystick-zone")
    .dispatchEvent(new PointerEvent(type, { bubbles: true, pointerId: id, pressure: 0.5, clientX: x, clientY: y }));
const STEPS = { left: [-30, 0], right: [30, 0], up: [0, -30], down: [0, 30] };
const go = async (direction, ms = 90) => {
    const [x, y] = STEPS[direction];
    stick("pointerdown", 120, 260); stick("pointermove", 120 + x, 260 + y);
    await sleep(ms);
    stick("pointerup", 120 + x, 260 + y); await sleep(90);
};
const frames = (seconds) => new Promise((done) => {
    const start = performance.now(); let last = start, count = 0, worst = 0;
    const tick = (now) => {
        count++; worst = Math.max(worst, now - last); last = now;
        if (now - start < seconds * 1000) requestAnimationFrame(tick);
        else done({ fps: +(count * 1000 / (now - start)).toFixed(1), worstMs: Math.round(worst) });
    };
    requestAnimationFrame(tick);
});
const audio = () => ({ context: WebAudio._context?.state, bgm: !!AudioManager._currentBgm, playing: !!AudioManager._bgmBuffer?.isPlaying?.() });
// Run the game's logic several times per frame, to shorten long scenes.
const setSpeed = (factor) => {
    const step = SceneManager._testStep ||= SceneManager.updateScene;
    SceneManager.updateScene = function () {
        for (let i = 0; i < factor; i++) { step.call(this); if (this.isSceneChanging()) break; }
    };
};
const free = () => scene() === "Scene_Map" && $gameMap.mapId() !== 999 && !$gameMap.isEventRunning() && $gamePlayer.canMove();
const untilFree = async (seconds) => {
    let quiet = 0;
    const end = performance.now() + seconds * 1000;
    while (quiet < 15) {
        if (performance.now() > end) throw new Error(`never free: ${scene()} map ${$gameMap?.mapId()}`);
        quiet = free() ? quiet + 1 : 0;
        if (!quiet) await ok();
        await sleep(40);
    }
};
const titleReady = () => until("title", () => scene() === "Scene_OmoriTitleScreen" && SceneManager._scene._commandActive, 40).then(() => sleep(1500));
