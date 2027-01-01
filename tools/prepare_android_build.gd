extends SceneTree
# Prepares the Godot Android Gradle build template for the in-app updater.
#
# The stock build template comes from Godot's export templates (android_source.zip).
# CI extracts it to android/build and then runs this script to add:
#   * ApkUpdaterPlugin.java  (Godot v2 Android plugin -> "ApkUpdater" singleton)
#   * manifest permission REQUEST_INSTALL_PACKAGES and the v2 plugin meta-data
#     (Godot's own godot-lib already registers a FileProvider at
#      "${applicationId}.fileprovider" with <files-path path="/">, which covers
#      user://updates/, so no extra provider is needed)
#   * androidx.core dependency (FileProvider)
#   * optional NDK version override (to use the NDK already present in CI)
#
# Usage:
#   godot --headless --path . --script res://tools/prepare_android_build.gd -- android/build 25.2.9519653 1.12.0 "<template_id>"
#
# Args: <build_dir> [ndk_version] [androidx_core_version] [template_id]
#   template_id is written to <parent of build_dir>/.build_version and must match
#   Godot's "<path to android_source.zip> [<md5>]" identifier, e.g.
#   "/root/.local/share/godot/export_templates/4.3.stable/android_source.zip [0123abcd...]".
#   Leave empty to skip writing .build_version.

const OVERLAY_DIR := "res://android/overlay"
const DEFAULT_CORE_VERSION := "1.12.0"

const PERMISSION_LINE := "    <uses-permission android:name=\"android.permission.REQUEST_INSTALL_PACKAGES\" />\n"

const PLUGIN_META_BLOCK := """
        <meta-data
            android:name="org.godotengine.plugin.v2.ApkUpdater"
            android:value="com.godot.game.ApkUpdaterPlugin" />
"""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var build_arg: String = str(args[0]) if args.size() > 0 else "android/build"
	var ndk: String = str(args[1]) if args.size() > 1 else ""
	var core_version: String = str(args[2]) if args.size() > 2 else DEFAULT_CORE_VERSION
	var template_id: String = str(args[3]) if args.size() > 3 else ""
	var code := _run(build_arg, ndk, core_version, template_id)
	quit(code)


func _fail(msg: String) -> void:
	printerr("ERROR: " + msg)


func _read_text(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var text := f.get_as_text()
	f.close()
	return text


func _write_text(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	return true


func _run(build_arg: String, ndk: String, core_version: String, template_id: String) -> int:
	var build_dir := build_arg
	if not build_dir.begins_with("res://") and not build_dir.is_absolute_path():
		build_dir = ProjectSettings.globalize_path("res://").path_join(build_dir)
	for required in ["AndroidManifest.xml", "build.gradle", "config.gradle"]:
		if not FileAccess.file_exists(build_dir.path_join(required)):
			_fail("Missing %s in %s (is the Godot Android build template extracted?)" % [required, build_dir])
			return 1

	if template_id != "":
		var version_path := build_dir.get_base_dir().path_join(".build_version")
		if not _write_text(version_path, template_id + "\n"):
			_fail("Cannot write " + version_path)
			return 1
		print("Wrote " + version_path + ": " + template_id)

	if not _copy_overlay(build_dir):
		return 1
	if not _patch_manifest(build_dir):
		return 1
	if not _patch_build_gradle(build_dir, core_version):
		return 1
	if ndk != "":
		_patch_ndk_version(build_dir, ndk)
	print("Android build template ready: " + build_dir)
	return 0


func _copy_file(src: String, dst: String) -> bool:
	var abs_dst_dir := dst.get_base_dir()
	if DirAccess.make_dir_recursive_absolute(abs_dst_dir) != OK:
		_fail("Cannot create directory " + abs_dst_dir)
		return false
	if DirAccess.copy_absolute(src, dst) != OK:
		_fail("Cannot copy %s -> %s" % [src, dst])
		return false
	return true


func _copy_overlay(build_dir: String) -> bool:
	var overlay_abs := ProjectSettings.globalize_path(OVERLAY_DIR)
	var copied := 0
	var stack: Array = [""]
	while not stack.is_empty():
		var rel: String = stack.pop_back()
		var src_dir := overlay_abs if rel == "" else overlay_abs.path_join(rel)
		var d := DirAccess.open(src_dir)
		if d == null:
			_fail("Cannot open overlay directory " + src_dir)
			return false
		d.list_dir_begin()
		var name := d.get_next()
		while name != "":
			if name != "." and name != "..":
				var rel_path := name if rel == "" else rel.path_join(name)
				if d.current_is_dir():
					stack.append(rel_path)
				else:
					var src := overlay_abs.path_join(rel_path)
					var dst := build_dir.path_join(rel_path)
					if not _copy_file(src, dst):
						return false
					print("Copied " + rel_path)
					copied += 1
			name = d.get_next()
		d.list_dir_end()
	if copied == 0:
		_fail("No overlay files found in " + overlay_abs)
		return false
	return true


func _patch_manifest(build_dir: String) -> bool:
	var path := build_dir.path_join("AndroidManifest.xml")
	var text := _read_text(path)
	if text == "":
		_fail("Cannot read " + path)
		return false

	if not text.contains("REQUEST_INSTALL_PACKAGES"):
		var idx := text.find("    <application")
		if idx < 0:
			_fail("Cannot find <application> in " + path)
			return false
		text = text.substr(0, idx) + PERMISSION_LINE + "\n" + text.substr(idx)

	if not text.contains("ApkUpdaterPlugin"):
		var end := text.rfind("    </application>")
		if end < 0:
			_fail("Cannot find </application> in " + path)
			return false
		text = text.substr(0, end) + PLUGIN_META_BLOCK + text.substr(end)

	if not _write_text(path, text):
		_fail("Cannot write " + path)
		return false
	print("Patched " + path)
	return true


func _patch_build_gradle(build_dir: String, core_version: String) -> bool:
	var path := build_dir.path_join("build.gradle")
	var text := _read_text(path)
	if text == "":
		_fail("Cannot read " + path)
		return false
	if not text.contains("androidx.core:core:"):
		var marker := "dependencies {\n"
		var idx := text.find(marker)
		if idx < 0:
			_fail("Cannot find dependencies block in " + path)
			return false
		idx += marker.length()
		text = text.substr(0, idx) + "    implementation \"androidx.core:core:%s\"\n" % core_version + text.substr(idx)
		if not _write_text(path, text):
			_fail("Cannot write " + path)
			return false
		print("Added androidx.core dependency to " + path)
	else:
		print("androidx.core dependency already present in " + path)
	return true


func _patch_ndk_version(build_dir: String, ndk: String) -> void:
	var path := build_dir.path_join("config.gradle")
	var text := _read_text(path)
	if text == "":
		_fail("Cannot read " + path)
		return
	var re := RegEx.new()
	re.compile("ndkVersion\\s*:\\s*'[^']+'")
	if re.search(text) == null:
		print("WARNING: ndkVersion not found in " + path)
		return
	text = re.sub(text, "ndkVersion         : '%s'" % ndk)
	if _write_text(path, text):
		print("Set ndkVersion=%s in %s" % [ndk, path])
