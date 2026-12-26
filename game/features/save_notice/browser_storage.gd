class_name BrowserStorage
extends RefCounted
## Whether the browser keeps `user://`. It writes to memory and copies that to IndexedDB later, so a
## write succeeds also when the storage is blocked or full.

## The engine tells a failed copy only on the console of the page, so this listens there.
const WATCH := """
if (!window.arpgStorageWatch) {
	window.arpgStorageWatch = true;
	const error = console.error;
	console.error = function (...args) {
		if (String(args[0]).startsWith('Failed to save IDB')) window.arpgStorageFailed = true;
		error.apply(this, args);
	};
}
"""


static func watch() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(WATCH, true)


static func has_failed() -> bool:
	if not OS.has_feature("web"):
		return false
	# Without IndexedDB, such as when it is blocked, the engine knows from the start.
	if not OS.is_userfs_persistent():
		return true
	return bool(JavaScriptBridge.eval("!!window.arpgStorageFailed", true))
