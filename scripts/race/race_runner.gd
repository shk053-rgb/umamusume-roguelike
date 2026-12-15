class_name RaceRunner
extends RefCounted
## One runner in a race: who she is (from the race JSON) and where she is.

var id: String
var display_name: String
var short_name: String
var hair: Color
var fit: Color
var trim: Color
var num: int
var lane: float ## Lane, 0 = inside rail, 7 = far outside. Slides smoothly between whole lanes.
var target_lane: float ## The lane she is moving towards.
var pos: float = 0.0
var fin: float = -1.0 ## Race time when she crossed the line, -1 if not yet.
var filler: Dictionary = {} ## Speed plan for background runners (v0, v1, at).
var habit: Variant = {} ## Named rival habit(s) (see RaceHabits): {} if none, a dict, or a list.
var wobble: float = 0.0
var offset: float = 0.0
var v: float = 0.0 ## Speed this step (m/s).
var next_move: float = 0.0 ## Background runners: when to think about drifting a lane.


static func from_data(d: Dictionary) -> RaceRunner:
	var r := RaceRunner.new()
	r.id = d.id
	r.display_name = d.name
	r.short_name = d.get("short", d.name)
	r.hair = Color(d.hair)
	r.fit = Color(d.fit)
	r.trim = Color(d.trim)
	r.num = int(d.num)
	r.lane = float(d.lane)
	r.target_lane = r.lane
	r.pos = float(d.get("start", 0.0))
	r.habit = d.get("habit", {})
	if d.has("v0"):
		r.filler = {"v0": d.v0, "v1": d.v1, "at": d.at}
	return r
