extends RefCounted
## Editor visuals derive from the same registered icons and model families used in the game.
const Icons = preload("res://scripts/data/item_icon_catalog.gd")
const Blobs = preload("res://arcade/blobs.gd")
const Hazard = preload("res://arcade/hazard.gd")
const TILE := 192
const MODEL_ATLAS := "res://arcade/editor/model_sprites.res"
const ELECTRIC_FUNGUS := "hazard:electric_fungus"
static var _atlas: Texture2D
static var _textures: Dictionary = {}

static func model_ids() -> Array[String]:
	var ids: Array[String] = []
	for kind in Blobs.NAMES:
		ids.append("enemy:"+kind)
	for kind in Hazard.DELAY:
		ids.append("hazard:"+kind)
	ids.append(ELECTRIC_FUNGUS)
	ids.sort()
	return ids

static func item_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(Icons.catalog().icons.keys())
	ids.sort()
	return ids

static func texture(id: String) -> Texture2D:
	if not id.begins_with("enemy:") and not id.begins_with("hazard:"):
		return Icons.texture(id)
	if _textures.has(id):
		return _textures[id]
	if not ResourceLoader.exists(MODEL_ATLAS):
		return Icons.texture("blob_"+id.trim_prefix("enemy:")) if id.begins_with("enemy:") else null
	if _atlas==null:
		_atlas = load(MODEL_ATLAS)
	var captured: Array = _atlas.get_meta("model_ids",[])
	var index := captured.find(id)
	if index<0:
		return Icons.texture("blob_"+id.trim_prefix("enemy:")) if id.begins_with("enemy:") else null
	var tile := AtlasTexture.new()
	tile.atlas = _atlas
	tile.region = Rect2(index*TILE,0,TILE,TILE)
	_textures[id] = tile
	return tile
