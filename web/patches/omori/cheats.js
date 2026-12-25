// The Cheats panel. Everything goes through the game's own objects.
//
// The panel never changes story switches or variables. It offers no key items,
// and it blocks damage cheats in battles that the story controls.
nwcompat.patches.push({
    stage: "onload",
    target: "omori",
    name: "cheats",
    patch: () => {
        const fs = require("fs");
        const SAVES = "/game/save";
        const BACKUPS = "/data/cheat-backups";

        // Off at every launch, so a forgotten cheat cannot affect a later session.
        const on = { noDamage: false, juice: false, oneHit: false, noEncounters: false, walls: false };
        let speed = 1;
        let open = false;
        let showAll = false;
        let backedUp = false;

        //-------------------------------------------------------------------
        // Backups
        //-------------------------------------------------------------------
        const list = (path) => (fs.existsSync(path) ? fs.readdirSync(path).filter(Boolean) : []);
        const isSave = (name) => name.endsWith(".rpgsave") || name === "TITLEDATA";

        const backup = (label) => {
            const names = list(SAVES).filter(isSave);
            if (!names.length) return null;
            const folder = `${BACKUPS}/${new Date().toISOString().replace(/[:.]/g, "-")}${label}`;
            fs.mkdirSync(folder);
            for (const name of names) fs.writeFileSync(`${folder}/${name}`, fs.readFileSync(`${SAVES}/${name}`));
            return folder;
        };

        // Copies the saves once per session. A failed copy blocks the cheat.
        const beforeCheat = () => {
            if (backedUp) return;
            backup("");
            backedUp = true;
        };

        const restore = (folder) => {
            const names = list(`${BACKUPS}/${folder}`).filter(isSave);
            if (!names.length) throw new Error("The backup is empty.");
            backup("-before-undo");
            for (const name of names) fs.writeFileSync(`${SAVES}/${name}`, fs.readFileSync(`${BACKUPS}/${folder}/${name}`));
            // Remove saves that did not exist at the time of the backup.
            for (const name of list(SAVES)) if (isSave(name) && !names.includes(name)) fs.unlinkSync(`${SAVES}/${name}`);
            location.reload();
        };

        //-------------------------------------------------------------------
        // Battles that the story controls
        //-------------------------------------------------------------------
        const ABORT = 340, GAME_OVER = 353, APPEAR = 335, TRANSFORM = 336, COMMON_EVENT = 117;
        const commandCodes = (commands, codes = new Set(), seen = new Set()) => {
            for (const { code, parameters } of commands) {
                codes.add(code);
                if (code !== COMMON_EVENT || seen.has(parameters[0])) continue;
                seen.add(parameters[0]);
                const event = $dataCommonEvents[parameters[0]];
                if (event) commandCodes(event.list, codes, seen);
            }
            return codes;
        };
        const troopKinds = {};
        const troopKind = () => {
            const id = $gameTroop._troopId;
            if (!troopKinds[id]) {
                // YEP_BaseTroopEvents adds the pages of one base troop to every
                // battle. Those pages say nothing about this battle.
                const shared = $dataTroops[Yanfly.Param.BaseTroopID]?.pages || [];
                const pages = ($gameTroop.troop()?.pages || []).filter((page) => !shared.includes(page));
                const has = (code) => pages.some((page) => commandCodes(page.list).has(code));
                const scripted = has(ABORT) || has(GAME_OVER);
                const phases = pages.some((page) => page.conditions.enemyValid && page.conditions.enemyHp > 0);
                troopKinds[id] = { scripted, phased: scripted || phases || has(APPEAR) || has(TRANSFORM) };
            }
            return troopKinds[id];
        };

        //-------------------------------------------------------------------
        // Hooks for the switches
        //-------------------------------------------------------------------
        const wrap = (type, name, make) => {
            type.prototype[name] = make(type.prototype[name]);
        };
        wrap(Game_Action, "executeHpDamage", (original) => function (target, value) {
            if (value > 0 && target.isActor() && on.noDamage && !troopKind().scripted) value = 0;
            if (value > 0 && target.isEnemy() && this.subject().isActor() && on.oneHit && !troopKind().phased) {
                value = Math.max(value, target.hp);
            }
            return original.call(this, target, value);
        });
        wrap(Game_Action, "executeMpDamage", (original) => function (target, value) {
            return original.call(this, target, value > 0 && target.isActor() && on.juice ? 0 : value);
        });
        wrap(Game_Actor, "skillMpCost", (original) => function (skill) {
            return on.juice ? 0 : original.call(this, skill);
        });
        wrap(Game_Player, "canEncounter", (original) => function () {
            return !on.noEncounters && original.call(this);
        });
        wrap(Game_Event, "chaseConditions", (original) => function (distance) {
            return !on.noEncounters && original.call(this, distance);
        });
        wrap(Game_Player, "isThrough", (original) => function () {
            return on.walls || original.call(this);
        });

        const updateScene = SceneManager.updateScene;
        SceneManager.updateScene = function () {
            if (open) return;
            updateScene.call(this);
            // Advance the input with each extra step. Otherwise one press
            // counts once per step.
            for (let i = 1; i < speed && !this.isSceneChanging() && this._scene; i++) {
                this.updateInputData();
                updateScene.call(this);
            }
        };

        // Record what the party has held, because the game keeps no such list.
        const seen = () => ($gameSystem._cheatSeen ||= { item: {}, weapon: {}, armor: {} });
        const kindOf = (item) => (DataManager.isItem(item) ? "item" : DataManager.isWeapon(item) ? "weapon" : "armor");
        wrap(Game_Party, "gainItem", (original) => function (item, amount, ...rest) {
            if (item && amount > 0) seen()[kindOf(item)][item.id] = true;
            return original.call(this, item, amount, ...rest);
        });

        //-------------------------------------------------------------------
        // Actions
        //-------------------------------------------------------------------
        const hasGame = () => !!($gameParty && $gameMap && $gameMap.mapId() > 0) && !/Title|Boot/.test(SceneManager._scene.constructor.name);
        const party = () => $gameParty.members();
        const inBattle = () => $gameParty.inBattle();

        const heal = () => {
            for (const actor of party()) {
                if (actor.isDead()) actor.removeState(actor.deathStateId());
                actor.setHp(actor.mhp);
                actor.setMp(actor.mmp);
            }
        };
        const setLevel = (actor, level) => actor.changeLevel(level.clamp(1, actor.maxLevel()), false);
        // These values fit the game's three-digit status windows.
        const STAT_TARGETS = [999, 999, 255, 255, 255, 255, 255, 255];
        const maxStats = (actor) => {
            STAT_TARGETS.forEach((target, id) => {
                const missing = Math.min(target, actor.paramMax(id)) - actor.param(id);
                if (missing > 0) actor.addParam(id, Math.ceil(missing / (actor.paramRate(id) * actor.paramBuffRate(id) || 1)));
            });
            actor.refresh();
        };
        const EMOTIONS = { Happy: [6, 7, 8], Sad: [10, 11, 12], Angry: [14, 15, 16] };
        const setEmotion = (actor, name) => {
            const steps = EMOTIONS[name] || [];
            const reached = steps.findIndex((id) => actor.isStateAffected(id));
            const next = steps[Math.min(reached + 1, steps.length - 1)];
            if (next && !actor.isStateAddable(next) && reached < 0) return false;
            if (next && actor.isStateAffected(next)) return true;
            if (next && !actor.isStateAddable(next)) return false;
            for (const id of Object.values(EMOTIONS).flat()) if (actor.isStateAffected(id)) actor.removeState(id);
            if (next) actor.addState(next);
            return true;
        };
        const canSave = () => SceneManager._scene instanceof Scene_Map && !inBattle() && $gameMap.mapId() !== 999 &&
            !$gameMap.isEventRunning() && !$gameMessage.isBusy() && $gamePlayer.canMove();

        const STORY_NOTE = /<(Album|Blackletter|BlackLetterClue|HideInMenu|gacha)/i;
        const realName = (item) => item && item.name && !/^[-=\/<\[]/.test(item.name.trim());
        const catalog = {
            item: () => $dataItems.filter((i) => realName(i) && i.itypeId === 1 && !STORY_NOTE.test(i.note)),
            weapon: () => $dataWeapons.filter(realName),
            armor: () => $dataArmors.filter(realName),
        };
        const isKnown = (kind, item) => seen()[kind][item.id] || $gameParty.hasItem(item, true);
        const learnable = (actor) => {
            const level = (id) => actor.currentClass().learnings.find((entry) => entry.skillId === id)?.level;
            return actor.currentClass().learnings.map((entry) => $dataSkills[entry.skillId])
                .filter((skill, i, all) => realName(skill) && all.indexOf(skill) === i && !actor.isLearnedSkill(skill.id))
                .map((skill) => ({ skill, reached: level(skill.id) <= actor.level }));
        };

        //-------------------------------------------------------------------
        // Panel
        //-------------------------------------------------------------------
        const make = (tag, className, text) => {
            const element = document.createElement(tag);
            if (className) element.className = className;
            if (text !== undefined) element.textContent = text;
            return element;
        };
        const panel = make("div", "cheats");
        panel.hidden = true;
        document.body.appendChild(panel);
        // The game listens on the document, so keep panel touches away from it.
        for (const type of ["touchstart", "touchmove", "touchend", "mousedown", "mouseup", "pointerdown", "wheel"]) {
            panel.addEventListener(type, (event) => event.stopPropagation());
        }

        let tab = "Main";
        let status = "";
        let selectedActor = 0;

        const act = (name, action) => {
            try {
                beforeCheat();
                const result = action();
                status = result === false ? `${name}: not possible for this character now.` : `${name}: done.`;
            } catch (error) {
                console.error("cheat failed", name, error);
                status = `${name} failed: ${error.message || error}`;
            }
            render();
        };
        const button = (parent, text, action, enabled = true) => {
            const element = make("button", "", text);
            element.disabled = !enabled;
            element.addEventListener("click", action);
            parent.appendChild(element);
            return element;
        };
        const row = (label) => {
            const element = make("div", "row");
            if (label) element.appendChild(make("span", "label", label));
            body.appendChild(element);
            return element;
        };
        const toggle = (key, label, blocked) => {
            const element = row(label + (blocked ? " (blocked in this battle)" : ""));
            const control = button(element, on[key] ? "On" : "Off", () => act(label, () => { on[key] = !on[key]; }));
            control.classList.toggle("on", on[key]);
        };
        const note = (text) => body.appendChild(make("p", "note", text));
        const actorPicker = () => {
            const element = row("Character");
            party().forEach((actor, index) => {
                button(element, actor.name(), () => { selectedActor = index; render(); }).classList.toggle("on", index === selectedActor);
            });
            return party()[selectedActor] || party()[0];
        };

        let body;
        const tabs = {
            Main() {
                const kind = inBattle() ? troopKind() : {};
                toggle("noDamage", "No damage to the party", kind.scripted);
                toggle("juice", "Unlimited Juice");
                toggle("oneHit", "One-hit wins", kind.phased);
                toggle("noEncounters", "No random or chasing encounters");
                toggle("walls", "Walk through walls");
                note("Warning: walking through walls can skip events and break a save.");
                const speeds = row("Game speed");
                for (const value of [1, 2, 4]) {
                    button(speeds, `${value}x`, () => act("Game speed", () => { speed = value; })).classList.toggle("on", speed === value);
                }
                const actions = row("Now");
                button(actions, "Heal the party", () => act("Heal", heal));
                button(actions, "Save here", () => { close(); $gameMap._interpreter.callSaveMenu(true, false); }, canSave());
                const money = row(`Money: ${$gameParty.gold()}`);
                for (const value of [-1000, -100, 100, 1000, 10000]) {
                    button(money, `${value > 0 ? "+" : ""}${value}`, () => act("Money", () => $gameParty.gainGold(value)));
                }
            },
            Party() {
                const actor = actorPicker();
                const level = row(`Level: ${actor.level} of ${actor.maxLevel()}`);
                for (const value of [-5, -1, 1, 5]) {
                    button(level, `${value > 0 ? "+" : ""}${value}`, () => act("Level", () => setLevel(actor, actor.level + value)), actor.maxLevel() > 1);
                }
                button(row("Stats"), "Maximum stats", () => act("Stats", () => maxStats(actor)));
                const emotion = row("Emotion");
                for (const name of ["Neutral", ...Object.keys(EMOTIONS)]) {
                    button(emotion, name, () => act(name, () => setEmotion(actor, name)), inBattle());
                }
                note(inBattle() ? "Choose the same emotion again to make it stronger." : "Emotions work only in battle.");
            },
            Items() {
                spoilerSwitch();
                let hidden = 0;
                for (const [kind, title] of [["item", "Items"], ["weapon", "Weapons"], ["armor", "Charms"]]) {
                    body.appendChild(make("h3", "", title));
                    for (const item of catalog[kind]()) {
                        if (!showAll && !isKnown(kind, item)) { hidden++; continue; }
                        const element = row(`${item.name}: ${$gameParty.numItems(item)}`);
                        for (const count of [1, 10]) button(element, `+${count}`, () => act(item.name, () => $gameParty.gainItem(item, count)));
                    }
                }
                if (hidden) note(`${hidden} names are hidden, because this save has no record of them.`);
                note("Key items are not listed, because they control the story.");
            },
            Skills() {
                const actor = actorPicker();
                spoilerSwitch();
                const skills = learnable(actor);
                const shown = skills.filter((entry) => showAll || entry.reached);
                for (const { skill } of shown) button(row(skill.name), "Learn", () => act(skill.name, () => actor.learnSkill(skill.id)));
                if (shown.length < skills.length) note(`${skills.length - shown.length} skill names are hidden, because this level has not reached them.`);
                if (!skills.length) note("This character knows every skill of the class.");
            },
            Undo() {
                note("Cheats copy your saves before the first cheat of each session. A restore replaces all save files with that copy, then returns to the title screen. Progress since then is lost, but the current files are copied first.");
                const folders = list(BACKUPS).sort().reverse();
                if (!folders.length) note("There are no backups yet.");
                for (const folder of folders) {
                    const time = new Date(folder.slice(0, 24).replace(/T(\d\d)-(\d\d)-(\d\d)-(\d+)Z/, "T$1:$2:$3.$4Z"));
                    const control = button(row(time.toLocaleString() + (folder.endsWith("undo") ? " (before an undo)" : "")), "Restore", () => {
                        // The second press confirms.
                        if (control.dataset.armed) {
                            try { restore(folder); } catch (error) { status = `Restore failed: ${error.message || error}`; render(); }
                        } else {
                            control.dataset.armed = "1";
                            control.textContent = "Press again to restore";
                        }
                    });
                }
            },
        };
        const spoilerSwitch = () => {
            button(row("Show all (spoilers)"), showAll ? "On" : "Off", () => { showAll = !showAll; render(); }).classList.toggle("on", showAll);
        };

        // Rebuilds the panel and keeps the scroll position and the focus.
        const render = () => {
            const buttons = () => [...panel.querySelectorAll("button")];
            const focus = buttons().indexOf(document.activeElement);
            const scroll = body?.scrollTop || 0;
            panel.replaceChildren();
            const head = make("div", "head");
            panel.appendChild(head);
            for (const name of Object.keys(tabs)) {
                button(head, name, () => { tab = name; status = ""; body.scrollTop = 0; render(); }, name === "Undo" || hasGame()).classList.toggle("on", tab === name);
            }
            button(head, "Close", close);
            panel.appendChild(make("div", "status", status || "The game is paused."));
            body = make("div", "body");
            panel.appendChild(body);
            tabs[tab]();
            body.scrollTop = scroll;
            buttons()[focus]?.focus({ preventScroll: true });
        };

        function show() {
            if (open || !SceneManager._scene) return;
            nwcompat.releaseControls();
            open = true;
            status = "";
            if (!hasGame()) tab = "Undo";
            else if (tab === "Undo") tab = "Main";
            render();
            panel.hidden = false;
        }
        function close() {
            open = false;
            panel.hidden = true;
            // A button that closed the panel must not also act in the game.
            Input.clear();
            TouchInput.clear();
        }
        const flip = () => (open ? close() : show());

        const opener = make("button", "cheats-open", "Cheats");
        opener.addEventListener("click", flip);
        for (const type of ["touchstart", "touchend", "mousedown", "pointerdown"]) opener.addEventListener(type, (event) => event.stopPropagation());
        document.querySelector(".nwcompat-gamepad").appendChild(opener);

        //-------------------------------------------------------------------
        // Keyboard and controller
        //-------------------------------------------------------------------
        const move = (step) => {
            const all = [...panel.querySelectorAll("button:not(:disabled)")];
            const index = all.indexOf(document.activeElement);
            const next = all[(index + step + all.length) % all.length];
            next?.focus();
            next?.scrollIntoView({ block: "nearest" });
        };
        window.addEventListener("keydown", (event) => {
            if (event.code === "Backquote") flip();
            else if (!open) return;
            else if (event.code === "Escape" || event.code === "KeyX") close();
            else if (event.code === "ArrowDown" || event.code === "ArrowRight") move(1);
            else if (event.code === "ArrowUp" || event.code === "ArrowLeft") move(-1);
            else if (event.code === "Enter" || event.code === "KeyZ") document.activeElement?.click();
            event.preventDefault();
            event.stopImmediatePropagation();
        }, true);

        const LEFT_STICK = 10, RIGHT_STICK = 11;
        let held = {};
        const poll = () => {
            requestAnimationFrame(poll);
            const now = {};
            for (const pad of navigator.getGamepads()) {
                if (!pad) continue;
                const pressed = (index) => !!pad.buttons[index]?.pressed;
                now.flip ||= pressed(LEFT_STICK) && pressed(RIGHT_STICK);
                now.ok ||= pressed(0);
                now.back ||= pressed(1);
                now.previous ||= pressed(12) || pressed(14) || pad.axes[1] < -0.5;
                now.next ||= pressed(13) || pressed(15) || pad.axes[1] > 0.5;
            }
            const hit = (name) => now[name] && !held[name];
            const wasOpen = open;
            if (hit("flip")) flip();
            else if (wasOpen && hit("back")) close();
            else if (wasOpen && hit("ok")) document.activeElement?.click();
            else if (wasOpen && hit("previous")) move(-1);
            else if (wasOpen && hit("next")) move(1);
            held = now;
        };
        poll();

        // The Simulator tests read this object.
        nwcompat.cheats = { on, show, close, setLevel, maxStats, setEmotion, troopKind, catalog, isKnown, learnable, canSave };
    },
});
