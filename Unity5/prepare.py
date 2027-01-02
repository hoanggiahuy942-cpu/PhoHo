"""Tạo bản Unity 5.6 độc lập, giữ nguyên project Unity 6 ở gốc."""
import json
from pathlib import Path
import shutil

root = Path(__file__).resolve().parents[1]
source = root / "Assets/Resources"
project = root / "build/Unity56"
resources = project / "Assets/Resources"
for folder in (resources, project / "Assets/Plugins", project / "Assets/Editor",project / "ProjectSettings"):
    folder.mkdir(parents=True, exist_ok=True)

data = json.loads((source / "city.json").read_text(encoding="utf8"))
data["meshes"].append(json.loads((root / "Unity5/Cart.json").read_text(encoding="utf8")))
data["items"].append(dict(name="HanhCart", x=-52.1, y=.055, z=33.45, angle=0., kind="static", label="Cô Hạnh"))
data["walls"].append(dict(x=-52.1, z=33.45, w=.74, d=1.50))
# Unity 5 chỉ có chỉ mục 16 bit. Tách theo tam giác trước khi bung màu mặt.
parts = []
for mesh in data["meshes"]:
    if len(mesh["t"]) <= 65535:
        parts.append(mesh)
        continue
    name = mesh["name"]
    placements = [obj for obj in data["items"] if obj["name"] == name]
    assert placements and all(obj["kind"] == "static" for obj in placements)
    for start in range(0, len(mesh["t"]), 60000):
        label = name if start == 0 else name + str(start // 60000)
        indices = mesh["t"][start:start + 60000]
        vertices = list(dict.fromkeys(indices))
        remap = {old: new for new, old in enumerate(vertices)}
        parts.append(dict(name=label, t=[remap[i] for i in indices],
                          v=[x for i in vertices for x in mesh["v"][3*i:3*i+3]],
                          c=mesh["c"][start//3:(start+len(indices))//3]))
        if start:
            data["items"].extend(dict(obj,name=label) for obj in placements)
assert sum(len(m["t"]) for m in parts) == sum(len(m["t"]) for m in data["meshes"])
assert all(len(m["t"]) == 3*len(m["c"]) <= 65535 for m in parts)
assert all(obj["name"] in {m["name"] for m in parts} for obj in data["items"])
data["meshes"] = parts
(resources / "city.json").write_text(json.dumps(data,ensure_ascii=False,separators=(",",":")),encoding="utf8")
for name in ("PhoFont.ttf","cover.png","quarter.bytes"):
    shutil.copy2(source / name, resources / name)
for name, mode in (("Street",0),("ClearCoat",1),("PlayerSurface",2)):
    shader=(root / "Unity5/Surface.cg").read_text(encoding="utf8")
    (resources / (name+".shader")).write_text(shader.replace("PHO_MODE",str(mode)).replace("PHO_NAME",name),encoding="utf8")
shutil.copy2(root / "Unity5/Sunset.shader", resources)
shutil.copy2(root / "Unity5/Build56.cs",project / "Assets/Editor")
shutil.copy2(root / "Unity5/Start56.cs",project / "Assets")
shutil.copy2(root / "Art/Font-license.txt",project)
shutil.copy2(root / "Unity5/README.md",project)
(project / "ProjectSettings/ProjectVersion.txt").write_text("m_EditorVersion: 5.6.7f1\n",encoding="utf8")
print(len(parts),"meshes",len(data["items"]),"placements",max(len(m["t"]) for m in parts),"max vertices")
