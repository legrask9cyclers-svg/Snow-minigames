extends Node3D
## Locally fitted skeleton for the CC0 Alpine Explorer. The rig uses gentle,
## procedural poses for a distant game camera and the comic ice finale.

var model: Node3D
var rig: Skeleton3D
var phase := 0.0
var weight := 0.0
var push_weight := 0.0
var rest_local: Dictionary = {}
var inverse_global: Dictionary = {}
var bones: Dictionary = {}
var appearance_index := 0
var appearance_material: ShaderMaterial
var hat_material: ShaderMaterial
var avatar_parts: Dictionary = {}

const COATS := [Color("#2b6674"),Color("#972f4f"),Color("#476845"),Color("#235599"),Color("#a65c20"),Color("#75478e"),Color("#38464c"),Color("#289381"),Color("#777344"),Color("#b74d39"),Color("#605c99"),Color("#316949")]
const HATS := [Color("#daa52b"),Color("#c6dbde"),Color("#c84c32"),Color("#8ccbad"),Color("#263b69"),Color("#f1b69f"),Color("#e56e37"),Color("#ebdf96"),Color("#ae4f78"),Color("#3e799c"),Color("#d6c3a7"),Color("#e5a3a6")]
const HAIR := [Color("#462b1f"),Color("#b58a51"),Color("#402921"),Color("#702e22"),Color("#1e1b1e"),Color("#d0b092"),Color("#ac663e"),Color("#403535"),Color("#c7b5a2"),Color("#8f4d2c"),Color("#33221c"),Color("#e0c78d")]
const EYES := [Color("#795b3c"),Color("#578fac"),Color("#56865a"),Color("#755a33"),Color("#493521"),Color("#77a8c3"),Color("#6a965f"),Color("#81734e"),Color("#8dabc2"),Color("#6b4b32"),Color("#516f75"),Color("#7d9159")]

## Head, hat, torso, left sleeve, right sleeve, optional outer clothing.
## The first appearance reproduces the source geometry. Every row uses one kit
## rig, so clothing exchanges preserve skinning and the actor's stride.
const APPEARANCES := [
	["Classic","Beanie","Classic","Classic","Classic",""],
	["Scout","","Classic","Padded","Padded","Scarf","Spiky"],
	["Classic","Tall","Broad","Padded","Padded",""],
	["Summit","","Classic","Classic","Classic","Poncho","Swept"],
	["Scout","Harbour","Broad","Classic","Padded","Scarf","Cropped"],
	["Round","Tall","Broad","Classic","Classic",""],
	["Summit","","Broad","Padded","Padded","","Cropped"],
	["Scout","Pilot","Classic","Classic","Classic","Poncho","Cropped"],
	["Round","Tall","Classic","Classic","Padded",""],
	["Summit","","Broad","Padded","Padded","Scarf","Spiky"],
	["Classic","Tall","Broad","Classic","Classic",""],
	["Round","Beanie","Classic","Padded","Padded",""],
]
const PART_FAMILIES := ["Head", "Hat", "Torso", "Arm_L", "Arm_R"]

func _ready() -> void:
	model = preload("res://assets/avatar_kit.glb").instantiate()
	add_child(model)
	model.scale = Vector3.ONE*.91
	model.position.y = .867
	rig = model.find_children("*","Skeleton3D",true,false)[0]
	appearance_material = ShaderMaterial.new()
	appearance_material.shader = preload("res://scripts/explorer_palette.gdshader")
	appearance_material.set_shader_parameter("base_color",preload("res://assets/avatar_kit_texture_0.png"))
	appearance_material.set_shader_parameter("detail",preload("res://assets/avatar_kit_normal.png"))
	appearance_material.set_shader_parameter("finish",preload("res://assets/avatar_kit_texture_0_metallic_roughness.png"))
	hat_material = appearance_material.duplicate() as ShaderMaterial
	hat_material.set_shader_parameter("hat_piece",true)
	for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var part_name := String(part.name)
		avatar_parts[part_name] = part
		if part_name in ["Head_Scout","Head_Summit","Hat_Harbour","Hat_Pilot"] or part_name.begins_with("Hair_"):
			continue # Own portrait atlas and fitted cap materials.
		if part_name.begins_with("Hat_"):
			part.set_surface_override_material(0,hat_material)
		elif not part_name.begins_with("Accessory_"):
			part.set_surface_override_material(0,appearance_material)
	set_appearance(appearance_index)
	for i in range(rig.get_bone_count()):
		var id := String(rig.get_bone_name(i))
		bones[id] = i
		rest_local[id] = rig.get_bone_rest(i).basis.get_rotation_quaternion()
		inverse_global[id] = rig.get_bone_global_rest(i).basis.get_rotation_quaternion().inverse()
	animate(1.0,false,false)

func set_appearance(index: int) -> void:
	appearance_index = posmod(index,COATS.size())
	if is_instance_valid(appearance_material):
		appearance_material.set_shader_parameter("coat_color",COATS[appearance_index])
		appearance_material.set_shader_parameter("hat_color",HATS[appearance_index])
		appearance_material.set_shader_parameter("hair_color",HAIR[appearance_index])
		appearance_material.set_shader_parameter("eye_color",EYES[appearance_index])
		hat_material.set_shader_parameter("hat_color",HATS[appearance_index])
		var choice: Array = APPEARANCES[appearance_index]
		var visible_parts := ["Legs_Classic", "Boots_Classic"]
		for i in range(PART_FAMILIES.size()):
			if choice[i] != "":
				visible_parts.append(PART_FAMILIES[i] + "_" + choice[i])
		if choice.size() > 6:
			visible_parts.append("Hair_" + choice[6])
			visible_parts.append("Accessory_Gaiter")
		if choice[5] != "":
			visible_parts.append("Accessory_" + choice[5])
		for part_name in avatar_parts:
			avatar_parts[part_name].visible = part_name in visible_parts

func bend(id: String, pitch: float, spread := 0.0) -> void:
	if not bones.has(id):
		return
	var inverse: Quaternion = inverse_global[id]
	var rotation := Quaternion(Vector3.RIGHT,pitch)*Quaternion(Vector3.FORWARD,spread)
	var delta := inverse*rotation*inverse.inverse()
	var base: Quaternion = rest_local[id]
	rig.set_bone_pose_rotation(bones[id],(base*delta).normalized())

func animate(delta: float, moving: bool, pushing: bool) -> void:
	weight = move_toward(weight,1.0 if moving else 0.0,delta*6.0)
	push_weight = move_toward(push_weight,1.0 if pushing else 0.0,delta*7.0)
	if moving:
		phase = fposmod(phase+delta*TAU*2.25,TAU)
	var sway := sin(phase)
	var stride := deg_to_rad(24.0)*weight
	var lean := deg_to_rad(13.0)*push_weight
	bend("Spine",lean,deg_to_rad(2.0)*sway*weight)
	bend("Neck",-lean*.36)
	bend("Head",-lean*.40)
	for i in range(2):
		var tag := "L" if i==0 else "R"
		var sign := 1.0 if i==0 else -1.0
		var step := sway*sign
		bend("Thigh_"+tag,step*stride)
		var knee := maxf(0.0,-step)*deg_to_rad(34.0)*weight
		bend("Calf_"+tag,knee)
		bend("Foot_"+tag,-knee*.45-step*stride*.30)
		var arm_swing := -step*stride*.82
		bend("UpperArm_"+tag,lerpf(arm_swing,-deg_to_rad(45.0),push_weight),sign*lerpf(deg_to_rad(20.0),deg_to_rad(12.0),push_weight))
		bend("Forearm_"+tag,lerpf(-deg_to_rad(9.0),-deg_to_rad(25.0),push_weight))
		bend("Hand_"+tag,deg_to_rad(4.0)*push_weight)
	model.position.y = .867+.018*(1.0-cos(phase*2.0))*weight

func celebrate() -> void:
	for side in ["L","R"]:
		bend("UpperArm_"+side,-deg_to_rad(112.0),deg_to_rad(-13.0 if side=="L" else 13.0))
		bend("Forearm_"+side,-deg_to_rad(18.0))

func fall_pose(progress: float) -> void:
	var weight_down := smoothstep(.05,.62,progress)
	var panic := sin(progress*TAU*2.0)*weight_down
	bend("Spine",deg_to_rad(18.0)*weight_down,panic*.10)
	bend("Neck",-deg_to_rad(12.0)*weight_down)
	for i in range(2):
		var side := "L" if i==0 else "R"
		var direction := 1.0 if i==0 else -1.0
		bend("UpperArm_"+side,-deg_to_rad(95.0)*weight_down,direction*(.25+panic*.35))
		bend("Forearm_"+side,-deg_to_rad(24.0)*weight_down)
		bend("Thigh_"+side,deg_to_rad(22.0)*weight_down*direction)
		bend("Calf_"+side,deg_to_rad(30.0)*weight_down)
