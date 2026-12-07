class_name OfficeAlcove
extends Node2D
## Editable 3D room sections, lit in a transparent level front viewport.
## The composited background never adds collisions to the 2D walking plane.
var memory:=false
var variant:=0
var viewport: SubViewport
var furniture: Node3D
var gallery: OfficeGallery
func _ready() -> void:
	if is_instance_valid(gallery):
		viewport=gallery.viewport
		furniture=gallery.add_office(variant,global_position.x-gallery.global_position.x+208)
		return
	var width:=416
	viewport=SubViewport.new()
	viewport.name="FurnitureViewport"
	viewport.size=Vector2i(width*2,400)
	viewport.own_world_3d=true
	viewport.transparent_bg=true
	viewport.gui_disable_input=true
	viewport.msaa_3d=Viewport.MSAA_2X
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(viewport)
	var scene_path: String="res://assets/environment/cyber_offices/%s_%s.tscn" % [["operations","briefing","records"][variant],"memory" if memory else "present"]
	if ResourceLoader.exists(scene_path): furniture=load(scene_path).instantiate()
	else:
		var model:=CyberOfficeModel.new()
		model.variant=variant
		model.memory=memory
		furniture=model
	viewport.add_child(furniture)
	var environment:=WorldEnvironment.new()
	environment.environment=Environment.new()
	environment.environment.background_mode=Environment.BG_CLEAR_COLOR
	environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color=Color("a4b1b4") if memory else Color("78838a")
	environment.environment.ambient_light_energy=0.55 if memory else 0.36
	environment.environment.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	viewport.add_child(environment)
	var key:=DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-48,-28,0)
	key.light_color=Color("d3dce0")
	key.light_energy=1.2 if memory else 0.8
	key.shadow_enabled=true
	viewport.add_child(key)
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-22,150,0)
	fill.light_color=Color("6a9eac")
	fill.light_energy=0.4 if memory else 0.2
	viewport.add_child(fill)
	var camera:=Camera3D.new()
	# Level front view: perspective reveals wall/ceiling depth without
	# looking down on floating display platforms.
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	camera.fov=18.0
	camera.position=Vector3(0,1.27,11.2)
	viewport.add_child(camera)
	camera.look_at(Vector3(0,1.27,0))
	camera.current=true
	var art:=Sprite2D.new()
	art.name="RenderedFurniture"
	art.centered=false
	art.texture=viewport.get_texture()
	art.scale=Vector2(0.5,0.5)
	# The front structural slab sits directly on the continuous mezzanine
	# beam, independently of chairs and other furniture bounds.
	var anchor:=camera.unproject_position(Vector3(0,-0.10,1.55))
	art.position=Vector2(width/2.0,0)-anchor*0.5
	var unshaded:=CanvasItemMaterial.new()
	unshaded.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
	art.material=unshaded
	add_child(art)
