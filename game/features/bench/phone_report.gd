class_name PhoneReport
## What the phone test (`?scene=phone_test`) says about the times of its frames, in microseconds:
## the verdict, the numbers and the text to copy.

## Keys of `texts.csv`.
const SMOOTH := "PHONE_SMOOTH"
const ALMOST := "PHONE_ALMOST"
const NOT_SMOOTH := "PHONE_NOT_SMOOTH"
## The least frames a second, and the most milliseconds of the slowest 5%.
const SMOOTH_FPS := 55
const SMOOTH_P95 := 20.0
const ALMOST_FPS := 40
const ALMOST_P95 := 34.0
## The copied text stays in English, so that results can be compared.
const ENGLISH: Dictionary[String, String] = {
	SMOOTH: "smooth", ALMOST: "almost smooth", NOT_SMOOTH: "not smooth"
}


## `fps`, and `p95` and `worst` in milliseconds.
static func numbers(frames: PackedFloat64Array) -> Dictionary:
	var worst := 0.0
	for frame in frames:
		worst = maxf(worst, frame)
	return {
		"fps": roundi(1_000_000.0 / Stats.average(frames)),
		"p95": Stats.percentile_95(frames) / 1000.0,
		"worst": worst / 1000.0,
	}


static func verdict(frames: PackedFloat64Array) -> String:
	var found := numbers(frames)
	if found["fps"] >= SMOOTH_FPS and found["p95"] <= SMOOTH_P95:
		return SMOOTH
	if found["fps"] >= ALMOST_FPS and found["p95"] <= ALMOST_P95:
		return ALMOST
	return NOT_SMOOTH


## It says nothing about the player: only the times, the screen, the graphics and the version.
static func text(
	frames: PackedFloat64Array, screen: Vector2i, graphics: String, version: String
) -> String:
	var found := numbers(frames)
	return (
		"\n"
		. join(
			[
				"Phone test: " + ENGLISH[verdict(frames)],
				"Frames per second: %d" % found["fps"],
				"Slowest 5%%: %.1f ms or more" % found["p95"],
				"Slowest frame: %.1f ms" % found["worst"],
				"Screen: %dx%d" % [screen.x, screen.y],
				"Graphics: " + graphics,
				"Version: " + version,
			]
		)
	)


## What the browser says about the graphics, or the engine outside of one.
static func graphics() -> String:
	if not OS.has_feature("web"):
		return RenderingServer.get_video_adapter_name()
	var script := (
		"(function(){try{var g=document.createElement('canvas').getContext('webgl2');"
		+ "var e=g.getExtension('WEBGL_debug_renderer_info');"
		+ "return String(g.getParameter(e?e.UNMASKED_RENDERER_WEBGL:g.RENDERER))}"
		+ "catch(x){return 'unknown'}})()"
	)
	return str(JavaScriptBridge.eval(script, true))
