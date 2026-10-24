extends RefCounted
## Rear-wall decoration only. Shared anchors never affect the pressure machinery or traversal.

static func draw(c: Node2D, memory: bool) -> void:
    if c.visible_at(3660,440): west_service(c,memory)
    if c.visible_at(4090,340): bridge_well(c,memory)
    if c.visible_at(4440,450): east_service(c,memory)
    if c.visible_at(4928,272): exit_services(c,memory)

static func recess(c: Node2D, rect: Rect2, memory: bool) -> void:
    var frame := Color("8a969d") if memory else Color("303c45")
    var edge := Color("d0d8dc") if memory else Color("56656e")
    c.paint_surface(rect,memory,Color("677680") if memory else Color("1d2932"))
    c.draw_rect(rect,Color(0.015,0.025,0.035,0.18 if memory else 0.27))
    c.paint_surface(Rect2(rect.position.x-5,rect.position.y-5,rect.size.x+10,5),memory,frame)
    c.paint_surface(Rect2(rect.position.x-5,rect.position.y,5,rect.size.y+5),memory,frame)
    c.paint_surface(Rect2(rect.end.x,rect.position.y,5,rect.size.y+5),memory,frame.darkened(0.24))
    c.draw_line(rect.position,Vector2(rect.position.x,rect.end.y),edge,1.0,true)
    c.draw_line(Vector2(rect.position.x,rect.end.y+2),rect.end+Vector2(5,2),frame.darkened(0.32),3.0,true)
    for x in [rect.position.x-3,rect.end.x+2]:
        for y in [rect.position.y+8,rect.end.y-7]:
            c.draw_circle(Vector2(x,y),1.1,edge.darkened(0.16))

static func service_slot(c: Node2D, x: float, top: float, bottom: float, memory: bool) -> void:
    var steel := Color("8b999f") if memory else Color("38454e")
    var edge := Color("c8d2d7") if memory else Color("5d6c74")
    c.paint_surface(Rect2(x,top,22,bottom-top),memory,steel.darkened(0.42))
    c.draw_line(Vector2(x,top),Vector2(x,bottom),steel.darkened(0.35),3.0,true)
    for offset in [6,14]:
        c.draw_line(Vector2(x+offset,top+4),Vector2(x+offset,bottom-4),steel,3.0,true)
        c.draw_line(Vector2(x+offset-1,top+4),Vector2(x+offset-1,bottom-4),edge,0.8,true)
    for y in range(int(top)+20,int(bottom)-12,46):
        c.draw_rect(Rect2(x+2,y,17,4),steel.darkened(0.16))
        c.draw_circle(Vector2(x+4,y+2),0.8,edge)
        c.draw_circle(Vector2(x+16,y+2),0.8,edge)

static func west_service(c: Node2D, memory: bool) -> void:
    # The low door meets the existing rear floor, before the real west access ramp.
    recess(c,Rect2(3676,396,76,185),memory)
    c.detail_prop(4,Rect2(3681,426,66,153),memory,0.85)
    service_slot(c,3770,186,555,memory)
    recess(c,Rect2(3814,210,170,178),memory)
    c.detail_prop(2,Rect2(3833,224,132,156),memory,0.90)
    var steel := Color("9aa8ae") if memory else Color("485963")
    # Short flanged returns remain behind the wall equipment, not across the player's route.
    for x in [3856.0,3925.0]:
        c.draw_polyline(PackedVector2Array([Vector2(x,232),Vector2(x,199),Vector2(3970,199),Vector2(3970,305)]),steel.darkened(0.22),5.0,true)
        c.draw_line(Vector2(x-5,227),Vector2(x+5,227),steel,2.0,true)
    c.detail_prop(3,Rect2(4002,228,51,91),memory,0.90)
    c.draw_polyline(PackedVector2Array([Vector2(4027,228),Vector2(4027,195),Vector2(4070,195)]),steel.darkened(0.25),4.0,true)
    c.glow(Vector2(3826,217),Vector2(3973,217),Color("e1eaf0") if memory else Color(0.55,0.64,0.69,0.23),1.2)
    if not memory:
        c.detail_prop(5,Rect2(3830,105,140,117),false,0.85)
        c.draw_polyline(PackedVector2Array([Vector2(3805,401),Vector2(3812,435),Vector2(3806,460),Vector2(3820,484)]),Color("151f27"),1.8,true)

static func bridge_well(c: Node2D, memory: bool) -> void:
    # This deep service recess is behind the existing bridge; no painted deck closes its gap.
    var well := Rect2(4118,292,284,416)
    recess(c,well,memory)
    var shadow := Color("344954") if memory else Color("14222c")
    var steel := Color("80939e") if memory else Color("344652")
    var edge := Color("b7c6ce") if memory else Color("61717b")
    for x in [4138.0,4381.0]:
        c.paint_surface(Rect2(x,306,8,389),memory,steel.darkened(0.32))
        for y in range(322,687,52):
            c.draw_rect(Rect2(x-2,y,12,5),steel.darkened(0.08))
            c.draw_circle(Vector2(x+4,y+2),1.0,edge.darkened(0.15))
    for x in [4190.0,4314.0]:
        c.draw_line(Vector2(x+9,312),Vector2(x+9,681),shadow,22.0,true)
        c.paint_surface(Rect2(x,320,18,211),memory,steel)
        c.draw_line(Vector2(x+3,326),Vector2(x+3,525),edge,1.6,true)
        c.draw_line(Vector2(x+13,324),Vector2(x+13,529),steel.darkened(0.3),3.0,true)
        for y in [326.0,522.0]:
            c.draw_rect(Rect2(x-3,y,24,7),steel.darkened(0.16))
            c.draw_line(Vector2(x-2,y),Vector2(x+20,y),edge,1.0,true)
        c.draw_line(Vector2(x+9,534),Vector2(x+9,668),steel.lightened(0.11),8.0,true)
        c.draw_line(Vector2(x+7,537),Vector2(x+7,668),edge,1.0,true)
        c.draw_rect(Rect2(x-2,668,22,12),steel.darkened(0.10))
        c.draw_polyline(PackedVector2Array([Vector2(x+19,345),Vector2(x+29,345),Vector2(x+29,653)]),shadow,3.0,true)
    c.detail_prop(3,Rect2(4240,330,42,67),memory,0.67)
    c.glow(Vector2(4224,306),Vector2(4293,306),Color(0.72,0.83,0.88,0.65) if memory else Color(0.48,0.59,0.66,0.17),1.2)
    if not memory:
        for x in [4165.0,4344.0]:
            c.draw_polyline(PackedVector2Array([Vector2(x,303),Vector2(x+5,350),Vector2(x-4,389),Vector2(x+2,422)]),Color("111b23"),2.0,true)

static func east_service(c: Node2D, memory: bool) -> void:
    service_slot(c,4460,158,410,memory)
    var glass := Rect2(4504,193,202,133)
    recess(c,glass,memory)
    c.detail_prop(1,Rect2(4530,203,143,45),memory,0.68)
    c.detail_prop(0,Rect2(4515,250,180,73),memory,0.76)
    var frame := Color("94a4ac") if memory else Color("465963")
    c.draw_line(Vector2(4604,194),Vector2(4604,324),frame,3.0,true)
    if memory:
        c.draw_rect(glass,Color(0.59,0.76,0.82,0.045))
        c.quad([Vector2(4518,197),Vector2(4537,197),Vector2(4605,321),Vector2(4585,321)],Color(0.88,0.94,0.97,0.06))
    else:
        c.draw_polyline(PackedVector2Array([Vector2(4535,195),Vector2(4559,220),Vector2(4551,251),Vector2(4578,274)]),Color(0.56,0.67,0.71,0.32),1.0,true)
        c.quad([Vector2(4505,195),Vector2(4548,195),Vector2(4519,223),Vector2(4505,250)],Color(0.53,0.66,0.73,0.075))
    c.glow(Vector2(4520,183),Vector2(4694,183),Color("e3ebf0") if memory else Color(0.60,0.69,0.72,0.20),1.1)
    recess(c,Rect2(4742,225,103,167),memory)
    c.detail_prop(4,Rect2(4749,231,89,157),memory,0.79)
    # Upper wall services stop above the captive-pin platform and its interactive hardware.
    c.detail_prop(3,Rect2(4788,95,48,83),memory,0.87)
    c.draw_polyline(PackedVector2Array([Vector2(4480,146),Vector2(4771,146),Vector2(4771,117),Vector2(4788,117)]),frame.darkened(0.25),5.0,true)
    for x in [4525.0,4655.0]: c.draw_rect(Rect2(x,142,5,10),frame)
    if not memory: c.detail_prop(5,Rect2(4596,65,145,111),false,0.78)

static func exit_services(c: Node2D, memory: bool) -> void:
    # OUTSIDE is x=4970..5186, y=174..356. Its entire aperture remains untouched.
    service_slot(c,4939,171,408,memory)
    c.draw_line(Vector2(5194,164),Vector2(5194,417),Color("a6b2b8") if memory else Color("495c68"),5.0,true)
    var steel := Color("97a4aa") if memory else Color("40515b")
    c.detail_prop(3,Rect2(4968,74,49,67),memory,0.78)
    c.detail_prop(1,Rect2(5082,81,83,54),memory,0.63)
    c.draw_polyline(PackedVector2Array([Vector2(4961,158),Vector2(4961,144),Vector2(5184,144),Vector2(5184,158)]),steel.darkened(0.21),4.0,true)
    c.glow(Vector2(5040,151),Vector2(5134,151),Color(0.83,0.90,0.93,0.68) if memory else Color(0.51,0.61,0.67,0.14),1.0)
    c.paint_surface(Rect2(4970,384,211,34),memory,steel.darkened(0.24))
    for x in range(4981,5173,27):
        c.draw_line(Vector2(x,393),Vector2(x+13,393),steel.darkened(0.49),2.0,true)
        c.draw_line(Vector2(x,398),Vector2(x+13,398),steel.darkened(0.49),2.0,true)
    if not memory:
        c.draw_polyline(PackedVector2Array([Vector2(5034,58),Vector2(5041,79),Vector2(5037,107),Vector2(5049,126)]),Color("15212a"),1.5,true)
