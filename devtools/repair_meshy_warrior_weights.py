"""Conservative torso/hand separation for the first Meshy source candidate.

Preserves the downloaded source. This is a candidate repair, not artist approval.
Run from the repository root with Python + NumPy.
"""
import json
import struct
from pathlib import Path
import numpy as np

root = Path("assets/third_party/meshy")
source = (root / "warrior_rigged_source.glb").read_bytes()
json_size = struct.unpack_from("<I", source, 12)[0]
document = json.loads(source[20:20 + json_size])
binary = bytearray(source[28 + json_size:])

def accessor(index):
    spec = document["accessors"][index]
    view = document["bufferViews"][spec["bufferView"]]
    assert "byteStride" not in view, "Interleaved source needs explicit handling"
    dtype = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}[spec["componentType"]]
    columns = {"VEC3": 3, "VEC4": 4}[spec["type"]]
    return np.frombuffer(binary, dtype=dtype, count=spec["count"] * columns,
                         offset=view.get("byteOffset", 0) + spec.get("byteOffset", 0)).reshape(-1, columns)

attributes = document["meshes"][0]["primitives"][0]["attributes"]
positions = accessor(attributes["POSITION"])
joints = accessor(attributes["JOINTS_0"])
weights = accessor(attributes["WEIGHTS_0"])
names = [document["nodes"][i]["name"] for i in document["skins"][0]["joints"]]
arm_indices = [i for i, name in enumerate(names) if any(s in name for s in ("Arm", "Hand", "Shoulder"))]
# Meshy attached parts of the tabard and chest to the swinging forearms.
# Remove only those impossible influences; preserve the dedicated cloth chain.
torso = ((np.abs(positions[:, 0]) < 0.175) & (positions[:, 1] > 0.55)
         & (positions[:, 1] < 1.25)) | (positions[:, 1] < 0.78)
bad = torso[:, None] & np.isin(joints, arm_indices)
changed = np.any(bad & (weights > 0.001), axis=1)
weights[bad] = 0
sums = weights.sum(axis=1)
empty = sums < 1e-6
joints[empty, 0] = names.index("mixamorig:Hips")
weights[empty, 0] = 1
weights[:] /= weights.sum(axis=1)[:, None]
assert np.allclose(weights.sum(axis=1), 1, atol=1e-5)
encoded = json.dumps(document, separators=(",", ":")).encode()
encoded += b" " * (-len(encoded) % 4)
binary += b"\0" * (-len(binary) % 4)
output = (struct.pack("<III", 0x46546C67, 2, 28 + len(encoded) + len(binary))
          + struct.pack("<I4s", len(encoded), b"JSON") + encoded
          + struct.pack("<I4s", len(binary), b"BIN\0") + binary)
(root / "warrior_weight_candidate.glb").write_bytes(output)
print(f"Repaired {int(changed.sum())} of {len(positions)} vertex weights; source preserved")
