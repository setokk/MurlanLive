class_name ProfileIconUtils
extends RefCounted

static func load_image(id: int) -> Texture2D:
	var base_path: String = GameConstants.ICONS_DIRECTORY + str(id)

	for extension in [".png", ".webp", ".jpg", ".jpeg", ".svg"]:
		var path: String = base_path + extension
		if ResourceLoader.exists(path):
			return load(path) as Texture2D

	return null

static func is_image_file(file_name: String) -> bool:
	return file_name.ends_with(".png") or \
	file_name.ends_with(".webp") or \
	file_name.ends_with(".jpg") or \
	file_name.ends_with(".jpeg") or \
	 file_name.ends_with(".svg")
	
