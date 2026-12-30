extends SceneTree
## Build data for docs/design/arcade.html. A classic script works directly on file://.
const Rush = preload("res://arcade/rush.gd")
const Mine = preload("res://arcade/fulmen_mine.gd")
const OUTPUT := "res://design/generated/arcade.js"
const DOCS := "res://docs/design/"

func _map(s: Rush) -> Dictionary:
	var g := s.world
	var m := {"name":g.planet, "title":g.SITES[g.planet], "cells":[], "gas":[], "falls":[],
		"water":[], "acid":g.pool_kinds.size()-g.pool_kinds.count(0), "actors":[], "friends":[], "gates":[],
		"heart":[g.site.heart.x,-g.site.heart.y],"hazards":[]}
	m.ladders = []
	for cell in g.ladders:
		m.ladders.append([cell.x,-cell.y])
	if g.planet=="Fulmen":
		m.jetpack = [Mine.JETPACK.x,-Mine.JETPACK.y]
	for cap in g.electric_caps:
		m.hazards.append([cap.x,-cap.y,"Funghi elettrici",null])
	var names := {Rush.Hazard.QUARTZ:Rush.Hazard.QUARTZ_NAME,Rush.Hazard.BAT:Rush.Hazard.Colony.NAME}
	for h in s.hazards:
		m.hazards.append([h.origin.x,-h.origin.y,names.get(h.kind,h.kind),h.DELAY.get(h.kind)])
	for d in range(1,1-g.BOTTOM):
		var line := ""
		for x in range(g.LEFT,g.RIGHT):
			# Show the enclosing rock, never hidden ore.
			var material: int = g.cells.get(Vector2i(x,-d),0)
			line += String.num_int64(g.STONE if g.ORES.has(material) else material,16)
		m.cells.append(line)
	for c: Vector2i in g.liquid.water:
		m.water.append([c.x,-c.y,g.liquid.water[c],g.liquid.kinds[c]])
	for i in g.gas_zones.size():
		var a := g.gas_zones[i]
		m.gas.append([a.get_center().x,-a.get_center().y,a.size.x,a.size.y,g.site.gas_kinds[i]])
	for i in g.falls.size():
		var a := g.falls[i]
		var left := floori(a.position.x)
		for j in range(ceili(a.end.x)-left):
			var x := maxf(a.position.x,left+j)
			m.falls.append([x,-a.end.y,minf(a.end.x,left+j+1)-x,a.size.y-g.fall_offsets[i][j]])
	m.springs = g.falls.size()
	m.loose = g.site.diamonds.size()
	m.veins = {}
	for block in g.ORES:
		m.veins[g.ORES[block]] = g.cells.values().count(block)
	for e in s.enemies:
		m.actors.append([e.p.x,-e.p.y,e.kind,e.fissure.origin.x if e.fissure else null,-e.fissure.origin.y if e.fissure else null])
	for f in s.friends:
		m.friends.append([f.p.x,-f.p.y,f.kind])
	for c in g.gates:
		m.gates.append([c.x+.5,-c.y-1,g.cells[c]])
	return m

func _equipment(s: Rush) -> Array:
	var base := {
		"sonar":Rush.SCANS[0], "magnet":"Raggio %.2f m"%Rush.MAGNET_RADIUS,
		"ray":"Pietra in 2 colpi", "filter":"Filtro di base",
		"workshop":"Ricarica bombe %.2f s"%s.refill_seconds(),
		"jetpack":"Ricarica in %.2f s"%s.jetpack_refill_seconds(1),
		"ladder":"%d blocco"%Rush.LADDER_LIMITS[0], "bomb":"Raggio %.2f m"%s.bomb_radius(),
		"vacuum":"%.2f m · Cono %d°"%[Rush.Intake.REACH[0],Rush.Intake.ARC[0]], "cargo":"1 bolla"}
	var list := []
	for tool in Rush.TOOLS:
		var row := {"id":tool,"name":Rush.TOOLS[tool],"icon":Rush.TOOL_ICONS[tool],
			"levels":[base[tool]],"prices":[]}
		while s.price(tool)>0:
			row.levels.append(s.tool_info(tool))
			row.prices.append(s.price(tool))
			s.levels[tool] += 1
		list.append(row)
	return list

# Reuse the editorial tables. The heading identifies each table even after reordering.
func _rows(source: String, heading: String) -> Array:
	var result := []
	var reading := false
	for line in source.split("\n"):
		if not reading:
			reading = line.begins_with("| "+heading+" |")
		elif not line.begins_with("|"):
			break
		elif not line.begins_with("| ---"):
			var row := []
			for cell in line.strip_edges().trim_prefix("|").trim_suffix("|").split("|"):
				row.append(cell.strip_edges().replace("**",""))
			result.append(row)
	return result

func _initialize() -> void:
	var blobs := FileAccess.get_file_as_string(DOCS+"ocra-blob.md")
	var hazards := FileAccess.get_file_as_string(DOCS+"ocra-gas-e-pericoli.md")
	var data := {"maps":[], "ideas":{}, "colors":{}, "species":Rush.NAMES, "catalogue":[],
		"origin":Rush.Burrow.SHAFT, "tools":_equipment(Rush.new("Ocra",0)),
		"belt":Rush.Belt.RECIPES, "economy":Rush.Gems.catalogue(),
		"blobs":_rows(blobs,"Tipo"), "coral":_rows(blobs,"Fase"),
		"gasIdeas":_rows(hazards,"Bersaglio"), "modes":Rush.MODES, "modeIcons":Rush.MODE_ICONS,
		"goal":Rush.GOAL, "study":Rush.STUDY_COST, "gas":Rush.GAS_COST, "oxygen":Rush.AIR_SECONDS,
		"violetMode":Rush.MODES[Rush.GAS+1], "kinds":Rush.Blobs.NAMES,
		"chance":roundi(Rush.BLOB_GEM_CHANCE*100.), "points":Rush.Blobs.POINTS,
		"profiles":Rush.Blobs.PROFILES, "birth":Rush.Blobs.FORM_SECONDS}
	for kind in Rush.Blobs.COLORS:
		data.colors[kind] = "#"+Rush.Blobs.COLORS[kind].to_html(false)
	for name in Rush.Burrow.SITES:
		var m := _map(Rush.new(name,0,0,false,false,name=="Ocra"))
		data.maps.append(m)
		# Compare the planet's own table with encounters in the published map.
		var heading: String = "### "+name+" ·"
		var section := hazards.get_slice(heading,1).get_slice("\n### ",0) if hazards.contains(heading) else ""
		var encounters := _rows(section,"Pericolo")
		var placed: Array = m.hazards.map(func(h): return h[2])
		data.ideas[name] = encounters.filter(func(row): return not placed.has(row[0]))
	var species: Array = JSON.parse_string(FileAccess.get_file_as_string("res://design/v1/creatures.json"))
	for entry in species:
		var planet: String = entry.planet.trim_prefix("planet_").capitalize()
		# Preserve the order of the illustrated 6 x 6 board.
		data.catalogue.append([entry.name_it,planet])
	if data.blobs.size()!=data.colors.size() or data.coral.size()!=Rush.Blobs.SIZES.size():
		push_error("Blob design tables are out of sync")
		quit(1)
		return
	var output := "// Generated by tools/design/build-arcade-guide.gd\nconst guide = "+JSON.stringify(data)+";\n"
	if "--check" in OS.get_cmdline_user_args():
		if not FileAccess.file_exists(OUTPUT) or FileAccess.get_file_as_string(OUTPUT).replace("\r\n","\n")!=output:
			push_error("Regenerate "+OUTPUT)
			quit(1)
			return
	else:
		var file := FileAccess.open(OUTPUT,FileAccess.WRITE)
		if not file:
			push_error("Cannot write "+OUTPUT)
			quit(1)
			return
		file.store_string(output)
		file.close()
	print("Arcade guide · %d planets, %d blobs, %d upgrades, %d species in catalogue" % [
		data.maps.size(), data.blobs.size(), data.tools.size(), species.size()])
	quit(0)
