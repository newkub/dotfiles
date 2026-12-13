#!/usr/bin/env bun

// Repo lint — comprehensive static checks for the dotfiles repo.
// JSON on stdout with --json; findings otherwise. Exit 1 on danger.

import { existsSync, readFileSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { dirname, join, resolve } from "node:path";

export interface Finding {
  file: string;
  line: number;
  check: string;
  message: string;
  severity: "warning" | "danger";
}

const here = new URL(import.meta.url).pathname;
const root = resolve(dirname(process.platform === "win32" ? here.replace(/^\/([A-Za-z]:)/, "$1") : here), "..");

const sh = (cmd: string, args: string[]): string => {
  try {
    return execFileSync(cmd, args, { cwd: root, encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] });
  } catch {
    return "";
  }
};

const tracked = () =>
  sh("git", ["ls-files"]).split("\n").map((s) => s.trim()).filter(Boolean);

// ---- reference data gathered once ----

const taskNames = new Set(
  sh("mise", ["tasks"]).split("\n").map((l) => l.trim().split(/\s+/)[0]).filter(Boolean),
);

const commandNames = (help: string): Set<string> => {
  const names = new Set<string>();
  const lines = help.split("\n");
  const start = lines.findIndex((l) => /^Commands:/.test(l.trim()));
  if (start === -1) return names;
  for (let i = start + 1; i < lines.length; i++) {
    const l = lines[i];
    if (l.trim() && !/^\s/.test(l)) break; // next section header at col 0
    const m = l.match(/^ {2,}([a-z][\w-]*)\s{2,}/);
    if (m) names.add(m[1]);
  }
  return names;
};

const dotCommands = commandNames(sh("mise", ["dot", "--help"]));
const miseCommands = commandNames(sh("mise", ["--help"]));

// ---- checks ----

const SECRET_PATTERNS: [RegExp, string][] = [
  [/-----BEGIN (?:RSA |EC |OPENSSH |PGP |ENCRYPTED )?PRIVATE KEY-----/, "private key block"],
  [/\bAKIA[0-9A-Z]{16}\b/, "AWS access key id"],
  [/\bgh[pousr]_[A-Za-z0-9]{30,}\b/, "GitHub token"],
  [/\bgithub_pat_[A-Za-z0-9_]{22,}\b/, "GitHub fine-grained token"],
  [/\bglpat-[A-Za-z0-9_-]{20,}\b/, "GitLab token"],
  [/\bxox[baprs]-[A-Za-z0-9-]{10,}\b/, "Slack token"],
  [/\bsk-(?:proj-|svcacct-|ant-)?[A-Za-z0-9_-]{20,}\b/, "API secret key"],
  [/\bAGE-SECRET-KEY-1[0-9A-Z]{50,}\b/, "age secret key"],
  [/hooks\.slack\.com\/services\/T[A-Z0-9]+\/B[A-Z0-9]+\/[A-Za-z0-9]+/, "Slack webhook"],
];

const ENCRYPTED_MARK = "mise-encrypted-file-v1";
const ENV_OK = /\.env\.example$|\.env\..*\.example$/;

const MISE_BUILTINS = new Set([
  "run", "tasks", "dot", "dotfiles", "install", "bootstrap", "env", "ls", "settings", "use", "tool",
  "exec", "en", "activate", "deactivate", "doctor", "cache", "prune", "which",
  "resign", "reshim", "implode", "upgrade", "self-update", "uninstall", "generate",
  "fmt", "edit", "latest", "link", "ln", "backends", "bin-paths", "completion",
  "config", "toml", "cfg", "deps", "dep", "prepare", "daemons", "daemon",
  "installs", "install-into", "direnv", "watch", "x", "e", "b", "backend",
  "backend-list", "dr", "bs", "gen", "g", "i", "complete", "completions",
]);

const MD_LINK = /\[[^\]]*\]\(([^)\s]+)[^)]*\)/g;
const ANY_HEADING = /^#{1,6}\s/;
const slug = (h: string) =>
  h.trim().toLowerCase().replace(/[^\p{L}\p{N}\p{M}_\- ]/gu, "").replace(/ /g, "-");
const headingText = (line: string) => line.trim().replace(/^#{1,6}\s+/, "").replace(/\s+#+\s*$/, "");
const isExternal = (p: string) => /^[a-z]+:/i.test(p) || p.startsWith("#") || p.startsWith("mailto:");

export function lintRepo(): Finding[] {
  const out: Finding[] = [];
  const warn = (file: string, line: number, check: string, message: string) =>
    out.push({ file, line, check, message, severity: "warning" });
  const danger = (file: string, line: number, check: string, message: string) =>
    out.push({ file, line, check, message, severity: "danger" });

  const files = tracked();
  const mdFiles = files.filter((f) => f.endsWith(".md"));
  const docFiles = [
    ...files.filter((f) => f.endsWith(".md") && !f.includes("/")).concat(files.filter((f) => f.startsWith("docs/") && f.endsWith(".md"))),
    "mise.toml", "hk.pkl",
  ].filter((f) => files.includes(f));

  // 1. JSON validity — strict JSON; JSONC (comments/trailing commas) warns; encrypted skipped
  const parseJsonc = (t: string) => {
    const stripped = t
      .replace(/\/\*[\s\S]*?\*\//g, "")
      .replace(/(^|[^:"'\w])\/\/[^\n]*/g, "$1")
      .replace(/,(\s*[}\]])/g, "$1");
    return JSON.parse(stripped);
  };
  for (const f of files.filter((x) => x.endsWith(".json"))) {
    const p = join(root, f);
    let text: string;
    try {
      text = readFileSync(p, "utf8");
    } catch {
      continue;
    }
    if (text.slice(0, 200).includes(ENCRYPTED_MARK) || /\0/.test(text.slice(0, 200))) continue;
    try {
      JSON.parse(text);
    } catch {
      try {
        parseJsonc(text);
        warn(f, 0, "json", "JSONC file (comments/trailing commas) — not strict JSON");
      } catch (e) {
        danger(f, 0, "json", `invalid JSON: ${(e as Error).message.slice(0, 80)}`);
      }
    }
  }

  // 2. markdown links + anchors per md file
  for (const f of mdFiles) {
    const text = readFileSync(join(root, f), "utf8");
    const lines = text.split("\n");
    const slugs = new Set(lines.filter((l) => ANY_HEADING.test(l.trim())).map((l) => slug(headingText(l))));
    let inFence = false;
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i];
      if (/^```/.test(line.trim())) {
        inFence = !inFence;
        continue;
      }
      if (inFence) continue;
      for (const m of line.matchAll(MD_LINK)) {
        const target = m[1];
        if (target.startsWith("#")) {
          const frag = target.slice(1);
          if (frag && !slugs.has(frag)) warn(f, i + 1, "anchors", `dead anchor → #${frag}`);
          continue;
        }
        if (isExternal(target)) continue;
        const clean = target.split("#")[0];
        if (!clean) continue;
        if (!existsSync(resolve(root, dirname(f), clean))) {
          danger(f, i + 1, "links", `dead relative link → ${target}`);
        }
      }
    }
  }

  // 3. documented commands — `mise run X`, `mise dot <sub>`, bare `mise <cmd>`
  const runRe = /mise\s+run\s+([a-zA-Z0-9:_-]+)/g;
  const dotRe = /mise\s+(?:dot|dotfiles)\s+([a-z][a-z-]*)/g;
  const bareRe = /\bmise\s+([a-z][\w-]*)(?![\w:.-])/g;
  const checked = new Set<string>();
  const check = (f: string, line: number, kind: string, name: string, ok: boolean, sev: "warning" | "danger") => {
    const k = `${f}:${line}:${kind}:${name}`;
    if (checked.has(k)) return;
    checked.add(k);
    if (!ok) (sev === "danger" ? danger : warn)(f, line, "commands", `${kind} \`${name}\` not found`);
  };
  for (const f of docFiles) {
    const lines = readFileSync(join(root, f), "utf8").split("\n");
    let inFence = false;
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i];
      if (/^```/.test(line.trim())) {
        inFence = !inFence;
        continue;
      }
      if (inFence) {
        for (const m of line.matchAll(runRe)) check(f, i + 1, "task", m[1], taskNames.has(m[1]), "danger");
        for (const m of line.matchAll(dotRe)) check(f, i + 1, "dot-sub", m[1], dotCommands.has(m[1]), "danger");
        for (const m of line.matchAll(bareRe)) {
          const name = m[1];
          if (MISE_BUILTINS.has(name)) continue;
          check(f, i + 1, "mise-cmd", name, miseCommands.has(name), "warning");
        }
        continue;
      }
      // prose lines — check only inline `code` spans
      for (const span of line.matchAll(/`([^`\n]+)`/g)) {
        const code = span[1];
        for (const m of code.matchAll(runRe)) check(f, i + 1, "task", m[1], taskNames.has(m[1]), "danger");
        for (const m of code.matchAll(dotRe)) check(f, i + 1, "dot-sub", m[1], dotCommands.has(m[1]), "danger");
        for (const m of code.matchAll(bareRe)) {
          const name = m[1];
          if (MISE_BUILTINS.has(name)) continue;
          check(f, i + 1, "mise-cmd", name, miseCommands.has(name), "warning");
        }
      }
    }
  }

  // 4. mise.toml task run-strings referencing `mise run X`
  const miseToml = files.includes("mise.toml") ? readFileSync(join(root, "mise.toml"), "utf8") : "";
  for (const m of miseToml.matchAll(/run\s*=\s*"([^"]*mise\s+run\s+([a-zA-Z0-9:_-]+)[^"]*)"/g)) {
    if (!taskNames.has(m[2])) warn("mise.toml", 0, "tasks", `task runs unknown task \`${m[2]}\``);
  }

  // 5. secret scan — skip mise-encrypted and binary files
  for (const f of files) {
    const p = join(root, f);
    let head = "";
    try {
      head = readFileSync(p, "utf8").slice(0, 200);
    } catch {
      continue;
    }
    if (head.includes(ENCRYPTED_MARK) || /[\0]/.test(head)) continue;
    const lines = readFileSync(p, "utf8").split("\n");
    for (let i = 0; i < lines.length; i++) {
      for (const [re, what] of SECRET_PATTERNS) {
        if (re.test(lines[i])) {
          danger(f, i + 1, "secrets", `possible ${what}`);
          break;
        }
      }
    }
  }

  // 6. tracked .env files
  for (const f of files) {
    const base = f.split("/").pop() ?? "";
    if (/^\.env(\.|$)/.test(base) && !ENV_OK.test(base)) {
      danger(f, 0, "env", "tracked .env file — secrets must stay untracked");
    }
  }

  // 7. top-level structure convention
  const allowedTop = new Set([
    "README.md", "AGENTS.md", "mise.toml", "hk.pkl", ".gitignore", ".gitattributes",
    ".mise-history", "home@windows", "home@linux", "config@windows", "config@linux", "scripts",
  ]);
  const tops = new Set(files.map((f) => f.split("/")[0]));
  for (const t of tops) {
    if (!allowedTop.has(t)) warn(t, 0, "structure", `top-level entry outside convention: ${t}`);
  }

  // 8. history metadata
  for (const f of [".mise-history/format.toml", ".mise-history/manifest.json"]) {
    if (!files.includes(f)) warn(f, 0, "history", "missing history metadata file");
  }
  if (files.includes(".mise-history/manifest.json")) {
    try {
      JSON.parse(readFileSync(join(root, ".mise-history/manifest.json"), "utf8"));
    } catch {
      danger(".mise-history/manifest.json", 0, "history", "manifest.json is not valid JSON");
    }
  }

  return out;
}

if (import.meta.main) {
  const args = process.argv.slice(2);
  const json = args.includes("--json");
  const findings = lintRepo();
  if (json) {
    console.log(JSON.stringify({ findings }, null, 2));
  } else {
    for (const f of findings) console.log(`${f.file}:${f.line} [${f.check}] ${f.message}`);
    console.log(`
${findings.length} finding(s)`);
  }
  process.exit(findings.some((f) => f.severity === "danger") ? 1 : 0);
}
