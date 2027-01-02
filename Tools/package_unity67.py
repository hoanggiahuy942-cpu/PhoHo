"""Đóng gói dự án Unity 6.7 sạch, không mang theo Library hoặc DLL của 5.6."""
from pathlib import Path
import json
import re
from zipfile import ZipFile, ZIP_DEFLATED

root = Path(__file__).resolve().parents[1]
output = root / "build" / "PhoHo-Unity67.zip"
output.parent.mkdir(exist_ok=True)
prefix = "PhoHo-Unity67/"
files = {}
for pattern in ("Assets/Editor/*.cs", "Assets/Scripts/*.cs", "Assets/Resources/*",
                "Assets/PhoHo.unity*", "Assets/Scripts/PhoGame.cs.meta",
                "ProjectSettings/EditorBuildSettings.asset", "Art/Font-license.txt"):
    for path in root.glob(pattern):
        if path.is_file() and not path.name.startswith("."):
            files[path.relative_to(root).as_posix()] = path.read_bytes()
manifest = json.loads((root / "Packages/manifest.json").read_bytes())
manifest["dependencies"]["com.unity.render-pipelines.universal"] = "17.7.0"
files["Packages/manifest.json"] = json.dumps(manifest, indent=2).encode()
files["ProjectSettings/ProjectVersion.txt"] = (
    "m_EditorVersion: 6000.7.0f1\nm_EditorVersionWithRevision: 6000.7.0f1 (ea2b73bb28cf)\n"
).encode()
city_file = "Assets/Resources/city.json"
data = json.loads(files[city_file])
if not any(item["name"] == "HanhCart" for item in data["items"]):
    data["meshes"].append(json.loads((root / "Unity5/Cart.json").read_bytes()))
    data["items"].append(dict(name="HanhCart", x=-52.1, y=.055, z=33.45,
                              angle=0., kind="vendor", label="Cô Hạnh"))
    data["walls"].append(dict(x=-52.1, z=33.45, w=.74, d=1.50))
    files[city_file] = json.dumps(data, ensure_ascii=False, separators=(",", ":")).encode()
meshes = {m["name"] for m in data["meshes"]}
assert {"HanhCart", "Nam", "Streets"} <= meshes
assert all(i["name"] in meshes for i in data["items"])
for mesh in data["meshes"]:
    assert 0 <= min(mesh["t"]) <= max(mesh["t"]) < len(mesh["v"]) // 3
    assert len(mesh["t"]) == 3*len(mesh["c"])
for asset, owner in (("Assets/Scripts/PhoGame.cs", "Assets/PhoHo.unity"),
                     ("Assets/PhoHo.unity", "ProjectSettings/EditorBuildSettings.asset")):
    guid = re.search(rb"guid: ([a-f0-9]{32})", files[asset+".meta"])[1]
    assert guid in files[owner] and files[asset]
for resource in ("cover.png","quarter.bytes","PhoFont.ttf","Street.shader","PlayerSurface.shader",
                 "ClearCoat.shader","Sunset.shader"):
    assert files["Assets/Resources/" + resource]
assert b"supportsDynamicBatching" not in files["Assets/Editor/MobilePipeline.cs"]
files["MO-GAME.txt"] = (root / "Docs/Unity67.md").read_bytes()
with ZipFile(output,"w",compression=ZIP_DEFLATED) as out:
    for name, payload in sorted(files.items()):
        out.writestr(prefix+name,payload)
with ZipFile(output) as archive:
    assert archive.testzip() is None
    assert set(archive.namelist()) == {prefix + name for name in files}
print(output.name, len(files), "files", len(meshes), "meshes", len(data["items"]), "placements")
