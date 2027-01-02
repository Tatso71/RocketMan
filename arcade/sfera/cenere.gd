extends "res://arcade/ocra.gd"

const MODEL = preload("res://arcade/sfera/volo.glb")
const PAINT = preload("res://arcade/sfera/sfera.gdshader")
const DESCENT := 98.0 / 30.0
var ship := Node3D.new()
var player: AnimationPlayer
var landing_time := 0.
var base_camera: Vector3
var flame: Node3D
var flare: MeshInstance3D
var ship_skin := {}

func _ready() -> void:
    training_requested = true
    landing_left = DESCENT
    super._ready()
    vista.cabin.lander.hide()
    add_child(ship)
    ship.position = vista.cabin.SHIP
    ship.scale = Vector3.ONE*1.65
    var model := MODEL.instantiate()
    ship.add_child(model)
    player = model.find_child("AnimationPlayer",true,false) as AnimationPlayer
    for node in model.find_children("*","MeshInstance3D",true,false):
        var obj := node as MeshInstance3D
        for i in obj.mesh.get_surface_count():
            var mat := obj.mesh.surface_get_material(i) as StandardMaterial3D
            if not mat:
                continue
            if not ship_skin.has(mat):
                var skin := ShaderMaterial.new()
                skin.shader = PAINT
                skin.set_shader_parameter("tint",mat.albedo_color.srgb_to_linear())
                skin.set_shader_parameter("metal",mat.metallic>.4)
                skin.set_shader_parameter("window",mat.resource_name.begins_with("Obl"))
                skin.set_shader_parameter("lamp",mat.emission_enabled)
                ship_skin[mat] = skin
            obj.set_surface_override_material(i,ship_skin[mat])
    flame=model.find_child("Spinta",true,false) as Node3D
    flare=vista.cabin._glow(Vector3.ZERO,2.1)
    flare.reparent(self,false)
    var light_skin := flare.material_override.duplicate() as StandardMaterial3D
    light_skin.albedo_color=Color(1.,.51,.13,.8)
    flare.material_override=light_skin
    player.play("Atterraggio")
    player.pause()
    base_camera = camera.position
    advance_passage(0.)

func advance_passage(dt: float) -> void:
    if not player:
        return
    if landing_left>0.:
        landing_left=maxf(0.,landing_left-dt)
        landing_time=DESCENT-landing_left
        var f := landing_time*30.
        player.seek(landing_time,true)
        ship.rotation.y=deg_to_rad(34.+34.*smoothstep(27.,71.,f))
        ship.position.x=Map.SHAFT+.79*smoothstep(27.,71.,f)
        if flame:
            flare.visible=f>12. and f<60.
            flare.position=flame.global_position+Vector3(0.,-.48,.47)
            flare.scale=Vector3.ONE*(.45+.73*absf(flame.scale.z))
        camera.position=base_camera+Vector3.UP*(5.3*(1.-smoothstep(0.,24.,f))+.11*sin((f-72.)*2.)*smoothstep(72.,75.,f)*(1.-smoothstep(75.,86.,f)))
        hero.hide()
        buddy.hide()
        if landing_left>0.:
            return
        buddy.show()
        dt=0.
    super.advance_passage(dt)
    var u := passage_time/PASSAGE_SECONDS
    var phase := clampf((u-.025)/.23,0.,1.)-clampf((u-.73)/.23,0.,1.)
    player.seek((109.+phase*22.)/30.,true)

func _cross_sill(t: float,u: float) -> void:
    # Feet leave the pad after anticipation. The return arc starts at the sill.
    var start := .27 if entering else .34
    var end := .62 if entering else .69
    var air := clampf((u-start)/(end-start),0.,1.)
    var lift := air if entering else 1.-air
    var phase := u if entering else 1.-u
    var align := smoothstep(.01,.26,phase)
    var inside := smoothstep(.65,.82,phase)
    var depth := smoothstep(.05,.98,lift)
    var size := Rush.HERO_SCALE*(1.-.08*depth-.08*inside)
    var feet := lerpf(s.pos.y-Rush.HALF.y,0.,align)
    # A parabola gives a fast take-off, short apex and falling acceleration.
    feet += .79*lift+1.66*air*(1.-air)
    var crouch := smoothstep(start-.12,start-.035,u)*(1.-smoothstep(start-.035,start+.025,u))
    var settle := smoothstep(end-.01,end+.04,u)*(1.-smoothstep(end+.04,end+.15,u))
    var turn := smoothstep(.025,.23,phase)
    var tuck := sin(air*PI)
    hero.visible = inside<.98
    hero.position = Vector3(lerpf(s.pos.x,Map.SHAFT,align)-.16*tuck,feet+.87*size,
        (ship.position.z+1.58)*depth-.48*inside)
    hero.scale = Vector3.ONE*size
    hero.hatch_pose(t,s.facing,entering,turn,.105*tuck,.65*crouch-.26*tuck+.73*settle)

# Replay only in the standalone landing study.
func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F9:
        get_viewport().set_input_as_handled()
        get_tree().call_deferred("reload_current_scene")
        return
    super._input(event)
