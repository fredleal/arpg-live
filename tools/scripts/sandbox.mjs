// A folder with stand-ins for `gh`, `vercel` and `curl` in which a script of the pipeline runs without network.
import { execFileSync, spawn } from "node:child_process";
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { delimiter, dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
export const scripts = join(here, "../../scripts");
export const repo = "owner/game";

export function sandbox(context) {
  const dir = mkdtempSync(join(tmpdir(), "scripts-"));
  context.after(() => rmSync(dir, { recursive: true, force: true }));
  // Built from nothing, so that the variables of CI and the git settings of a person do not reach the scripts.
  const env = {
    PATH: `${join(here, "stand-ins")}${delimiter}${process.env.PATH}`,
    HOME: dir,
    STAND_INS: dir,
    GIT_CONFIG_GLOBAL: "/dev/null",
    GIT_CONFIG_NOSYSTEM: "1",
    GIT_AUTHOR_NAME: "Test",
    GIT_AUTHOR_EMAIL: "test@example.com",
    GIT_COMMITTER_NAME: "Test",
    GIT_COMMITTER_EMAIL: "test@example.com",
    GITHUB_REPOSITORY: repo,
  };
  const write = (path, content) => {
    mkdirSync(dirname(join(dir, path)), { recursive: true });
    writeFileSync(join(dir, path), content);
  };
  const git = (cwd, ...args) => execFileSync("git", args, { cwd: join(dir, cwd), env, encoding: "utf8" }).trim();
  const json = (name, value) => write(name, JSON.stringify(value));
  const calls = () => {
    const log = join(dir, "calls.jsonl");
    return existsSync(log) ? readFileSync(log, "utf8").trim().split("\n").map(JSON.parse) : [];
  };
  const run = (script, args, { cwd = ".", extra = {} } = {}) =>
    new Promise((resolve) => {
      const child = spawn("bash", [join(scripts, script), ...args], { cwd: join(dir, cwd), env: { ...env, ...extra } });
      let stdout = "";
      let stderr = "";
      child.stdout.on("data", (data) => (stdout += data));
      child.stderr.on("data", (data) => (stderr += data));
      child.on("close", (status) => resolve({ status, stdout, stderr }));
    });
  json("gh.json", {});
  json("vercel.json", {});
  return { dir, write, git, json, calls, run };
}
