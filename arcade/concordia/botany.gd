extends RefCounted
## Keep the original three brushes in their own sheet.
const ORIGINAL := ["Stella di seta","Felce perlata","Germoglio di menta"]
const SPECIES := ["Ventaglio di giada","Campane di perla","Spirale di seta",
	"Coppa di rugiada","Felce a merletto","Lanterna dorata"]
const PLANTS := ORIGINAL + SPECIES
const WIDTHS := [1.50,1.08,.94,1.06,1.47,.96]
const ART := [
	preload("res://arcade/concordia/flora/ventaglio.png"),
	preload("res://arcade/concordia/flora/campane.png"),
	preload("res://arcade/concordia/flora/spirale.png"),
	preload("res://arcade/concordia/flora/coppa.png"),
	preload("res://arcade/concordia/flora/merletto.png"),
	preload("res://arcade/concordia/flora/lanterna.png"),
]
const GRASS = preload("res://arcade/concordia/flora/erba.png")

# Tight bounds in source UVs so editor and game share the same root after import.
const BOUNDS := [
	Rect2(.018,.089,.964,.842),Rect2(.016,.006,.968,.987),
	Rect2(.094,.009,.825,.980),Rect2(.029,.076,.937,.854),
	Rect2(.007,.010,.983,.979),Rect2(.046,.049,.906,.915),
]
const TUFT_WIDTH := 1.38
const TUFT := Rect2(0.,0.,1.,.98)
static var textures := {}

static func crop(texture: Texture2D) -> AtlasTexture:
	if textures.has(texture):
		return textures[texture]
	var box: Rect2 = TUFT if texture==GRASS else BOUNDS[ART.find(texture)]
	var leaf := AtlasTexture.new()
	leaf.atlas = texture
	leaf.region = Rect2((box.position*texture.get_size()).floor(),(box.size*texture.get_size()).ceil())
	textures[texture] = leaf
	return leaf

static func atlas() -> Texture2D:
	var svg := '<svg width="960" height="240" xmlns="http://www.w3.org/2000/svg"><defs>'
	svg += '<linearGradient id="l" x1="0%" y1="100%" x2="0%" y2="0%"><stop stop-color="#173d30"/><stop offset="1" stop-color="#cee96a"/></linearGradient>'
	svg += '<linearGradient id="p"><stop stop-color="#92e1b4"/><stop offset="1" stop-color="#fffddf"/></linearGradient></defs>'
	var rng := RandomNumberGenerator.new()
	rng.seed = 8807
	for i in 28:
		var x := rng.randi_range(55,265)
		var angle := rng.randi_range(-51,51)
		var size := rng.randf_range(.31,.82)
		svg += '<g transform="translate(%d 236) rotate(%d) scale(%f)"><path d="M0 0 Q-38 -57 -15 -122 Q34 -82 0 0Z" fill="url(#l)"/><path d="M0 0L-15 -122Q34 -82 0 0" fill="#477928" opacity=".55"/></g>'%[x,angle,size]
	for f in [Vector3(76,132,.72),Vector3(132,101,.93),Vector3(201,107,.66),Vector3(241,147,.52),Vector3(162,154,.5)]:
		svg += '<path d="M165 231Q%d 163 %d %d" fill="none" stroke="#718328" stroke-width="4"/>'%[f.x,f.x,f.y]
		svg += '<g transform="translate(%d %d) scale(%f .81)">'%[f.x,f.y,f.z]
		for j in 8:
			svg += '<ellipse transform="rotate(%d)" cx="0" cy="-19" rx="11" ry="20" fill="url(#p)"/>'%(45*j)
		svg += '<circle r="13" fill="#efa732"/><circle cy="-4" r="9" fill="#ffe35d"/></g>'
	for angle in [-55,42,19,-18,62,-41,2]:
		svg += '<g transform="translate(480 239) rotate(%d) scale(%f)">'%[angle,1.-absf(angle)*.005]
		svg += '<path d="M0 0Q-25 -157 38 -209Q-16 -157 9 0Z" fill="#90aa4b"/>'
		for i in 10:
			var u := i/10.
			for side in [-1,1]:
				svg += '<g transform="translate(%d %d) scale(%f %f)"><path d="M0 0Q-8 -29 -56 -28Q-43 4 0 0Z" fill="url(#l)"/><path d="M0 0L-56 -28Q-43 4 0 0Z" fill="#187a50" opacity=".52"/></g>'%[-4+27*u*u*u,-34-17*i,side*(1.-u*.62),1.-u*.4]
		svg += '</g>'
	for angle in [-47,37,-12,15,-26,52,4]:
		svg += '<g transform="translate(800 234) rotate(%d) scale(%f)">'%[angle,rng.randf_range(.62,1.05)-absf(angle)*.003]
		svg += '<path d="M-21 -10L-31 -151L0 -211L29 -149L20 -10Z" fill="#26bba5" stroke="#bffff1" stroke-width="3"/><path d="M-21 -10L-31 -151L0 -131L0 -10Z" fill="#79ecc5"/><path d="M-31 -151L0 -211L0 -131Z" fill="#effffb"/><path d="M29 -149L0 -211L0 -131Z" fill="#b9ffd9"/><path d="M0 -131L29 -149L17 -111L0 -10Z" fill="#5be0ca"/></g>'
	var image := Image.new()
	image.load_svg_from_string(svg+"</svg>")
	image.fix_alpha_edges()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
