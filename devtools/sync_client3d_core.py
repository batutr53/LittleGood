"""Vendor the existing simulation dependency closure into the standalone 3D client.

Generated files retain original class names and behavior; only res:// paths change.
Run again after editing parent simulation. Never copies saves or credentials.
"""
from pathlib import Path
import re,shutil,json,hashlib
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'client3d/legacy'
roots=['world_gen','persistence','adventure','adventure_3d_coordinates','regions','kingdom','industry','parallel_play','rpg_progression','armory','realm_roster','colony','estate','equipment_3d_profile','modular_3d_actor']
class_map={}
for p in (ROOT/'scripts').glob('*.gd'):
    match=re.search(r'^class_name (\w+)',p.read_text(encoding='utf-8-sig'),re.M)
    if match:class_map[match.group(1)]=p.relative_to(ROOT).as_posix()
pending=['scripts/'+name+'.gd' for name in roots]
seen=set();assets=set()
while pending:
    relative=pending.pop()
    if relative in seen:continue
    seen.add(relative);text=(ROOT/relative).read_text(encoding='utf-8-sig')
    for path in re.findall(r'res://(scripts/[\w_/.]+\.gd)',text):pending.append(path)
    for name,path in class_map.items():
        if re.search(r'\b'+name+r'\b',text):pending.append(path)
    for path in re.findall(r'res://(assets/[^"\n]+)',text):
        if (ROOT/path).is_file():assets.add(path)
for directory in ['assets/adventure','assets/kingdom','assets/rpg','assets/three_d/characters','assets/three_d/weapons','assets/three_d/environment']:
    for p in (ROOT/directory).rglob('*'):
        if p.is_file() and p.suffix!='.import':assets.add(p.relative_to(ROOT).as_posix())
assets.add('assets/third_party/quaternius/knight/Sword.fbx')
assets.add('assets/three_d/terrain.gdshader')
assets.add('scenes/three_d/modular_warrior.tscn')
report=[]
for relative in sorted(seen|assets):
    source=ROOT/relative;dest=OUT/relative;dest.parent.mkdir(parents=True,exist_ok=True)
    if source.suffix in ['.gd','.tscn','.tres','.gdshader']:
        text=source.read_text(encoding='utf-8-sig').replace('res://scripts/','res://legacy/scripts/').replace('res://assets/','res://legacy/assets/').replace('res://scenes/','res://legacy/scenes/')
        dest.write_text(text,encoding='utf-8')
    else:shutil.copyfile(source,dest)
    report.append({'source':relative,'sha256':hashlib.sha256(source.read_bytes()).hexdigest()})
(OUT/'SOURCE_MANIFEST.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print('Synced',len(seen),'simulation scripts and',len(assets),'assets; no save or credential files copied.')
