// Copy the user's own Steam install into the ignored game/ folder.
// The Steam folder is only read. The script never prints the key.
// Usage: node scripts/prepare-game.mjs
// If OMORI is in another Steam library, such as an external drive, set
// STEAM_LIBRARY to the folder that contains steamapps/.
import { execFileSync } from "node:child_process";
import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";

const root = path.resolve(import.meta.dirname, "..");
const steam = path.join(process.env.HOME, "Library/Application Support/Steam");
const library = process.env.STEAM_LIBRARY || steam;
const source = path.join(library, "steamapps/common/OMORI/OMORI.app/Contents/Resources/app.nw");
const output = path.join(root, "game");
const www = path.join(output, "www");

const manifestFile = path.join(library, "steamapps/appmanifest_1150690.acf");
if (!fs.existsSync(manifestFile)) {
    throw new Error("OMORI is not in this Steam library. Install it in Steam, or set STEAM_LIBRARY.");
}
const manifest = fs.readFileSync(manifestFile, "utf8");
if (!/"StateFlags"\s+"4"/.test(manifest)) throw new Error("Steam has not finished the OMORI download.");

function decrypts(key) {
    const data = fs.readFileSync(path.join(source, "data/System.KEL"));
    const cipher = crypto.createDecipheriv("aes-256-ctr", key, data.subarray(0, 16));
    const text = Buffer.concat([cipher.update(data.subarray(16)), cipher.final()]).toString("utf8");
    try {
        return "gameTitle" in JSON.parse(text.replace(/^\ufeff/, ""));
    } catch {
        return false;
    }
}

// Steam keeps one shard of app info for each low byte of an ID, and the
// launch argument can be in any of them. Older clients use a single file.
function findKey() {
    const cache = path.join(steam, "appcache");
    const shards = path.join(cache, "appinfo");
    const files = [path.join(cache, "appinfo.vdf")];
    if (fs.existsSync(shards)) files.push(...fs.readdirSync(shards).map((name) => path.join(shards, name)));
    for (const file of files.filter((name) => fs.existsSync(name))) {
        for (const match of fs.readFileSync(file).toString("latin1").matchAll(/--([0-9a-f]{32})/g)) {
            if (decrypts(match[1])) return match[1];
        }
    }
    throw new Error("No launch argument in the Steam cache decrypts the game.");
}

const key = findKey();
fs.mkdirSync(output, { recursive: true });
if (!fs.existsSync(www)) {
    // -c clones the files, so the copy uses no extra disk space on APFS.
    execFileSync("cp", ["-cR", source, www]);
}
for (const name of fs.readdirSync(path.join(www, "js/libs"))) {
    if (/\.(node|dll|lib|so|dylib)$/.test(name)) fs.rmSync(path.join(www, "js/libs", name));
}

// WKWebView failed to decode VP9 in the spike, so convert only VP9 movies.
// The game still asks for the .webm name; the app serves the .mp4 beside it.
const movies = path.join(www, "movies");
for (const name of fs.readdirSync(movies).filter((file) => file.endsWith(".webm"))) {
    const file = path.join(movies, name);
    const target = file.replace(/\.webm$/, ".mp4");
    const codec = execFileSync("ffprobe", ["-v", "error", "-select_streams", "v:0",
        "-show_entries", "stream=codec_name", "-of", "csv=p=0", file]).toString().trim();
    if (codec !== "vp9" || fs.existsSync(target)) continue;
    execFileSync("ffmpeg", ["-v", "error", "-y", "-i", file, "-c:v", "libx264", "-crf", "16",
        "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", target]);
    console.log("Converted one VP9 movie to H.264.");
}
fs.writeFileSync(path.join(output, "key.txt"), key, { mode: 0o600 });
console.log("Game files are ready in game/.");
