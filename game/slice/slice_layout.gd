class_name SliceLayout
extends RefCounted
## Layout data for the vertical slice (design/levels/vertical-slice-outer-core.md,
## approved 2026-10-26). 1 EH = Elias's height = 120 px on the 1280x720
## texel-1 canvas. Rooms run left to right; R7 climbs three floors.
## Every number here is a layout decision; room scripts read them.

const EH := 120.0
## Room x ranges and their ground lines (canvas px).
const ROOMS := {
	&"r1": {"x0": 0.0, "x1": 1664.0, "ground": 600.0, "name": "Treatment ward"},
	&"r2": {"x0": 1664.0, "x1": 3968.0, "ground": 600.0, "name": "Research corridor"},
	&"r3": {"x0": 3968.0, "x1": 6400.0, "ground": 600.0, "name": "Prototype lab"},
	&"r4": {"x0": 6400.0, "x1": 9472.0, "ground": 600.0, "name": "Collapsed transfer"},
	&"r5": {"x0": 9472.0, "x1": 12032.0, "ground": 600.0, "name": "Staff quarters"},
	&"r6": {"x0": 12032.0, "x1": 15104.0, "ground": 600.0, "name": "Service passage"},
	&"r7": {"x0": 15104.0, "x1": 18176.0, "ground": 600.0, "name": "Hydraulics"},
	&"r8": {"x0": 18176.0, "x1": 19456.0, "ground": 0.0, "name": "Outer overlook"},
}
## Interior height of a standard room: wall bay (240) + upper band (200) - 8.
const ROOM_HEIGHT := 432.0
## Front-to-back offset on the same axis as FoundationFace._draw_road.
const DEPTH_OFFSET := Vector2(18, -26)
## Corridor clearance where the kit's collapse blocks fill it (2.5 EH).
const CORRIDOR_HEIGHT := 304.0
## Doorway height between rooms (1.5 EH, kit blast door ~1.6 EH).
const DOOR_HEIGHT := 200.0
const WALL := 40.0
## Below this, a falling body is lost.
const KILL_Y := 1260.0
## R7 floors (top surfaces).
const R7_FLOORS := [600.0, 300.0, 0.0]
## A switch whose destination only overlaps a floor at Elias's feet by up to
## this much lifts him onto it (switching while falling onto a Memory floor).
const SWITCH_STEP_UP := 0.25 * EH

## Jump metrics the layout relies on (checked by tests against Elias's
## manifest): single-jump gaps <= 1.5 EH, double-jump gaps <= 2.2 EH,
## gaps that must NOT be jumpable >= 3.2 EH (measured double jump is
## about 2.8 EH at run speed; the doc's 2.6 EH would be crossable).
const SINGLE_GAP_MAX := 1.5 * EH
const DOUBLE_GAP_MAX := 2.2 * EH
const UNJUMPABLE_GAP := 3.2 * EH


static func room(id: StringName) -> Dictionary:
	return ROOMS[id]


## Camera framing rect for a room: the full room width, from 600 px above
## its ground to 120 px below (one 720 px screen), unless overridden.
static func frame(id: StringName, top_override := INF, bottom_override := INF) -> Rect2:
	var r: Dictionary = ROOMS[id]
	var top: float = r.ground - 600.0 if top_override == INF else top_override
	var bottom: float = r.ground + 120.0 if bottom_override == INF else bottom_override
	return Rect2(r.x0, top, r.x1 - r.x0, bottom - top)
