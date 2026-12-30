extends SceneTree
## Standalone contact sheet. No level, save or editor draft is loaded.
const Terrain = preload("res://arcade/rock/terrain.gd")
const Map = preload("res://arcade/burrow.gd")
const ROWS := [
	"#..#...#####..######..###..#...",
	"...#.....#....######..#.#...#..",
	"...#.....#....######..###....#.",
	"...#.....#.....................",
	"...............................",
	"#......#.....#######...##....##",
	"#.....###....#.....#...##....##",
	"####...#.....#.....#...########",
	".............#######...........",
	"...............................",
	"....##.....##....#...r#######rr",
	"...###....####..##...rr##..####",
	"..####....########.....##....##",
	".#####......####.......##....##",
]

func _initialize() -> void:
	build.call_deferred()

func build() -> void:
	var cells := {}
	for row in ROWS.size():
		for x in ROWS[row].length():
			var symbol: String = ROWS[row][x]
			if symbol!=".":
				cells[Vector2i(x-15,-row-20)] = Map.CORE if symbol=="#" else Map.DIRT
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 19.
	camera.position = Vector3(.5,-26.,28.)
	root.add_child(camera)
	var terrain := Terrain.new()
	root.add_child(terrain)
	terrain.setup(cells,"Duna")
	await process_frame
	await RenderingServer.frame_post_draw
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		quit(root.get_texture().get_image().save_png(args[0]))
