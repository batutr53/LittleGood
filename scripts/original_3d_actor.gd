extends Node3D
# Original segmented-mesh animation study; not a skinned production rig.
var moving=0.0
var swing=0.0
var defeated=false
var elapsed=0.0
func _process(delta):
	elapsed+=delta
	for side in ["Left","Right"]:
		var sign=1 if side=="Left" else -1
		var leg=get_node(side+"Leg");leg.rotation.x=sin(elapsed*10)*.55*moving
		var arm=get_node(side+"Arm");arm.rotation.x=-sin(elapsed*10)*.4*moving
		if side=="Right" and swing>0:arm.rotation.x=-1.5*sin(swing/200.0*PI)
	rotation.z=lerp_angle(rotation.z,PI*.5 if defeated else 0.0,minf(1,delta*6))
