class_name AboutPage
extends VBoxContainer
## The page "About" of the options: the version of the build, the links of the project and the
## licenses. It takes the height that the screen has left.

const REPOSITORY := "https://github.com/fredleal/arpg-live"
const REPORT := REPOSITORY + "/issues/new"
const WIDEST := 1000.0
const MARGIN := 24.0
## Half of a button of the menu, less the space between two.
const HALF := 238.0
const THIRD := 228.0

## Tests take the address instead of a browser.
var open := func(address: String) -> void: OS.shell_open(address)

var _links := GridContainer.new()
var _licenses := LicenseList.new()


func _init() -> void:
	name = "Page"
	add_theme_constant_override("separation", 8)
	_add_version()
	_links.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_links)
	_add_link("Repository", "REPOSITORY", REPOSITORY)
	_add_link("Report", "REPORT_PROBLEM", REPORT)
	add_child(_licenses)


## The whole screen: its title, the page and the way back.
static func fill(rows: MenuRows, back: Callable) -> void:
	rows.add_text("ABOUT", 56)
	rows.add_child(AboutPage.new())
	rows.add_button("Back", "BACK", back)


## The last row of the options: the way back, the way here and, with `erase`, the way to erase the
## progress. One row, so that the options stay as high as a short screen allows.
static func add_last_row(rows: MenuRows, back: Callable, about: Callable, erase: Callable) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rows.add_child(row)
	var buttons: Array[Button] = [MenuRows.add_to(row, "Back", "BACK", back)]
	if erase.is_valid():
		buttons.append(MenuRows.add_to(row, "EraseProgress", "ERASE_PROGRESS", erase))
	buttons.append(MenuRows.add_to(row, "About", "ABOUT", about))
	for button: Button in buttons:
		button.custom_minimum_size.x = HALF if buttons.size() == 2 else THIRD


func _ready() -> void:
	# Before the first layout: texts that wrap in a list without a width take far longer.
	_licenses.custom_minimum_size.x = _width(get_viewport().get_visible_rect().size)
	get_viewport().size_changed.connect(_arrange)
	_arrange.call_deferred()
	# The rows around the page learn their size late, such as after the links changed their columns.
	(get_parent() as Control).minimum_size_changed.connect(_arrange)


func _add_version() -> void:
	var label := Label.new()
	var release := str(ProjectSettings.get_setting("application/config/version"))
	label.text = tr("VERSION") % [release, BuildVersion.commit()]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 28)
	add_child(label)


func _add_link(button_name: String, text: String, address: String) -> void:
	MenuRows.add_to(_links, button_name, text, func() -> void: open.call(address))


static func _width(screen: Vector2) -> float:
	return minf(screen.x - 2.0 * MARGIN, WIDEST)


## The width that the links take in one line.
func _side_by_side() -> float:
	var width := float(_links.get_theme_constant("h_separation"))
	for link: Button in _links.get_children():
		width += link.get_combined_minimum_size().x
	return width


func _arrange() -> void:
	# Closed again before the deferred call.
	if not is_inside_tree():
		return
	var screen := get_viewport().get_visible_rect().size
	# Set once: the height of the rows lags behind a change of the columns.
	_links.columns = 2 if _side_by_side() <= screen.x else 1
	# The rows around the page, such as its title and the way back, keep their height.
	var rows := get_parent() as Control
	var others := rows.get_combined_minimum_size().y - _licenses.custom_minimum_size.y
	var height := maxf(screen.y - others - 2.0 * MARGIN, 0.0)
	_licenses.custom_minimum_size = Vector2(_width(screen), height)
