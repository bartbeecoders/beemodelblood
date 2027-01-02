#!/usr/bin/env python3
"""Stands in for the free libraries on the net, for tests: tools/fake_shops.py FOLDER. It says its port in FOLDER/port, and writes what it is asked for,
and by whom, in FOLDER/asked. BeeModel asks it for https://host/x as /host/x if BEE_SHOPS says where it is."""
import io, json, os, struct, sys, time, zipfile, zlib
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

folder = sys.argv[1]
here = os.path.dirname(os.path.abspath(__file__))
glb = open(os.path.join(here, "../BeeModel/gltf/samples/arkit_head.glb"), "rb").read()


def png(red, green, blue, size=64):
    rows = b"".join(b"\0" + b"".join(bytes((red, green, blue) if (x // 8 + y // 8) % 2 else (red // 2, green // 2, blue // 2)) for x in range(size)) for y in range(size))
    part = lambda kind, data: struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    return b"\x89PNG\r\n\x1a\n" + part(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)) + part(b"IDAT", zlib.compress(rows)) + part(b"IEND", b"")


def triangle():
    """A glTF with its points beside it and a picture."""
    points = struct.pack("<9f6f", 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 1)
    whole = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": "Sail", "mesh": 0}],
             "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "TEXCOORD_0": 1}, "material": 0}]}],
             "materials": [{"name": "Cloth", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}}}], "textures": [{"source": 0}], "images": [{"uri": "textures/sail.png"}],
             "accessors": [{"bufferView": 0, "componentType": 5126, "count": 3, "type": "VEC3", "min": [0, 0, 0], "max": [1, 1, 0]}, {"bufferView": 1, "componentType": 5126, "count": 3, "type": "VEC2"}],
             "bufferViews": [{"buffer": 0, "byteLength": 36}, {"buffer": 0, "byteOffset": 36, "byteLength": 24}], "buffers": [{"uri": "sail.bin", "byteLength": 60}]}
    return json.dumps(whole).encode(), points


def maps():
    out = io.BytesIO()
    with zipfile.ZipFile(out, "w") as z:
        z.writestr("Bricks001_1K-JPG_Color.jpg", png(200, 90, 60))
        z.writestr("Bricks001_1K-JPG_Roughness.jpg", png(200, 200, 200))
    return out.getvalue()


sail, points = triangle()
many = {f"thing_{n:02}": {"name": f"Thing {n:02}", "categories": ["props"], "tags": ["many"], "authors": {"Somebody": "All"}, "download_count": n} for n in range(60)}
many["sail"] = {"name": "Sail", "categories": ["boats"], "tags": ["cloth", "sea"], "authors": {"Ann Other": "All"}, "download_count": 1000}
many["slow_boat"] = {"name": "Slow boat", "categories": ["boats"], "tags": ["sea"], "authors": {"Ann Other": "All"}, "download_count": 900}
file = lambda name: {"url": "https://dl.polyhaven.org/" + name}
there = {
    "/api.polyhaven.com/assets?type=models": many,
    "/api.polyhaven.com/assets?type=textures": {"oak_floor": {"name": "Oak floor", "categories": ["wood"], "tags": ["planks"], "authors": {"Ben Other": "All"}, "dimensions": [2000, 2000]}},
    "/api.polyhaven.com/files/sail": {"gltf": {"1k": {"gltf": {**file("sail.gltf"), "include": {"textures/sail.png": file("sail.png"), "sail.bin": file("sail.bin")}}}}},
    "/api.polyhaven.com/files/slow_boat": {"gltf": {"1k": {"gltf": file("slow")}}},
    "/api.polyhaven.com/files/oak_floor": {"Diffuse": {"1k": {"jpg": file("oak.jpg")}}, "Rough": {"1k": {"jpg": file("grey.jpg")}}},
    "/dl.polyhaven.org/sail.gltf": sail, "/dl.polyhaven.org/sail.bin": points, "/dl.polyhaven.org/sail.png": png(240, 240, 255),
    "/dl.polyhaven.org/oak.jpg": png(150, 100, 50), "/dl.polyhaven.org/grey.jpg": png(128, 128, 128),
    "/ambientcg.com/get?file=Bricks001_1K-JPG.zip": maps(), "/acg-media.struffelproductions.com/bricks.jpg": png(200, 90, 60, 256),
    "/raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/model-index.json": [{"label": "Talking Head", "name": "TalkingHead", "screenshot": "screenshot/s.png", "tags": ["showcase"], "variants": {"glTF-Binary": "TalkingHead.glb"}}],
    "/raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/TalkingHead/metadata.json": {"legal": [{"artist": "Cem Other", "spdx": "CC-BY-4.0"}], "summary": "A head that can talk."},
    "/raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/TalkingHead/glTF-Binary/TalkingHead.glb": glb,
    "/raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/TalkingHead/screenshot/s.png": png(60, 90, 200, 300),
}


class Shop(BaseHTTPRequestHandler):
    def log_message(self, *_):
        pass

    def do_GET(self):
        with open(os.path.join(folder, "asked"), "a") as f:
            f.write(f"{self.path} by {self.headers.get('User-Agent')}\n")
        found = there.get(self.path)
        if self.path.startswith("/ambientcg.com/api/v2/full_json?"):
            bricks = {"assetId": "Bricks001", "displayName": "Bricks 001", "tags": ["wall", "red"], "dimensionX": 150, "previewImage": {"256-JPG-FFFFFF": "https://acg-media.struffelproductions.com/bricks.jpg"}}
            found = {"foundAssets": [] if "q=" in self.path and "q=brick" not in self.path else [bricks]}
        elif self.path.startswith("/cdn.polyhaven.com/") and "thing_07" not in self.path:
            found = png(60 + zlib.crc32(self.path.encode()) % 190, 150, 90, 256)
        elif self.path == "/dl.polyhaven.org/slow":
            time.sleep(20)
        if found is None:
            self.send_error(404)
            return
        data = found if isinstance(found, bytes) else json.dumps(found).encode()
        self.send_response(200)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


server = ThreadingHTTPServer(("127.0.0.1", 0), Shop)
server.daemon_threads = True
with open(os.path.join(folder, "port.part"), "w") as f:
    f.write(str(server.server_address[1]))
os.rename(os.path.join(folder, "port.part"), os.path.join(folder, "port"))
server.serve_forever()
