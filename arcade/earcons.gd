extends Node

# The score runs on the audio clock, independent of render and simulation rates.
const PLANET_THEMES := {
	"Ocra": "res://arcade/music/ocra.ogg",
	"Cenere": "res://arcade/music/cenere.wav",
	"Ferrum": "res://arcade/music/ferrum.wav",
	"Viridia": "res://arcade/music/viridia.wav",
	"Fulmen": "res://arcade/music/fulmen.wav",
	"Duna": "res://arcade/music/duna.wav",
}
const CHART_THEME = preload("res://arcade/music/stellar_ambient.res")
const CHART_DB := -12.0
const CABIN_DB := -16.0
const Storm = preload("res://arcade/fulmen_storm.gd")
var weather := {}
var weather_rng := RandomNumberGenerator.new()
var thunder_left := 0.
const RATE := 22050
var bank := {}
var voices: Array[AudioStreamPlayer] = []
var slot := 0
var planet := "Ocra"
var music := AudioStreamPlayer.new()
var chart_music := AudioStreamPlayer.new()
var ambient_active := false
var beetle_buzz: AudioStreamPlayer
var worm_slide: AudioStreamPlayer
var wings: AudioStreamPlayer
var wing_gain := 0.
var wing_duck := 0.
var suction := AudioStreamPlayer.new()
var paused := false
var muted := false:
	set(value):
		muted = value
		if music.is_inside_tree():
			music.stream_paused = paused or muted or ambient_active
		if chart_music.is_inside_tree():
			chart_music.stream_paused = muted
		if muted:
			_stop_weather()
			suction.stop()
			for player in voices:
				player.stop()
var last_chime := -1.0

func _ready() -> void:
	var theme_path: String = PLANET_THEMES.get(planet,"")
	music.volume_db = -13.5
	music.bus = &"Music"
	add_child(music)
	if not theme_path.is_empty():
		music.stream = load(theme_path)
		music.play()
	music.stream_paused = muted
	chart_music.stream = CHART_THEME
	chart_music.volume_db = CHART_DB
	chart_music.bus = &"Music"
	add_child(chart_music)
	if planet=="Vulcania":
		for cue_name in BOMBER_DB:
			bank[cue_name] = load("res://arcade/sfx/bombardino/"+cue_name.trim_prefix("bombardino_")+".wav")
	if planet=="Duna":
		worm_slide = AudioStreamPlayer.new()
		worm_slide.stream = preload("res://arcade/sfx/worm_slide.wav")
		worm_slide.bus = &"Effects"
		worm_slide.volume_linear = 0.
		add_child(worm_slide)
		beetle_buzz = AudioStreamPlayer.new()
		beetle_buzz.stream = preload("res://arcade/sfx/gemmivoro/buzz.wav")
		beetle_buzz.bus = &"Effects"
		beetle_buzz.volume_linear = 0.
		add_child(beetle_buzz)
	if planet=="Fulmen":
		wings = AudioStreamPlayer.new()
		wings.stream = preload("res://arcade/sfx/fulmen/bat_flutter.wav")
		wings.bus = &"Effects"
		add_child(wings)
		bank["corazzap_dash"] = preload("res://arcade/sfx/fulmen/corazzap_dash.wav")
		bank["corazzap_pop"] = preload("res://arcade/sfx/fulmen/corazzap_pop.wav")
		patch("welder_charge",125.,880.,.8,.07)
		patch("welder_fire",1400.,205.,.52,.23)
		weather_rng.randomize()
		thunder_left = weather_rng.randf_range(5.,10.)
		for key in ["thunder","current","shock"]:
			var voice := AudioStreamPlayer.new()
			voice.bus = &"Effects"
			voice.stream = load("res://arcade/sfx/fulmen/%s.wav"%key)
			voice.max_polyphony = 1 if key=="shock" else 2
			add_child(voice)
			weather[key] = voice
	for i in 12:
		var player := AudioStreamPlayer.new()
		player.bus = &"Effects"
		add_child(player)
		voices.append(player)
	bank["rumble_breath"] = preload("res://arcade/sfx/rimbombo/breath.wav")
	bank["rumble_alert"] = preload("res://arcade/sfx/rimbombo/alert.wav")
	bank["rumble_release"] = preload("res://arcade/sfx/rimbombo/release.wav")
	bank["rumble_leap"] = preload("res://arcade/sfx/rimbombo/leap.wav")
	bank["rumble_cry"] = preload("res://arcade/sfx/rimbombo/cry.wav")
	bank["rumble_stun"] = preload("res://arcade/sfx/rimbombo/stun.wav")
	bank["rumble_step"] = preload("res://arcade/sfx/rimbombo/step.wav")
	bank["rumble_burrow"] = preload("res://arcade/sfx/rimbombo/burrow.wav")
	bank["rumble_death"] = preload("res://arcade/sfx/rimbombo/death.wav")
	patch("jump",310,780,0.19)
	patch("bat_wake",530,125,.52,.91)
	patch("bat_dive",3100,980,.14,.23)
	patch("dash",840,125,0.19,0.25)
	patch("place",280,1090,0.16)
	patch("bounce",310,135,.092,.13)
	patch("splash",210,75,0.28,0.76)
	patch("swell",160,668,.63,.1)
	patch("spores",430,96,.31,.66)
	patch("fungus_pulse",710,1450,.19,.018)
	patch("fungus_pop",1100,115,.24,.14)
	patch("chime",540,1100,.51,.03)
	patch("lava_warn",112,380,1.3,.51)
	patch("lava_flow",148,38,2.95,.87)
	patch("rattle_loud",3100,1750,.55,.92)
	patch("rattle_near",2700,1750,.115,.92)
	patch("rattle",3100,1900,.19,.92)
	patch("quartz",530,1720,.47,.035)
	bank["vine_attack"] = preload("res://arcade/sfx/vine_attack.wav")
	bank["vine_burst"] = preload("res://arcade/sfx/vine_death.wav")
	bank["vine_rewind"] = preload("res://arcade/sfx/vine_rewind.wav")
	bank["spine_burst"] = preload("res://arcade/sfx/sputaspine.wav")
	bank["agave_draw"] = preload("res://arcade/sfx/agave-stridio.wav")
	patch("agave_snap",1380,175,.115,.68)
	patch("pierce",740,160,.12,.43)
	patch("ladder",425,835,0.12,0.17)
	patch("stained",485,145,0.34,0.35)
	patch("clean",610,1310,0.4)
	patch("zap",1460,241,0.19,0.42)
	patch("land",89,40,0.13,0.15)
	patch("impact",160,44,0.24,0.45)
	patch("burst",158,26,0.55,0.65)
	patch("blink_pop",185,1380,.145,.035)
	patch("theft",1160,182,.31,.06)
	patch("thief_hit",290,105,.11,.14)
	patch("recovered",510,1460,.28)
	patch("hatch",175,525,.38,.55) # Spider hatching
	patch("skitter",350,1700,.23,.16)
	patch("scorpion_pop",390,55,.26,.56)
	patch("pop",250,940,.115,.07)
	patch("stir",126,420,.63,.17)
	patch("emerge",350,160,.21,.08)
	patch("split",680,217,.16,.12)
	patch("discharge",1240,86,.18,.42)
	patch("inflate",152,575,.18,.04)
	patch("rare",880,1760,.28)
	patch("studied",560,1460,.36)
	patch("upgrade",420,1140,.29)
	bank["ship_open"] = preload("res://arcade/sfx/ship_open.wav")
	bank["ship_close"] = preload("res://arcade/sfx/ship_close.wav")
	bank["ship_lock"] = preload("res://arcade/sfx/ship_lock.wav")
	patch("collect",1180,1380,0.115)
	patch("heal",659,1318,.32)
	patch("cloak",945,235,.34,.15)
	patch("calling",330,710,.42)
	patch("arrive",590,1440,.32,.08)
	patch("friend",540,1340,0.48)
	patch("chase",730,1540,.23)
	patch("low_air",610,287,.46)
	patch("unseal",245,1020,.67,.08)
	patch("construct",520,1360,.16)
	patch("mode",315,592,.075,.05)
	add_child(suction)
	suction.bus = &"Effects"
	patch("intake",158.,158.,.5,.42,true)
	suction.stream = bank.intake
	patch("sample",460,955,.19,.04)
	patch("gas_release",310,96,.4,.72)
	patch("hurt",355,60,0.39,0.06)
	patch("win",440,1760,0.75)
	patch("out",360,66,0.72)

func intake(active: bool, fill: float) -> void:
	if not active or paused or muted:
		suction.stop()
		return
	suction.pitch_scale = .9+.35*fill
	suction.volume_db = -15.
	if not suction.playing:
		suction.play()

func sync_worms(hazards: Array, listener: Vector2, enabled: bool, dt: float) -> void:
	if not worm_slide:
		return
	var gain := 0.
	var pitch := 1.
	if enabled and not (paused or muted or ambient_active):
		for h in hazards:
			if not h.worm or h.gone or h.worm.speed<=0. or h.worm.bumps.is_empty():
				continue
			var speed: float = smoothstep(0.,9.5,h.worm.speed)
			var distance := listener.distance_to(h.worm.base-Vector2(0,.5))
			var level := (.23+.17*speed)*(1.-smoothstep(1.,10.,distance))
			if level>gain:
				gain = level
				pitch = .73+.42*speed
	worm_slide.volume_linear = lerpf(worm_slide.volume_linear,gain,1.-exp(-24.*dt))
	worm_slide.pitch_scale = lerpf(worm_slide.pitch_scale,pitch,1.-exp(-13.*dt))
	if worm_slide.volume_linear<.003 or paused or muted or ambient_active:
		worm_slide.stop()
	elif not worm_slide.playing:
		worm_slide.play()

func sync_beetles(hazards: Array, listener: Vector2, enabled: bool, dt: float) -> void:
	if not beetle_buzz:
		return
	var gain := 0.
	var pitch := 1.
	if enabled and not (paused or muted or ambient_active):
		for h in hazards:
			if h.gone or not h.beetle:
				continue
			var spread: float = h.beetle.wing_open()
			var level := spread*(1.-smoothstep(1.,11.,listener.distance_to(h.beetle.center)))
			if level>gain:
				gain = level
				pitch = .84+.23*spread+.09*sin(13.*h.beetle.age)
	beetle_buzz.volume_linear = lerpf(beetle_buzz.volume_linear,.32*gain,1.-exp(-22.*dt))
	beetle_buzz.pitch_scale = lerpf(beetle_buzz.pitch_scale,pitch,1.-exp(-14.*dt))
	if beetle_buzz.volume_linear<.003 or paused or muted or ambient_active or not enabled:
		beetle_buzz.stop()
	elif not beetle_buzz.playing:
		beetle_buzz.play()

const BOMBER_DB := {"bombardino_charge":-4., "bombardino_launch":-10., "bombardino_wings":-13.,
	"bombardino_hit":-8., "bombardino_break":-4., "bombardino_impact":-9., "bombardino_soil":-6.}

func bombardino(kind: String,distance: float,index: Variant) -> void:
	if distance>12. or paused or ambient_active:
		return
	var pitch := 1.
	if kind=="bombardino_launch":
		pitch = .94+.06*(int(index)-1)
	play(kind,pitch,BOMBER_DB[kind]-24.*smoothstep(2.,12.,distance))

func beetle(kind: String, distance: float) -> void:
	if distance>11. or paused or ambient_active:
		return
	var attenuation := 25.*smoothstep(2.,11.,distance)
	if kind=="beetle_break":
		play("rumble_death",1.58,-10.-attenuation)
		play("agave_snap",.82,-8.-attenuation)
	else:
		play("gas_release",.68,-9.-attenuation)
		play("spine_burst",.68,-10.-attenuation)

func _stop_weather() -> void:
	if beetle_buzz:
		beetle_buzz.stop()
		beetle_buzz.volume_linear = 0.
	if worm_slide:
		worm_slide.stop()
		worm_slide.volume_linear = 0.
	if wings:
		wings.stop()
		wing_gain = 0.
	for voice in weather.values():
		voice.stop()

func _weather(key: String, db: float) -> void:
	if muted or paused or ambient_active or not weather.has(key):
		return
	var voice: AudioStreamPlayer = weather[key]
	voice.volume_db = db
	voice.play()

func sync_sandstorm(previous: float, now: float, interval := preload("res://arcade/duna_storm.gd").PERIOD) -> void:
	const Sand = preload("res://arcade/duna_storm.gd")
	var phase := Sand.phase(now,interval)
	var before := phase-(now-previous)
	if before<Sand.WARNING and phase>=Sand.WARNING:
		play("rumble_breath",.93,-13.)
	if before<Sand.GUST and phase>=Sand.GUST:
		play("rumble_burrow",.57,-15.)
		play("rumble_breath",.64,-9.)

func sync_storm(previous: float, now: float, previous_y: float, y: float, interval := Storm.PERIOD) -> void:
	if now<=previous or weather.is_empty():
		return
	# Distant storm cells have their own clock, independent of the local flashes.
	thunder_left -= now-previous
	if thunder_left<=0.:
		thunder_left += weather_rng.randf_range(9.,16.)
		var muffling := 17.*smoothstep(0.,18.,-y)
		weather.thunder.pitch_scale = weather_rng.randf_range(.78,.93)
		_weather("thunder",weather_rng.randf_range(-10.,-7.)-muffling*.65)
	if y<0. and Storm.crosses(now,now-previous,previous_y,y,interval):
		_weather("current",-1.)

func pause_music(value: bool) -> void:
	for voice in weather.values():
		voice.stream_paused = value
	paused = value
	music.stream_paused = paused or muted or ambient_active

func update_ambient(chart: bool, cabin: bool, dt: float) -> void:
	var enabled := chart or cabin
	var target := CHART_DB if chart else CABIN_DB
	if enabled!=ambient_active:
		ambient_active = enabled
		music.stream_paused = paused or muted or enabled
		if enabled:
			_stop_weather()
			chart_music.volume_db = target
			chart_music.play()
			chart_music.stream_paused = muted
		else:
			chart_music.stop()
	elif enabled and chart_music.volume_db!=target:
		# La carta e la plancia condividono la stessa traccia, senza riavviarla.
		chart_music.volume_db = move_toward(chart_music.volume_db,target,8.*dt)

func stop_all() -> void:
	_stop_weather()
	music.stop()
	chart_music.stop()
	suction.stop()
	for player in voices:
		player.stop()

func _exit_tree() -> void:
	stop_all()

func patch(key: String, start: float, finish: float, seconds: float, noise := 0.0, loop := false) -> void:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = RATE
	var pcm := PackedByteArray()
	var n := int(seconds*RATE)
	if loop:
		sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
		sound.loop_end = n
	pcm.resize(2*n)
	var phase := 0.0
	var hiss := 0.0
	var rng := RandomNumberGenerator.new()
	for i in n:
		var u := float(i)/n
		phase += TAU * lerpf(start,finish,sqrt(u)) / RATE
		hiss = lerpf(hiss,rng.randf_range(-1,1),0.38)
		var sample := lerpf(sin(phase) + 0.18*sin(phase*2.0), hiss*2.5, noise)
		var envelope := .7+.09*sin(TAU*4.*u) if loop else minf(1.0,i/62.0)*pow(1.0-u,2.1)
		if key=="welder_charge":
			envelope = smoothstep(0.,.94,u)*(1.-smoothstep(.93,1.,u))
			sample = .65*sample+.25*sin(phase*1.024)
		elif key=="welder_fire":
			var hum := TAU*float(i)/RATE*112.
			sample = .5*sample*exp(-12.*u)+.32*sin(hum+1.5*sin(2.*hum))+.45*hiss+.19*sin(phase*.56)
			envelope = smoothstep(0.,.01,u)*(.73+.15*sin(hum*.45))*(1.-smoothstep(.79,1.,u))
		if key=="bat_wake":
			envelope = pow(sin(PI*u),.6)*(.13+.87*pow(.5+.5*cos(TAU*(4.+u*2.)*u),3.))
		if key in ["rattle","rattle_near","rattle_loud"]:
			envelope = pow(1.-fmod(u*(12. if key=="rattle_loud" else 4.),1.),3.)*(1.-u*u)
		if key=="agave_snap":
			# Short fibrous crack followed by the lower slap of the blades.
			var delay := float(i)/RATE-.014
			envelope = minf(1.,i/9.)*exp(-u*17.)
			if delay>0.:
				sample = .82*sin(TAU*delay*(342.-950.*delay))+.88*hiss
				envelope += .83*minf(1.,delay*1500.)*exp(-delay*52.)
		pcm.encode_s16(i*2,clampi(int(sample*envelope*13700),-32767,32767))
	sound.data = pcm
	bank[key] = sound

func play(key: String, pitch := 1.0, db := -8.0) -> void:
	if muted or not bank.has(key):
		return
	var player := voices[slot]
	slot = (slot+1)%voices.size()
	player.stream = bank[key]
	player.pitch_scale = pitch
	player.volume_db = db
	player.play()

func miopia(kind: String, distance: float) -> void:
	if distance>10. or paused or ambient_active:
		return
	var falloff := 23.*smoothstep(2.,10.,distance)
	match kind:
		"miopia_touch","miopia_bloom":
			var gain := -3. if kind=="miopia_bloom" else 0.
			play("agave_snap",1.24,-10.+gain-falloff)
			play("pop",1.36,-12.+gain-falloff)
		"miopia_spit":
			play("spine_burst",.79,-6.-falloff)
			play("vine_attack",.72,-9.-falloff)

func corazzap(kind: String, distance: float) -> void:
	if distance>11. or paused or ambient_active:
		return
	play(kind,1.,(-10. if kind=="corazzap_dash" else -4.)-24.*smoothstep(2.,11.,distance))

# One mixed flutter for all nearby flyers, even when two colonies overlap.
func sync_wings(hazards: Array, listener: Vector2, enabled: bool, dt: float) -> void:
	const Colony = preload("res://arcade/pippittrico.gd")
	if not wings:
		return
	var weight := 0.
	if enabled and not (paused or muted or ambient_active):
		for h in hazards:
			if not h.swarm or h.gone or h.swarm.mode==Colony.Mode.SLEEP:
				continue
			for bat in h.swarm.bats:
				if not bat.dead and bat.phase!=Colony.Phase.HANG:
					weight += 1.-smoothstep(1.,9.,listener.distance_to(bat.p))
	wing_duck = maxf(0.,wing_duck-dt)
	var target := .28*sqrt(minf(weight,10.)*.1)*(1.-.65*smoothstep(0.,.16,wing_duck))
	wing_gain = lerpf(wing_gain,target,1.-exp(-dt*(18. if target>wing_gain else 10.)))
	if wing_gain<.002 or muted or paused or ambient_active:
		if wings.playing:
			wings.stop()
		return
	wings.volume_linear = wing_gain
	wings.pitch_scale = .93+.12*smoothstep(0.,10.,weight)
	if not wings.playing:
		wings.play()

func welder(kind: String, model: String, distance: float) -> void:
	if distance>11. or paused or ambient_active:
		return
	const W = preload("res://arcade/welder.gd")
	var db := -9.-24.*smoothstep(3.,11.,distance)
	if kind=="welder_charge":
		play(kind,bank[kind].get_length()/(W.HEAVY_CHARGE if model==W.HEAVY else W.CHARGE),db-6.)
	elif model==W.DOUBLE:
		play(kind,1.,db-3.)
		play(kind,1.12,db-3.)
	else:
		play(kind,1.,db)
		if model==W.HEAVY:
			play(kind,.71,db-3.)

# Only the first pressure ring hits. Leave its end clear for the stun cue.
func rumble(kind: String, value: int, distance: float) -> void:
	if distance>=11. or paused or muted:
		return
	var attenuation := 24.*smoothstep(3.,11.,distance)
	match kind:
		"rumble_breath": play(kind,1.,-22.-16.*smoothstep(1.,5.,distance))
		"rumble_alert":
			play(kind,.54+.21*value,-13.+2.*value-attenuation)
			if value==3:
				play("rumble_burrow",1.3,-13.-attenuation)
		"rumble_armor": play("rumble_alert",.57,-16.-attenuation)
		"rumble_release": play(kind,.85+.3*value,-17.-attenuation)
		"rumble_leap": play(kind,1.,-10.-attenuation)
		"rumble_cry": play(kind,1.,-6.-attenuation)
		"rumble_stun": play(kind,1.,-4.-attenuation)
		"rumble_step": play(kind,.86+.22*value,-16.-attenuation)
		"rumble_burrow": play(kind,1.,-9.-attenuation)
		"rumble_death": play(kind,1.,-7.-attenuation)

func cue(kind: String, t: float) -> void:
	if kind=="elio_yelp":
		play("agave_draw",.82,-5.)
	elif kind=="worm_warn":
		play("rumble_burrow",1.14,-13.)
	elif kind=="worm_rise":
		play("rumble_leap",1.24,-12.)
	elif kind=="frog_snap":
		play("agave_snap",1.35,-4.)
		play("impact",1.55,-9.)
	elif kind=="worm_bite":
		play("agave_snap",.74,-9.)
	elif kind=="worm_break":
		play("rumble_death",1.27,-11.)
	elif kind=="ladder_shock":
		_weather("shock",-4.)
	elif kind in ["collect","ingredient"]:
		if t - last_chime < 0.056:
			return
		last_chime = t
		play("collect",1.3 if kind=="ingredient" else 1.,-16)
	elif kind=="bat_wake":
		play(kind,1.,-12.)
		play("bat_dive",.82,-19.)
	elif kind=="bat_dive":
		play(kind,1.+.12*sin(t*12.),-20.)
	elif kind=="bat_bite":
		wing_duck = .25
		play("discharge",1.56,-11.)
	elif kind=="pod_roll":
		play("rattle_loud",1.48,-18.)
	elif kind=="pod_leap":
		play("vine_attack",1.72,-10.)
	elif kind=="pod_shock":
		play("discharge",.93,-6.)
		play("rattle_near",1.22,-14.)
	elif kind=="pod_dig":
		play("rattle_near",.73,-17.)
	elif kind=="pod_land":
		play("land",1.48,-18.)
	elif kind=="pod_bounce":
		play("bounce",.83,-8.)
	elif kind=="pod_crack":
		play("spine_burst",1.55,-8.)
		play("split",.88,-12.)
	elif kind=="vine_burst":
		play(kind,.91,-3.)
	elif kind=="vine_attack":
		play(kind,1.42,-3.)
	elif kind=="vine_rewind":
		play(kind,.93,-5.)
	elif kind=="agave_snap":
		play(kind,1.,-3.)
	elif kind=="agave_draw":
		play(kind,1.,-8.)
	elif kind=="rattle_loud":
		play(kind,1.,-4.)
	elif kind=="rattle_near":
		play(kind,1.,-12.)
	elif kind not in ["chips","vent_gravel"]:
		play(kind,1.0, -13.0 if kind == "zap" else -7.0)
