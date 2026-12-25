## The icon of the installed game: drawn by code, and the files in the repository are that drawing.
extends GdUnitTestSuite

const BACKGROUND := Color("1f2a44")


func test_the_corners_are_opaque_background() -> void:
	var image := AppIcon.draw(64)
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(63, 0), Vector2i(0, 63), Vector2i(63, 63)]:
		assert_str(image.get_pixelv(corner).to_html()).is_equal(BACKGROUND.to_html())


func test_the_block_stays_in_the_circle_that_android_may_cut_to() -> void:
	var image := AppIcon.draw(64)
	var farthest := 0.0
	for y: int in 64:
		for x: int in 64:
			if image.get_pixel(x, y).to_html() != BACKGROUND.to_html():
				farthest = maxf(farthest, Vector2(x + 0.5, y + 0.5).distance_to(Vector2(32, 32)))
	assert_float(farthest).is_between(1.0, 64 * 0.4)


func test_the_committed_files_are_what_the_code_draws() -> void:
	for size: int in AppIcon.SIZES:
		var saved := Image.new()
		saved.load_png_from_buffer(FileAccess.get_file_as_bytes(AppIcon.path(size)))
		assert_int(saved.get_width()).is_equal(size)
		assert_bool(saved.get_data() == AppIcon.draw(size).get_data()).is_true()
