extends SceneTree

func _initialize() -> void:
	for p in ["res://assets/vfx/slash_rgb_sheet_final.png", "res://assets/vfx/virus_sheet_final.png"]:
		var t: Texture2D = load(p)
		var img := t.get_image()
		img.convert(Image.FORMAT_RGBA8)
		var d := img.get_data()
		var w := img.get_width()
		var h := img.get_height()
		var opaque := 0
		var sum := Vector3.ZERO
		var n := 0
		for y in h:
			for x in w:
				var i := (y * w + x) * 4
				if d[i + 3] > 128:
					opaque += 1
					sum += Vector3(d[i], d[i + 1], d[i + 2])
					n += 1
		print(p, " size=", img.get_size(), " opaque=", opaque, " mean=", (sum / maxf(1, n)).round())
	quit()
