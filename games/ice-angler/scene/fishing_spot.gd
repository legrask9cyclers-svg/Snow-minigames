extends Node3D
## Seat-local coordinates, +Z toward the hole. No match or catch authority.
const CAST := [32,12,38,48,54]
const GRIPS := [Vector3(-.167,.882,.473),Vector3(-.165,.835,.474),Vector3(-.163,.872,.505),Vector3(-.164,.854,.497),Vector3(-.161,.857,.473)]
const HOLE := Vector3(-.16,0,1.48)
var basket_at := Vector3(.58,0,.25)
var rod := Node3D.new()
var line: MeshInstance3D
var tip := Vector3(0,.1,1.01)
var bobber := Node3D.new()
var trophy: Node3D
var catch_time := 0.0
var count := 0
var time := 0.0
var seat := 0
var display_fish: Array = []
var guide: Node3D
var catch_species := ""

func material(color: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color)
	m.roughness = .82
	return m

func piece(parent: Node3D, mesh: Mesh, pos: Vector3, color: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material(color)
	parent.add_child(m)
	m.position = pos
	return m

func box(parent: Node3D, pos: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return piece(parent,b,pos,color)

func tube(parent: Node3D, pos: Vector3, radius: float, height: float, color: String, top := -1.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.radial_segments = 24
	c.rings = 1
	c.height = height
	c.top_radius = radius if top < 0 else top
	c.bottom_radius = radius
	return piece(parent,c,pos,color)

func align_segment(ob: MeshInstance3D, start: Vector3, end: Vector3) -> void:
	var v := end-start
	ob.position = (start+end)*.5
	ob.basis = Basis(Quaternion(Vector3.UP,v.normalized())).scaled_local(Vector3(1,v.length(),1))

func asset(parent: Node3D, path: String, at: Vector3) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var node: Node3D = load(path).instantiate()
	parent.add_child(node)
	for surface in node.find_children("*","MeshInstance3D",true,false):
		surface.layers=3
	node.position = at
	return node

func assemble(index: int, foreground: bool) -> void:
	if foreground: basket_at=Vector3(-.23,0,-.56)
	seat = index
	asset(self,"res://assets/anglers/npc_%02d.glb"%CAST[index],Vector3.ZERO)
	asset(self,"res://assets/gear/chair.glb",Vector3.ZERO)
	asset(self,"res://assets/gear/basket.glb",basket_at)
	var hole := Node3D.new()
	add_child(hole)
	hole.position = HOLE - Vector3.UP*.095
	preload("res://scene/fishing_hole.gd").build(hole)
	add_child(rod)
	rod.position = GRIPS[index]
	asset(rod,"res://assets/gear/rod.glb",Vector3.ZERO)
	line = tube(self,Vector3.ZERO,.0025,1,"253b40")
	add_child(bobber)
	tube(bobber,Vector3.ZERO,.021,.063,"e95523",.015)
	tube(bobber,Vector3.DOWN*.043,.018,.037,"fff6cf")
	tube(bobber,Vector3.UP*.055,.005,.05,"eb642d")
	guide = fish_model("Northern pike",.30)
	guide.position = HOLE - Vector3.UP*.069
	guide.rotation.y = PI/2

func fish_model(species: String, length: float) -> Node3D:
	var path := "res://assets/fish/"+species.to_lower().replace(" ","_")+".glb"
	var node := asset(self,path,Vector3.ZERO)
	node.scale *= length
	return node

func update_spot(state: Dictionary, delta: float) -> void:
	time += delta
	var phase: String = state.phase
	var pulling := phase=="reeling"
	var bite := phase=="bite"
	var lift: float = -.4-float(state.progress)*.24+.08*sin(12*time) if pulling else -.06+.025*sin(2*time)
	if bite: lift=.13+.055*sin(24*time)
	if state.fish.size() > count:
		count=state.fish.size()
		var last: Dictionary = state.fish.back()
		catch_species=last.species
		if trophy: trophy.queue_free()
		trophy=fish_model(catch_species,clampf(.28+sqrt(float(last.grams))*.006,.36,.74))
		catch_time=0
	var focus := HOLE+Vector3(.04*sin(time*3),-.027+.014*cos(time*4),0)
	if bite: focus.y-=.053+.024*cos(time*22)
	bobber.position = focus
	bobber.visible = not trophy
	guide.visible = phase in ["waiting","bite"]
	guide.position.x = HOLE.x+(.045 if bite else .29)*sin(time*TAU/4.25)
	guide.rotation.y = PI/2 if cos(time*TAU/4.25)>0 else -PI/2
	if trophy:
		catch_time += delta
		var t := minf(1,catch_time/1.22)
		trophy.position = HOLE.lerp(basket_at+Vector3.UP*.302,smoothstep(.28,1,t))+Vector3.UP*(sin(PI*t)*1.03)
		trophy.rotation = Vector3(-1.36*(1-t),1.17*t,.24*sin(time*29))
		lift = -.7*sin(PI*t)
		if t<.7: focus=trophy.position
		if t>=1:
			trophy.scale *= .73
			trophy.rotation=Vector3(.34,count*2.4,1.4)
			trophy.position.y+=.016*(count%3)
			display_fish.append(trophy)
			if display_fish.size()>3: display_fish.pop_front().queue_free()
			trophy=null
	rod.rotation.x = lerp_angle(rod.rotation.x,lift,1-exp(-delta*13))
	align_segment(line,rod.transform*tip,focus)
