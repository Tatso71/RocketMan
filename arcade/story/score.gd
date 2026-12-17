extends RefCounted
## Original short cue. Render once, then let the audio mixer play it independently.
const RATE := 22050
static func build(duration: float, breakout: float, portal_rise: float,
		closure_start: float, closure_duration: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(int(duration*RATE)*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 713
	var air := 0.
	var rumble := 0.
	for i in data.size()/2:
		var t := float(i)/RATE
		air = lerpf(air,rng.randf_range(-1.,1.),.24)
		rumble = lerpf(rumble,air,.028)
		var pulse := .6+.3*sin(t*.9)
		var bed := .088*sin(TAU*55.*t)+.044*sin(TAU*82.41*t+.45*sin(t))
		bed += .027*sin(TAU*110.22*t)+.019*sin(TAU*164.81*t)
		bed += .024*sin(TAU*220.*t+.9*sin(t*1.1))*pulse
		var sound := bed*smoothstep(.0,1.8,t)
		var a := maxf(0.,t-1.08)
		var b := maxf(0.,t-1.63)
		sound += .055*sin(TAU*329.63*a)*exp(-a*1.12)+.045*sin(TAU*493.88*b)*exp(-b)
		var rise := maxf(0.,2.1+(t-breakout)*2.1/portal_rise)
		var swell := smoothstep(0.,1.85,rise)*(1.-smoothstep(1.85,2.1,rise))
		sound += swell*(.18*air+.12*sin(TAU*(73.*rise+14.*rise*rise*rise))+.4*rumble)
		var u := maxf(0.,t-breakout)
		if u>0.:
			sound += exp(-3.4*u)*(.48*sin(TAU*(39.*u+4.8*(1.-exp(-u*21.))))+.32*air)
			sound += smoothstep(.5,1.8,u)*(.067*sin(TAU*73.42*u)+.04*sin(TAU*220.*u))
		var closure_age := t-closure_start
		if closure_age>=0. and closure_age<=closure_duration+.22:
			sound += _closure(closure_age,closure_duration,air,rumble)
		sound *= 1.-smoothstep(duration-1.,duration,t)
		data.encode_s16(i*2,roundi(tanh(sound)*32000.))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream

static func _closure(age: float,length: float,air: float,rumble: float) -> float:
	var pinch := clampf(age/length,0.,1.)
	var fold := smoothstep(0.,.31,pinch)*(1.-smoothstep(.88,1.,pinch))
	var pitch_drop := sin(TAU*(188.*age-72.*age*pinch))
	var tail := age-length
	var pop := 0.
	if tail>=0.:
		pop = smoothstep(0.,.011,tail)*exp(-tail*25.)*(.46*sin(TAU*48.*tail)+.24*air)
	return (.20*pitch_drop+.31*air+.31*rumble)*fold+pop
