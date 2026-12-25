// New game, movement, a save through the save screen, and a battle.
await titleReady();
await ok();
await until("map", () => scene() === "Scene_Map" && $dataMap);
setSpeed(8); await untilFree(45); setSpeed(1);
const spot = () => `${$gameMap.mapId()}:${$gamePlayer.x},${$gamePlayer.y}`;
const start = spot(), seen = [];
for (const way of ["left", "right", "up", "down", "left"]) { await go(way, 450); await sleep(250); seen.push(spot()); }
say("moved", start, "->", seen.join(" "), new Set([start, ...seen]).size > 1 ? "PASS" : "FAIL");
await untilFree(10);

$gameMap._interpreter.callSaveMenu(true, true);
await until("save screen", () => scene() === "Scene_OmoriFile"); await sleep(900);
await ok(); await sleep(400); await ok(); await sleep(600);
if (SceneManager._scene._promptWindow.active) { await go("up"); await ok(); await sleep(600); }
say("saved", spot(), StorageManager.exists(SceneManager._scene.savefileId()) ? "PASS" : "FAIL", "steps", $gameParty.steps());
await cancel(); await sleep(400); await cancel();
await until("map again", () => scene() === "Scene_Map"); await sleep(800);

const before = $gameParty.battleMembers().map((a) => a.hp).join();
BattleManager.setup(34, true, true); SceneManager.push(Scene_Battle);
await until("battle", () => scene() === "Scene_Battle" && $gameTroop.aliveMembers().length > 0); await sleep(1500);
say("battle", JSON.stringify(await frames(2)), JSON.stringify(audio()));
setSpeed(3);
const end = performance.now() + 30000;
while (scene() === "Scene_Battle" && performance.now() < end) await ok();
say("battle over", scene(), "enemy hp", $gameTroop.members().map((e) => e.hp).join(), "party hp", before, "->", $gameParty.battleMembers().map((a) => a.hp).join(), scene() === "Scene_Map" ? "PASS" : "FAIL");
