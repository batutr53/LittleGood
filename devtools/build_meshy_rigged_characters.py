"""Use each Meshy character's own rig and clips. No cross-character guessed weights.

Sources remain untouched; split derivatives expose the existing equipment slots.
Requires NumPy and the completed CLI rigging/animation downloads.
"""
import copy
import json
import struct
from pathlib import Path
import numpy as np

ROOT = Path("assets/third_party/meshy")
OUT = Path("assets/three_d/characters")
DT = {5126:"<f4",5125:"<u4",5123:"<u2",5121:"u1"}
WIDTH = {"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}
def read(path):
    b=path.read_bytes();size=struct.unpack_from("<I",b,12)[0]
    return json.loads(b[20:20+size]),bytearray(b[28+size:])
def array(doc,binary,index):
    a=doc["accessors"][index];v=doc["bufferViews"][a["bufferView"]]
    assert "byteStride" not in v
    return np.frombuffer(binary,dtype=DT[a["componentType"]],count=a["count"]*WIDTH[a["type"]],offset=v.get("byteOffset",0)+a.get("byteOffset",0)).reshape(-1,WIDTH[a["type"]]).copy()
def add(doc,binary,values,kind,component=5126):
    values=np.asarray(values,dtype=DT[component]);binary+=b"\0"*(-len(binary)%4)
    view=len(doc["bufferViews"]);doc["bufferViews"].append({"buffer":0,"byteOffset":len(binary),"byteLength":values.nbytes});binary+=values.tobytes()
    spec={"bufferView":view,"componentType":component,"count":values.size//WIDTH[kind],"type":kind}
    if kind in ("VEC3","SCALAR"):
        rows=values.reshape(-1,WIDTH[kind]);spec["min"]=rows.min(axis=0).tolist();spec["max"]=rows.max(axis=0).tolist()
    doc["accessors"].append(spec);return len(doc["accessors"])-1
def write(path,doc,binary):
    # Compact only referenced buffers, retaining PBR images, weights and curves.
    used=set()
    for m in doc["meshes"]:
        for p in m["primitives"]: used.update(p["attributes"].values());used.add(p["indices"])
    used.update(s["inverseBindMatrices"] for s in doc.get("skins",[]))
    for a in doc["animations"]:
        for s in a["samplers"]:used.update((s["input"],s["output"]))
    amap={old:i for i,old in enumerate(sorted(used))};accessors=[doc["accessors"][i] for i in sorted(used)]
    views={a["bufferView"] for a in accessors};views.update(i["bufferView"] for i in doc.get("images",[]) if "bufferView" in i)
    vmap={old:i for i,old in enumerate(sorted(views))};new=bytearray();new_views=[]
    for i in sorted(views):
        v=copy.deepcopy(doc["bufferViews"][i]);start=v.get("byteOffset",0);new+=b"\0"*(-len(new)%4);v["byteOffset"]=len(new);new+=binary[start:start+v["byteLength"]];new_views.append(v)
    for a in accessors:a["bufferView"]=vmap[a["bufferView"]]
    for i in doc.get("images",[]):
        if "bufferView" in i:i["bufferView"]=vmap[i["bufferView"]]
    for m in doc["meshes"]:
        for p in m["primitives"]:p["indices"]=amap[p["indices"]];p["attributes"]={k:amap[v] for k,v in p["attributes"].items()}
    for s in doc.get("skins",[]):s["inverseBindMatrices"]=amap[s["inverseBindMatrices"]]
    for a in doc["animations"]:
        for s in a["samplers"]:s["input"]=amap[s["input"]];s["output"]=amap[s["output"]]
    doc["accessors"]=accessors;doc["bufferViews"]=new_views;doc["buffers"]=[{"byteLength":len(new)}]
    data=json.dumps(doc,separators=(",",":")).encode();data+=b" "*(-len(data)%4);new+=b"\0"*(-len(new)%4)
    path.write_bytes(struct.pack("<III",0x46546C67,2,28+len(data)+len(new))+struct.pack("<I4s",len(data),b"JSON")+data+struct.pack("<I4s",len(new),b"BIN\0")+new)

def merge_clips(doc,binary,path,names,durations=None):
    other,data=read(path);assert len(other["animations"])==len(names),(path,len(other["animations"]),names)
    node_map={n.get("name"):i for i,n in enumerate(doc["nodes"])}
    binary+=b"\0"*(-len(binary)%4);offset=len(binary);vbase=len(doc["bufferViews"]);abase=len(doc["accessors"]);binary+=data
    for v in copy.deepcopy(other["bufferViews"]):v["byteOffset"]=v.get("byteOffset",0)+offset;doc["bufferViews"].append(v)
    for a in copy.deepcopy(other["accessors"]):a["bufferView"]+=vbase;doc["accessors"].append(a)
    for source,name in zip(other["animations"],names):
        clip=copy.deepcopy(source);clip["name"]=name
        for channel in clip["channels"]:
            target=other["nodes"][channel["target"]["node"]].get("name")
            assert target in node_map,target;channel["target"]["node"]=node_map[target]
        for sampler in clip["samplers"]:
            sampler["input"]+=abase;sampler["output"]+=abase
            if durations and name in durations:
                times=array(doc,binary,sampler["input"])
                times*=durations[name]/max(float(times.max()),.01)
                sampler["input"]=add(doc,binary,times,"SCALAR")
        doc["animations"].append(clip)

report={}
for key in ["warrior","warrior_light","priest","mage","rogue"]:
    running=ROOT/f"{key}_pro_running_source.glb"
    actions=ROOT/f"{key}_pro_actions_source.glb"
    if not running.exists() or not actions.exists():print("Pending sources:",key);continue
    doc,binary=read(running)
    for clip in doc["animations"]:clip["name"]="Running"
    merge_clips(doc,binary,ROOT/f"{key}_pro_walking_source.glb",["Walking"])
    merge_clips(doc,binary,actions,["Idle","Attack","Cast","Dodge","Hit","Death"],{"Attack":.55,"Cast":.8,"Dodge":.5,"Hit":.3})
    if key=="rogue" and (ROOT/"rogue_pro_bowshot_source.glb").exists():
        merge_clips(doc,binary,ROOT/"rogue_pro_bowshot_source.glb",["BowAttack"],{"BowAttack":.55})
    source=copy.deepcopy(doc["meshes"])
    doc["meshes"]=[];triangles=0
    for node in list(doc["nodes"]):
        if "mesh" not in node:continue
        primitives=source[node.pop("mesh")]["primitives"]
        skin=node.pop("skin",None);node.setdefault("children",[])
        for primitive in primitives:
            attrs={k:array(doc,binary,v) for k,v in primitive["attributes"].items()}
            indices=array(doc,binary,primitive["indices"]).reshape(-1,3);p=attrs["POSITION"]
            # A robe's skirt is one hanging cloth surface. Keep it on the
            # pelvis instead of stretching its two halves with opposite knees.
            if key in ("mage", "priest"):
                cloth=(p[:,1]>.24)&(p[:,1]<.82)
                hip=next(i for i,n in enumerate(doc["skins"][skin]["joints"]) if doc["nodes"][n].get("name")=="Hips")
                attrs["JOINTS_0"][cloth]=[hip,0,0,0]
                attrs["WEIGHTS_0"][cloth]=[1,0,0,0]
            center=p[indices].mean(axis=1);slot=np.full(len(indices),1)
            slot[center[:,1]<.8]=3;slot[center[:,1]<.22]=4
            slot[(np.abs(center[:,0])>.21)&(center[:,1]>.82)&(center[:,1]<1.13)]=2
            slot[center[:,1]>1.43]=0;triangles+=len(indices)
            for index,name in enumerate(("head","armor","hands","legs","feet")):
                faces=indices[slot==index]
                if not len(faces):continue
                unique,remap=np.unique(faces,return_inverse=True)
                attributes={}
                for attr,values in attrs.items():
                    spec=doc["accessors"][primitive["attributes"][attr]]
                    attributes[attr]=add(doc,binary,values[unique],spec["type"],spec["componentType"])
                out={"attributes":attributes,"indices":add(doc,binary,remap.reshape(-1),"SCALAR",5125),"material":primitive.get("material",0)}
                child={"name":"Slot_"+name,"mesh":len(doc["meshes"])}
                if skin is not None:child["skin"]=skin
                node["children"].append(len(doc["nodes"]));doc["nodes"].append(child)
                doc["meshes"].append({"name":"Slot_"+name,"primitives":[out]})
    write(OUT/f"{key}.glb",doc,binary)
    report[key]={"triangles":triangles,"bones":len(doc["skins"][0]["joints"]),"parts":len(doc["meshes"]),"clips":[a["name"] for a in doc["animations"]],"rig_source":running.name,"actions_source":actions.name}
    print(key,report[key])
(OUT/"rigged-build-report.json").write_text(json.dumps(report,indent=2))
