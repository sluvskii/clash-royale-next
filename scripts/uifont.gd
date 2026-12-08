extends RefCounted
class_name UIFont

## Шрифты игры: Russo One (заголовки) и Rubik (текст).
## Кириллица и латиница лежат отдельными файлами (subset'ы), склеиваем через fallbacks.

static var _title: Font = null
static var _body: Font = null
static var _bold: Font = null

static func _chain(latin_path: String, cyr_path: String) -> Font:
	if not ResourceLoader.exists(latin_path) or not ResourceLoader.exists(cyr_path):
		return null
	var latin: FontFile = load(latin_path)
	var cyr: FontFile = load(cyr_path)
	var list: Array[Font] = [cyr]
	latin.fallbacks = list
	return latin

static func title() -> Font:
	if _title == null:
		_title = _chain("res://assets/fonts/RussoOne-Latin.woff2", "res://assets/fonts/RussoOne-Cyrillic.woff2")
	return _title

static func body() -> Font:
	if _body == null:
		_body = _chain("res://assets/fonts/Rubik-Latin.woff2", "res://assets/fonts/Rubik-Cyrillic.woff2")
	return _body

static func bold() -> Font:
	if _bold == null:
		_bold = _chain("res://assets/fonts/Rubik-Latin-Bold.woff2", "res://assets/fonts/Rubik-Cyrillic-Bold.woff2")
	return _bold
