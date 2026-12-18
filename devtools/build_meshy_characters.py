"""Build modular, locally weighted game derivatives; never overwrite AI sources.

The account's first rig supplies its licensed skeleton and locomotion clips.
All additional action curves and anatomical weights are original adaptations.
Run after downloading source GLBs. Missing sources are reported, never invented.
"""
import copy
import json
import struct
from pathlib import Path
import numpy as np

ROOT = Path("assets/third_party/meshy")
OUT = Path("assets/three_d/characters")
OUT.mkdir(parents=True, exist_ok=True)
DT = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}

def read(path):
    b = path.read_bytes()
    size = struct.unpack_from("<I", b, 12)[0]
    return json.loads(b[20:20 + size]), bytearray(b[28 + size:])

def array(doc, binary, index):
    a = doc["accessors"][index]
    v = doc["bufferViews"][a["bufferView"]]
    assert "byteStride" not in v
    return np.frombuffer(binary, dtype=DT[a["componentType"]],
                         count=a["count"] * WIDTH[a["type"]],
                         offset=v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, WIDTH[a["type"]]).copy()

def add(doc, binary, values, kind, component=5126):
    values = np.asarray(values, dtype=DT[component])
    if kind == "SCALAR":
        values = values.reshape(-1)
    binary += b"\0" * (-len(binary) % 4)
    view = len(doc["bufferViews"])
    doc["bufferViews"].append({"buffer": 0, "byteOffset": len(binary), "byteLength": values.nbytes})
    binary += values.tobytes()
    index = len(doc["accessors"])
    spec = {"bufferView": view, "componentType": component, "count": len(values), "type": kind}
    if kind in ("SCALAR", "VEC3"):
        spec["min"] = values.reshape(len(values), -1).min(axis=0).tolist()
        spec["max"] = values.reshape(len(values), -1).max(axis=0).tolist()
    doc["accessors"].append(spec)
    return index

def write(path, doc, binary):
    # Discard unused source/donor geometry and donor texture buffers after adaptation.
    references = set()
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            references.update(primitive["attributes"].values())
            references.add(primitive["indices"])
    references.update(s["inverseBindMatrices"] for s in doc.get("skins", []))
    for animation in doc.get("animations", []):
        for sampler in animation["samplers"]:
            references.update((sampler["input"], sampler["output"]))
    accessor_map = {old: new for new, old in enumerate(sorted(references))}
    accessors = [copy.deepcopy(doc["accessors"][i]) for i in sorted(references)]
    views = {a["bufferView"] for a in accessors}
    views.update(image["bufferView"] for image in doc.get("images", []) if "bufferView" in image)
    view_map = {old: new for new, old in enumerate(sorted(views))}
    compact = bytearray()
    new_views = []
    for i in sorted(views):
        view = copy.deepcopy(doc["bufferViews"][i])
        start = view.get("byteOffset", 0)
        compact += b"\0" * (-len(compact) % 4)
        view["byteOffset"] = len(compact)
        compact += binary[start:start+view["byteLength"]]
        new_views.append(view)
    for a in accessors: a["bufferView"] = view_map[a["bufferView"]]
    for image in doc.get("images", []):
        if "bufferView" in image: image["bufferView"] = view_map[image["bufferView"]]
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            primitive["indices"] = accessor_map[primitive["indices"]]
            primitive["attributes"] = {k: accessor_map[v] for k, v in primitive["attributes"].items()}
    for skin in doc.get("skins", []): skin["inverseBindMatrices"] = accessor_map[skin["inverseBindMatrices"]]
    for animation in doc.get("animations", []):
        for sampler in animation["samplers"]:
            sampler["input"] = accessor_map[sampler["input"]]
            sampler["output"] = accessor_map[sampler["output"]]
    doc["accessors"], doc["bufferViews"], binary = accessors, new_views, compact
    doc["buffers"] = [{"byteLength": len(binary)}]
    data = json.dumps(doc, separators=(",", ":")).encode()
    data += b" " * (-len(data) % 4)
    binary += b"\0" * (-len(binary) % 4)
    path.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(data) + len(binary))
                     + struct.pack("<I4s", len(data), b"JSON") + data
                     + struct.pack("<I4s", len(binary), b"BIN\0") + binary)

def quat_mul(a, b):
    x, y, z, w = a; X, Y, Z, W = b
    return [w*X+x*W+y*Z-z*Y, w*Y-x*Z+y*W+z*X, w*Z+x*Y-y*X+z*W, w*W-x*X-y*Y-z*Z]

def rotation(n):
    x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    m = np.eye(4)
    m[:3, :3] = [[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)],
                 [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)],
                 [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]]
    m[:3, :3] = m[:3, :3] @ np.diag(n.get("scale", [1, 1, 1]))
    m[:3, 3] = n.get("translation", [0, 0, 0])
    return m

donor, donor_binary = read(ROOT / "warrior_rigged_source.glb")
parents = {c: i for i, n in enumerate(donor["nodes"]) for c in n.get("children", [])}
world_matrices = {}
def world(i):
    if i not in world_matrices:
        world_matrices[i] = (world(parents[i]) if i in parents else np.eye(4)) @ rotation(donor["nodes"][i])
    return world_matrices[i]

joint_nodes = donor["skins"][0]["joints"]
names = [donor["nodes"][i]["name"].replace("mixamorig:", "") for i in joint_nodes]
points = {name: world(node)[:3, 3] for name, node in zip(names, joint_nodes)}
segments = [("Hips", "Spine"), ("Spine", "Spine1"), ("Spine1", "Spine2"), ("Spine2", "Neck"), ("Neck", "Head"), ("Head", "HeadTop_End")]
for side in ("Left", "Right"):
    segments += [(side+"Shoulder", side+"Arm"), (side+"Arm", side+"ForeArm"),
                 (side+"ForeArm", side+"Hand"), (side+"Hand", side+"HandMiddle1"),
                 (side+"UpLeg", side+"Leg"), (side+"Leg", side+"Foot"), (side+"Foot", side+"ToeBase")]

def weights_for(p):
    distances = []
    for start, end in segments:
        a, b = points[start], points[end]
        line = b-a
        t = np.clip(((p-a) @ line) / max(1e-8, line@line), 0, 1)
        distance = np.linalg.norm(p-a-t[:, None]*line, axis=1)
        # Do not let a hand or lower arm pull the chest/tabard across the body.
        arm = any(k in start for k in ("Arm", "Hand", "Shoulder"))
        if arm:
            invalid = (np.abs(p[:, 0]) < 0.18) | (p[:, 1] < 0.82)
            invalid |= (p[:, 0] < 0) if start.startswith("Left") else (p[:, 0] > 0)
            distance[invalid] = 100
        elif "Leg" in start or "Foot" in start:
            distance[p[:, 1] > 0.9] = 100
        else:
            distance[(np.abs(p[:, 0]) > 0.22) & (p[:, 1] > 0.9) & (p[:, 1] < 1.34)] = 100
        distances.append(distance)
    distances = np.array(distances).T
    closest = np.argsort(distances, axis=1)[:, :4]
    chosen = np.take_along_axis(distances, closest, axis=1)
    w = np.exp(-(chosen-chosen[:, :1])*55)
    w /= w.sum(axis=1)[:, None]
    joints = np.array([names.index(s) for s, _ in segments], dtype=np.uint16)[closest]
    return joints, w.astype(np.float32)

def action(doc, binary, name, duration, curves):
    animation = {"name": name, "samplers": [], "channels": []}
    times = np.array([0, duration*.25, duration*.52, duration], dtype=np.float32)
    input_index = add(doc, binary, times, "SCALAR")
    # Every clip owns a complete pose: returning from a run or strike must not
    # leave untracked limbs frozen in the previous animation's last frame.
    animated = {bone for bone, _, _ in curves}
    curves = list(curves) + [(bone, 0, [0, 0, 0, 0]) for bone in names if bone not in animated]
    for bone, axis, angles in curves:
        node = joint_nodes[names.index(bone)]
        rest = doc["nodes"][node].get("rotation", [0, 0, 0, 1])
        output = []
        for angle in angles:
            q = [0., 0., 0., float(np.cos(angle/2))]
            q[axis] = float(np.sin(angle/2))
            output.append(quat_mul(rest, q))
        output_index = add(doc, binary, output, "VEC4")
        animation["channels"].append({"sampler": len(animation["samplers"]), "target": {"node": node, "path": "rotation"}})
        animation["samplers"].append({"input": input_index, "output": output_index, "interpolation": "LINEAR"})
    for node in joint_nodes:
        output_index = add(doc, binary, [doc["nodes"][node].get("translation", [0, 0, 0])] * 4, "VEC3")
        animation["channels"].append({"sampler": len(animation["samplers"]), "target": {"node": node, "path": "translation"}})
        animation["samplers"].append({"input": input_index, "output": output_index, "interpolation": "LINEAR"})
    doc["animations"].append(animation)

report = {}
for key, source in {"warrior": "warrior_heavy_source.glb", "warrior_light": "warrior_source.glb", "priest": "priest_source.glb", "mage": "mage_source.glb", "rogue": "rogue_source.glb", "golem": "golem_source.glb"}.items():
    if not (ROOT / source).exists():
        print("Missing", source); continue
    doc, binary = read(ROOT / source)
    primitive = doc["meshes"][0]["primitives"][0]
    attrs = {name: array(doc, binary, index) for name, index in primitive["attributes"].items()}
    p = attrs["POSITION"]
    low, high = p.min(axis=0), p.max(axis=0)
    scale = 1.7 / (high[1]-low[1])
    p[:] = (p - [(low[0]+high[0])/2, low[1], (low[2]+high[2])/2]) * scale
    attrs["JOINTS_0"], attrs["WEIGHTS_0"] = weights_for(p)
    # Long robes/tabards are cloth surfaces, not two independent thighs. Keep
    # their hem on the pelvis so locomotion does not tear it between leg bones.
    cloth = (p[:, 1] > .24) & (p[:, 1] < .82)
    if key not in ("mage", "priest"):
        cloth &= (np.abs(p[:, 0]) < .12) & (np.abs(p[:, 2]) > .1)
    attrs["JOINTS_0"][cloth] = [names.index("Hips"), 0, 0, 0]
    attrs["WEIGHTS_0"][cloth] = [1, 0, 0, 0]
    indices = array(doc, binary, primitive["indices"]).reshape(-1, 3)
    center = p[indices].mean(axis=1)
    slot = np.full(len(indices), 1)
    slot[center[:, 1] < 0.80] = 3
    slot[center[:, 1] < 0.22] = 4
    slot[(np.abs(center[:, 0]) > 0.21) & (center[:, 1] > 0.82) & (center[:, 1] < 1.13)] = 2
    slot[center[:, 1] > 1.43] = 0
    # Merge the licensed source skeleton/locomotion buffers without touching sources.
    binary += b"\0" * (-len(binary) % 4)
    binary_offset, view_offset, accessor_offset = len(binary), len(doc["bufferViews"]), len(doc["accessors"])
    binary += donor_binary
    for view in copy.deepcopy(donor["bufferViews"]):
        view["byteOffset"] = view.get("byteOffset", 0) + binary_offset
        doc["bufferViews"].append(view)
    for spec in copy.deepcopy(donor["accessors"]):
        spec["bufferView"] += view_offset
        doc["accessors"].append(spec)
    doc["nodes"] = copy.deepcopy(donor["nodes"])
    doc["scenes"], doc["scene"] = copy.deepcopy(donor["scenes"]), 0
    doc["skins"] = copy.deepcopy(donor["skins"])
    doc["skins"][0]["inverseBindMatrices"] += accessor_offset
    doc["animations"] = copy.deepcopy(donor["animations"])
    for clip in doc["animations"]:
        for sampler in clip["samplers"]:
            sampler["input"] += accessor_offset; sampler["output"] += accessor_offset
    doc["meshes"] = []
    mesh_node = next(i for i, n in enumerate(doc["nodes"]) if "mesh" in n)
    doc["nodes"][mesh_node] = {"name": "EquipmentParts", "children": []}
    for index, name in enumerate(("head", "armor", "hands", "legs", "feet")):
        triangles = indices[slot == index]
        if not len(triangles): continue
        unique, remap = np.unique(triangles, return_inverse=True)
        attributes = {}
        for attr, values in attrs.items():
            values = values[unique]
            kind = "VEC" + str(values.shape[1])
            attributes[attr] = add(doc, binary, values, kind, 5123 if attr == "JOINTS_0" else 5126)
        output = {"attributes": attributes, "indices": add(doc, binary, remap.astype(np.uint32), "SCALAR", 5125), "material": primitive.get("material", 0)}
        child = len(doc["nodes"])
        doc["nodes"][mesh_node]["children"].append(child)
        doc["nodes"].append({"name": "Slot_"+name, "mesh": len(doc["meshes"]), "skin": 0})
        doc["meshes"].append({"name": "Slot_"+name, "primitives": [output]})
    action(doc, binary, "Idle", 2.4, [("Spine2", 0, [0, .018, -.014, 0])])
    action(doc, binary, "Attack", .55, [("RightArm", 0, [0, -1.25, .55, 0]), ("RightForeArm", 0, [0, -.9, .1, 0]), ("Spine1", 1, [0, -.25, .3, 0])])
    action(doc, binary, "Cast", .8, [("LeftArm", 0, [0, -1.2, -1.1, 0]), ("RightArm", 0, [0, -1.2, -1.1, 0])])
    action(doc, binary, "Dodge", .5, [("Hips", 0, [0, -.6, -.6, 0]), ("Spine1", 0, [0, .3, .3, 0])])
    action(doc, binary, "Hit", .3, [("Spine2", 0, [0, -.2, -.1, 0])])
    action(doc, binary, "Death", .9, [("Hips", 0, [0, -.35, -1.0, -1.45])])
    write(OUT / (key + ".glb"), doc, binary)
    report[key] = {"source": source, "triangles": int(len(indices)), "parts": len(doc["meshes"]), "bones": len(joint_nodes), "clips": [a["name"] for a in doc["animations"]]}
    print(key, report[key])
(OUT / "build-report.json").write_text(json.dumps(report, indent=2))
