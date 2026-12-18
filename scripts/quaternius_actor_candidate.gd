extends Node3D
# Candidate CC0 actor. Animation is visual only; Adventure.step remains authoritative.
var moving=0.0
var swing=0.0
var defeated=false
var player:AnimationPlayer
var last=""
func _ready():
	var players=find_children("*","AnimationPlayer",true,false)
	if not players.is_empty():player=players[0]
func _process(_delta):
	if not is_instance_valid(player):return
	var clip="HumanArmature|Death" if defeated else "HumanArmature|swordAttackJump" if swing>0 else "HumanArmature|Run" if moving>.1 else "HumanArmature|Idle"
	if clip==last:return
	last=clip
	if player.has_animation(clip):
		var animation=player.get_animation(clip)
		animation.loop_mode=Animation.LOOP_LINEAR if clip.ends_with("Run") or clip.ends_with("Idle") else Animation.LOOP_NONE
		player.play(clip,.12)
