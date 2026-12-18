"""Original low-poly medieval environment studies; editable Godot resources."""
from pathlib import Path
import math
out=Path('assets/three_d/medieval');out.mkdir(parents=True,exist_ok=True)
class Scene:
 def __init__(self,name):self.name=name;self.resources=[];self.nodes=[];self.count=0
 def box(self,label,pos,size,material='stone',rotation=0):
  self.count+=1;i=str(self.count);self.resources+= [f'[sub_resource type="BoxMesh" id="m{i}"]',f'size = Vector3({", ".join(map(str,size))})',f'material = SubResource("{material}")'];self.nodes += [f'[node name="{label}{i}" type="MeshInstance3D" parent="."]',f'position = Vector3({", ".join(map(str,pos))})',f'rotation = Vector3(0, 0, {rotation})',f'mesh = SubResource("m{i}")']
 def save(self):
  colors={'stone':(.42,.43,.37),'lightstone':(.61,.58,.46),'wood':(.24,.14,.08),'plank':(.43,.29,.16),'roof':(.28,.17,.15),'metal':(.13,.15,.15),'cloth':(.46,.13,.1),'flame':(1,.46,.08)}
  mats=[]
  for key,c in colors.items():
   mats += [f'[sub_resource type="StandardMaterial3D" id="{key}"]',f'albedo_color = Color({c[0]}, {c[1]}, {c[2]}, 1)','roughness = 0.85']
   if key=='flame':mats += ['shading_mode = 0','emission_enabled = true','emission = Color(1, 0.25, 0.02, 1)','emission_energy_multiplier = 2.0']
  (out/(self.name+'.tscn')).write_text('\n'.join([f'[gd_scene load_steps={len(colors)+self.count+1} format=3]']+mats+self.resources+[f'[node name="{self.name}" type="Node3D"]']+self.nodes)+'\n')
s=Scene('temple_ruin')
s.box('Foundation',(0,.15,0),(5,.3,4.5));s.box('Step',(0,.15,2.6),(3,.3,.7),'lightstone');s.box('Step',(0,.08,3.1),(3.4,.16,.5),'lightstone')
for x in [-2,2]:
 for z in [-1.6,1.6]:
  s.box('ColumnBase',(x,.4,z),(.85,.25,.85),'lightstone')
  height=2.2 if x>0 and z<0 else 3.0
  for j in range(int(height/.4)):s.box('ColumnDrum',(x,.7+j*.4,z),(.54,.38,.54),'lightstone' if j%2 else 'stone')
  if height==3:s.box('Capital',(x,3.3,z),(.85,.25,.85),'lightstone')
s.box('Lintel',(0,3.55,1.6),(5,.4,.7),'lightstone');s.box('Frieze',(0,3.86,1.6),(4.6,.2,.6))
for x in [-1.7,-1,-.3,.4,1.1,1.8]:s.box('Carving',(x,3.61,1.99),(.12,.15,.08),'stone')
s.box('Altar',(0,.7,-.5),(1.4,1,.9));s.box('AltarTop',(0,1.24,-.5),(1.7,.16,1.1),'lightstone');s.box('Banner',(0,2.1,-1.8),(.8,1.4,.06),'cloth')
for j in range(8):s.box('Rubble',(-1.8+(j%4)*.9,.4,-2+(j//4)*.4),(.5,.3,.35),'stone',j*.11)
s.save()
s=Scene('watchtower')
for x in [-1,1]:
 for z in [-1,1]:s.box('Post',(x,1.8,z),(.26,3.6,.26),'wood')
for j in range(10):s.box('Deck',(-1.2+j*.27,3,0),(.25,.16,2.65),'plank')
for z in [-1.2,1.2]:
 s.box('Rail',(0,3.7,z),(2.7,.15,.15),'wood')
 for x in [-1,0,1]:s.box('RailingPost',(x,3.4,z),(.12,.75,.12),'wood')
for x in [-1.2,1.2]:s.box('Rail',(x,3.7,0),(.15,.15,2.5),'wood')
for x in [-1,1]:s.box('Brace',(x,1.8,0),(.16,2.8,.18),'wood',.65 if x<0 else -.65)
for j in range(9):s.box('LadderRung',(0,.3+j*.32,1.18),(.65,.09,.12),'plank')
for x in [-.35,.35]:s.box('Ladder',(x,1.65,1.18),(.09,3.3,.12),'wood')
for x in [-.7,.7]:s.box('Roof',(x,4.2,0),(1.75,.18,3.1),'roof',.38 if x<0 else -.38)
s.box('Flagpole',(1.1,4.5,0),(.07,1.5,.07),'wood');s.box('Flag',(1.5,4.9,0),(.75,.5,.04),'cloth');s.save()
s=Scene('brazier')
s.box('Foot',(0,.12,0),(.65,.24,.65));s.box('Pedestal',(0,.65,0),(.25,1,.25),'metal');s.box('Bowl',(0,1.2,0),(.7,.22,.7),'metal')
for x in [-.27,.27]:s.box('Basket',(x,1.4,0),(.06,.5,.65),'metal')
s.box('Flame',(0,1.5,0),(.28,.55,.28),'flame',.15);s.box('FlameCore',(0,1.38,0),(.38,.25,.38),'flame');s.save()
