package com.godot.game;

import android.app.Activity;
import android.content.ClipData;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;
import android.util.Log;

import androidx.core.content.FileProvider;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

import java.io.File;

/**
 * In-app APK updater plugin (Godot 4 v2 Android plugin).
 *
 * Exposed to GDScript as the "ApkUpdater" singleton:
 *   Engine.get_singleton("ApkUpdater").isInstallAllowed()  -> bool
 *   Engine.get_singleton("ApkUpdater").openInstallSettings() -> void
 *   Engine.get_singleton("ApkUpdater").installApk(path)    -> "started" | "permission" | "error:..."
 *
 * The APK is downloaded by Godot to user://updates/GabrielOfficeQuest.apk
 * and handed to Android's package installer through a FileProvider URI.
 */
public class ApkUpdaterPlugin extends GodotPlugin {
	private static final String TAG = "ApkUpdater";

	public ApkUpdaterPlugin(Godot godot) {
		super(godot);
	}

	@Override
	public String getPluginName() {
		return "ApkUpdater";
	}

	@UsedByGodot
	public boolean isInstallAllowed() {
		Activity activity = getActivity();
		if (activity == null) {
			return false;
		}
		if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
			return activity.getPackageManager().canRequestPackageInstalls();
		}
		return true;
	}

	@UsedByGodot
	public void openInstallSettings() {
		final Activity activity = getActivity();
		if (activity == null) {
			return;
		}
		runOnUiThread(() -> {
			try {
				Intent intent;
				if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
					intent = new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
							Uri.parse("package:" + activity.getPackageName()));
				} else {
					intent = new Intent(Settings.ACTION_SECURITY_SETTINGS);
				}
				intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
				activity.startActivity(intent);
			} catch (Exception e) {
				Log.w(TAG, "Unable to open install settings, falling back to app details", e);
				try {
					Intent intent = new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
							Uri.parse("package:" + activity.getPackageName()));
					intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
					activity.startActivity(intent);
				} catch (Exception inner) {
					Log.e(TAG, "Unable to open app details settings", inner);
				}
			}
		});
	}

	@UsedByGodot
	public String installApk(final String apkPath) {
		final Activity activity = getActivity();
		if (activity == null) {
			return "error:no_activity";
		}
		if (apkPath == null || apkPath.isEmpty()) {
			return "error:empty_path";
		}
		final File apkFile = new File(apkPath);
		if (!apkFile.exists() || apkFile.length() < 1024) {
			return "error:file_missing";
		}
		if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
				&& !activity.getPackageManager().canRequestPackageInstalls()) {
			return "permission";
		}
		final String authority = activity.getPackageName() + ".fileprovider";
		runOnUiThread(() -> {
			try {
				Uri apkUri = FileProvider.getUriForFile(activity, authority, apkFile);
				Intent intent = new Intent(Intent.ACTION_VIEW);
				intent.setDataAndType(apkUri, "application/vnd.android.package-archive");
				intent.setClipData(ClipData.newRawUri("update.apk", apkUri));
				intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_ACTIVITY_NEW_TASK);
				activity.startActivity(intent);
				Log.i(TAG, "Package installer launched for " + apkPath);
			} catch (Exception e) {
				Log.e(TAG, "Unable to launch package installer", e);
			}
		});
		return "started";
	}
}
