#!/usr/bin/env node
// Sets VSCodium up from editor/: builds settings.json and keybindings.json, installs the extensions in
// extensions.txt and extensions/, and keeps VSCodium patched. See README.md.
//
//   setup.mjs           all of it
//   setup.mjs --build   only settings.json and keybindings.json, after a change in settings/, keybindings/ or css/
//   setup.mjs --fixup   only the patches, which updates undo; vscodium-extensions-fixup.path runs it
//   setup.mjs --local   only extensions/, packed and installed, after a change there
//   --force             builds over a change made in VSCodium's UI, which drops it
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const HERE = path.dirname(new URL(import.meta.url).pathname);
const HOME = os.homedir();
const XDG = process.env.XDG_CONFIG_HOME ?? path.join(HOME, ".config");
const EXT_DIR = path.join(HOME, ".vscode-oss", "extensions");
const APP_DIR = "/opt/vscodium-bin/resources/app/out";

// Custom UI Style's imports share one module, so an error in one stops those after it.
const WINDOW = [
  "neo-tree-startup.js",
  "lualine-offset.js",
  "nbvim-bars.js",
  "nbvim-act.js",
  "workbench-layout.js",
];
// biome-ignore lint/suspicious/noTemplateCurlyInString: Custom UI Style's own variable, kept literal
const ANIMATIONS = "file://${userHome}/.vscode-oss/vscode-animations.js";
// Written into settings.json at runtime, by <leader>lh in nvim and rofi's thememode.sh; a build keeps their value.
const KEEP = ["editor.inlayHints.enabled", "workbench.colorTheme", "workbench.iconTheme"];
const INDENT = "  ";

const COLOURS = { INFO: "34", WARN: "33", ERRO: "91", RCMD: "32" };

function log(level, message) {
  const now = new Date();
  const pad = (n) => String(n).padStart(2, "0");
  const date = `${now.getFullYear()}-${pad(now.getMonth() + 1)}-${pad(now.getDate())}`;
  const time = `${pad(now.getHours())}:${pad(now.getMinutes())}:${pad(now.getSeconds())}`;
  // Only on a terminal: run by the systemd unit, escape codes would land in the journal as text.
  const paint = (codes, text) => (process.stdout.isTTY ? `${codes}${text}\x1b[0m` : text);
  console.log(
    `${paint("\x1b[2m", `[${date} ${time}]`)} ${paint(`\x1b[${COLOURS[level]}m\x1b[1m`, `[${level}]`)}: ${message}`,
  );
}

const info = (message) => log("INFO", message);
const warn = (message) => log("WARN", message);
const cmd = (message) => log("RCMD", message);

function fail(message) {
  log("ERRO", message);
  process.exit(1);
}

// JSONC, read by position.
// JSONC, read by position, since rewriting a parsed file would lose the user's comments.
function trivia(text, start) {
  let i = start;
  for (;;) {
    while (i < text.length && /\s/.test(text[i])) i++;
    if (text.startsWith("//", i)) {
      const end = text.indexOf("\n", i);
      i = end < 0 ? text.length : end;
    } else if (text.startsWith("/*", i)) i = text.indexOf("*/", i) + 2;
    else return i;
  }
}

function stringEnd(text, start) {
  for (let i = start + 1; i < text.length; i++) {
    if (text[i] === "\\") i++;
    else if (text[i] === '"') return i + 1;
  }
  fail("unterminated string");
}

function parse(text) {
  let out = "";
  for (let i = 0; i < text.length; ) {
    const next = trivia(text, i);
    if (next !== i) {
      out += " ";
      i = next;
    } else if (text[i] === '"') {
      const end = stringEnd(text, i);
      out += text.slice(i, end);
      i = end;
    } else out += text[i++];
  }
  return JSON.parse(out.replace(/,(\s*[}\]])/g, "$1"));
}

// Custom UI Style takes an object of selectors. Rules here are plain: no nesting, no at-rules.
function cssRules(file) {
  const rules = {};
  const text = fs.readFileSync(file, "utf8").replace(/\/\*[\s\S]*?\*\//g, "");
  for (const [, selector, body] of text.matchAll(/([^{}]+)\{([^{}]*)\}/g)) {
    rules[selector.trim().replace(/\s+/g, " ")] = body.trim().replace(/\s+/g, " ");
  }
  return rules;
}

function newest(extDir, id) {
  const dirs = fs.existsSync(extDir)
    ? fs.readdirSync(extDir).filter((name) => name.startsWith(`${id}-`))
    : [];
  const last = dirs.sort((a, b) => a.localeCompare(b, undefined, { numeric: true })).at(-1);
  return last ? path.join(extDir, last) : null;
}

function patch(file, change) {
  const text = fs.readFileSync(file, "utf8");
  const next = change(text);
  if (next !== null && next !== text) fs.writeFileSync(file, next);
  return next !== null;
}

function link(target, file) {
  fs.rmSync(file, { force: true });
  fs.symlinkSync(target, file);
}

function checksum(value) {
  const rest = Array.isArray(value)
    ? value
    : Object.fromEntries(Object.entries(value).filter(([key]) => !KEEP.includes(key)));
  const sorted = (v) =>
    v && typeof v === "object" && !Array.isArray(v)
      ? Object.fromEntries(
          Object.keys(v)
            .sort()
            .map((k) => [k, sorted(v[k])]),
        )
      : Array.isArray(v)
        ? v.map(sorted)
        : v;
  return createHash("sha256")
    .update(JSON.stringify(sorted(rest)))
    .digest("hex");
}

// The lines inside a part's outer brackets, comments and all.
function partLines(file) {
  const lines = fs.readFileSync(file, "utf8").trimEnd().split("\n");
  parse(lines.join("\n"));
  return lines.slice(1, -1);
}

function files(dir, ext) {
  return fs.existsSync(dir)
    ? fs
        .readdirSync(dir)
        .filter((f) => f.endsWith(ext))
        .sort()
        .map((f) => path.join(dir, f))
    : [];
}

function label(file) {
  return `${INDENT}// ---- ${path.relative(HERE, file)}`;
}

// VSCodium writes into both files when something is changed in its UI; a build stops rather than drop that.
function current(file, built, force) {
  const old = fs.existsSync(file) ? fs.readFileSync(file, "utf8") : "";
  const value = old.trim() ? parse(old) : null;
  const mark = old.match(/^\/\/ sha256 ([0-9a-f]{64})$/m)?.[1];
  if (value && mark !== checksum(value) && !force) {
    const changed = Array.isArray(built)
      ? value
          .filter((k) => !built.some((b) => JSON.stringify(b) === JSON.stringify(k)))
          .map((k) => JSON.stringify(k))
      : Object.keys({ ...value, ...built }).filter(
          (k) => !KEEP.includes(k) && JSON.stringify(value[k]) !== JSON.stringify(built[k]),
        );
    fail(
      `${file} was changed in VSCodium since it was built. Move what should stay into a part, then run\n` +
        `setup.mjs --build --force, which drops the rest:\n  ${changed.join("\n  ")}`,
    );
  }
  return { old, value };
}

function write(file, old, lines, brackets, built) {
  const header = [
    "// Built by setup.mjs from the parts next to it; edit those and run setup.mjs --build.",
    `// sha256 ${checksum(built)}`,
  ];
  const text = `${[...header, brackets[0], ...lines, brackets[1]].join("\n")}\n`;
  if (JSON.stringify(parse(text)) !== JSON.stringify(built))
    fail(`${file}: the result does not read back as built`);
  if (text === old) return info(`Unchanged: ${file}`);
  fs.writeFileSync(file, text);
  info(`Wrote: ${file}`);
}

function sheet(folder) {
  return Object.assign({}, ...files(path.join(HERE, folder), ".css").map(cssRules));
}

function buildSettings(force) {
  const lines = files(path.join(HERE, "settings"), ".jsonc").flatMap((file) => [
    label(file),
    ...partLines(file),
    "",
  ]);
  const built = {
    "custom-ui-style.external.imports": [
      // biome-ignore lint/suspicious/noTemplateCurlyInString: Custom UI Style's own variable, kept literal
      ...WINDOW.map((file) => `file://${path.join(HERE, "window", file).replace(HOME, "${userHome}")}`),
      ANIMATIONS,
    ],
    "custom-ui-style.stylesheet": sheet("css"),
    "custom-ui-style.webview.stylesheet": sheet("css/webview"),
  };
  lines.push(`${INDENT}// ---- css/ and window/, for Custom UI Style`);
  for (const [key, value] of Object.entries(built))
    lines.push(
      `${INDENT}${JSON.stringify(key)}: ${JSON.stringify(value, null, 2).replace(/\n/g, `\n${INDENT}`)},`,
    );
  const file = path.join(HERE, "settings.json");
  let value = parse(`{\n${lines.join("\n")}\n}`);
  const { old, value: now } = current(file, value, force);
  const kept = KEEP.filter(
    (key) => now && key in now && JSON.stringify(now[key]) !== JSON.stringify(value[key]),
  );
  if (kept.length) {
    const own = (line) => kept.some((key) => line.startsWith(`${INDENT}${JSON.stringify(key)}:`));
    lines.splice(0, lines.length, ...lines.filter((line) => !own(line)));
    lines.push(`${INDENT}// ---- written at runtime (KEEP in setup.mjs)`);
    for (const key of kept) lines.push(`${INDENT}${JSON.stringify(key)}: ${JSON.stringify(now[key])},`);
    value = parse(`{\n${lines.join("\n")}\n}`);
  }
  write(file, old, lines, "{}", value);
}

// Later keys win, so the parts go in file name order.
function buildKeybindings(force) {
  const lines = files(path.join(HERE, "keybindings"), ".jsonc").flatMap((file) => [
    label(file),
    ...partLines(file),
    "",
  ]);
  lines.pop();
  // VSCodium's keybindings.json has never been shown trailing commas; one stays only before another entry.
  const code = lines.flatMap((line, i) => (line.trim() && !line.trim().startsWith("//") ? [i] : []));
  code.forEach((i, n) => {
    const next = code[n + 1];
    if (next === undefined || "}]".includes(lines[next].trim()[0]))
      lines[i] = lines[i].trimEnd().replace(/,$/, "");
  });
  const file = path.join(HERE, "keybindings.json");
  const value = parse(`[\n${lines.join("\n")}\n]`);
  const { old } = current(file, value, force);
  write(file, old, lines, "[]", value);
}

// Their output is noise (npm notices, deprecation warnings) unless they fail.
function run(program, args, cwd) {
  cmd(`${program} ${args.join(" ")}`);
  try {
    execFileSync(program, args, { cwd, stdio: "pipe" });
  } catch (e) {
    fail(`${program} failed: ${String(e.stderr ?? "").trim() || e.message}`);
  }
}

function install() {
  info("Installing the extensions...");
  const wanted = fs.readFileSync(path.join(HERE, "extensions.txt"), "utf8").split("\n");
  for (const id of wanted.map((line) => line.trim()).filter((line) => line && !line.startsWith("#")))
    run("codium", ["--install-extension", id]);
  installLocal();
}

function installLocal() {
  info("Packing and installing extensions/...");
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "editor-extension-"));
  const vsix = path.join(dir, "extension.vsix");
  run(
    "npx",
    [
      "--yes",
      "@vscode/vsce",
      "package",
      "--no-dependencies",
      "--allow-star-activation",
      "--allow-missing-repository",
      "--skip-license",
      "-o",
      vsix,
    ],
    path.join(HERE, "extensions"),
  );
  run("codium", ["--install-extension", vsix, "--force"]);
  fs.rmSync(dir, { recursive: true });
}

// Extension updates and VSCodium upgrades undo everything below, so the units run it again each time.

// Custom UI Style restarts VSCodium bare, which opens an empty window as window.restoreWindows is
// "none". This passes it the open folder and saved files, and the same user data dir, which
// VSCODE_CODE_CACHE_PATH (<dir>/CachedData/<commit>) lies in. V stands for the bundle's vscode module.
const REOPEN = `\${${String.raw`/*fixup:reopen*/(()=>{const _P=require("node:path"),_q=s=>"'"+s.replaceAll("'","'\\''")+"'",_c=process.env.VSCODE_CODE_CACHE_PATH,_a=_c?["--user-data-dir",_P.dirname(_P.dirname(_c))]:[],_g=V.window.tabGroups,_on=_g.activeTabGroup.activeTab;for(const _f of V.workspace.workspaceFolders??[])_a.push(_f.uri.fsPath);for(const _t of _g.all.flatMap(x=>x.tabs).sort((x,y)=>(x===_on)-(y===_on))){const _u=_t.input?.uri;_u?.scheme==="file"&&!_t.isDirty&&_a.push(_u.fsPath)}return _a.map(_q).join(" ")})()`}}`;

function patchCustomUi(dir) {
  const file = path.join(dir, "dist", "index.js");
  // It asks Yes/No before its first patch and after every upgrade; reloadWithoutPrompting covers the restart.
  patch(file, (text) => {
    if (!text.includes("D(e,`Yes`,`No`)") && !text.includes("Promise.resolve(`Yes`)")) {
      warn("Custom UI Style changed its prompt; answer it in VSCodium by hand.");
    }
    return text.replace("D(e,`Yes`,`No`)", "Promise.resolve(`Yes`)");
  });
  const reopened = patch(file, (text) => {
    if (text.includes("/*fixup:reopen*/")) return text;
    const vscode = text.match(/(\w+)\.workspace\.getConfiguration\(/)?.[1];
    const restart = /(=Number\(process\.env\.VSCODE_PID\);.*?done\s*)"\$\{(\w+)\}"/s;
    if (!vscode || !restart.test(text)) return null;
    const args = REOPEN.replaceAll("V.", `${vscode}.`);
    return text.replace(restart, (_, head, binary) => `${head}"\${${binary}}" ${args}`);
  });
  if (!reopened) warn("Custom UI Style changed its restart; it reopens an empty window.");
}

// As in noice.nvim. Custom UI Style cannot patch this one: the affinity setting runs vscode-neovim in
// its own extension host, where Custom UI Style misses it.
function patchCmdlineTitles(dir) {
  patch(path.join(dir, "dist", "extension.js"), (text) =>
    text
      .replace(/`\$\{[A-Za-z0-9_.]+\.SEARCH_(FORWARD|BACKWARD)\} [A-Za-z]+ Search:`/g, "`Search`")
      .replace(/`\$\{[A-Za-z0-9_.]+\.COMMAND\} VIM Command Line:`/g, "`Cmdline`"),
  );
}

// VSCodium restores the sidebar as it was left, and draws it before neo-tree can close it. The workbench
// starts with it hidden, set where it reads the layout from storage, and the main process draws its
// skeleton of the window without one. Custom UI Style rebuilds both from untouched copies, so those
// are patched as well.
function hideSidebar(file) {
  const main = file.includes("workbench.desktop.main");
  const pattern = main
    ? /,(?=this\.isVisible\("workbench\.parts\.sidebar"\)\)\{let \w+=this\.storageService\.get\(\w+\.activeViewletSettingsKey.{0,1200}?this\.stateModel\.setRuntimeValue\((\w+)\.SIDEBAR_HIDDEN,!0\))/s
    : /(\w+)\?\w+\.layoutInfo\.workspaces\[\1\.id\]\?\.sideBarVisible===!1\?(\w+)=0:\2=[\w.|]+?DEFAULT_BAR_WIDTH:\2=0/;
  const patched = patch(file, (text) => {
    if (text.includes("/*fixup:nosidebar*/")) return text;
    if (!pattern.test(text)) return null;
    return text.replace(pattern, (...m) =>
      main
        ? `,this.stateModel.setRuntimeValue(${m[1]}.SIDEBAR_HIDDEN,!0)/*fixup:nosidebar*/,`
        : `${m[2]}=0/*fixup:nosidebar*/`,
    );
  });
  if (!patched) warn(`VSCodium changed ${file}; the sidebar shows at startup.`);
}

// With hot exit off, quitting asks to save every modified document, scratchpads too, though they never count
// as dirty: so it asks for each Interactive Window, which iw only sends cells to. They are dropped instead,
// with their backups, as closing one's tab would.
function dropScratchpads(file) {
  const pattern =
    /let (\w+)=(\w+)\.filter\((\w+)=>!(\w+)\.includes\(\3\)\);(?=if\(\w+\)return this\.environmentService\.isExtensionDevelopment\?\(this\.logService\.error\(`\[backup tracker\] error creating backups)/;
  const patched = patch(file, (text) => {
    if (text.includes("/*fixup:scratchpad*/")) return text;
    if (!pattern.test(text)) return null;
    // 4 is WorkingCopyCapabilities.Scratchpad
    return text.replace(
      pattern,
      (all, left) =>
        `${all}/*fixup:scratchpad*/{let _s=${left}.filter(_w=>_w.capabilities&4);if(_s.length){await this.discardBackupsBeforeShutdown(_s);${left}=${left}.filter(_w=>!_s.includes(_w));if(!${left}.length)return!1}}`,
    );
  });
  if (!patched) warn(`VSCodium changed ${file}; quitting asks to save each Interactive Window.`);
}

// VSCodium checks its files against product.json at startup and calls itself corrupt when one differs.
// Custom UI Style updates the sums when it patches, but the patches above come after.
function updateChecksum(appDir) {
  const file = path.join(appDir, "..", "product.json");
  const name = "vs/workbench/workbench.desktop.main.js";
  const product = JSON.parse(fs.readFileSync(file, "utf8"));
  if (!product.checksums?.[name]) return;
  const hash = createHash("sha256")
    .update(fs.readFileSync(path.join(appDir, name)))
    .digest("base64");
  const digest = hash.replace(/=+$/, "");
  if (product.checksums[name] === digest) return;
  product.checksums[name] = digest;
  fs.writeFileSync(file, JSON.stringify(product, null, "\t"));
}

function writable(file) {
  try {
    fs.accessSync(file, fs.constants.W_OK);
    return true;
  } catch {
    return false;
  }
}

function fixup() {
  const extDir = EXT_DIR;
  const appDir = APP_DIR;
  const animations = newest(extDir, "brandonkirbyson.vscode-animations");
  if (animations) {
    link(path.join(animations, "dist", "updateHandler.js"), path.join(extDir, "..", "vscode-animations.js"));
  }

  // Open VSX's universal Python Environments build has no pet, the interpreter locator.
  const pet = path.join(HOME, ".cargo", "bin", "pet");
  const envs = newest(extDir, "ms-python.vscode-python-envs");
  if (envs && fs.existsSync(pet)) {
    fs.mkdirSync(path.join(envs, "python-env-tools", "bin"), { recursive: true });
    link(pet, path.join(envs, "python-env-tools", "bin", "pet"));
  }

  const customUi = newest(extDir, "subframe7536.custom-ui-style");
  if (customUi) patchCustomUi(customUi);
  const neovim = newest(extDir, "asvetliakov.vscode-neovim");
  if (neovim) patchCmdlineTitles(neovim);

  for (const file of [
    "vs/workbench/workbench.desktop.main.js",
    "vs/workbench/workbench.desktop.main.custom-ui-style.js",
    "mainImpl.js",
    "mainImpl.custom-ui-style.js",
  ]) {
    const full = path.join(appDir, file);
    if (!fs.existsSync(full) || !writable(full)) continue;
    hideSidebar(full);
    if (file.startsWith("vs/workbench/")) dropScratchpads(full);
  }
  if (writable(path.join(appDir, "..", "product.json"))) updateChecksum(appDir);
}

function installUnits() {
  info("Setting up vscodium-extensions-fixup...");
  const script = path.join(HERE, "setup.mjs").replace(HOME, "%h");
  const dir = path.join(XDG, "systemd", "user");
  fs.mkdirSync(dir, { recursive: true });
  fs.writeFileSync(
    path.join(dir, "vscodium-extensions-fixup.path"),
    `[Unit]
Description=Re-apply the VSCodium tweaks when extensions or VSCodium change

[Path]
# VSCodium rewrites this on every extension install, update and removal.
PathChanged=%h/.vscode-oss/extensions/extensions.json
# A VSCodium upgrade replaces the workbench script, and Custom UI Style rebuilds it and its untouched
# copy; setup.mjs --fixup patches both.
PathChanged=/opt/vscodium-bin/resources/app/out/vs/workbench/workbench.desktop.main.js
PathChanged=/opt/vscodium-bin/resources/app/out/vs/workbench/workbench.desktop.main.custom-ui-style.js

[Install]
WantedBy=default.target
`,
  );
  fs.writeFileSync(
    path.join(dir, "vscodium-extensions-fixup.service"),
    `[Unit]
Description=Re-apply the VSCodium tweaks in editor/setup.mjs

[Service]
Type=oneshot
ExecStart=${script} --fixup
`,
  );
  try {
    execFileSync("systemctl", ["--user", "daemon-reload"]);
    execFileSync("systemctl", ["--user", "enable", "--now", "vscodium-extensions-fixup.path"]);
  } catch {
    warn("could not enable vscodium-extensions-fixup.path; setup.mjs --fixup has to be run by hand");
  }
}

const args = process.argv.slice(2);
for (const arg of args)
  if (!["--build", "--fixup", "--local", "--force"].includes(arg))
    fail(`unknown option ${arg}; see README.md`);
const force = args.includes("--force");
if (args.includes("--fixup")) {
  fixup();
  process.exit(0);
}
if (args.includes("--local")) {
  installLocal();
  info('Last step: run "Developer: Reload Window" in VSCodium, which starts the new version.');
  process.exit(0);
}
info("Building settings.json and keybindings.json...");
buildSettings(force);
buildKeybindings(force);
if (!args.includes("--build")) {
  install();
  installUnits();
  fixup();
}
info('Last step: run "Custom UI Style: Reload" in VSCodium, which restarts it.');
