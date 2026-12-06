extends Translation
## Runtime English translation for the Chinese source text.
##
## The game is authored in Chinese, and every string in code and content stays Chinese.
## Godot passes each displayed string through TranslationServer. When the locale is "en",
## this class turns it into English with three passes:
##   1. an exact match against content/i18n/en.json;
##   2. a match against the format templates (strings that contain %s / %d), with any
##      Chinese captured in a placeholder translated recursively;
##   3. a fallback that replaces each Chinese run with the longest known phrases.
## Game logic and tests never see the translated text, because Godot only translates
## at display time.

const TABLE_PATH := "res://content/i18n/en.json"
const PUNCTUATION := {"。":". ","，":", ","：":": ","；":"; ","！":"! ","？":"? ","、":", ","（":" (","）":") ","“":"\"","”":"\"","《":"\"","》":"\"","｜":" | ","　":" "}

var exact: Dictionary = {}
var formats: Array = []
var by_first: Dictionary = {}
var cache: Dictionary = {}
var missing: Dictionary = {}
var han := RegEx.create_from_string("[\\x{4e00}-\\x{9fff}]")
var cjk_run := RegEx.create_from_string("[\\x{3000}-\\x{303f}\\x{4e00}-\\x{9fff}\\x{ff00}-\\x{ffef}\\x{201c}\\x{201d}]+")

static func requested_locale() -> String:
	for arg in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg.begins_with("--lang="):
			return arg.substr(7)
	return ""

## Installs English when the game is started with `--lang=en` (after `--` for user args).
static func apply(tree: SceneTree) -> void:
	if requested_locale() != "en":
		return
	var translation = load("res://src/core/english_translation.gd").new()
	if not translation.load_table():
		return
	TranslationServer.add_translation(translation)
	TranslationServer.set_locale("en")
	DisplayServer.window_set_title(translation.translate_text(str(ProjectSettings.get_setting("application/config/name"))))
	tree.set_meta("english_translation", translation)

func load_table() -> bool:
	locale = "en"
	var data = JSON.parse_string(FileAccess.get_file_as_string(TABLE_PATH))
	if typeof(data) != TYPE_DICTIONARY:
		push_error("English translation table is missing or invalid: " + TABLE_PATH)
		return false
	for key in data:
		var source: String = key
		var target: String = data[key]
		if source.contains("%"):
			formats.append(_compile_format(source, target))
		else:
			exact[source] = target
			var first := source.substr(0, 1)
			if not by_first.has(first):
				by_first[first] = []
			by_first[first].append(source)
	for first in by_first:
		by_first[first].sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	formats.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.source.length() > b.source.length())
	return true

func _get_message(src_message: StringName, _context: StringName) -> StringName:
	var text := String(src_message)
	if han.search(text) == null:
		return StringName("")
	return StringName(translate_text(text))

func translate_text(text: String) -> String:
	if cache.has(text):
		return cache[text]
	# Panels often join several authored strings with "\n" (for example a dialogue body
	# plus an option hint). Match the longest span of whole lines first, then fall back.
	var lines := text.split("\n")
	var out: PackedStringArray = []
	var i := 0
	while i < lines.size():
		var done := false
		for j in range(lines.size(), i + 1, -1):
			var span := "\n".join(lines.slice(i, j))
			if han.search(span) == null:
				continue
			var whole := _translate_whole(span)
			if not whole.is_empty():
				out.append(whole)
				i = j
				done = true
				break
		if not done:
			out.append(_translate_line(lines[i]))
			i += 1
	var result := "\n".join(out)
	cache[text] = result
	return result

func _translate_line(line: String) -> String:
	if han.search(line) == null:
		return line
	var whole := _translate_whole(line)
	return whole if not whole.is_empty() else _translate_runs(line)

## Exact or format match for the whole text; "" when neither matches.
func _translate_whole(line: String) -> String:
	var trimmed := line.strip_edges()
	if exact.has(trimmed):
		return line.replace(trimmed, exact[trimmed])
	for f in formats:
		var m: RegExMatch = f.regex.search(trimmed)
		if m != null:
			var values: Array = []
			for i in f.kinds.size():
				var raw := m.get_string(i + 1)
				values.append(int(raw) if f.kinds[i] == "d" else translate_text(raw))
			return line.replace(trimmed, f.target % values)
	return ""

func _translate_runs(line: String) -> String:
	var result := ""
	var cursor := 0
	for m in cjk_run.search_all(line):
		result += line.substr(cursor, m.get_start() - cursor)
		result += _translate_run(m.get_string())
		cursor = m.get_end()
	result += line.substr(cursor)
	return result

func _translate_run(run: String) -> String:
	if exact.has(run):
		return exact[run]
	var pieces: PackedStringArray = []
	var i := 0
	while i < run.length():
		var ch := run.substr(i, 1)
		var matched := ""
		for candidate in by_first.get(ch, []):
			if run.substr(i, candidate.length()) == candidate:
				matched = candidate
				break
		if not matched.is_empty():
			pieces.append(exact[matched])
			i += matched.length()
		elif PUNCTUATION.has(ch):
			pieces.append(PUNCTUATION[ch])
			i += 1
		else:
			if han.search(ch) != null:
				missing[run] = true
			pieces.append(ch)
			i += 1
	var joined := ""
	for piece in pieces:
		if not joined.is_empty() and not joined.ends_with(" ") and not piece.begins_with(" ") and piece.substr(0, 1) not in [".", ",", ":", ";", "!", "?", ")"]:
			joined += " "
		joined += piece
	return joined

func _compile_format(source: String, target: String) -> Dictionary:
	var pattern := "^"
	var kinds: Array = []
	var i := 0
	while i < source.length():
		var ch := source.substr(i, 1)
		if ch == "%" and i + 1 < source.length():
			var spec := RegEx.create_from_string("^%(0?\\d*)([sd%])").search(source.substr(i))
			if spec != null:
				var kind := spec.get_string(2)
				if kind == "%":
					pattern += "%"
				elif kind == "d":
					pattern += "(-?\\d+)"
					kinds.append("d")
				else:
					pattern += "(.*?)"
					kinds.append("s")
				i += spec.get_string().length()
				continue
		pattern += _escape(ch)
		i += 1
	pattern += "$"
	return {"source": source, "target": target, "kinds": kinds, "regex": RegEx.create_from_string(pattern)}

func _escape(ch: String) -> String:
	return "\\" + ch if ch in [".", "^", "$", "*", "+", "?", "(", ")", "[", "]", "{", "}", "|", "\\", "/"] else ch
