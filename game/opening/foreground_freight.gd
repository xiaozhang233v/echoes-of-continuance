extends Node2D
## One exterior conveyor in front of the observation glass, separate from TR-02.
const Structure = preload("res://opening/structural_art.gd")
const Layout = preload("res://opening/facility_layout.gd")
const PROPS = preload("res://assets/environment/facility-v7/props-v027.png")
const SOURCE := Rect2(1046,744,460,169)
const WIDTH := 176.0
const START := Layout.LAB_FRONTAGE.position.x - WIDTH*2
const END := Layout.LAB_FRONTAGE.end.x + WIDTH*2
const PERIOD := END - START + WIDTH
const SPEED := 200.0
const BASE_Y := 684.0
var world: Node2D
var travel := 0.0

func _ready() -> void:
    z_as_relative = false
    z_index = 10
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _process(delta: float) -> void:
    # The legacy foreground parent has parallax. Cancel it: this belt belongs to the building.
    position = -get_parent().position
    if world.current_layer == 1: travel += SPEED * delta
    queue_redraw()

func current_positions() -> PackedFloat32Array:
    var positions := PackedFloat32Array()
    for i in 7: positions.append(START-WIDTH+fposmod(-travel+i*PERIOD/7.0,PERIOD))
    return positions

func _draw() -> void:
    if not is_instance_valid(world): return
    var memory: bool = world.current_layer == 1
    var left := Layout.LAB_FRONTAGE.position.x
    var right := Layout.LAB_FRONTAGE.end.x
    draw_rect(Rect2(left,640,right-left,BASE_Y-640),Color("1b252c") if memory else Color("10191f"))
    rail(left,right,memory)
    if memory:
        for x in current_positions(): cargo(Vector2(x,BASE_Y),true)
    else:
        cargo(Vector2(1950,BASE_Y),false)

func rail(left: float, right: float, memory: bool) -> void:
    var steel := Color("394851") if memory else Color("222b31")
    var edge := Color("788891") if memory else Color("49565e")
    draw_rect(Rect2(left,BASE_Y,right-left,34),steel.darkened(0.30))
    draw_rect(Rect2(left,BASE_Y,right-left,9),Color("1c2931") if memory else Color("11191f"))
    draw_line(Vector2(left,BASE_Y),Vector2(right,BASE_Y),edge,2,true)
    draw_line(Vector2(left,BASE_Y+12),Vector2(right,BASE_Y+12),steel.lightened(0.18),2,true)
    var offset := fposmod(travel,188) if memory else 0.0
    var roller_source := Rect2(1036,705,475,22)
    for x in range(int(left)-188,int(right)+188,188):
        var whole := Rect2(float(x)-offset,BASE_Y,188,8)
        var part := whole.intersection(Rect2(left,BASE_Y,right-left,8))
        if not part.has_area(): continue
        var source := Rect2(roller_source.position+(part.position-whole.position)/whole.size*roller_source.size,part.size/whole.size*roller_source.size)
        draw_texture_rect_region(Structure.ATLAS,part,source,Color(0.85,0.90,0.95) if memory else Color(0.47,0.51,0.55))
    for x in range(int(left),int(right),188):
        var full := Rect2(x,BASE_Y+8,188,28)
        var part := full.intersection(Rect2(left,BASE_Y+8,right-left,28))
        var face_source := Rect2(1036,730,475,85)
        var source := Rect2(face_source.position+(part.position-full.position)/full.size*face_source.size,part.size/full.size*face_source.size)
        draw_texture_rect_region(Structure.ATLAS,part,source,Color(0.68,0.74,0.79) if memory else Color(0.33,0.39,0.43))
    if not memory:
        for x in [320,1525,2510,3380]:
            draw_rect(Rect2(x,BASE_Y,42,10),Color("0b131a"))
            draw_polyline(PackedVector2Array([Vector2(x,BASE_Y+12),Vector2(x+23,BASE_Y+19),Vector2(x+51,BASE_Y+14)]),edge.darkened(0.3),2,true)

func cargo(at: Vector2, memory: bool) -> void:
    var full := Rect2(at+Vector2(12,-56),Vector2(152,56))
    var visible := full.intersection(Rect2(Layout.LAB_FRONTAGE.position.x,610,Layout.LAB_FRONTAGE.size.x,120))
    if not visible.has_area(): return
    # Source-region clipping makes entry/exit continuous. Wrap positions lie outside the facade.
    var ratio := SOURCE.size/full.size
    var source := Rect2(SOURCE.position+(visible.position-full.position)*ratio,visible.size*ratio)
    draw_texture_rect_region(PROPS,visible,source,Color.WHITE if memory else Color(0.31,0.35,0.38))
