extends MeshInstance3D
## Procedural terrain generator.
##
## Builds a heightmap mesh from layered FastNoiseLite (fractal Brownian motion),
## then colors each vertex by altitude + slope so the result reads as a realistic
## landscape: rocky peaks, grassy mid-slopes, sandy lowlands. A StaticBody3D +
## collision is added so the surface is solid if you later add a character.

@export var size: float = 400.0          # world size of the terrain (meters) per side
@export var resolution: int = 256        # grid subdivisions; vertices = (res+1)^2
@export var height_scale: float = 140.0  # max peak height
@export var noise_seed: int = 1337
@export var add_collision: bool = true

# Altitude color bands (low -> high). Tuned for a temperate look.
const SAND := Color(0.76, 0.70, 0.50)
const GRASS := Color(0.30, 0.45, 0.20)
const ROCK := Color(0.42, 0.38, 0.34)
const SNOW := Color(0.92, 0.93, 0.96)

var _noise := FastNoiseLite.new()

func _ready() -> void:
	_configure_noise()
	mesh = _build_mesh()
	if add_collision:
		_add_collision()

func _configure_noise() -> void:
	# FBM = sum of octaves at decreasing amplitude/increasing frequency.
	# This is what gives terrain detail at multiple scales (big hills + small bumps).
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.seed = noise_seed
	_noise.frequency = 0.0022
	_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_noise.fractal_octaves = 6
	_noise.fractal_lacunarity = 2.1
	_noise.fractal_gain = 0.55

func _height_at(x: float, z: float) -> float:
	# Sample noise in [-1,1], remap to [0,1].
	var n := (_noise.get_noise_2d(x, z) + 1.0) * 0.5
	# Mild power curve: carves valleys without crushing the whole map flat.
	n = pow(n, 1.6)
	return n * height_scale

func _color_for(height_norm: float, slope: float) -> Color:
	# height_norm in [0,1]; slope in [0,1] (1 = vertical).
	var c: Color
	if height_norm < 0.12:
		c = SAND
	elif height_norm < 0.45:
		c = GRASS.lerp(ROCK, smoothstep(0.30, 0.45, height_norm))
	elif height_norm < 0.75:
		c = ROCK
	else:
		c = ROCK.lerp(SNOW, smoothstep(0.75, 0.92, height_norm))
	# Steep faces always trend rocky regardless of altitude.
	c = c.lerp(ROCK, clampf(slope - 0.55, 0.0, 1.0))
	return c

func _build_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var step := size / float(resolution)
	var half := size * 0.5

	# Precompute heights so we can derive normals/slope from neighbours.
	var heights := PackedFloat32Array()
	heights.resize((resolution + 1) * (resolution + 1))
	for z in range(resolution + 1):
		for x in range(resolution + 1):
			var wx := x * step - half
			var wz := z * step - half
			heights[z * (resolution + 1) + x] = _height_at(wx, wz)

	# Emit two triangles per grid cell with per-vertex color.
	for z in range(resolution):
		for x in range(resolution):
			var i00 := z * (resolution + 1) + x
			var i10 := z * (resolution + 1) + x + 1
			var i01 := (z + 1) * (resolution + 1) + x
			var i11 := (z + 1) * (resolution + 1) + x + 1

			var p00 := Vector3(x * step - half, heights[i00], z * step - half)
			var p10 := Vector3((x + 1) * step - half, heights[i10], z * step - half)
			var p01 := Vector3(x * step - half, heights[i01], (z + 1) * step - half)
			var p11 := Vector3((x + 1) * step - half, heights[i11], (z + 1) * step - half)

			_emit_tri(st, p00, p01, p11)
			_emit_tri(st, p00, p11, p10)

	st.generate_normals()
	st.generate_tangents()

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.metallic = 0.0
	# Render both faces: an open terrain strip exposes back faces at grazing
	# angles, which would otherwise be culled and appear see-through.
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)

	return st.commit()

func _emit_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Approximate slope from the triangle's geometric normal.
	var normal := (b - a).cross(c - a).normalized()
	var slope := 1.0 - absf(normal.y)
	var half := size * 0.5
	for p in [a, b, c]:
		var hn := clampf(p.y / height_scale, 0.0, 1.0)
		st.set_color(_color_for(hn, slope))
		# Planar UVs (world XZ mapped to 0..1) so tangents can be generated
		# and PBR textures can be dropped in later without changing geometry.
		st.set_uv(Vector2((p.x + half) / size, (p.z + half) / size))
		st.add_vertex(p)

func _add_collision() -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var col := ConcavePolygonShape3D.new()
	col.set_faces(mesh.get_faces())
	shape.shape = col
	body.add_child(shape)
	add_child(body)
