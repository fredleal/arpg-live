class_name ErrorCapture
extends Logger
## Hands every error and warning of the engine and of scripts to a `RunLog`. It works between
## `OS.add_logger` and `OS.remove_logger`.

const LEVELS: Dictionary[int, String] = {
	ERROR_TYPE_ERROR: "error",
	ERROR_TYPE_WARNING: "warning",
	ERROR_TYPE_SCRIPT: "script error",
	ERROR_TYPE_SHADER: "shader error",
}

var _history: RunLog


func _init(history: RunLog) -> void:
	_history = history


# The engine fixes the parameters, so they cannot be split.
# gdlint:ignore = function-arguments-number
func _log_error(
	_function: String,
	file: String,
	line: int,
	code: String,
	rationale: String,
	_editor_notify: bool,
	error_type: int,
	_script_backtraces: Array[ScriptBacktrace]
) -> void:
	var message := rationale if rationale else code
	# Only a script of the game: other files are of the engine.
	var source := " (%s:%d)" % [file, line] if file.begins_with("res://") else ""
	_history.add_error(LEVELS.get(error_type, "error"), message, source)
