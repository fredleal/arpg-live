class_name ControlKeys
## The key or gamepad button that a button of the screen shows, by the device in use.


## `keys` is a text of `texts.csv` or a letter. Touch shows none.
static func of(device: HintDevice.Kind, keys: String, pad: String) -> String:
	match device:
		HintDevice.Kind.KEYS:
			return TranslationServer.translate(keys)
		HintDevice.Kind.PAD:
			return pad
	return ""
