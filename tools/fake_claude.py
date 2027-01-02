#!/usr/bin/env python3
"""Stands in for Claude Code in the tests: it takes and gives the same lines, and uses the tools of the server that it is told of.
A message from the script page or from the check in the Film, the library or the Languages does what is in the file FAKE_SCRIPT. Any other message says what to do, a tool on each line as for ai_client.py; "wait" goes on until it is interrupted, "die" ends it at once."""
import json, os, subprocess, sys

words = sys.argv[1:]
log = open(os.environ["FAKE_LOG"], "a")
print("started", json.dumps(words), "room=" + os.environ.get("CLAUDE_CODE_MAX_MCP_DESCRIPTION_LENGTH", ""), "in", os.getcwd(), file=log, flush=True)
if "--resume" in words and words[words.index("--resume") + 1] == "lost":
    sys.exit("No conversation found with session ID: lost")
talk = os.environ.get("FAKE_TALK", "talk-1")
(name, server), = json.loads(words[words.index("--mcp-config") + 1])["mcpServers"].items()
tools = subprocess.Popen([server["command"], *server["args"]], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
number = 0


def say(o):
    print(json.dumps(o), flush=True)


def ask(method, given):
    global number
    number += 1
    tools.stdin.write(json.dumps({"jsonrpc": "2.0", "id": number, "method": method, "params": given}) + "\n")
    tools.stdin.flush()
    return json.loads(tools.stdout.readline())


ask("initialize", {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "fake", "version": "1"}})
say({"type": "system", "subtype": "init", "session_id": talk, "model": "fake"})
for line in sys.stdin:
    m = json.loads(line)
    if m["type"] != "user":
        continue
    parts = m["message"]["content"]
    text = "".join(p.get("text", "") for p in parts)
    print("heard", json.dumps(text), [p["source"]["media_type"] for p in parts if p["type"] == "image"], file=log, flush=True)
    over = {"type": "result", "subtype": "success", "is_error": False, "session_id": talk, "result": "done"}
    if ("asks on the script page" in text or "asks in the Film" in text or "asks in the library" in text or "asks on the page Languages" in text) and "FAKE_SCRIPT" in os.environ:
        with open(os.environ["FAKE_SCRIPT"]) as f:
            text = f.read().strip()
    for order in text.split("\n\n[")[0].split("\n"):
        tool, _, given = order.partition(" ")
        if tool == "wait":
            say({"type": "stream_event", "event": {"type": "content_block_start", "index": 0, "content_block": {"type": "thinking"}}})
            j = json.loads(sys.stdin.readline())
            assert j["type"] == "control_request" and j["request"]["subtype"] == "interrupt", j
            print("interrupted", file=log, flush=True)
            say({"type": "control_response", "response": {"subtype": "success", "request_id": j["request_id"]}})
            over = {"type": "result", "subtype": "error_during_execution", "is_error": True, "errors": ["interrupted"]}
            break
        if tool == "die":
            sys.exit("the fake one died")
        if tool in ("look", "picture", "commands", "change", "proposal", "file", "film", "check", "library", "undo"):
            use = f"use-{number}"
            given = json.loads(given or "{}")
            say({"type": "assistant", "message": {"content": [{"type": "tool_use", "id": use, "name": f"mcp__{name}__{tool}", "input": given}]}})
            r = ask("tools/call", {"name": tool, "arguments": given})["result"]
            print("got", tool, json.dumps("".join(c.get("text", "") for c in r["content"]))[:300], bool(r.get("isError")), file=log, flush=True)
            say({"type": "user", "message": {"content": [{"type": "tool_result", "tool_use_id": use, "is_error": bool(r.get("isError")), "content": [c for c in r["content"] if c["type"] == "text"]}]}})
        else:
            say({"type": "stream_event", "event": {"type": "content_block_start", "index": 0, "content_block": {"type": "text"}}})
            for w in ("I heard: **", order, "**"):
                say({"type": "stream_event", "event": {"type": "content_block_delta", "index": 0, "delta": {"type": "text_delta", "text": w}}})
    say(over)
