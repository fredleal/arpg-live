class_name SituationField
extends TextEdit
## Where a situation is shown to copy and pasted to open. In a browser, a text area of the page
## lies over it: only that one can copy and paste by hand, also on a phone.

## Where this control is on the screen, as its anchors in `developer_panel.tscn` say.
const AREA_STYLE := (
	"position:fixed;left:4%;top:4%;width:92%;height:56%;" + "z-index:10;font:12px monospace"
)

var _area: JavaScriptObject


func _ready() -> void:
	visibility_changed.connect(_follow_visibility)


## Shows `value`, all of it selected.
func present(value: String) -> void:
	text = value
	select_all()
	if _area:
		_area.value = value
		_area.focus()
		_area.select()


## The text now, typed or pasted.
func content() -> String:
	return str(_area.value) if _area else text


# Leaving the scene frees this control without hiding it, and the page would keep the area.
func _exit_tree() -> void:
	_remove_area()


func _follow_visibility() -> void:
	if not OS.has_feature("web"):
		return
	if is_visible_in_tree() and _area == null:
		var document := JavaScriptBridge.get_interface("document")
		_area = document.createElement("textarea")
		_area.style.cssText = AREA_STYLE
		document.body.appendChild(_area)
	elif not is_visible_in_tree():
		_remove_area()


func _remove_area() -> void:
	if _area:
		_area.remove()
		_area = null
