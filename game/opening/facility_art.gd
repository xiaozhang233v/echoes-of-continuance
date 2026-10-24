extends Node2D
## The two eras share this exact scene geometry; surfaces and damage are the only variants.
const Layout = preload("res://opening/facility_layout.gd")
const Medical = preload("res://opening/medical_wing_art.gd")
const MATERIALS = preload("res://assets/environment/facility-v7/materials-v027.png")
const WALLS = preload("res://assets/environment/facility-v7/walls-v027.png")
const Structure = preload("res://opening/structural_art.gd")
const PROPS = preload("res://assets/environment/facility-v7/props-v027.png")
const CLEAN := Rect2(2,2,764,506)
const WORN := Rect2(770,2,764,506)
const BREAK := Rect2(190,516,370,492)
const RUBBLE := Rect2(772,654,754,252)
const CABINET := Rect2(642,542,252,376)
const DETAILS = preload("res://assets/environment/facility-v7/details-v027.png")
const PressureBackdrop = preload("res://opening/pressure_background.gd")
const ARCH_END := 5200.0
const DETAIL_RECTS := [
    Rect2(32,264,477,193),Rect2(550,170,525,218),Rect2(1110,75,365,390),
    Rect2(140,564,258,390),Rect2(582,535,347,410),Rect2(993,620,518,342)
]
# Sampling bounds for repainted sprites; DETAIL_RECTS still set the existing target sizes.
const DETAIL_ATLAS_RECTS := [
    Rect2(26,260,487,201),Rect2(543,164,531,224),Rect2(1096,81,371,380),
    Rect2(133,537,260,391),Rect2(561,513,358,407),Rect2(980,601,527,323)
]
@export_enum("Architecture","Observation glass") var plane := 0
var world: Node2D

func _ready() -> void:
    world = get_parent().world
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _process(_delta: float) -> void:
    queue_redraw()

func layout_geometry() -> Array[Rect2]:
    var result: Array[Rect2] = []
    var x := Layout.LAB_FRONTAGE.position.x
    while x < Layout.LAB_FRONTAGE.end.x:
        result.append(Rect2(x,Layout.LAB_FRONTAGE.position.y,minf(Layout.GLASS_BAY_WIDTH,Layout.LAB_FRONTAGE.end.x-x),Layout.LAB_FRONTAGE.size.y))
        x += Layout.GLASS_BAY_WIDTH
    return result

func _draw() -> void:
    if not is_instance_valid(world): return
    if plane == 0: architecture(world.current_layer == 1)
    else: observation_glass(world.current_layer == 1)

func quad(points: Array, color: Color) -> void:
    draw_colored_polygon(PackedVector2Array(points),color)

func visible_at(x: float, width: float) -> bool:
    var camera_x: float = world.camera.get_screen_center_position().x
    return absf(x + width/2 - camera_x) < 640/world.camera.zoom.x + width/2 + 100

func ceiling_at(x: float) -> float:
    return 414.0 if x < Layout.LAB_FRONTAGE.position.x else 152.0

func tint_at(x: float, memory: bool) -> Color:
    var mix := smoothstep(-1000,-500,x)
    if memory: return Color("e1e2df").lerp(Color("edf1f2"),mix)
    return Color("b9bebd").lerp(Color("343b40"),mix)

func paint_surface(rect: Rect2, memory: bool, tint: Color) -> void:
    # A bounded world-space tile grid keeps scale consistent across panel boundaries.
    var swatch := CLEAN
    var scale := 1.25
    var tile_size := swatch.size/scale
    var origin := Vector2(Layout.START_X,152)
    for row in range(floori((rect.position.y-origin.y)/tile_size.y),ceili((rect.end.y-origin.y)/tile_size.y)):
        for column_index in range(floori((rect.position.x-origin.x)/tile_size.x),ceili((rect.end.x-origin.x)/tile_size.x)):
            var tile := Rect2(origin+Vector2(column_index,row)*tile_size,tile_size)
            var part := rect.intersection(tile)
            if part.has_area():
                var source := Rect2(swatch.position+(part.position-tile.position)*scale,part.size*scale)
                draw_texture_rect_region(MATERIALS,part,source,tint)
                if not memory:
                    source.position += WORN.position-CLEAN.position
                    draw_texture_rect_region(MATERIALS,part,source,Color(tint,0.30))

func glow(a: Vector2, b: Vector2, color: Color, width: float) -> void:
    draw_line(a,b,Color(color,color.a*0.035),width+28,true)
    draw_line(a,b,Color(color,color.a*0.08),width+12,true)
    draw_line(a,b,color,width,true)

func detail_prop(index: int, rect: Rect2, memory: bool, opacity: float = 1.0) -> void:
    if not visible_at(rect.position.x,rect.size.x): return
    var source: Rect2 = DETAIL_RECTS[index]
    var scale := minf(rect.size.x/source.size.x,rect.size.y/source.size.y)
    var size := source.size*scale
    var target := Rect2(Vector2(rect.get_center().x-size.x/2,rect.end.y-size.y),size)
    var tint := Color(0.90,0.93,0.94,opacity) if memory else Color(0.24,0.28,0.31,opacity)
    draw_texture_rect_region(DETAILS,target,DETAIL_ATLAS_RECTS[index],tint)
    if memory and index==0:
        # The sample bay's display is intact in the reference era.
        var panel := Rect2(target.position+Vector2(190,87)*scale,Vector2(124,80)*scale)
        draw_rect(panel,Color("263a42"))
        draw_line(panel.position+Vector2(3,4),panel.position+Vector2(panel.size.x-3,4),Color("769599"),1)

func architecture(memory: bool) -> void:
    # Cover the whole playable facility, leaving the original exit-window aperture.
    # The frontage/conveyor span remains independent of the larger building shell.
    for r: Rect2 in Layout.wall_fragments(Rect2(Layout.START_X,0,ARCH_END-Layout.START_X,720),[Layout.OUTSIDE]):
        draw_rect(r,Color("20292e") if memory else Color("10171b"))
    for region in [Rect2(Layout.START_X,414,-500-Layout.START_X,170),Rect2(-500,152,4160,432),Rect2(3660,152,1540,568)]:
        var span := 350 if region.position.x< -500 else 520
        for x in range(int(region.position.x),int(region.end.x),span):
            if not visible_at(x,span): continue
            var bounds := Rect2(x,region.position.y,minf(span,region.end.x-x),region.size.y)
            for r: Rect2 in Layout.wall_fragments(bounds,[Layout.OUTSIDE.grow(2)]):
                wall_module(r,memory,bounds)
    ceilings(memory)
    # Shallow floor/rear-wall junction: never paint across the hydraulic void.
    for x in range(int(Layout.START_X),3660,130):
        if not visible_at(x,130): continue
        var width := minf(130,3660-x)
        var tint := tint_at(x,memory).darkened(0.29)
        paint_surface(Rect2(x,584,width,26),memory,tint)
        draw_line(Vector2(x,584),Vector2(x+width,584),Color(0.02,0.035,0.045,0.30),4,true)
        draw_line(Vector2(x,609),Vector2(x+width,609),tint.lightened(0.10),1,true)
    for x in Layout.WARD_POD_CENTRES:
        column(x-145,414,584,memory,true)
    for x in range(-500,3661,520):
        column(x,152,584,memory,false)
    lights(memory)
    ward_details(memory)
    lab_details(memory)
    corridor_threshold(memory)
    PressureBackdrop.draw(self,memory)
    exit_surround(memory)
    if not memory: ruins()

func wall_module(rect: Rect2, memory: bool, whole: Rect2) -> void:
    var cell := WALLS.get_size()/Vector2(3,2)
    var clinical := whole.position.x< -500
    var panel_index := 0
    var source: Rect2
    if clinical:
        # Crop a horizontal plaster field, keeping its grain scale close to the patient pods.
        var bay := posmod(floori((whole.position.x-Layout.START_X)/350),4)
        source = Rect2(Vector2(31,54+bay*47),Vector2(454,222))
    else:
        var index := posmod(floori((whole.position.x+500)/520),9)
        panel_index = [1,0,2,1,0,1,2,2,1][index]
        source = Rect2(Vector2(panel_index*cell.x+3,3),cell-Vector2(6,6))
    if memory: source.position.y += cell.y
    var tint := Color(0.99,1.035,1.09) if memory else Color(0.36,0.40,0.44)
    if clinical:
        tint = Color(1.0,1.03,1.06) if memory else Color(0.90,0.94,0.98)
        # The same continuous wall and skirting darken through the connecting hall.
        var transition := smoothstep(-1000,-500,whole.get_center().x)
        tint = tint.lerp(Color(0.99,1.035,1.09) if memory else Color(0.36,0.40,0.44),transition)
    var clipped := Rect2(source.position+(rect.position-whole.position)/whole.size*source.size,rect.size/whole.size*source.size)
    draw_texture_rect_region(WALLS,rect,clipped,tint)
    # Broad side shadows, not repeated tiny scratches, establish the wall's cast depth.
    var top := rect.position.y
    var bottom := rect.end.y
    var shade := Color(0.015,0.02,0.025,0.10 if memory else 0.19)
    draw_polygon(PackedVector2Array([rect.position,Vector2(rect.end.x,top),Vector2(rect.end.x,top+minf(65,rect.size.y)),rect.position+Vector2(0,minf(65,rect.size.y))]),PackedColorArray([shade,shade,Color(shade,0),Color(shade,0)]))
    # Architectural shade belongs to the full bay, clipped around real apertures.
    # It separates background material from the tread and prop silhouettes.
    var foot := Rect2(whole.position.x,whole.end.y-76,whole.size.x,76).intersection(rect)
    if foot.has_area():
        var strength := 0.10 if memory else (0.13 if clinical else 0.25)
        var high := Color(0.025,0.04,0.055,(foot.position.y-(whole.end.y-76))/76*strength)
        var low := Color(0.025,0.04,0.055,(foot.end.y-(whole.end.y-76))/76*strength)
        draw_polygon(PackedVector2Array([foot.position,Vector2(foot.end.x,foot.position.y),foot.end,Vector2(foot.position.x,foot.end.y)]),PackedColorArray([high,high,low,low]))
    var width := 18.0 if clinical else 44.0
    var side := Rect2(whole.end.x-width,whole.position.y,width,whole.size.y).intersection(rect)
    if side.has_area():
        var strength := 0.065 if clinical else (0.14 if memory else 0.27)
        var left := Color(0.025,0.04,0.055,(side.position.x-(whole.end.x-width))/width*strength)
        var right := Color(0.025,0.04,0.055,(side.end.x-(whole.end.x-width))/width*strength)
        draw_polygon(PackedVector2Array([side.position,Vector2(side.end.x,side.position.y),side.end,Vector2(side.position.x,side.end.y)]),PackedColorArray([left,right,right,left]))
    draw_line(Vector2(rect.position.x,bottom-1),Vector2(rect.end.x,bottom-1),Color(0.03,0.04,0.05,0.45),2,true)

func ceilings(memory: bool) -> void:
    for region in [Rect2(Layout.START_X,0,-500-Layout.START_X,414),Rect2(-500,0,ARCH_END+500,152)]:
        for x in range(int(region.position.x),int(region.end.x),260):
            if not visible_at(x,260): continue
            var width := minf(260,region.end.x-x)
            var tint := tint_at(x,memory).darkened(0.67 if x< -500 else 0.60)
            paint_surface(Rect2(x,0,width,region.size.y),memory,tint)
            draw_rect(Rect2(x,0,width,region.size.y),Color(tint.darkened(0.20),0.55))
            var bottom: float = region.end.y
            paint_surface(Rect2(x,bottom-30,width,30),memory,tint.lightened(0.07))
            draw_line(Vector2(x,bottom-31),Vector2(x+width,bottom-31),tint.darkened(0.45),4)
            draw_line(Vector2(x,bottom-3),Vector2(x+width,bottom-3),tint.lightened(0.15),2)
            draw_rect(Rect2(x+6,bottom-24,7,18),tint.darkened(0.3))
            draw_line(Vector2(x+width-16,0),Vector2(x+width-16,bottom-31),tint.darkened(0.22),5)
    # Recessed air handling belongs to the industrial ceiling, never the recovery room.
    for x in [-270.0,470.0,1290.0,2170.0,2840.0]:
        detail_prop(1,Rect2(x,60,210,81),memory,0.72)

func corridor_threshold(memory: bool) -> void:
    # A real shared doorway explains the low ward ceiling opening into the tall lab.
    var tint := Color("94a3a8") if memory else Color("3c464c")
    paint_surface(Rect2(-524,414,48,170),memory,tint)
    draw_rect(Rect2(-494,414,9,170),tint.darkened(0.45))
    paint_surface(Rect2(-600,390,110,24),memory,tint)
    draw_line(Vector2(-600,414),Vector2(-490,414),tint.darkened(0.6),4)
    detail_prop(4,Rect2(-960,469,76,112),memory)
    draw_rect(Rect2(-974,464,101,3),tint.darkened(0.45))
    glow(Vector2(-963,466),Vector2(-885,466),Color("dce9ed") if memory else Color(0.72,0.78,0.80,0.3),1.5)
    draw_string(ThemeDB.fallback_font,Vector2(-972,454),"RECOVERY / ACCESS",HORIZONTAL_ALIGNMENT_LEFT,-1,8,tint.lightened(0.12))

func exit_surround(memory: bool) -> void:
    var r: Rect2 = Layout.OUTSIDE
    var tint := Color("a5afb2") if memory else Color("434b50")
    for side in [Rect2(r.position-Vector2(12,12),Vector2(r.size.x+24,12)),Rect2(r.position-Vector2(12,0),Vector2(12,r.size.y)),Rect2(r.end.x,r.position.y,12,r.size.y),Rect2(r.position.x-12,r.end.y,r.size.x+24,17)]:
        paint_surface(side,memory,tint)
    draw_line(r.position-Vector2(1,0),Vector2(r.position.x,r.end.y),tint.darkened(0.55),3)
    draw_line(Vector2(r.position.x,r.end.y),r.end,tint.lightened(0.14),2)
    if memory or world.pressure.gate_supplied():
        glow(Vector2(4993,150),Vector2(5160,150),Color(0.79,0.86,0.88,0.55 if memory else 0.2),2)

func column(x: float, top: float, bottom: float, memory: bool, clinical: bool) -> void:
    if not visible_at(x,20): return
    var tint := tint_at(x,memory)
    var r := Rect2(x,top,12 if clinical else 18,bottom-top)
    paint_surface(r,memory,tint.darkened(0.12))
    draw_rect(Rect2(x+r.size.x-4,top,4,r.size.y),tint.darkened(0.42))
    draw_line(Vector2(x+1,top),Vector2(x+1,bottom),tint.lightened(0.12),1,true)
    draw_rect(Rect2(x-2,bottom-8,r.size.x+4,8),tint.darkened(0.33))

func lights(memory: bool) -> void:
    # Connected strips share the same mount, including the dead sections in Present.
    for x in range(int(Layout.START_X),-500,190):
        if not visible_at(x,190): continue
        draw_rect(Rect2(x,424,190,6),Color("525c61") if memory else Color("303738"))
        var ends := [Vector2(x+3,x+189)]
        var damaged := not memory and floori((x-Layout.START_X)/190) in [2,3,7]
        if damaged:
            var start := 94 if int(x)%3==0 else 127
            ends = [Vector2(x+3,x+start),Vector2(x+start+38,x+189)]
        for span in ends:
            var white := Color("f4f8fa") if memory else Color("dce5e9")
            glow(Vector2(span.x,427),Vector2(span.y,427),white,2)

    if memory:
        for x in range(-490,3640,520):
            if not visible_at(x,506): continue
            for y in [170,181]:
                draw_rect(Rect2(x,y-2,500,5),Color("78868c"))
                glow(Vector2(x+4,y),Vector2(x+492,y),Color("f2f8ff"),2.5)
            quad([Vector2(x,187),Vector2(x+500,187),Vector2(x+500,520),Vector2(x,520)],Color(0.85,0.93,1,0.018))
    else:
        # Only a few isolated failing fixtures; local power never relights the ward.
        for x in [-380.0,245.0,1788.0,2880.0]:
            var y := 187.0 if x != 1788 else 385.0
            var strength := Medical.flicker(world.elapsed,x*0.001)
            glow(Vector2(x,y),Vector2(x+26,y),Color(0.76,0.80,0.81,strength*0.5),1.6)
            quad([Vector2(x-3,y+3),Vector2(x+29,y+3),Vector2(x+72,y+130),Vector2(x-36,y+130)],Color(0.7,0.78,0.8,strength*0.025))

func ward_details(memory: bool) -> void:
    var tint := Color("a7b5b9") if memory else Color("7e898b")
    for i in Layout.WARD_POD_CENTRES.size():
        var x: float = Layout.WARD_POD_CENTRES[i]
        if not visible_at(x-150,300): continue
        # Shallow plaster recess and bedside ports, without introducing machinery.
        draw_rect(Rect2(x-76,471,152,99),Color(tint,0.12))
        draw_line(Vector2(x-76,471),Vector2(x+76,471),Color(tint,0.48),1,true)
        draw_line(Vector2(x-76,569),Vector2(x+76,569),Color("536166"),1,true)
        draw_string(ThemeDB.fallback_font,Vector2(x-64,459),"%02d / RECOVERY" % (i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,8,tint)
        for y in [488,514]:
            draw_rect(Rect2(x+66,y,10,14),tint.darkened(0.3))
            draw_circle(Vector2(x+71,y+6),2,tint.lightened(0.2))
        draw_rect(Rect2(x-89,554,180,22),Color(0.09,0.12,0.13,0.075))
    for x in [-2340.0,-1525.0]:
        draw_rect(Rect2(x,486,32,38),tint.darkened(0.2))
        paint_surface(Rect2(x+2,488,28,34),memory,tint.lightened(0.2))
        draw_line(Vector2(x+22,496),Vector2(x+22,512),tint.darkened(0.25),2)

func work_bay(rect: Rect2, memory: bool, sample: bool = true) -> void:
    if not visible_at(rect.position.x,rect.size.x): return
    var face := Color("a8b4b8") if memory else Color("293238")
    var inside := Color("53656c") if memory else Color("151e24")
    paint_surface(rect,memory,face)
    draw_rect(rect.grow(-5),inside)
    draw_rect(Rect2(rect.position+Vector2(7,7),Vector2(rect.size.x-14,rect.size.y-16)),Color("8b979b") if memory else Color("1c272d"))
    draw_rect(Rect2(rect.position.x+8,rect.end.y-7,rect.size.x-16,7),face.darkened(0.37))
    if memory:
        glow(rect.position+Vector2(10,9),rect.position+Vector2(rect.size.x-10,9),Color(0.82,0.94,0.97,0.55),1)
    if sample:
        var count := 2 if rect.size.x>350 else 1
        for i in count:
            var center := rect.position.x+rect.size.x*(float(i)+0.5)/count
            detail_prop(0,Rect2(center-52,rect.end.y-47,104,40),memory,0.78)
        draw_rect(Rect2(rect.position.x+9,rect.end.y-7,rect.size.x-18,5),face.darkened(0.24))
    else:
        detail_prop(3,Rect2(rect.get_center().x-29,rect.end.y-86,58,77),memory,0.75)
    draw_line(rect.position+Vector2(rect.size.x*0.64,6),Vector2(rect.position.x+rect.size.x*0.64,rect.end.y-8),face.darkened(0.25),3)

func lab_details(memory: bool) -> void:
    # Observation recesses are integrated into the wall art; equipment below retains world-space anchors.
    for x in [325.0,2230.0]:
        detail_prop(0,Rect2(x,539,122,45),memory)
    for x in [-355.0,630.0,1930.0,2840.0]:
        if not visible_at(x,56): continue
        draw_texture_rect_region(PROPS,Rect2(x+9,527,38,57),CABINET,Color(0.9,0.93,0.94) if memory else Color(0.23,0.28,0.31))
    # Maintenance cabinet / inspection hatch surrounds use the original mechanism anchors.
    detail_prop(3,Rect2(1760,293,54,85),memory)
    for x in [1724.0,1909.0]:
        draw_line(Vector2(x,238),Vector2(x,452),Color("6f8088") if memory else Color("242f37"),7,true)
        for y in [247,355,431]:
            draw_rect(Rect2(x-5,y,10,5),Color("b1bec3") if memory else Color("4c5b63"))
    detail_prop(4,Rect2(2966,480,68,104),memory)
    detail_prop(4,Rect2(3010,166,82,104),memory)
    var trim := Color("8b9fa7") if memory else Color("4a5b64")
    draw_string(ThemeDB.fallback_font,Vector2(3008,157),"SERVICE 02",HORIZONTAL_ALIGNMENT_LEFT,-1,9,trim)
    glow(Vector2(3017,166),Vector2(3085,166),Color(0.9,0.96,1,0.7 if memory else 0.17),1.5)
    # Roof services remain high and parallel; no extra arms or visual routes at player height.
    for x in range(-380,3000,260):
        if not visible_at(x,230): continue
        draw_rect(Rect2(x,205,228,9),Color("65757d") if memory else Color("242d33"))
        draw_line(Vector2(x,206),Vector2(x+228,206),Color("a5b2b7") if memory else Color("414c53"),1,true)
        for rib in range(10,225,38): draw_rect(Rect2(x+rib,206,3,7),Color("3e5059") if memory else Color("151d23"))
    if memory:
        Structure.deck(self,Layout.CEILING_SOURCE,true)
        var beam: Rect2 = Layout.BEAM_SOURCE
        draw_texture_rect_region(WALLS,beam,Rect2(112,650,265,153),Color(0.67,0.72,0.76))
        draw_line(beam.position,Vector2(beam.end.x,beam.position.y),Color("bfc7c8"),2,true)
        draw_rect(Rect2(beam.position.x,beam.end.y-9,beam.size.x,9),Color(0.08,0.10,0.12,0.32))
        draw_line(Vector2(beam.position.x,beam.end.y-1),beam.end,Color("48565c"),2,true)
    else:
        # Fractured mounting lips expose the authored damaged wall, never a rectangular black patch.
        for x in [742.0,894.0,1122.0]:
            draw_texture_rect_region(Structure.ATLAS,Rect2(x-13,146,35,33),Rect2(1392,298,112,121),Color(0.39,0.43,0.46))
            draw_polyline(PackedVector2Array([Vector2(x,163),Vector2(x+5,183),Vector2(x-4,194)]),Color("484947"),1.6,true)
    draw_string(ThemeDB.fallback_font,Vector2(-395,284),"02  /  PROTOTYPE RESEARCH",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("677f89") if memory else Color("53616a"))
    draw_string(ThemeDB.fallback_font,Vector2(1210,440),"TRANSFER / OBSERVATION",HORIZONTAL_ALIGNMENT_LEFT,-1,10,trim)
    draw_string(ThemeDB.fallback_font,Vector2(2410,353),"SERVICE / INSPECTION",HORIZONTAL_ALIGNMENT_LEFT,-1,10,trim)

func ruins() -> void:
    # Destruction is painted into the entire architectural bay; no giant repeated hole decals.
    var sites := [Vector3(-1810,584,110),Vector3(-1110,584,135),Vector3(518,601,164),Vector3(943,608,160),Vector3(1772,605,80),Vector3(2370,600,65),Vector3(3330,603,134)]
    for site: Vector3 in sites:
        if not visible_at(site.x-90,site.z+90): continue
        var clinical := site.x< -500
        var tint := Color(0.66,0.69,0.70) if clinical else Color(0.32,0.36,0.39)
        # Shallow rear-wall rubble never paints a bridge over a real floor opening.
        Structure.rubble(self,Rect2(site.x-site.z/2,site.y-26,site.z,30),tint)
    for x in [742.0,978.0,1104.0,2428.0,3370.0]:
        var y := ceiling_at(x)+3
        draw_polyline(PackedVector2Array([Vector2(x,y),Vector2(x-5,y+38),Vector2(x+12,y+67),Vector2(x+7,y+99)]),Color("141a1e"),2.0,true)
        draw_polyline(PackedVector2Array([Vector2(x+12,y),Vector2(x+19,y+52),Vector2(x+9,y+88)]),Color("232c30"),1.3,true)

func pane_shard(points: Array, alpha: float) -> void:
    var polygon := PackedVector2Array(points)
    draw_colored_polygon(polygon,Color(0.63,0.77,0.82,alpha))
    polygon.append(polygon[0])
    draw_polyline(polygon,Color(0.65,0.78,0.84,alpha*4),0.8,true)

func observation_glass(memory: bool) -> void:
    var frames := layout_geometry()
    for i in frames.size():
        var r: Rect2 = frames[i]
        if not visible_at(r.position.x,r.size.x): continue
        var x := r.position.x
        var y := r.position.y
        var w := r.size.x
        var h := r.size.y
        var clear := 0.55 if absf(world.player.position.x-r.get_center().x)<w/2 else 1.0
        if memory:
            draw_rect(r,Color(0.60,0.77,0.86,0.025))
            var start := x+42+float(i%3)*56
            quad([Vector2(start,y+5),Vector2(start+25,y+5),Vector2(x+w-24,y+h-8),Vector2(x+w-53,y+h-8)],Color(0.87,0.94,1,0.07*clear))
            draw_line(Vector2(start+6,y+7),Vector2(x+w-47,y+h-11),Color(0.9,0.96,1,0.12*clear),1.2,true)
        else:
            pane_shard([r.position,Vector2(x+w*0.61,y),Vector2(x+w*0.40,y+h*0.16),Vector2(x+w*0.28,y+h*0.39),Vector2(x+w*0.08,y+h*0.27),Vector2(x,y+h*0.56)],0.045*clear)
            pane_shard([r.end,Vector2(x+w*0.55,r.end.y),Vector2(x+w*0.67,y+h*0.82),Vector2(x+w*0.74,y+h*0.62),Vector2(x+w,y+h*0.45)],0.038*clear)
            for n in 3:
                var at := Vector2(x+34+n*34,y+14+n*13)
                draw_polyline(PackedVector2Array([at,at+Vector2(23,19),at+Vector2(9,35),at+Vector2(35,53)]),Color(0.66,0.79,0.84,0.14*clear),0.75,true)
        # Stable construction lines remain even where the pane is shattered.
        var frame := Color("3f4d55") if memory else Color("253039")
        draw_rect(Rect2(x,y,5,h),frame)
        draw_line(Vector2(x+1,y),Vector2(x+1,y+h),Color("7b8991") if memory else Color("4d5e69"),0.8,true)
        draw_rect(Rect2(x,y,w,6),frame)
        draw_rect(Rect2(x,r.end.y,w,9),frame.darkened(0.23))
        draw_line(Vector2(x,r.end.y+1),Vector2(x+w,r.end.y+1),Color("9aa9b2") if memory else Color("4d5c66"),1,true)
    # The exterior logistics trench lies in front of this fixed sill.
    var r: Rect2 = Layout.LAB_FRONTAGE
    draw_rect(Rect2(r.position.x,r.end.y+9,r.size.x,10),Color("18232b") if memory else Color("111920"))
