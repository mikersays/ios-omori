// Load the save, use each cheat through the panel, check the game, and save.
const load = async () => {
    await titleReady();
    for (let i = 0; i < 4 && SceneManager._scene._commandIndex !== 1; i++) await go(SceneManager._scene._commandIndex > 1 ? "left" : "right");
    await ok(); await until("load screen", () => scene() === "Scene_OmoriFile"); await sleep(900);
    await ok(); await sleep(400); await ok(); await sleep(600);
    await go("up"); await sleep(200); await ok();
    await until("map", () => scene() === "Scene_Map" && $dataMap); await sleep(1500);
};
const check = (name, passed, detail = "") => say(passed ? "PASS" : "FAIL", name, detail);
const click = (text, label) => {
    const rows = label ? [...document.querySelectorAll(".cheats .row")].filter((r) => r.querySelector(".label")?.textContent.startsWith(label)) : [document.querySelector(".cheats")];
    const found = rows.flatMap((r) => [...r.querySelectorAll("button")]).find((b) => b.textContent === text);
    if (!found) throw new Error(`no button ${label || ""} ${text}`);
    found.click();
};
const battle = async (troop) => {
    BattleManager.setup(troop, true, true); SceneManager.push(Scene_Battle);
    await until("battle", () => scene() === "Scene_Battle" && $gameTroop.aliveMembers().length > 0); await sleep(1200);
};
await load();
const { cheats } = nwcompat, hero = $gameParty.members()[0];
document.querySelector(".cheats-open").click();
check("panel opens", !document.querySelector(".cheats").hidden);
check("all cheats start off", Object.values(cheats.on).every((v) => !v));

hero.setHp(1); hero.setMp(0); click("Heal the party", "Now"); check("heal", hero.hp === hero.mhp && hero.mp === hero.mmp, `${hero.hp}/${hero.mhp}`);
const gold = $gameParty.gold(); click("+1000", "Money"); check("money", $gameParty.gold() === gold + 1000, $gameParty.gold());
click("Off", "Walk through walls");
check("walls", $gamePlayer.isThrough() && cheats.on.walls); click("On", "Walk through walls"); check("walls off", !$gamePlayer.isThrough());
click("Off", "No random"); check("no encounters", !$gamePlayer.canEncounter() && !Game_Event.prototype.chaseConditions.call({}, 0)); click("On", "No random");

click("Party"); const level = hero.level; click("+5", "Level"); check("level", hero.level === level + 5, `${level}->${hero.level}`);
click("Maximum stats", "Stats"); check("stats", hero.mhp >= 999 && hero.atk >= 255, [0, 1, 2, 3, 4, 5, 6, 7].map((i) => hero.param(i)).join());
click("Items"); const hiddenRows = document.querySelectorAll(".cheats .row").length; click("Off", "Show all"); const allRows = document.querySelectorAll(".cheats .row").length;
check("spoilers hidden first", hiddenRows < allRows, `${hiddenRows} < ${allRows}`);
check("no key items", cheats.catalog.item().every((i) => i.itypeId === 1), cheats.catalog.item().length);
const picks = ["item", "weapon", "armor"].map((k) => cheats.catalog[k]()[2]);
for (const p of picks) { const had = $gameParty.numItems(p); click("+1", `${p.name}:`); check(`add ${p.id}`, $gameParty.numItems(p) === had + 1); }
click("On", "Show all"); click("Skills"); click("Off", "Show all"); const skill = cheats.learnable(hero)[0]?.skill;
if (skill) { click("Learn", skill.name); check("learn skill", hero.isLearnedSkill(skill.id), skill.id); } else say("SKIP no skill to learn");
click("Main"); for (const s of [2, 4]) { click(`${s}x`, "Game speed"); }
click("Close"); const c0 = SceneManager._scene; let steps = 0; const u = c0.update; c0.update = function () { steps++; u.call(this); };
await sleep(1000); check("speed 4x", steps > 200, `${steps} updates in 1 s`);
cheats.show(); steps = 0; await sleep(400); check("panel pauses", steps === 0, steps); click("1x", "Game speed"); delete c0.update;
for (const l of ["No damage", "Unlimited", "One-hit"]) click("Off", l); click("Close");

await battle(34); const foe = $gameTroop.aliveMembers()[0];
check("juice", hero.skillMpCost({ id: 1, mpCost: 10, note: "", meta: {} }) === 0);
for (const [name, ids] of [["Happy", [6, 7, 8]], ["Sad", [10, 11, 12]], ["Angry", [14, 15, 16]]]) { cheats.setEmotion(hero, name); check(`emotion ${name}`, ids.some((i) => hero.isStateAffected(i))); }
cheats.setEmotion(hero, "Neutral"); check("neutral", ![6, 7, 8, 10, 11, 12, 14, 15, 16].some((i) => hero.isStateAffected(i)));

BattleManager.abort(); await until("map", () => scene() === "Scene_Map", 15); await sleep(1500);

cheats.show(); check("can save", cheats.canSave()); click("Save here", "Now"); await until("save screen", () => scene() === "Scene_OmoriFile"); await sleep(900);
await ok(); await sleep(400); await ok(); await sleep(600); if (SceneManager._scene._promptWindow.active) { await go("up"); await sleep(200); await ok(); await sleep(800); }
say("SAVED", hero.level, $gameParty.gold(), hero.mhp, picks.map((p) => $gameParty.numItems(p)).join(), skill?.id, "backups", require("fs").readdirSync("/data/cheat-backups").join());
