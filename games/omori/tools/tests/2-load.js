// After a cold launch, load the save through the Continue menu.
await titleReady();
const info = DataManager.loadGlobalInfo();
say("save list", JSON.stringify(info.map((e) => e && Object.keys(e).length)));
// The cursor starts on Continue when a save exists.
for (let i = 0; i < 4 && SceneManager._scene._commandIndex !== 1; i++) {
    await go(SceneManager._scene._commandIndex > 1 ? "left" : "right");
}
await ok();
await until("load screen", () => scene() === "Scene_OmoriFile"); await sleep(900);
await ok(); await sleep(400); await ok(); await sleep(600);
if (SceneManager._scene._promptWindow.active) { await go("up"); await sleep(200); await ok(); }
await until("map", () => scene() === "Scene_Map" && $dataMap); await sleep(1200);
say("loaded", `${$gameMap.mapId()}:${$gamePlayer.x},${$gamePlayer.y}`, "steps", $gameParty.steps(), JSON.stringify(await frames(2)), JSON.stringify(audio()));
