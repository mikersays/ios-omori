// The joystick's directions, hysteresis, menus, multitouch, and releases.
const check = (name, passed, detail = "") => say(passed ? "PASS" : "FAIL", name, detail);
const pads = () => { const b = navigator.getGamepads()[0].buttons; return ["up", "down", "left", "right"].filter((_, i) => b[12 + i].pressed).join(); };
const ring = () => document.querySelector(".joystick-ring"), shown = () => ring().classList.contains("active");
const beside = () => ring().getBoundingClientRect().right <= Graphics._canvas.getBoundingClientRect().left;
await titleReady();
check("no direction keys", !document.querySelector("#pad-left") && !shown());
const index = SceneManager._scene._commandIndex; await go("right", 90);
check("one push moves a menu once", SceneManager._scene._commandIndex === index + 1, `${index}->${SceneManager._scene._commandIndex}`);
DataManager.loadGame(1); SceneManager.goto(Scene_Map);
await until("map", () => scene() === "Scene_Map" && $dataMap && $gamePlayer.canMove()); await sleep(1500); await untilFree(8);
const at = () => [$gamePlayer.x, $gamePlayer.y];
for (const [way, axis, sign] of [["left", 0, -1], ["right", 0, 1], ["up", 1, -1], ["down", 1, 1]]) {
    const before = at(); await go(way, 450); await sleep(200); const after = at();
    check(`walk ${way}`, Math.sign(after[axis] - before[axis]) === sign && after[1 - axis] === before[1 - axis], `${before} -> ${after}`);
}
stick("pointerdown", 150, 200); check("beside the picture", shown() && beside(), ring().getBoundingClientRect().right);
stick("pointermove", 158, 200); check("dead zone", pads() === "");
stick("pointermove", 180, 200); check("right", pads() === "right");
stick("pointermove", 180, 233); check("steady just past the diagonal", pads() === "right"); stick("pointermove", 180, 250); check("then down", pads() === "down");
stick("pointermove", 300, 200); check("beside the picture after a long drag", beside(), ring().getBoundingClientRect().right);
stick("pointermove", 215, 200); check("reversal is short", pads() === "left");
stick("pointermove", 215, 200, 9); stick("pointerup", 215, 200, 9); check("another touch does not release it", pads() === "left");
const button = document.querySelector("#pad-right #down"), box = button.getBoundingClientRect(), a = { bubbles: true, pointerId: 11, pressure: 0.5, clientX: box.x + 20, clientY: box.y + 20 };
button.dispatchEvent(new PointerEvent("pointerdown", a)); check("holds while A is pressed", pads() === "left" && navigator.getGamepads()[0].buttons[0].pressed);
button.dispatchEvent(new PointerEvent("pointerup", a)); check("A releases alone", pads() === "left" && !navigator.getGamepads()[0].buttons[0].pressed);
stick("pointercancel", 215, 200); check("cancel releases", pads() === "" && !shown());
for (const [name, end] of [["blur", () => dispatchEvent(new Event("blur"))], ["app suspend", () => nwcompat.releaseControls()], ["cheats panel", () => nwcompat.cheats.show()]]) {
    stick("pointerdown", 150, 200); stick("pointermove", 190, 200); const held = pads(); end(); check(`${name} releases`, held === "right" && pads() === "" && !shown());
}
nwcompat.cheats.close(); stick("pointerdown", 110, 250); stick("pointermove", 140, 240);
