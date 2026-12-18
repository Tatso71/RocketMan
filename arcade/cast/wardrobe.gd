extends RefCounted

# Pilot, Robbie chassis, enamel, trim. Zero retains the original cast.
const SETS := [
	["Originale","Originale","ffb719","fff4da"],
	["Alba","Gru","ff6948","fff1be"],
	["Elio","Bit","ffbb27","7434bc"],
	["Mira","Ape","28d6a5","edff87"],
	["Zeno","Lume","5073ff","fff661"],
	["Vega","Astro","ac69ff","89ffff"],
	["Runa","Totem","e73779","ffe9ba"],
	["Nilo","Nautilo","22b7ff","fcffef"],
	["Iris","Rocchetto","ff98bf","7a38eb"],
	["Teo","Uovo","e65225","81ffda"],
	["Luce","Teschio","e9faff","ff566e"],
	["Kira","Onigiri","38e2ea","ff80ab"],
	["Orso","Chiave","c87b47","ffdf97"],
	["Ada","Bocciolo","92cf31","fff7cf"],
	["Axel","Prisma","884fea","ffa632"],
	["Sole","Scarabeo","ff8f22","fff996"],
	["Leda","Falena","788aff","ffc8f8"],
	["Remo","Bolla","00b79b","ffcf52"],
	["Cora","Medusa","ff5164","83faff"],
	["Dante","Corvo","47698c","ff8131"],
	["Nova","Libro","ffccf9","448aff"],
]

static func chosen(kind: String) -> int:
	var tree := Engine.get_main_loop() as SceneTree
	if tree and kind in ["hero","robbie"]:
		return tree.get_meta("look_"+kind,0)
	return 0
