extends Control
## Plays one small random event from Meta.events (index = Meta.event_index), then moves on to Meta.next_after_event.
## Look: background art, a dark card on the left, the character the event is about on the right.

var _box: VBoxContainer
var _who: String = "oguri"


func _ready() -> void:
	var ev: Dictionary = Meta.current_event()
	HubUI.backdrop(self, str(ev.get("bg", "trk")), 0.5)
	_who = _character(ev)
	HubUI.panel(self, _who, "neutral", Rect2(800, 90, 400, 540), 2.5)
	_box = HubUI.card(self, Vector2(70, 120), 640)
	if ev.is_empty():
		_done()
		return
	HubUI.tag(_box, "BETWEEN RACES")
	HubUI.heading(_box, ev["title"], 40)
	HubUI.label(_box, ev["text"], 21)
	for i in ev["options"].size():
		HubUI.button(_box, ev["options"][i]["text"], _choose.bind(ev, i), 52)


## Who to show: "who" in the event JSON, else the first trust_<name> an option changes, else Oguri.
func _character(ev: Dictionary) -> String:
	if ev.has("who"):
		return str(ev.who)
	for o: Dictionary in ev.get("options", []):
		for k: String in o.get("effects", {}).keys():
			if k.begins_with("trust_") and ArtLib.character(k.substr(6), "neutral") != null:
				return k.substr(6)
	return "oguri"


func _choose(ev: Dictionary, i: int) -> void:
	var result := Meta.choose(ev, i)
	for c in _box.get_children():
		c.queue_free()
	HubUI.tag(_box, "BETWEEN RACES")
	HubUI.heading(_box, ev["title"], 40)
	HubUI.label(_box, result, 22)
	HubUI.button(_box, "Continue", _done, 52)


func _done() -> void:
	GameState.go_to(Meta.next_after_event)
