extends GdUnitTestSuite

const Panels = preload("res://arcade/rounded_panels.gd")

func test_same_silhouette_shares_geometry_across_redraws() -> void:
	var panels := Panels.new()
	var size := Vector2(214,65)
	var panel := panels.mesh_for(size,30.)
	assert_bool(panels.mesh_for(size,30.)==panel).is_true()
	assert_bool(panels.mesh_for(size,29.)==panel).is_false()
	assert_bool(panels.mesh_for(size+Vector2(.25,0),30.)==panel).is_false()
	panels.begin_draw()
	assert_bool(panels.mesh_for(size,30.)==panel).is_true()

func test_animated_meter_releases_old_widths_without_losing_fixed_panels() -> void:
	var panels := Panels.new()
	var fixed := panels.mesh_for(Vector2(76,10),5.)
	var first_width: WeakRef = weakref(panels.mesh_for(Vector2(.25,10),.125))
	for i in range(2,80):
		panels.begin_draw()
		panels.mesh_for(Vector2(i*.25,10),minf(i*.125,5.))
		assert_bool(panels.mesh_for(Vector2(76,10),5.)==fixed).is_true()
	assert_bool(first_width.get_ref()==null).is_true()
