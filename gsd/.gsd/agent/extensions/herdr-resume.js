// Gives herdr the gsd session to reopen after a server restart, and keeps
// gsd's own children from claiming the pane.
//
// herdr (>= 0.9.2) lets a program report its own resume command
// (https://herdr.dev/docs/add-herdr-support/). herdr has no gsd integration,
// so the interactive gsd reports state plus `gsd --session <file>`, and herdr
// types that into the restored pane's shell.
//
// Two herdr 0.9.5 behaviours shape this file (measured, see the README):
// 1. gsd runs Claude Code through the Agent SDK. Every turn starts a `claude`
//    child that inherits HERDR_PANE_ID, and from the second turn on its
//    SessionStart (source "resume") passes herdr's Claude hook. herdr then
//    restores the pane as `claude --resume <sdk session>` (herdr #4919). So
//    this file removes the HERDR_* variables from gsd's environment: nothing
//    gsd starts (claude, subagents, bash tools) can report to the pane.
// 2. herdr still sees those children (and gsd's `cursor-agent` probes at
//    startup) as the pane's foreground agent. While it does, a report from
//    another agent is ignored and the stored resume command is dropped.
//    herdr forgets a gone child after about 30 s (6 process checks 5 s
//    apart), so every report is sent once more REPEAT_MS later.
//
// Reports go over herdr's socket; every failure is ignored.
// MRSCRPT_GSD_HERDR_DEBUG=<file> logs what is sent and the replies.

import fs from "node:fs";
import net from "node:net";

const SOURCE = "mrscrpt:gsd";
const AGENT = "gsd";
const REPEAT_MS = 40_000;
const STASH = Symbol.for("mrscrpt.gsd-herdr");

// Capture once per process: /reload re-imports this module after the
// variables are already gone from process.env.
function capturePane() {
  const env = process.env;
  const pane =
    env.HERDR_ENV === "1" && env.HERDR_PANE_ID && env.HERDR_SOCKET_PATH
      ? { paneId: env.HERDR_PANE_ID, socket: env.HERDR_SOCKET_PATH }
      : null;
  for (const key of Object.keys(env)) {
    if (key.startsWith("HERDR_")) delete env[key];
  }
  return pane;
}
globalThis[STASH] ??= { pane: capturePane() };
const pane = globalThis[STASH].pane;

const DEBUG = process.env.MRSCRPT_GSD_HERDR_DEBUG;
function debug(...args) {
  if (!DEBUG) return;
  const text = args.map((a) => (typeof a === "string" ? a : JSON.stringify(a))).join(" ");
  try {
    fs.appendFileSync(DEBUG, `${new Date().toISOString()} ${text}\n`);
  } catch {}
}

function parentOf(pid) {
  try {
    const stat = fs.readFileSync(`/proc/${pid}/stat`, "utf8");
    // pid (comm) state ppid ...; comm may hold spaces and parens
    return Number(stat.slice(stat.lastIndexOf(")") + 2).split(" ")[1]);
  } catch {
    return undefined;
  }
}

function commOf(pid) {
  try {
    return fs.readFileSync(`/proc/${pid}/comm`, "utf8").trim();
  } catch {
    return undefined;
  }
}

// The pane's own program: typed into the pane shell, so gsd -> shell -> herdr.
// A gsd run by an agent, a script or `gsd headless` is not the pane program.
function isPaneProgram(ctx) {
  if (!ctx?.hasUI || process.env.GSD_HEADLESS === "1") return false;
  if (!process.stdin.isTTY || !process.stdout.isTTY) return false;
  return commOf(parentOf(process.ppid)) === "herdr";
}

function send(method, params) {
  debug("send", method, params);
  return new Promise((resolve) => {
    let done = false;
    const finish = () => {
      if (done) return;
      done = true;
      clearTimeout(timer);
      sock.destroy();
      resolve();
    };
    const sock = net.createConnection(pane.socket);
    const timer = setTimeout(finish, 1500);
    timer.unref?.();
    sock.on("error", finish);
    sock.on("data", (data) => {
      debug("reply", String(data).trim());
      finish();
    });
    sock.on("end", finish);
    sock.on("connect", () => {
      const id = `${SOURCE}:${Date.now()}:${Math.random().toString(36).slice(2)}`;
      sock.write(`${JSON.stringify({ id, method, params })}\n`);
    });
  });
}

// herdr drops a report whose seq is not above the last one from this source,
// across gsd restarts too, hence a clock and not a counter.
let seq = Date.now() * 1000;
const nextSeq = () => ++seq;

export default function herdrResume(pi) {
  if (!pane) return;

  let owner = false; // this process is the pane program
  let sessionFile;
  let state = "idle";
  let message;
  let chain = Promise.resolve();
  let repeat;

  function sendReport() {
    const params = {
      pane_id: pane.paneId,
      source: SOURCE,
      agent: AGENT,
      state,
      seq: nextSeq(),
    };
    if (message) params.message = message;
    // No apostrophes allowed in resume_argv; a session path never has one.
    if (sessionFile && !sessionFile.includes("'")) {
      params.resume_argv = ["gsd", "--session", sessionFile];
    }
    chain = chain.then(() => send("pane.report_agent", params));
  }

  function report() {
    if (!owner) return;
    sendReport();
    clearTimeout(repeat);
    repeat = setTimeout(() => owner && sendReport(), REPEAT_MS);
    repeat.unref?.();
  }

  function setState(next, text) {
    if (next === state && text === message) return;
    state = next;
    message = text;
    report();
  }

  function onSession(event, ctx) {
    if (!owner) owner = isPaneProgram(ctx);
    debug(event?.type, event?.reason, "owner", owner);
    if (!owner) return;
    try {
      sessionFile = ctx.sessionManager.getSessionFile() ?? sessionFile;
    } catch {}
    state = ctx.isIdle?.() === false ? "working" : "idle";
    message = undefined;
    report();
  }

  pi.on("session_start", onSession);
  pi.on("session_switch", onSession);

  pi.on("agent_start", () => setState("working"));
  pi.on("agent_end", (event) => {
    if (!event?.willRetry) setState("idle");
  });
  pi.on("notification", (event) => {
    if (event?.kind === "blocked" || event?.kind === "input_needed") {
      setState("blocked", event.message?.slice(0, 200));
    }
  });

  pi.on("session_shutdown", async (event) => {
    // Only a real quit gives the pane back. new/resume/fork replace the
    // session and report again from session_start. A herdr server stop
    // kills gsd without this event, so the resume command survives it.
    if (!owner || event?.reason !== "quit") return;
    owner = false;
    clearTimeout(repeat);
    await chain;
    await send("pane.release_agent", {
      pane_id: pane.paneId,
      source: SOURCE,
      agent: AGENT,
      seq: nextSeq(),
    });
  });
}
