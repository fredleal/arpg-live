class_name LicenseTexts
## The notices of the software in a build, as the engine gives them. They stay in English.


## Godot's license, then each part it contains with who holds it, then the text of each license.
static func all() -> PackedStringArray:
	var texts := PackedStringArray([_entry("Godot Engine", Engine.get_license_text())])
	for component: Dictionary in Engine.get_copyright_info():
		texts.append(_component(component))
	var licenses := Engine.get_license_info()
	for license: String in licenses:
		texts.append(_entry(license, str(licenses[license])))
	return texts


static func _component(component: Dictionary) -> String:
	var lines := PackedStringArray()
	for part: Dictionary in component["parts"]:
		for holder: String in part["copyright"]:
			lines.append("© " + holder)
		lines.append("License: " + str(part["license"]))
	return _entry(str(component["name"]), "\n".join(lines))


static func _entry(title: String, text: String) -> String:
	return "%s\n\n%s" % [title, text.strip_edges()]
