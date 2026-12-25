// Real damage and a real wall, each with the cheat off and then on.
const check = (name, passed, detail = "") => say(passed ? "PASS" : "FAIL", name, detail);
await titleReady();
DataManager.loadGame(1); SceneManager.goto(Scene_Map);
await until("map", () => scene() === "Scene_Map" && $dataMap && $gamePlayer.canMove()); await sleep(1500);
const { on, troopKind } = nwcompat.cheats, hero = $gameParty.members()[0];

// Stand beside a wall, away from every event, because some events move the player.
// The opening map has no walls, so try others. The test never saves.
const ways = { left: 4, right: 6, up: 8, down: 2 }, places = [];
for (let map = 88; map < 130 && !places.length; map++) {
    if (!$dataMapInfos[map]) continue;
    $gamePlayer.reserveTransfer(map, 1, 1, 2, 2);
    try { await until("transfer", () => $gameMap.mapId() === map && !$gamePlayer.isTransferring() && scene() === "Scene_Map" && SceneManager._scene.isActive(), 6); } catch { continue; }
    await sleep(400);
    if ($gameMap.isEventRunning()) continue;
    for (let x = 2; x < $gameMap.width() - 2; x++) for (let y = 2; y < $gameMap.height() - 2; y++) {
        if ($gameMap.events().some((e) => Math.abs(e.x - x) + Math.abs(e.y - y) < 4)) continue;
        for (const way in ways) {
            if (!$gamePlayer.canPass(x, y, ways[way]) && $gamePlayer.canPass(x, y, 10 - ways[way])) places.push([x, y, way]);
        }
    }
}
if (places.length) {
    const [x, y, way] = places[0], spot = () => `${$gamePlayer.x},${$gamePlayer.y}`;
    $gamePlayer.locate(x, y); await sleep(200);
    const a = spot(); await go(way, 300); await sleep(300); const b = spot();
    on.walls = true; await go(way, 300); await sleep(300); const c = spot(); on.walls = false;
    check("wall blocks, then does not", a === b && b !== c, `map ${$gameMap.mapId()} ${way} ${a} ${b} ${c}`);
} else say("FAIL no wall on map", $gameMap.mapId());

const kinds = $dataTroops.filter((t) => t && t.members.length && t.name).map((t) => { $gameTroop._troopId = t.id; return [t.id, troopKind()]; });
say("troops", kinds.length, "scripted", kinds.filter((k) => k[1].scripted).length, "phased", kinds.filter((k) => k[1].phased).length, "troop 34", JSON.stringify(kinds.find((k) => k[0] === 34)));
const plain = kinds.find((k) => !k[1].phased && $dataTroops[k[0]].members.length === 1 && $dataEnemies[$dataTroops[k[0]].members[0].enemyId].params[0] < 500)[0];
const scripted = kinds.find((k) => k[1].scripted)[0];
BattleManager.setup(plain, true, true); SceneManager.push(Scene_Battle);
await until("battle", () => scene() === "Scene_Battle" && $gameTroop.aliveMembers().length > 0); await sleep(1500);
const foe = $gameTroop.aliveMembers()[0];
const hit = (subject, target) => { target.setHp(target.mhp); const before = target.hp; const a = new Game_Action(subject); a.setAttack(); a.executeHpDamage(target, 7); return before - target.hp; };
const juiceHit = () => { hero.setMp(hero.mmp); const before = hero.mp; const a = new Game_Action(foe); a.setAttack(); a.executeMpDamage(hero, 5); return before - hero.mp; };
let off = hit(foe, hero); on.noDamage = true; check("no damage", off === 7 && hit(foe, hero) === 0, `off ${off}`);
$gameTroop._troopId = scripted; let there = hit(foe, hero); check("no damage is blocked in a scripted battle", there === 7, there); $gameTroop._troopId = plain; on.noDamage = false;
const cost = $dataSkills.find((s) => s && s.mpCost > 0);
off = [hero.skillMpCost(cost), juiceHit()]; on.juice = true; check("juice", off[0] > 0 && off[1] === 5 && hero.skillMpCost(cost) === 0 && juiceHit() === 0, off.join()); on.juice = false;
off = hit(hero, foe); on.oneHit = true;
$gameTroop._troopId = scripted; there = hit(hero, foe); $gameTroop._troopId = plain;
check("one hit is blocked in a scripted battle", there === 7, there);
const all = hit(hero, foe); check("one hit", off === 7 && foe.hp === 0, `off ${off}, on ${all}`);
