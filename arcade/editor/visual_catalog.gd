extends RefCounted
## Editor visuals derive from the same registered icons and model families used in the game.
const Album = preload("res://arcade/encounter_album.gd")
const Icons = preload("res://scripts/data/item_icon_catalog.gd")
const Blobs = preload("res://arcade/blobs.gd")
const Hazard = preload("res://arcade/hazard.gd")
const BUD := "flora:bud"
const TILE := 192
const ROCK_TILE := 96
const BRECCIA_ATLAS := "res://arcade/editor/breccia_sprites.res"
const BRECCIA_BIOMES := ["Ocra","Cenere","Nox","Abisso"]
const MODEL_ATLAS := "res://arcade/editor/model_sprites.res"
const ELECTRIC_FUNGUS := "hazard:electric_fungus"
static var _atlas: Texture2D
static var _textures: Dictionary = {}
static var _breccia_atlas: Texture2D
static var _breccia_tiles: Dictionary = {}

static func model_ids() -> Array[String]:
	var ids: Array[String] = []
	for kind in Album.PETS:
		ids.append("pet:"+kind)
	for kind in Blobs.NAMES:
		ids.append("enemy:"+kind)
	for kind in Hazard.DELAY:
		ids.append("hazard:"+kind)
	ids.append(BUD)
	ids.append(ELECTRIC_FUNGUS)
	ids.sort()
	return ids

static func item_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(Icons.catalog().icons.keys())
	ids.sort()
	return ids

static func texture(id: String) -> Texture2D:
	if id.begins_with("vent:"):
		return preload("res://arcade/cast/cirripede.gd").ART[int(id.get_slice(":",1))]
	if id=="hazard:"+Hazard.RUMBLE:
		if not _textures.has(id):
			var sprite:=AtlasTexture.new()
			sprite.atlas=preload("res://arcade/cast/rimbombo.gd").SHEET
			sprite.region=Rect2(188,311,156,141)
			_textures[id]=sprite
		return _textures[id]
	if id=="hazard:"+Hazard.MOTH:
		return Icons.texture("moth_wings")
	if id=="hazard:"+Hazard.SEED:
		return Icons.texture("pod_shell")
	if id!=BUD and not id.begins_with("pet:") and not id.begins_with("enemy:") and not id.begins_with("hazard:"):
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

static func breccia_texture(planet: String, training: bool, variant: int) -> Texture2D:
	var biome := "Cenere" if training else ("Ocra" if planet=="Ferrum" else planet)
	var row := BRECCIA_BIOMES.find(biome)
	if row<0:
		row = 0
	var key := Vector2i(variant,row)
	if _breccia_tiles.has(key):
		return _breccia_tiles[key]
	if _breccia_atlas==null:
		if not ResourceLoader.exists(BRECCIA_ATLAS):
			return null
		_breccia_atlas = load(BRECCIA_ATLAS)
	var texture := AtlasTexture.new()
	texture.atlas = _breccia_atlas
	texture.region = Rect2(Vector2(key)*ROCK_TILE,Vector2.ONE*ROCK_TILE)
	texture.filter_clip = true
	_breccia_tiles[key] = texture
	return texture
