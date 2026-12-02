#!/usr/bin/env python3
"""
vertex_agent — a tiny Claude-Code-style CLI coding agent, but backed by
Gemini on Vertex AI (via the local OpenAI-compatible proxy).

What it does:
  - REPL on the command line.
  - The model can read/write/list files and (optionally) run shell commands,
    all SCOPED to one working directory. Paths escaping it are refused.
  - Runs an agentic tool-calling loop until the model has no more tool calls.

Backend: any OpenAI-compatible endpoint. Point it at the vertex proxy
(http://127.0.0.1:8787/v1) so calls run on Vertex and bill your GCP credits.

Config (env vars):
  AGENT_BASE_URL   default http://127.0.0.1:8787/v1
  AGENT_API_KEY    default "unused" (proxy injects the real GCP token)
  AGENT_MODEL      default gemini-2.5-flash  (proxy adds the google/ prefix)
  AGENT_WORKDIR    default current directory — the only dir file tools can touch
  AGENT_ALLOW_BASH default "0"; set "1" to enable the run_bash tool
  AGENT_MAX_STEPS  default 25 tool-loop iterations per user message

Run:
  AGENT_WORKDIR=./myproject python vertex_agent.py
  (type your request; /exit to quit)

Needs: openai  (pip install openai)
"""
import os
import sys
import json
import subprocess
from pathlib import Path

try:
    from openai import OpenAI
except ImportError:
    sys.exit("Missing dependency: pip install openai")


# ---------- config ----------
BASE_URL = os.environ.get("AGENT_BASE_URL", "http://127.0.0.1:8787/v1")
API_KEY = os.environ.get("AGENT_API_KEY", "unused")
MODEL = os.environ.get("AGENT_MODEL", "gemini-2.5-flash")
WORKDIR = Path(os.environ.get("AGENT_WORKDIR", ".")).resolve()
ALLOW_BASH = os.environ.get("AGENT_ALLOW_BASH", "0") == "1"
MAX_STEPS = int(os.environ.get("AGENT_MAX_STEPS", "25"))

if not WORKDIR.is_dir():
    sys.exit(f"AGENT_WORKDIR is not a directory: {WORKDIR}")


# ---------- path safety ----------
def resolve_in_workdir(rel: str) -> Path:
    """Resolve rel against WORKDIR and refuse anything that escapes it."""
    p = (WORKDIR / rel).resolve()
    if p != WORKDIR and WORKDIR not in p.parents:
        raise ValueError(f"path escapes workdir: {rel}")
    return p


# ---------- tool implementations ----------
def tool_list_dir(path: str = ".") -> str:
    d = resolve_in_workdir(path)
    if not d.is_dir():
        return f"ERROR: not a directory: {path}"
    out = []
    for child in sorted(d.iterdir()):
        kind = "dir " if child.is_dir() else "file"
        size = child.stat().st_size if child.is_file() else 0
        out.append(f"{kind}  {child.relative_to(WORKDIR)}  ({size}B)")
    return "\n".join(out) or "(empty)"


def tool_read_file(path: str) -> str:
    p = resolve_in_workdir(path)
    if not p.is_file():
        return f"ERROR: not a file: {path}"
    data = p.read_text(encoding="utf-8", errors="replace")
    if len(data) > 100_000:
        data = data[:100_000] + "\n...[truncated]"
    return data


def tool_write_file(path: str, content: str) -> str:
    p = resolve_in_workdir(path)
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(content, encoding="utf-8")
    return f"wrote {len(content)} bytes to {p.relative_to(WORKDIR)}"


def tool_run_bash(command: str) -> str:
    if not ALLOW_BASH:
        return "ERROR: bash is disabled (set AGENT_ALLOW_BASH=1 to enable)"
    try:
        r = subprocess.run(
            command, shell=True, cwd=str(WORKDIR),
            capture_output=True, text=True, timeout=120,
        )
        out = (r.stdout or "") + (("\n[stderr]\n" + r.stderr) if r.stderr else "")
        return f"[exit {r.returncode}]\n{out[:20000]}"
    except subprocess.TimeoutExpired:
        return "ERROR: command timed out (120s)"


TOOLS = {
    "list_dir": tool_list_dir,
    "read_file": tool_read_file,
    "write_file": tool_write_file,
    "run_bash": tool_run_bash,
}

# ---------- tool schemas (OpenAI function-calling format) ----------
def tool_specs():
    specs = [
        {
            "type": "function",
            "function": {
                "name": "list_dir",
                "description": "List files/dirs inside the working directory.",
                "parameters": {
                    "type": "object",
                    "properties": {
                        "path": {"type": "string",
                                 "description": "relative path, default '.'"}
                    },
                },
            },
        },
        {
            "type": "function",
            "function": {
                "name": "read_file",
                "description": "Read a UTF-8 text file in the working directory.",
                "parameters": {
                    "type": "object",
                    "properties": {"path": {"type": "string"}},
                    "required": ["path"],
                },
            },
        },
        {
            "type": "function",
            "function": {
                "name": "write_file",
                "description": "Create/overwrite a text file in the working directory.",
                "parameters": {
                    "type": "object",
                    "properties": {
                        "path": {"type": "string"},
                        "content": {"type": "string"},
                    },
                    "required": ["path", "content"],
                },
            },
        },
    ]
    if ALLOW_BASH:
        specs.append({
            "type": "function",
            "function": {
                "name": "run_bash",
                "description": "Run a shell command inside the working directory.",
                "parameters": {
                    "type": "object",
                    "properties": {"command": {"type": "string"}},
                    "required": ["command"],
                },
            },
        })
    return specs


SYSTEM = (
    "You are a command-line coding assistant. You can read, write, and list "
    "files inside the user's working directory using the provided tools"
    + (", and run shell commands." if ALLOW_BASH else ".")
    + " Prefer small, verifiable steps. When you change a file, say what you "
    "changed. The working directory is: " + str(WORKDIR)
)


def run_turn(client, messages):
    """One user turn: loop tool calls until the model returns a final message."""
    for _ in range(MAX_STEPS):
        resp = client.chat.completions.create(
            model=MODEL,
            messages=messages,
            tools=tool_specs(),
            tool_choice="auto",
        )
        msg = resp.choices[0].message
        messages.append(msg.model_dump(exclude_none=True))

        if not msg.tool_calls:
            return msg.content or ""

        for call in msg.tool_calls:
            name = call.function.name
            try:
                args = json.loads(call.function.arguments or "{}")
            except json.JSONDecodeError:
                args = {}
            fn = TOOLS.get(name)
            try:
                result = fn(**args) if fn else f"ERROR: unknown tool {name}"
            except Exception as e:
                result = f"ERROR: {e}"
            print(f"  \033[90m[{name} {args}]\033[0m")
            messages.append({
                "role": "tool",
                "tool_call_id": call.id,
                "content": str(result),
            })
    return "[stopped: hit AGENT_MAX_STEPS]"


def main():
    client = OpenAI(base_url=BASE_URL, api_key=API_KEY)
    print(f"vertex_agent — model={MODEL}  workdir={WORKDIR}  "
          f"bash={'on' if ALLOW_BASH else 'off'}")
    print("Type a request. /exit to quit.\n")
    messages = [{"role": "system", "content": SYSTEM}]
    while True:
        try:
            user = input("\033[1myou>\033[0m ").strip()
        except (EOFError, KeyboardInterrupt):
            print()
            break
        if user in ("/exit", "/quit"):
            break
        if not user:
            continue
        messages.append({"role": "user", "content": user})
        try:
            answer = run_turn(client, messages)
        except Exception as e:
            print(f"\033[91merror: {e}\033[0m")
            continue
        print(f"\n\033[92magent>\033[0m {answer}\n")


if __name__ == "__main__":
    main()
