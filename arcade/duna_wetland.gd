extends RefCounted

# Orthographic camera at +Z. Leave room for Elio's weapon and climbing gear.
const PLANT_Z := 3.2
const BOULDER_Z := -1.38
const GRASS_Z := 3.55
const PLANTS := ["Tifa ramata","Rosetta di fango","Felce a riccio","Carice bruna","Soldinella"]
const GEODES := ["Cupola","Cuneo","Gemelli","Lastra","Guglia","Spacco","Dorso","Macigno","Grappolo"]
const CRYSTALS := ["Aghi","Lance","Drusa","Colonne","Ventaglio","Vette","Pettine","Corona",
	"Lama","Guglie","Raggi","Organo","Doppio arco"]
const LOCAL := {
	"Concordia":preload("res://arcade/concordia/botany.gd").PLANTS,
	"Vulcania":GEODES+CRYSTALS,
	"Duna":PLANTS,
	"Ocra":["Agave cremisi","Agave dorata","Agave arancio"],
	"Ferrum":["Arbusto a bacche","Ventaglio dorato","Foglie di rame"],
	"Viridia":["Felce smeraldo","Funghi corallo","Rosetta tropicale"],
	"Nox":["Funghi viola","Steli azzurri","Funghi rosa"]
}
const MIN_SCALE := .25
const GRASS := "Erba palustre"
const DRIP := "Gocce d’acqua"

static func species(world) -> Array:
	return [] if not world or world.practice_world else LOCAL.get(world.planet,[])

static func origin(kind: String) -> String:
	for planet: String in LOCAL:
		if kind in LOCAL[planet]:
			return planet
	return ""

static func supported(world,cell: Vector2i,kind: String) -> bool:
	var anchor := cell+(Vector2i.DOWN if kind==DRIP else Vector2i.UP)
	return world.cells.has(anchor) and not world.cells.has(cell)

# Roots keep the cursor's X. The floor is always the lower edge of the air cell.
static func root(cell: Vector2i, point: Vector2) -> Vector2:
	return Vector2(point.x if point.is_finite() else cell.x+.5,cell.y)

static func nearest(layer: Dictionary, pos: Vector2) -> Vector2:
	var best := Vector2.INF
	var distance := .60
	for at: Vector2 in layer:
		if at.y!=pos.y or layer[at] is String and layer[at]==DRIP:
			continue
		var dx := absf(at.x-pos.x)
		if dx<distance:
			distance = dx
			best = at
	return best

static func prune(world, cell: Vector2i) -> void:
	for at: Vector2 in world.marsh_grass.keys():
		if Vector2i(at.floor())==cell and not supported(world,cell,GRASS):
			world.marsh_grass.erase(at)
	for at: Vector2 in world.wetland.keys():
		if Vector2i(at.floor())==cell and not supported(world,cell,world.wetland[at]):
			world.wetland.erase(at)
			world.plant_scales.erase(at)
