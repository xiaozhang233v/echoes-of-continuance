extends RefCounted
## Decorative skins follow the actual convex collision vertices; they never create terrain.
const ATLAS = preload("res://assets/environment/facility-v7/structure-v027.png")
const WALLS = preload("res://assets/environment/facility-v7/walls-v027.png")
const FOUNDATION = preload("res://assets/environment/facility-v7/foundation-v028.png")
const BEAM := Rect2(30,283,426,115)
const DECK := Rect2(528,306,480,71)
const SOFFIT := Rect2(1037,274,472,86)
const RUBBLE := Rect2(534,636,470,196)
const CONVEYOR := Rect2(1036,705,475,110)
const RAMP_UV := [Vector2(23,805),Vector2(394,666),Vector2(506,666),Vector2(506,831)]

static func polygon(c: Node2D, points: PackedVector2Array, source: Rect2, tint: Color) -> void:
    var along := (points[1]-points[0]).normalized()
    var across := Vector2(-along.y,along.x)
    var length := points[0].distance_to(points[1])
    var depth := 1.0
    for p in points: depth = maxf(depth,(p-points[0]).dot(across))
    var uvs := PackedVector2Array()
    for p in points:
        var rel := p-points[0]
        var uv := Vector2(clampf(rel.dot(along)/length,0,1),clampf(rel.dot(across)/depth,0,1))
        uvs.append((source.position+uv*source.size)/ATLAS.get_size())
    c.draw_polygon(points,PackedColorArray([tint]),uvs,ATLAS)

static func rubble(c: Node2D, rect: Rect2, tint: Color) -> void:
    c.draw_texture_rect_region(ATLAS,rect,RUBBLE,tint)

static func slab(c: Node2D, at: Vector2, points: PackedVector2Array, memory: bool, identity: StringName) -> void:
    var steel: bool = identity in [&"TR-02",&"H-01",&"R-02"]
    var tint := Color(0.91,0.95,0.98) if memory else Color(0.62,0.66,0.69)
    var a := points[0]
    var b := points[1]
    var direction := (b-a).normalized()
    var inside := Vector2(-direction.y,direction.x)
    c.draw_set_transform(at)
    # The support has volume and weight, rather than a striped triangular placeholder.
    if not memory and identity not in [&"CL-05",&"H-01"]:
        var ground := 430.0 if identity==&"S-03" else 610.0
        var bottom := ground-at.y
        var height := maxf(0,bottom-b.y-12)
        if height>4:
            rubble(c,Rect2(b.x-53,bottom-height,72,height+3),Color(0.43,0.46,0.48))
    c.draw_colored_polygon(points,Color("454b4d") if not memory else Color("67767c"))
    polygon(c,points,BEAM if identity==&"CL-05" else (DECK if steel else SOFFIT),tint)
    # A quiet continuous contact edge is exactly the collision edge, not a displaced sprite rim.
    c.draw_line(a+inside*0.7,b+inside*0.7,Color("bec5c5") if memory else Color("899599"),1.25,false)
    c.draw_line(a+inside*2.3,b+inside*2.3,Color(0.07,0.09,0.10,0.36),0.8,true)
    if not memory:
        if identity==&"CL-05":
            # The beam's buried foot is grounded in the same collapse as the overhead socket.
            rubble(c,Rect2(-27,610-at.y-19,119,25),Color(0.44,0.47,0.49))
        elif identity!=&"H-01":
            for i in 2:
                var p := b-direction*(9+i*12)+inside*9
                c.draw_polyline(PackedVector2Array([p,p+inside*7,p+inside*8-direction*7]),Color("393936"),1.3,true)
    c.draw_set_transform(Vector2.ZERO)

static func ramp(c: Node2D, rect: Rect2, points: PackedVector2Array, memory: bool) -> void:
    c.draw_set_transform(rect.position)
    var uvs := PackedVector2Array()
    for i in points.size(): uvs.append(RAMP_UV[i]/ATLAS.get_size())
    c.draw_colored_polygon(points,Color("404b50") if memory else Color("252e33"))
    c.draw_polygon(points,PackedColorArray([Color(0.90,0.95,0.98) if memory else Color(0.57,0.62,0.65)]),uvs,ATLAS)
    for i in points.size()-2:
        c.draw_line(points[i],points[i+1],Color("c2c7c7") if memory else Color("849498"),1.2,false)
    c.draw_set_transform(Vector2.ZERO)

static func deck(c: Node2D, rect: Rect2, memory: bool) -> void:
    var pitch := minf(240,rect.size.x)
    for x in range(int(rect.position.x),ceili(rect.end.x),ceili(pitch)):
        var whole := Rect2(x,rect.position.y,pitch,rect.size.y)
        var part := whole.intersection(rect)
        var source := Rect2(DECK.position+(part.position-whole.position)/whole.size*DECK.size,part.size/whole.size*DECK.size)
        c.draw_texture_rect_region(ATLAS,part,source,Color(0.88,0.92,0.95) if memory else Color(0.48,0.53,0.57))
    c.draw_line(rect.position,Vector2(rect.end.x,rect.position.y),Color("b8c2c4") if memory else Color("788990"),1,false)
    c.draw_line(Vector2(rect.position.x,rect.end.y-1),rect.end-Vector2(0,1),Color(0.025,0.04,0.05,0.65),1,false)

static func broken_lip(c: Node2D, x: float, y: float, right: bool) -> void:
    var side := 1.0 if right else -1.0
    c.draw_texture_rect_region(ATLAS,Rect2(x-(36 if right else 3),y+1,39,29),Rect2(1392,298,112,121),Color(0.47,0.50,0.52))
    for i in 2:
        var at := Vector2(x,y+10+i*6)
        c.draw_polyline(PackedVector2Array([at,at+Vector2(side*13,5),at+Vector2(side*23,14+i*3)]),Color("555248"),1.3,true)

static func cladding(c: Node2D, rect: Rect2, memory: bool, foundation: bool = false) -> void:
    var cell := WALLS.get_size()/Vector2(3,2)
    var source := Rect2(Vector2(2*cell.x+5,5+(cell.y if memory else 0)),cell-Vector2(10,10))
    var tint := Color(0.76,0.80,0.84) if memory else Color(0.35,0.39,0.42)
    if not foundation:
        c.draw_texture_rect_region(WALLS,rect,source,tint)
        return
    # Stable world-space columns share a paired atlas; no mirrored crack patterns.
    var pitch := Vector2(420,320)
    var origin := Vector2(-2460,rect.position.y)
    var variants := [0,2,1,0,1,2,2,0,1]
    var cell_size := FOUNDATION.get_size()/Vector2(3,2)
    tint = Color(1.05,1.10,1.14) if memory else Color(0.54,0.60,0.63)
    c.draw_rect(rect,Color("424b4f") if memory else Color("222b31"))
    for row in range(ceili(rect.size.y/pitch.y)):
        for col in range(floori((rect.position.x-origin.x)/pitch.x),ceili((rect.end.x-origin.x)/pitch.x)):
            var whole := Rect2(origin+Vector2(col,row)*pitch,pitch)
            var part := rect.intersection(whole)
            var variant: int = variants[posmod(col+row*2,variants.size())]
            source = Rect2(Vector2(variant,1 if memory else 0)*cell_size+Vector2(2,2),cell_size-Vector2(4,4))
            var uv := Rect2(source.position+(part.position-whole.position)/pitch*source.size,part.size/pitch*source.size)
            c.draw_texture_rect_region(FOUNDATION,part,uv,tint)
    # The concrete section below the walk line falls away into foreground shadow.
    c.draw_polygon(PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]),PackedColorArray([Color(0.015,0.02,0.025,0.03),Color(0.015,0.02,0.025,0.03),Color(0.015,0.02,0.025,0.37),Color(0.015,0.02,0.025,0.37)]))
