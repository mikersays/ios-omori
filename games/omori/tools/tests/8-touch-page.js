// Runs beside Tests/OmoriUITests: logs each change that a real touch causes.
await titleReady(); DataManager.loadGame(1); SceneManager.goto(Scene_Map);
await until("map", () => scene() === "Scene_Map" && $dataMap && $gamePlayer.canMove()); await sleep(1500);
document.body.append(Object.assign(document.createElement("p"), { textContent: "READY", style: "position:fixed;top:0;left:50%;color:gray;z-index:1" }));
let last = "";
for (const type of ["pointerdown", "pointerup", "pointercancel", "click"]) {
    addEventListener(type, (e) => say(type, Math.round(e.clientX), Math.round(e.clientY), "on", e.target.className || e.target.tagName, "window", innerWidth, innerHeight), true);
}
{ const box = document.querySelector(".cheats-open").getBoundingClientRect(); say("Cheats button", Math.round(box.x), Math.round(box.y), Math.round(box.width), Math.round(box.height)); }
const end = performance.now() + 45000;
while (performance.now() < end) {
    const b = navigator.getGamepads()[0].buttons;
    const now = [["up", "down", "left", "right"].filter((_, i) => b[12 + i].pressed).join() || "none", `at ${$gamePlayer.x},${$gamePlayer.y}`,
        document.querySelector(".joystick-ring").classList.contains("active") ? "ring" : "-", WebAudio._context.state, document.querySelector(".cheats").hidden ? "" : "panel"].join(" ");
    if (now !== last) say(now);
    last = now; await sleep(30);
}
