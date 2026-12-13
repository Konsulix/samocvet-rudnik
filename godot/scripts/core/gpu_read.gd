## (13.12) A texture read back from the GPU without waiting for it. `get_image()` stops the game until the GPU has
## drawn the frame and copied it over (a stall: on the iPhone the cards that read their silhouette masks ten times a
## second hitched with it); here the GPU hands the bytes over a frame or two later and `done(img)` gets them. Falls back
## to `get_image()` where it can't (no RenderingDevice, a format it doesn't know) — then `done` is called at once.
class_name GpuRead

static func image_async(tex: Texture2D, done: Callable) -> void:
	var rd := RenderingServer.get_rendering_device()
	var rid := RenderingServer.texture_get_rd_texture(tex.get_rid()) if rd else RID()
	if rd == null or not rid.is_valid():
		done.call(tex.get_image())
		return
	var fmt := rd.texture_get_format(rid)
	var w := int(fmt.width)
	var h := int(fmt.height)
	var f := fmt.format
	if f != RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM and f != RenderingDevice.DATA_FORMAT_R8G8B8A8_SRGB:
		done.call(tex.get_image())
		return
	var err := rd.texture_get_data_async(rid, 0, func(data: PackedByteArray) -> void:
		if data.size() != w * h * 4: return
		done.call(Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data)))
	if err != OK: done.call(tex.get_image())

## the same, awaited: `var img := await GpuRead.image(vp.get_texture())` — what was on the texture when it was asked
## for (the GPU copies it then), handed over a frame or two later, the game going on meanwhile
static func image(tex: Texture2D) -> Image:
	var box: Array = [null, false]
	image_async(tex, func(img: Image) -> void:
		box[0] = img
		box[1] = true)
	var tree := Engine.get_main_loop() as SceneTree
	while not bool(box[1]):
		await tree.process_frame
	return box[0] as Image
