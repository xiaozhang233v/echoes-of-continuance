extends RefCounted
## One authored layout and one sprite per prop for both eras. Only surface state changes.
const Structure = preload("res://opening/structural_art.gd")
const Fixtures = preload("res://opening/fixture_art.gd")
const Layout = preload("res://opening/facility_layout.gd")
const PROPS = preload("res://assets/environment/facility-v7/props-v027.png")
const POD_CENTRES := Layout.WARD_POD_CENTRES
const POD_OPEN := Rect2(35,110,448,342)
const POD_CLOSED := Rect2(547,289,439,163)
const POD_DAMAGED := Rect2(1025,122,505,344)
const BENCH := Rect2(36,646,471,267)
const CART := Rect2(642,542,252,376)
const CORRIDOR := Rect2(-1140,440,640,170)
const BENCH_WIDTH := 84.0
const ANCHOR_SEAT := Vector2(-2,3)
const WALK_Y := 610.0

static func quad(c: Node2D, points: Array, color: Color) -> void:
    c.draw_colored_polygon(PackedVector2Array(points),color)

static func shaded_quad(c: Node2D, points: Array, left: Color, right: Color) -> void:
    c.draw_polygon(PackedVector2Array(points),PackedColorArray([left,right,right,left]))

static func gradient_rect(c: Node2D, r: Rect2, left: Color, right: Color) -> void:
    shaded_quad(c,[r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)],left,right)

static func panel(c: Node2D, r: Rect2, face: Color, edge: Color, bevel := 2.0) -> void:
    var a := r.position
    var b := r.end
    quad(c,[a+Vector2(bevel,0),Vector2(b.x-bevel,a.y),Vector2(b.x,a.y+bevel),b-Vector2(0,bevel),b-Vector2(bevel,0),Vector2(a.x+bevel,b.y),Vector2(a.x,b.y-bevel),a+Vector2(0,bevel)],face)
    c.draw_line(a+Vector2(bevel,0),Vector2(b.x-bevel,a.y),edge,1)
    c.draw_line(Vector2(a.x+bevel,b.y-1),b-Vector2(bevel,1),face.darkened(0.2),1)

static func lab_mix(x: float) -> float:
    return smoothstep(CORRIDOR.position.x,CORRIDOR.end.x,x)

static func wall_color(x: float, memory: bool) -> Color:
    return (Color("eeeee5") if memory else Color("a7a499")).lerp(Color("667780") if memory else Color("1c1e1b"),lab_mix(x))

static func ceiling_y(x: float) -> float:
    # The low clinical rooms open into the existing double-height loading hall.
    return lerpf(440,152,smoothstep(420,850,x))

static func flicker(time: float, phase: float) -> float:
    var cycle := fposmod(time + phase,4.7)
    return 0.30 if cycle > 3.6 and cycle < 4.05 else (0.58 if cycle > 4.05 and cycle < 4.3 else 0.85)

static func architecture(c: Node2D, memory: bool) -> void:
    var trim := Color("b7c1b8") if memory else Color("767b70")
    # Interpolated vertex colors share every edge, including the removable-column corridor.
    for x in range(int(Layout.START_X),850,40):
        var width := minf(40,850-x)
        var left := wall_color(x,memory)
        var right := wall_color(x+width,memory)
        var high_left := ceiling_y(x)
        var high_right := ceiling_y(x+width)
        shaded_quad(c,[Vector2(x,0),Vector2(x+width,0),Vector2(x+width,high_right),Vector2(x,high_left)],left.darkened(0.32),right.darkened(0.32))
        shaded_quad(c,[Vector2(x,high_left),Vector2(x+width,high_right),Vector2(x+width,584),Vector2(x,584)],left,right)
        gradient_rect(c,Rect2(x,584,width,26),left.darkened(0.18),right.darkened(0.18))
        gradient_rect(c,Rect2(x,580,width,4),trim.lerp(left.darkened(0.3),lab_mix(x)),trim.lerp(right.darkened(0.3),lab_mix(x+width)))
        gradient_rect(c,Rect2(x,604,width,6),left.darkened(0.30),right.darkened(0.30))
        shaded_quad(c,[Vector2(x,high_left+6),Vector2(x+width,high_right+6),Vector2(x+width,high_right+10),Vector2(x,high_left+10)],left.lightened(0.13 if memory else 0.02),right.lightened(0.13 if memory else 0.02))
    # Broad quiet plaster panels, narrow satin-resin skirting; no metal plating or robot arms in ward.
    for x in range(-2350,-1140,210):
        panel(c,Rect2(x,468,174,109),wall_color(x,memory).darkened(0.025),trim)
        c.draw_rect(Rect2(x+8,476,46,31),Color("d0d8ce") if memory else Color("8e9587"))
        c.draw_rect(Rect2(x+10,478,42,27),Color("e1e7de") if memory else Color("bbc0af"))
        c.draw_line(Vector2(x+11,479),Vector2(x+49,479),Color("f5f7ee") if memory else Color("d5d8c8"),1)
        c.draw_rect(Rect2(x+112,507,5,17),Color("8d9e8b") if memory else Color("727d69"))
        c.draw_rect(Rect2(x+106,513,17,5),Color("8d9e8b") if memory else Color("727d69"))
        # Soft concealed linear lights, not a spotlight or a shiny reflecting floor.
        var lamp := Color("fffde8") if memory else Color("e8dfbd")
        c.draw_rect(Rect2(x+8,450,155,2),lamp)
        for band in 5:
            c.draw_rect(Rect2(x+8-band*2,452+band*4,155+band*4,4),Color(lamp,0.045-float(band)*0.007))
    # Human-scale doors and two simple wall seats give an unambiguous scale reference.
    for x in [-1198.0,-554.0]:
        panel(c,Rect2(x,522,45,63),wall_color(x,memory).darkened(0.20),trim,3)
        c.draw_rect(Rect2(x+4,526,37,59),wall_color(x,memory).darkened(0.09))
        c.draw_rect(Rect2(x+10,532,25,15),Color("afbab0") if memory else Color("303b30"))
        c.draw_rect(Rect2(x+35,557,4,2),trim)
    for x in [-1010.0,-735.0]:
        c.draw_rect(Rect2(x,559,45,4),trim.darkened(0.2))
        c.draw_rect(Rect2(x+2,563,3,22),trim.darkened(0.4))
        c.draw_rect(Rect2(x+40,563,3,22),trim.darkened(0.4))
        c.draw_rect(Rect2(x,543,45,13),wall_color(x,memory).darkened(0.14))
    for x in [-2330.0,-1120.0,-480.0]:
        c.draw_string(ThemeDB.fallback_font,Vector2(x,464),"TREATMENT / 01" if x < -1200 else ("CONNECTING HALL" if x < -500 else "PROTOTYPE / 02"),HORIZONTAL_ALIGNMENT_LEFT,-1,7,Color("6b796c") if memory else Color("727965"))
    # Research services begin only after the connecting corridor.
    var rail := Color("45585e") if memory else Color("24271f")
    panel(c,Rect2(-478,460,898,8),rail,rail.lightened(0.12),1)
    for x in [-456.0,-206.0,44.0,294.0]:
        c.draw_rect(Rect2(x,457,4,14),rail.lightened(0.13))
    if not memory:
        for x in [-455.0,-230.0,112.0,345.0,635.0]:
            broken_wall(c,x,ceiling_y(x),584)
            sand(c,Vector2(x-25,603),90)
    # A parts cabinet and instrument rack frame the workbench in the actual play view.
    for x in [-330.0,50.0,350.0]:
        var face := Color("82908e") if memory else Color("30332d")
        panel(c,Rect2(x,521,50,64),face,trim,3)
        panel(c,Rect2(x+5,526,40,27),Color("2c4448") if memory else Color("101813"),face,2)
        for cell in 3:
            c.draw_rect(Rect2(x+10+cell*11,533,7,14),Color("5e7c7e") if memory else Color("2d342a"))
            c.draw_rect(Rect2(x+11+cell*11,530,5,3),face.lightened(0.13))
        for row in 3:
            c.draw_rect(Rect2(x+5,558+row*8,40,6),face.darkened(0.1))
            c.draw_rect(Rect2(x+18,560+row*8,12,1),face.darkened(0.4))
        if not memory:
            c.draw_polyline(PackedVector2Array([Vector2(x+31,527),Vector2(x+22,538),Vector2(x+34,542),Vector2(x+25,552)]),Color("56604b"),1)
    # A single fixed instrument board replaces arbitrary machinery behind the bench.
    panel(c,Rect2(-162,482,144,50),Color("899998") if memory else Color("393d31"),trim,2)
    c.draw_rect(Rect2(-157,487,82,38),Color("263e42") if memory else Color("0e1713"))
    var ink := Color("8dc1b5") if memory else Color("3f4d37")
    c.draw_arc(Vector2(-118,505),11,0,TAU,12,ink,1)
    c.draw_line(Vector2(-149,505),Vector2(-137,505),ink,1)
    c.draw_line(Vector2(-100,505),Vector2(-84,505),ink,1)
    c.draw_line(Vector2(-118,490),Vector2(-118,497),ink,1)
    c.draw_line(Vector2(-118,513),Vector2(-118,521),ink,1)
    for row in 3:
        c.draw_rect(Rect2(-67,489+row*12,42,8),Color("526764") if memory else Color("242e22"))
        c.draw_rect(Rect2(-62,492+row*12,16+row*5,2),ink)
    c.draw_string(ThemeDB.fallback_font,Vector2(-161,477),"ANCHOR / PROTOTYPE 02",HORIZONTAL_ALIGNMENT_LEFT,-1,7,Color("becdc3") if memory else Color("71775e"))
    if not memory:
        c.draw_polyline(PackedVector2Array([Vector2(-137,488),Vector2(-128,500),Vector2(-131,511),Vector2(-111,520)]),Color("657058"),1)
        # Loose cables lie along the shallow rear floor; silhouettes stay clear of interaction prompts.
        for x in [-252.0,212.0,518.0]:
            c.draw_polyline(PackedVector2Array([Vector2(x,462),Vector2(x+4,480),Vector2(x-5,502),Vector2(x+6,517)]),Color("10150f"),2)
            c.draw_polyline(PackedVector2Array([Vector2(x-25,600),Vector2(x-9,597),Vector2(x+13,603),Vector2(x+36,600),Vector2(x+47,604)]),Color("151a13"),2)
        # Only local failing fixtures pulse, not the whole display.
        for x in [-380.0,245.0]:
            var strength := flicker(c.world.elapsed,x*0.001)
            var lamp := Color(0.65,0.48,0.23,strength)
            c.draw_rect(Rect2(x,ceiling_y(x)+8,26,2),lamp)
            quad(c,[Vector2(x,ceiling_y(x)+10),Vector2(x+26,ceiling_y(x)+10),Vector2(x+36,586),Vector2(x-10,586)],Color(0.5,0.37,0.18,strength*0.04))

static func broken_wall(c: Node2D, x: float, ceiling: float, base: float) -> void:
    # A few broad missing-plaster shapes expose masonry and a broken structural rib.
    var top := maxf(ceiling+22,base-150)
    var outline := [Vector2(x-7,top+12),Vector2(x+11,top+3),Vector2(x+24,top+7),Vector2(x+51,top),Vector2(x+46,top+29),Vector2(x+63,top+47),Vector2(x+51,base-18),Vector2(x+23,base),Vector2(x-5,base-7),Vector2(x+4,top+65),Vector2(x-14,top+50)]
    quad(c,outline,Color("424437"))
    quad(c,[Vector2(x-2,top+18),Vector2(x+14,top+11),Vector2(x+39,top+8),Vector2(x+36,top+35),Vector2(x+51,top+50),Vector2(x+41,base-21),Vector2(x+21,base-9),Vector2(x+5,base-12),Vector2(x+10,top+65),Vector2(x-7,top+48)],Color("0e1410"))
    for row in 4:
        var y := base-18-row*17
        c.draw_rect(Rect2(x+8+(row%2)*6,y,25,9),Color("2d352a"))
        c.draw_line(Vector2(x+8+(row%2)*6,y),Vector2(x+29+(row%2)*6,y),Color("4b4e3e"),1)
    c.draw_polyline(PackedVector2Array([Vector2(x+43,top+17),Vector2(x+41,top+62),Vector2(x+34,base-21)]),Color("4a4939"),2)
    c.draw_polyline(PackedVector2Array([Vector2(x+14,ceiling),Vector2(x+14,ceiling+26),Vector2(x+7,ceiling+51),Vector2(x+16,ceiling+68)]),Color("080d0b"),2)
    c.draw_polyline(PackedVector2Array([Vector2(x+26,ceiling),Vector2(x+29,ceiling+36),Vector2(x+20,ceiling+46)]),Color("555141"),1)
    quad(c,[Vector2(x-18,base),Vector2(x-9,base-11),Vector2(x+10,base-6),Vector2(x+17,base),Vector2(x+48,base)],Color("53513f"))
    quad(c,[Vector2(x+8,base-5),Vector2(x+20,base-17),Vector2(x+34,base-10),Vector2(x+30,base)],Color("68634a"))

static func sand(c: Node2D, at: Vector2, width: float) -> void:
    Structure.rubble(c,Rect2(at-Vector2(0,8),Vector2(width,9)),Color(0.43,0.45,0.45,0.65))

static func floor_art(c: Node2D, rect: Rect2, memory: bool) -> void:
    for x in range(int(rect.position.x),int(rect.end.x),40):
        var width := minf(40,rect.end.x-x)
        var start_color := Color("b5bdc0") if memory else Color("737e83")
        var end_color := Color("63717a") if memory else Color("232e35")
        var left := start_color.lerp(end_color,lab_mix(x))
        var right := start_color.lerp(end_color,lab_mix(x+width))
        gradient_rect(c,Rect2(x,610,width,rect.size.y),left.darkened(0.55),right.darkened(0.55))
        gradient_rect(c,Rect2(x,610,width,6),left,right)
        gradient_rect(c,Rect2(x,616,width,3),left.darkened(0.3),right.darkened(0.3))
    # The floor seam is one continuous world line; it does not restart at the room boundary.
    c.draw_line(Vector2(rect.position.x,610),Vector2(rect.end.x,610),Color("c1cbd0") if memory else Color("4d5b64"),1)
    if not memory:
        for x in range(maxi(-1100,int(rect.position.x)+30),int(rect.end.x)-100,146): sand(c,Vector2(x,615),70)

static func sprite(c: Node2D, source: Rect2, at: Vector2, width: float, memory: bool, clinical := false) -> void:
    var size := Vector2(width,width*source.size.y/source.size.x)
    var color := Color.WHITE if memory else (Color(0.82,0.84,0.85,1) if clinical else Color(0.34,0.38,0.41,1))
    Fixtures.contact_shadow(c,Rect2(at-Vector2(width/2,size.y),size),memory)
    c.draw_texture_rect_region(PROPS,Rect2(at-Vector2(width/2,size.y),size),source,color)

static func pod(c: Node2D, memory: bool) -> void:
    for index in POD_CENTRES.size():
        var x: float = POD_CENTRES[index]
        var source := POD_OPEN if index == 0 else POD_CLOSED
        if not memory and index in [1,3]: source = POD_DAMAGED
        # One shared ground anchor per treatment station; damage never offsets the base.
        sprite(c,source,Vector2(x,WALK_Y),110,memory,true)
        sprite(c,CART,Vector2(x+91,610),22,memory,true)
        c.draw_string(ThemeDB.fallback_font,Vector2(x-34,536),"%02d" % (index+1),HORIZONTAL_ALIGNMENT_LEFT,-1,7,Color("abb7bc") if memory else Color("89979e"))

static func bench_rect(_memory: bool) -> Rect2:
    return Rect2(-BENCH_WIDTH/2,30-BENCH_WIDTH*BENCH.size.y/BENCH.size.x,BENCH_WIDTH,BENCH_WIDTH*BENCH.size.y/BENCH.size.x)

static func bench(c: Node2D, memory: bool, available: bool) -> void:
    # Keep the original 84 px desk footprint and tabletop y=3 in both eras.
    var tint := Color(0.94,0.95,0.94) if memory else Color(0.50,0.54,0.56)
    Fixtures.contact_shadow(c,bench_rect(memory),memory)
    c.draw_texture_rect_region(Fixtures.ATLAS,bench_rect(memory),Fixtures.ATLAS_SOURCES[8],tint)
    if memory or available:
        var r: Rect2 = Fixtures.sprite(c,6,Rect2(ANCHOR_SEAT-Vector2(14,26),Vector2(28,26)),memory)
        var core := Fixtures.point(r,0.505,0.447)
        c.draw_circle(core,5.0,Color("142329"))
        if available:
            c.draw_arc(core,4.4,0,TAU,24,Color("8bc3c6"),1.2,true)
            c.draw_circle(core,2.0,Color("a5cacc"))
    else:
        c.draw_line(ANCHOR_SEAT-Vector2(7,0),ANCHOR_SEAT+Vector2(7,0),Color("677271"),1.0,true)

static func record_terminal(c: Node2D, memory: bool, read: bool) -> void:
    var face := Color("c9d0c3") if memory else Color("939e87")
    panel(c,Rect2(-8,-4,16,34),face,face.lightened(0.15))
    panel(c,Rect2(-18,-29,36,25),face,face.lightened(0.2))
    c.draw_rect(Rect2(-14,-25,28,17),Color("435f53") if memory else Color("172c20"))
    for row in 3: c.draw_rect(Rect2(-11,-22+row*4,18-row*4,1),Color("c7dfc2") if memory else Color("7f9970"))
    if read: c.draw_rect(Rect2(12,-10,2,2),Color("859870"))
    c.draw_string(ThemeDB.fallback_font,Vector2(-20,-35),"RECORD",HORIZONTAL_ALIGNMENT_LEFT,-1,7,Color("667b61") if memory else Color("8c9978"))

static func corridor_columns(c: Node2D, memory: bool) -> void:
    c.draw_set_transform(-c.position)
    for x in [-1140.0,-500.0]:
        var alpha: float = c.foreground_alpha(c.to_local(Vector2(x,560)))
        var face := Color("66766c") if memory else Color("151d17")
        face.a = alpha
        c.draw_rect(Rect2(x-7,438,14,188),face)
        c.draw_rect(Rect2(x-11,438,22,6),face)
        c.draw_rect(Rect2(x-10,616,20,10),face)
    c.draw_set_transform(Vector2.ZERO)

static func downstream_ruins(c: Node2D, memory: bool) -> void:
    if memory: return
    for x in [1190.0,1530.0,2080.0,2720.0,3210.0,3540.0,4490.0,4760.0]:
        # Keep dark damage in the rear wall and away from actual interactive controls.
        var base := 590.0 if x < 3800 else 405.0
        broken_wall(c,x,180,base)
        sand(c,Vector2(x-40,base+9),106)
    for x in [1430.0,2240.0,2900.0,3470.0,4660.0]:
        c.draw_polyline(PackedVector2Array([Vector2(x,166),Vector2(x+7,213),Vector2(x-2,259),Vector2(x+13,294)]),Color("10140f"),3)
        var strength := flicker(c.world.elapsed,x*0.002)
        c.draw_rect(Rect2(x+17,187,18,2),Color(0.44,0.39,0.23,strength if c.world.progress.local_power_restored else strength*0.25))
