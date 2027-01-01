extends CanvasLayer
# In-app updater para sa Gabriel's Office Quest.
# - Tinitignan ang latest GitHub Release (galing sa green build sa GitHub Actions).
# - Kung may bagong version: nagda-download ng APK at binubuksan ang Android installer
#   (sa tulong ng "ApkUpdater" Android plugin).
# - Sa PC: binubuksan lang ang release page sa browser.

signal state_changed(new_state: int)
signal update_found(info: Dictionary)
signal update_not_found(info: Dictionary)
signal check_failed(message: String)

const REPO := "rinceghrio-del/gabriel_office_quest"
const RELEASES_PAGE := "https://github.com/%s/releases/latest" % REPO
const API_URL := "https://api.github.com/repos/%s/releases/latest" % REPO
const APK_ASSET_NAME := "GabrielOfficeQuest.apk"
const APK_PATH := "user://updates/GabrielOfficeQuest.apk"
const APK_DIR := "user://updates"
const DEFAULT_VERSION := "1.0.0"
const PLUGIN_NAME := "ApkUpdater"
const CHECK_THROTTLE_MS := 30000

enum State { IDLE, CHECKING, NO_UPDATE, AVAILABLE, DOWNLOADING, READY, ERROR }

var state: int = State.IDLE
var current_version: String = DEFAULT_VERSION
var latest_info: Dictionary = {}
var error_message: String = ""

var _auto_mode := false
var _http_check: HTTPRequest = null
var _http_dl: HTTPRequest = null
var _dl_received := 0
var _dl_total := 0
var _last_check_msec := -1000000
var _settings_opened := false
var _resume_retry_queued := false
var _force_browser := false
var _spinner_t := 0.0

# UI
var _root: Control = null
var _panel: PanelContainer = null
var _title: Label = null
var _headline: Label = null
var _sub: Label = null
var _notes: Label = null
var _progress: ProgressBar = null
var _status: Label = null
var _hint: Label = null
var _action_btn: Button = null
var _close_btn: Button = null


func _ready() -> void:
	layer = 70
	current_version = current_version_string()
	_build_ui()
	set_process(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		if state == State.READY and _settings_opened and not _resume_retry_queued:
			_resume_retry_queued = true
			var timer := get_tree().create_timer(0.7)
			timer.timeout.connect(_retry_install_after_resume)


func _process(delta: float) -> void:
	if not _root.visible:
		return
	if state == State.CHECKING:
		_spinner_t += delta
		var dots := int(_spinner_t * 2.0) % 4
		_status.text = "Kinukuha ang latest release" + ".".repeat(dots)
	elif state == State.DOWNLOADING and _http_dl != null and is_instance_valid(_http_dl):
		var rec := _http_dl.get_downloaded_bytes()
		var tot := _http_dl.get_body_size()
		if tot > 0:
			_dl_total = tot
		if rec > 0:
			_dl_received = rec
		_update_progress_ui()


func _set_state(s: int) -> void:
	if state == s:
		return
	state = s
	state_changed.emit(s)


# ------------------------------------------------------------------ helpers
static func current_version_string() -> String:
	var v := str(ProjectSettings.get_setting("application/config/version", DEFAULT_VERSION)).strip_edges()
	if v == "":
		v = DEFAULT_VERSION
	return v


static func version_code(v: String) -> int:
	var s := v.strip_edges()
	if s.begins_with("v") or s.begins_with("V"):
		s = s.substr(1)
	if s == "":
		return 0
	var parts := s.split(".", false)
	if parts.size() == 0:
		return 0
	var last: String = parts[parts.size() - 1]
	var digits := ""
	for ch in last:
		if ch >= "0" and ch <= "9":
			digits += ch
		elif digits != "":
			break
	if digits == "":
		return 0
	return int(digits)


static func _extract_version_code(tag: String, notes: String) -> int:
	var re := RegEx.new()
	re.compile("version_code\\s*=\\s*(\\d+)")
	var m := re.search(notes)
	if m != null:
		return int(m.get_string(1))
	return version_code(tag)


static func _clean_notes(notes: String) -> String:
	var lines: Array = []
	for raw in notes.split("\n"):
		var line: String = raw.strip_edges()
		if line.begins_with("version_code="):
			continue
		lines.append(line)
	var text := "\n".join(lines).strip_edges()
	if text.length() > 700:
		text = text.substr(0, 700) + "..."
	return text


static func _fmt_mb(bytes: int) -> String:
	return "%.1f" % (float(bytes) / 1048576.0)


func has_update() -> bool:
	return state == State.AVAILABLE or state == State.DOWNLOADING or state == State.READY


func button_label() -> String:
	if state == State.READY:
		return "I-install ang Update"
	if state == State.AVAILABLE or state == State.DOWNLOADING:
		var ver := str(latest_info.get("version", ""))
		if ver != "":
			return "May Update! v%s" % ver
		return "May Update!"
	return "I-check ang Update"


func parse_release(body_text: String) -> Dictionary:
	var data = JSON.parse_string(body_text)
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = data
	var tag := str(d.get("tag_name", "")).strip_edges()
	if tag == "":
		return {}
	var notes := str(d.get("body", ""))
	var version := tag
	if version.begins_with("v") or version.begins_with("V"):
		version = version.substr(1)
	var apk_url := ""
	var apk_size := 0
	var apk_name := ""
	var assets = d.get("assets", [])
	if typeof(assets) == TYPE_ARRAY:
		for a in assets:
			if typeof(a) != TYPE_DICTIONARY:
				continue
			var ad: Dictionary = a
			var an := str(ad.get("name", ""))
			if an == APK_ASSET_NAME:
				apk_url = str(ad.get("browser_download_url", ""))
				apk_size = int(ad.get("size", 0))
				apk_name = an
				break
			if apk_url == "" and an.ends_with(".apk"):
				apk_url = str(ad.get("browser_download_url", ""))
				apk_size = int(ad.get("size", 0))
				apk_name = an
	return {
		"tag": tag,
		"version": version,
		"version_code": _extract_version_code(tag, notes),
		"name": str(d.get("name", tag)),
		"notes": notes,
		"html_url": str(d.get("html_url", RELEASES_PAGE)),
		"apk_url": apk_url,
		"apk_size": apk_size,
		"apk_name": apk_name,
		"published_at": str(d.get("published_at", "")),
	}


func is_newer(info: Dictionary) -> bool:
	var cur := version_code(current_version)
	var latest := int(info.get("version_code", 0))
	return latest > cur


func _android_plugin_ready() -> bool:
	return OS.has_feature("android") and Engine.has_singleton(PLUGIN_NAME)


# ------------------------------------------------------------------ check
func auto_check() -> void:
	if state != State.IDLE and state != State.NO_UPDATE and state != State.ERROR:
		return
	if Time.get_ticks_msec() - _last_check_msec < CHECK_THROTTLE_MS:
		return
	_start_check(true)


func manual_check() -> void:
	if state == State.CHECKING:
		_auto_mode = false
		_show_checking_dialog()
		return
	if state == State.DOWNLOADING:
		_show_ready_or_downloading_dialog()
		return
	if state == State.READY:
		_show_ready_ui()
		return
	if state == State.AVAILABLE and not latest_info.is_empty():
		_show_update_dialog()
		return
	_start_check(false)


func _start_check(auto_mode: bool) -> void:
	_auto_mode = auto_mode
	_last_check_msec = Time.get_ticks_msec()
	_set_state(State.CHECKING)
	if _http_check != null and is_instance_valid(_http_check):
		_http_check.queue_free()
	_http_check = HTTPRequest.new()
	_http_check.timeout = 20.0
	_http_check.max_redirects = 4
	add_child(_http_check)
	_http_check.request_completed.connect(_on_check_completed)
	var err := _http_check.request(API_URL, PackedStringArray([
		"Accept: application/vnd.github+json",
		"User-Agent: GabrielOfficeQuest",
		"X-GitHub-Api-Version: 2022-11-28",
	]))
	if err != OK:
		_http_check.queue_free()
		_http_check = null
		error_message = "Hindi masimulan ang update check (error %d)." % err
		check_failed.emit(error_message)
		if _auto_mode:
			_set_state(State.IDLE)
		else:
			_set_state(State.ERROR)
			_show_error_dialog(error_message)
		return
	if not _auto_mode:
		_show_checking_dialog()


func _on_check_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if _http_check != null and is_instance_valid(_http_check):
		_http_check.queue_free()
	_http_check = null
	if result != HTTPRequest.RESULT_SUCCESS:
		_handle_check_failure("Hindi ma-check ang update. Siguraduhing may internet at subukan muli.")
		return
	if code == 404:
		latest_info = {}
		_set_state(State.NO_UPDATE)
		update_not_found.emit({})
		if not _auto_mode:
			_show_no_update_dialog("Wala pang naka-publish na update sa GitHub.")
		return
	if code != 200:
		_handle_check_failure("Hindi ma-check ang update (HTTP %d). Subukan muli mamaya." % code)
		return
	var info := parse_release(body.get_string_from_utf8())
	if info.is_empty():
		_handle_check_failure("Hindi mabasa ang update info mula sa GitHub.")
		return
	latest_info = info
	if is_newer(info):
		_force_browser = false
		_set_state(State.AVAILABLE)
		_show_update_dialog()
		update_found.emit(info)
	else:
		_set_state(State.NO_UPDATE)
		update_not_found.emit(info)
		if not _auto_mode:
			_show_no_update_dialog("Pinakabago na ang app mo! (v%s)" % current_version)


func _handle_check_failure(msg: String) -> void:
	error_message = msg
	check_failed.emit(msg)
	if _auto_mode:
		_set_state(State.IDLE)
		return
	_set_state(State.ERROR)
	_show_error_dialog(msg)


# ------------------------------------------------------------------ download / install
func _start_download() -> void:
	if state != State.AVAILABLE:
		return
	var url := str(latest_info.get("apk_url", ""))
	if url == "":
		_set_dialog_error("Walang APK na naka-attach sa release na ito.")
		return
	var abs_dir := ProjectSettings.globalize_path(APK_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var abs_file := ProjectSettings.globalize_path(APK_PATH)
	if FileAccess.file_exists(APK_PATH):
		DirAccess.remove_absolute(abs_file)
	if _http_dl != null and is_instance_valid(_http_dl):
		_http_dl.queue_free()
	_http_dl = HTTPRequest.new()
	_http_dl.timeout = 600.0
	_http_dl.max_redirects = 8
	_http_dl.download_file = APK_PATH
	add_child(_http_dl)
	_http_dl.request_completed.connect(_on_download_completed)
	var err := _http_dl.request(url, PackedStringArray([
		"User-Agent: GabrielOfficeQuest",
		"Accept: application/octet-stream",
	]))
	if err != OK:
		_http_dl.queue_free()
		_http_dl = null
		_set_dialog_error("Hindi masimulan ang download (error %d)." % err)
		return
	_dl_received = 0
	_dl_total = int(latest_info.get("apk_size", 0))
	_set_state(State.DOWNLOADING)
	_open_dialog()
	_title.text = "NAGDA-DOWNLOAD NG UPDATE"
	_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_headline.text = "v%s  ->  bagong APK" % str(latest_info.get("version", ""))
	_sub.text = "Naka-install: v%s" % current_version
	_notes.visible = false
	_progress.visible = true
	_progress.value = 0.0
	_status.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	_status.text = "Nagda-download..."
	_hint.text = "Pwede mong itago ang window na ito habang nagda-download. Buksan ulit sa 'I-check ang Update'."
	_action_btn.text = "NAGDA-DOWNLOAD..."
	_action_btn.disabled = true
	_close_btn.text = "ITAGO"
	_close_btn.disabled = false


func _update_progress_ui() -> void:
	var pct := 0.0
	if _dl_total > 0:
		pct = clampf(float(_dl_received) / float(_dl_total) * 100.0, 0.0, 100.0)
	_progress.value = pct
	_status.text = "Nagda-download... %d%%  (%s / %s MB)" % [int(pct), _fmt_mb(_dl_received), _fmt_mb(_dl_total)]


func _on_download_completed(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if _http_dl != null and is_instance_valid(_http_dl):
		_http_dl.queue_free()
	_http_dl = null
	if state != State.DOWNLOADING:
		return
	var ok := result == HTTPRequest.RESULT_SUCCESS and (code == 200 or code == 206)
	var fsize := 0
	if FileAccess.file_exists(APK_PATH):
		var f := FileAccess.open(APK_PATH, FileAccess.READ)
		if f != null:
			fsize = f.get_length()
			f.close()
	if ok and fsize > 100000:
		var expected := int(latest_info.get("apk_size", 0))
		if expected > 0 and absi(fsize - expected) > 2048:
			_set_state(State.AVAILABLE)
			_show_download_error_dialog("Hindi kumpleto ang download (%s MB). Subukan muli." % _fmt_mb(fsize))
			return
		_set_state(State.READY)
		_show_ready_ui()
	else:
		_set_state(State.AVAILABLE)
		_show_download_error_dialog("Nabigo ang download (result %d, HTTP %d). Subukan muli." % [result, code])


func _show_ready_ui() -> void:
	_open_dialog()
	_force_browser = false
	_title.text = "UPDATE READY!"
	_title.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65))
	_headline.text = "Naka-download na ang v%s" % str(latest_info.get("version", ""))
	_sub.text = "Naka-install ngayon: v%s" % current_version
	_notes.visible = false
	_progress.visible = false
	if _android_plugin_ready():
		_status.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
		_status.text = "Pindutin ang I-INSTALL ANG UPDATE para buksan ang Android installer."
		_action_btn.text = "I-INSTALL ANG UPDATE"
		_action_btn.disabled = false
		_hint.text = "Kung may tanong ang Android tungkol sa 'Install unknown apps', pindutin ang Settings at payagan ang Gabriel's Office Quest.\nKung lumabas ang 'App not installed', i-uninstall muna ang lumang app (iba ang signing key) at i-install itong APK."
	else:
		_status.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
		_status.text = "Naka-download na ang APK, pero mas safe i-download muli mula sa release page."
		_action_btn.text = "BUKSAN ANG RELEASE PAGE"
		_action_btn.disabled = false
		_hint.text = "Buksan ang release page sa browser para sa manual na install."
		_force_browser = true
	_close_btn.text = "MAMAYA"
	_close_btn.disabled = false


func _install_downloaded() -> void:
	if not _android_plugin_ready():
		OS.shell_open(str(latest_info.get("html_url", RELEASES_PAGE)))
		return
	var plugin = Engine.get_singleton(PLUGIN_NAME)
	var abs_path := ProjectSettings.globalize_path(APK_PATH)
	var res := str(plugin.installApk(abs_path))
	if res == "started":
		_settings_opened = false
		_status.add_theme_color_override("font_color", Color(0.65, 1.0, 0.7))
		_status.text = "Binubuksan ang Android installer... Pindutin ang INSTALL."
	elif res == "permission":
		var allowed := bool(plugin.isInstallAllowed())
		if allowed:
			_status.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
			_status.text = "Naka-enable na ang permiso. Pindutin muli ang I-INSTALL ANG UPDATE."
		elif not _settings_opened:
			_settings_opened = true
			_status.add_theme_color_override("font_color", Color(1.0, 0.8, 0.4))
			_status.text = "Kailangan ng permiso: payagan ang 'Install unknown apps' para sa Gabriel's Office Quest. Bubukas ang Settings..."
			_hint.text = "Sa Settings: i-on ang 'Allow from this source' para sa Gabriel's Office Quest, tapos bumalik dito. Kusang magpapatuloy ang install."
			plugin.openInstallSettings()
		else:
			_status.add_theme_color_override("font_color", Color(1.0, 0.65, 0.5))
			_status.text = "Hindi pa naka-on ang 'Install unknown apps'. I-on sa Settings, tapos pindutin muli ang I-INSTALL ANG UPDATE."
	else:
		_status.add_theme_color_override("font_color", Color(1.0, 0.55, 0.5))
		_status.text = "Hindi ma-install (%s). Subukan ang release page sa browser." % res
		_action_btn.text = "BUKSAN ANG RELEASE PAGE"
		_force_browser = true


func _retry_install_after_resume() -> void:
	_resume_retry_queued = false
	if state != State.READY:
		return
	var allowed := true
	if _android_plugin_ready():
		var plugin = Engine.get_singleton(PLUGIN_NAME)
		allowed = bool(plugin.isInstallAllowed())
	_settings_opened = false
	if allowed:
		_install_downloaded()
	elif _root.visible:
		_status.add_theme_color_override("font_color", Color(1.0, 0.65, 0.5))
		_status.text = "Hindi pa naka-on ang 'Install unknown apps'. I-on sa Settings, tapos pindutin muli ang I-INSTALL ANG UPDATE."


# ------------------------------------------------------------------ dialog states
func _show_checking_dialog() -> void:
	_open_dialog()
	_title.text = "CHECK FOR UPDATES"
	_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_headline.text = "Naka-install: v%s" % current_version
	_sub.text = "Tinitignan ang latest release sa GitHub..."
	_notes.visible = false
	_progress.visible = false
	_spinner_t = 0.0
	_status.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	_status.text = "Kinukuha ang latest release..."
	_hint.text = ""
	_action_btn.text = "TINITIGNAN..."
	_action_btn.disabled = true
	_close_btn.text = "ITAGO"
	_close_btn.disabled = false


func _show_no_update_dialog(msg: String) -> void:
	_open_dialog()
	_title.text = "UPDATED NA!"
	_title.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65))
	_headline.text = msg
	_sub.text = "Naka-install: v%s" % current_version
	_notes.visible = false
	_progress.visible = false
	_status.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	_status.text = "Awtomatiko kang aabisuhan kapag may bagong green build sa GitHub."
	_hint.text = ""
	_action_btn.text = "SUBUKAN MULI"
	_action_btn.disabled = false
	_close_btn.text = "OK"
	_close_btn.disabled = false


func _show_error_dialog(msg: String) -> void:
	_open_dialog()
	_title.text = "UPDATE CHECK FAILED"
	_title.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5))
	_headline.text = "Hindi ma-check ang update."
	_sub.text = "Naka-install: v%s" % current_version
	_notes.visible = false
	_progress.visible = false
	_status.add_theme_color_override("font_color", Color(1.0, 0.7, 0.6))
	_status.text = msg
	_hint.text = "Siguraduhing may internet connection ang phone at subukan muli."
	_action_btn.text = "SUBUKAN MULI"
	_action_btn.disabled = false
	_close_btn.text = "ISARA"
	_close_btn.disabled = false


func _show_update_dialog() -> void:
	_open_dialog()
	_force_browser = false
	_title.text = "MAY BAGONG UPDATE!"
	_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_headline.text = "Bagong version: v%s   (naka-install: v%s)" % [str(latest_info.get("version", "")), current_version]
	_sub.text = "Galing sa latest green build ng GitHub Actions."
	var notes := _clean_notes(str(latest_info.get("notes", "")))
	_notes.text = notes
	_notes.visible = notes != ""
	_progress.visible = false
	var has_apk := str(latest_info.get("apk_url", "")) != ""
	if _android_plugin_ready() and has_apk:
		var mb := float(int(latest_info.get("apk_size", 0))) / 1048576.0
		_status.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
		if mb > 0.0:
			_status.text = "APK size: %.1f MB" % mb
		else:
			_status.text = ""
		_action_btn.text = "I-UPDATE NGAYON"
		_action_btn.disabled = false
		_hint.text = "I-download ang bagong APK, tapos lalabas ang Android installer. Pindutin ang INSTALL."
	else:
		_status.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
		_status.text = "Buksan ang release page sa browser para i-download ang APK."
		_action_btn.text = "BUKSAN SA BROWSER"
		_action_btn.disabled = false
		_hint.text = "Sa PC: i-download ang APK mula sa release page at ilipat sa phone."
	_close_btn.text = "MAMAYA"
	_close_btn.disabled = false


func _show_download_error_dialog(msg: String) -> void:
	_open_dialog()
	_title.text = "NABIGO ANG DOWNLOAD"
	_title.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5))
	_headline.text = "Hindi nakuha ang update."
	_sub.text = "Naka-install: v%s" % current_version
	_notes.visible = false
	_progress.visible = false
	_status.add_theme_color_override("font_color", Color(1.0, 0.7, 0.6))
	_status.text = msg
	_hint.text = ""
	_action_btn.text = "I-UPDATE NGAYON"
	_action_btn.disabled = false
	_close_btn.text = "MAMAYA"
	_close_btn.disabled = false


func _show_ready_or_downloading_dialog() -> void:
	if state == State.DOWNLOADING:
		_open_dialog()
		_title.text = "NAGDA-DOWNLOAD NG UPDATE"
		_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		_headline.text = "v%s  ->  bagong APK" % str(latest_info.get("version", ""))
		_sub.text = "Naka-install: v%s" % current_version
		_notes.visible = false
		_progress.visible = true
		_status.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
		_hint.text = "Pwede mong itago ang window na ito habang nagda-download. Buksan ulit sa 'I-check ang Update'."
		_action_btn.text = "NAGDA-DOWNLOAD..."
		_action_btn.disabled = true
		_close_btn.text = "ITAGO"
		_close_btn.disabled = false
		_update_progress_ui()
	else:
		_show_ready_ui()


func _set_dialog_error(msg: String) -> void:
	_set_state(State.AVAILABLE)
	_show_download_error_dialog(msg)


func _open_dialog() -> void:
	_root.visible = true


func close_dialog() -> void:
	_root.visible = false


func _on_action_pressed() -> void:
	match state:
		State.AVAILABLE:
			if _android_plugin_ready() and not _force_browser:
				_start_download()
			else:
				OS.shell_open(str(latest_info.get("html_url", RELEASES_PAGE)))
		State.READY:
			if _force_browser:
				OS.shell_open(str(latest_info.get("html_url", RELEASES_PAGE)))
			else:
				_install_downloaded()
		State.NO_UPDATE, State.ERROR, State.IDLE:
			_start_check(false)
		_:
			pass


# ------------------------------------------------------------------ UI
func _build_ui() -> void:
	_root = Control.new()
	_root.name = "UpdateRoot"
	_root.visible = false
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.09, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	_root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(760, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.13, 0.22, 0.98)
	sb.border_color = Color(0.3, 0.45, 0.75)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(26)
	_panel.add_theme_stylebox_override("panel", sb)
	center.add_child(_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_panel.add_child(vb)

	_title = _mk_label("UPDATE", 34, Color(1.0, 0.85, 0.3))
	vb.add_child(_title)
	_headline = _mk_label("", 26, Color.WHITE)
	vb.add_child(_headline)
	_sub = _mk_label("", 20, Color(0.72, 0.82, 0.95))
	vb.add_child(_sub)
	_notes = _mk_label("", 19, Color(0.86, 0.9, 0.96))
	_notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notes.custom_minimum_size = Vector2(700, 0)
	vb.add_child(_notes)

	_progress = ProgressBar.new()
	_progress.custom_minimum_size = Vector2(700, 28)
	_progress.show_percentage = true
	_progress.visible = false
	vb.add_child(_progress)

	_status = _mk_label("", 21, Color(0.85, 0.92, 1.0))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(700, 0)
	vb.add_child(_status)

	_hint = _mk_label("", 17, Color(0.65, 0.75, 0.88))
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size = Vector2(700, 0)
	vb.add_child(_hint)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	vb.add_child(row)
	_action_btn = Button.new()
	_action_btn.custom_minimum_size = Vector2(360, 64)
	_action_btn.add_theme_font_size_override("font_size", 24)
	_action_btn.add_theme_color_override("font_color", Color(0.12, 0.08, 0.02))
	var act_sb := StyleBoxFlat.new()
	act_sb.bg_color = Color(1.0, 0.82, 0.32)
	act_sb.set_corner_radius_all(10)
	_action_btn.add_theme_stylebox_override("normal", act_sb)
	var act_hover := act_sb.duplicate()
	act_hover.bg_color = Color(1.0, 0.9, 0.5)
	_action_btn.add_theme_stylebox_override("hover", act_hover)
	var act_pressed := act_sb.duplicate()
	act_pressed.bg_color = Color(0.9, 0.72, 0.25)
	_action_btn.add_theme_stylebox_override("pressed", act_pressed)
	var act_disabled := act_sb.duplicate()
	act_disabled.bg_color = Color(0.45, 0.47, 0.52)
	_action_btn.add_theme_stylebox_override("disabled", act_disabled)
	_action_btn.pressed.connect(_on_action_pressed)
	row.add_child(_action_btn)
	_close_btn = Button.new()
	_close_btn.text = "MAMAYA"
	_close_btn.custom_minimum_size = Vector2(220, 64)
	_close_btn.add_theme_font_size_override("font_size", 24)
	_close_btn.pressed.connect(close_dialog)
	row.add_child(_close_btn)


func _mk_label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
