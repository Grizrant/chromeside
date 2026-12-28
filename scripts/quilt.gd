extends MeshInstance3D
## The quilt on a bed that the player can sleep in. It lies folded back until somebody pulls it up, and then follows
## the body under it. Its place is the bed's: origin in the middle at the height of the mattress, z towards the feet.

const M := preload("res://scripts/mesh_lib.gd")
## Which parts of a body hold it up, and how thick they are.
const LIMBS := [["Hips", "Spine1", 0.28], ["Spine1", "Neck", 0.23], ["LeftUpLeg", "LeftLeg", 0.22], ["LeftLeg", "LeftFoot", 0.12], ["LeftFoot", "LeftToe_End", 0.08],
	["RightUpLeg", "RightLeg", 0.22], ["RightLeg", "RightFoot", 0.12], ["RightFoot", "RightToe_End", 0.08],
	["LeftArm", "LeftForeArm", 0.12], ["LeftForeArm", "LeftHandMiddle1", 0.08], ["RightArm", "RightForeArm", 0.12], ["RightForeArm", "RightHandMiddle1", 0.08]]
static var _sheet: Mesh

var _look: ShaderMaterial
var _folded: float
var _up := 0.0

func _init(wide: float, long: float, pillow: float, colour: Color) -> void:
	if _sheet == null:
		_sheet = _flat(44, 56)
	mesh = _sheet
	_folded = pillow + 2.1
	_look = ShaderMaterial.new()
	_look.shader = preload("res://shaders/quilt.gdshader")
	_look.set_shader_parameter("wide", wide)
	_look.set_shader_parameter("foot", long * 0.5)
	_look.set_shader_parameter("full", long * 0.5 - pillow - 0.75)
	_look.set_shader_parameter("colour", colour)
	_look.set_shader_parameter("hem", colour.lerp(Color("c8c0b0"), 0.55))
	material_override = _look
	custom_aabb = AABB(Vector3(-wide * 0.5, -0.3, -long * 0.5), Vector3(wide, 1.6, long))
	fold()

func fold() -> void:
	_look.set_shader_parameter("edge", _folded)
	_look.set_shader_parameter("pocket", 0.0)

## Lays itself over somebody. middle: z of their hips. up: how far it is drawn up from there, in the world's metres.
## under: how much of the arms is covered. breath: 0 to 1. What would come through, such as a wide skirt, is tucked away.
func lie_over(p: Node3D, middle: float, up: float, under: float, breath: float) -> void:
	var covered := false
	var skirt: float = 0.1 if p.wide_skirt() else 0.0
	var loose: float = p.loose()
	var inside := global_transform.affine_inverse()
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	for l in LIMBS:
		var from: Vector3 = inside * p.bone(l[0])
		var to: Vector3 = inside * p.bone(l[1])
		var thick: float = l[2] + loose
		if l[1] == "Neck":
			thick += 0.035 * breath
		elif l[0] == "Hips":
			thick += 0.02 * breath
		elif "UpLeg" in l[0]:
			thick += skirt
		a.append(Vector4(from.x, from.y, from.z, thick))
		var over := under if "Arm" in l[0] else 1.0
		if l[1] in ["Spine1", "Neck"]: # it falls to the lap of somebody who sits up
			over = 1.0 - smoothstep(0.3, 0.75, absf(to.y - from.y) / from.distance_to(to))
		elif not "Arm" in l[0] and up > 0.7: # legs on their way in or out go over a quilt that is folded back
			over = 1.0 - smoothstep(0.3, 0.6, minf(from.y, to.y))
		if "UpLeg" in l[0] and over > 0.05:
			covered = true
		b.append(Vector4(to.x, to.y, to.z, over))
	_look.set_shader_parameter("from_", a)
	_look.set_shader_parameter("to_", b)
	_look.set_shader_parameter("pocket", 1.0)
	var edge := minf(middle + up, _folded)
	_look.set_shader_parameter("edge", edge)
	if covered:
		var down := global_basis.z.normalized()
		p.tuck_skirt(Plane(down, down.dot(to_global(Vector3(0, 0, edge + 0.06)))))
	else:
		p.tuck_skirt()

static func _flat(nx: int, nz: int) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nz + 1:
		for i in nx + 1:
			st.set_uv(Vector2(float(i) / nx, float(j) / nz))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(float(i) / nx, 0, float(j) / nz))
	for j in nz:
		for i in nx:
			var k := j * (nx + 1) + i
			for v in [k, k + 1, k + nx + 1, k + 1, k + nx + 2, k + nx + 1]:
				st.add_index(v)
	return st.commit()
