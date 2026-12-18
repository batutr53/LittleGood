from pathlib import Path
import math,re
out=Path('assets/three_d/original')
def model(job,color,weapon):
 lines=['[gd_scene load_steps=5 format=3]','[sub_resource type="StandardMaterial3D" id="armor"]',f'albedo_color = Color({color}, 1)','roughness = 0.72','[sub_resource type="StandardMaterial3D" id="metal"]','albedo_color = Color(0.63, 0.69, 0.72, 1)','metallic = 0.45','[sub_resource type="BoxMesh" id="box"]','size = Vector3(1,1,1)','[sub_resource type="SphereMesh" id="head"]','radius = 0.22','height = 0.44',f'[node name="{job}" type="Node3D"]']
 def node(name,pos,scale,mat='armor',parent='.',shape='box'):
  lines.extend([f'[node name="{name}" type="MeshInstance3D" parent="{parent}"]',f'position = Vector3({pos})',f'scale = Vector3({scale})',f'mesh = SubResource("{shape}")',f'material_override = SubResource("{mat}")'])
 node('Torso','0,1.12,0','.65,.65,.34');node('Head','0,1.7,0','1,1,1','metal',shape='head');node('Belt','0,.85,0','.7,.12,.39','metal')
 for side,x in [('Left',-.43),('Right',.43)]:
  lines.extend([f'[node name="{side}Arm" type="Node3D" parent="."]',f'position = Vector3({x},1.4,0)'])
  node('Shoulder','0,0,0','.34,.24,.42','metal',side+'Arm');node('Arm','0,-.3,0','.2,.6,.22',parent=side+'Arm')
 for side,x in [('Left',-.2),('Right',.2)]:
  lines.extend([f'[node name="{side}Leg" type="Node3D" parent="."]',f'position = Vector3({x},.8,0)'])
  node('Leg','0,-.32,0','.24,.64,.25',parent=side+'Leg');node('Boot','0,-.67,-.07','.28,.17,.43','metal',side+'Leg')
 node('Weapon','0,-.25,-.4','.1,1.05,.12','metal','RightArm')
 if job in ['Warrior','Priest']:node('Shield','0,-.25,-.18','.1,.75,.55','armor','LeftArm')
 if job=='Mage':node('Robe','0,.72,0','.68,.8,.5');node('StaffGem','0,.32,-.4','.8,.8,.8','armor','RightArm','head')
 if job=='Rogue':node('Dagger','0,-.4,-.26','.08,.55,.1','metal','LeftArm')
 (out/(job.lower()+'.tscn')).write_text(re.sub(r'(?<![\d\w])\.(\d)',r'0.\1','\n'.join(lines)+'\n'))
for args in [('Warrior','0.24,0.33,0.43','sword'),('Priest','0.75,0.69,0.46','mace'),('Mage','0.24,0.28,0.59','staff'),('Rogue','0.22,0.35,0.29','daggers')]:model(*args)
