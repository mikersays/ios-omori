// After a cold launch: check the cheated save, then undo from the title screen.
await titleReady();
const read = (id) => { const c = JsonEx.parse(StorageManager.load(id)); const a = c.actors._data[1]; return `${a._level} ${c.party._gold} ${a._paramPlus?.[0]} skills ${a._skills.length}`; };
say("in save after reload:", read(1));
nwcompat.cheats.show();
say("title offers only undo", [...document.querySelectorAll(".cheats .head button:not(:disabled)")].map((b) => b.textContent).join());
const last = [...document.querySelectorAll(".cheats .body button")].pop();
const folder = require("fs").readdirSync("/data/cheat-backups").filter(Boolean).sort()[0];
const old = require("fs").readFileSync(`/data/cheat-backups/${folder}/file1.rpgsave`).toString("base64");
last.click(); say("asks to confirm", last.textContent);
last.click();
const same = require("fs").readFileSync("/game/save/file1.rpgsave").toString("base64") === old;
say(same ? "PASS" : "FAIL", "undo restored the save:", read(1));
