"""Asks an open BeeModel window for things, as an AI program does: by the MCP server that `beemodel --mcp` is.

python3 -I ai_client.py BEEMODEL [DOOR] < lines     each line: a tool, and what it is given as JSON. The answers come as lines of JSON:
{"text", "wrong", "picture"}; the last is the size of a picture in it. "-" waits a moment."""
import base64, json, struct, subprocess, sys, time

p = subprocess.Popen([sys.argv[1], "--mcp", *sys.argv[2:]], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
number = 0


def ask(method, given=None, answered=True):
    global number
    m = {"jsonrpc": "2.0", "method": method}
    if given is not None:
        m["params"] = given
    if answered:
        number += 1
        m["id"] = number
    p.stdin.write(json.dumps(m) + "\n")
    p.stdin.flush()
    if not answered:
        return None
    a = json.loads(p.stdout.readline())
    assert a["id"] == number, a
    return a


r = ask("initialize", {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "test", "version": "1"}})["result"]
assert r["serverInfo"]["name"] == "beemodel-blood" and "tools" in r["capabilities"], r
ask("notifications/initialized", answered=False)
names = [t["name"] for t in ask("tools/list")["result"]["tools"]]
assert names == ["look", "picture", "commands", "change", "proposal", "file", "film", "check", "library", "undo"], names
for l in sys.stdin:
    tool, _, given = l.strip().partition(" ")
    if not tool:
        continue
    if tool == "-":
        time.sleep(0.3)
        continue
    began = time.monotonic()
    while True:
        a = ask("tools/call", {"name": tool, "arguments": json.loads(given or "{}")})
        r = a.get("result") or {"isError": True, "content": [{"type": "text", "text": a["error"]["message"]}]}
        text = "".join(c.get("text", "") for c in r["content"])
        # The window may still be opening.
        if "No BeeModel window lets" in text and time.monotonic() - began < 20 and len(sys.argv) < 3:
            time.sleep(0.1)
            continue
        break
    picture = None
    for c in r["content"]:
        if c["type"] == "image":
            d = base64.b64decode(c["data"])
            assert c["mimeType"] == "image/png" and d[:8] == b"\x89PNG\r\n\x1a\n", c["mimeType"]
            picture = struct.unpack(">II", d[16:24])
            if json.loads(given or "{}").get("to"):
                pass
            open("ai_picture.png", "wb").write(d)
    print(json.dumps({"text": text, "wrong": bool(r.get("isError")), "picture": picture}), flush=True)
p.stdin.close()
assert p.wait(5) == 0
