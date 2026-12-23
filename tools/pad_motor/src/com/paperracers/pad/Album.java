package com.paperracers.pad;

import android.app.Activity;
import android.content.ContentResolver;
import android.content.ContentValues;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.provider.MediaStore;
import java.io.FileInputStream;
import java.io.InputStream;
import java.io.OutputStream;

/** Puts photo mode's pictures in the phone's gallery, which needs no permission from Android 10 on, and hands them to other apps. */
public final class Album {
	private Album() {}

	/** The address of the picture in the gallery, or what went wrong. */
	public static String keep(Context context, String path, String title) {
		if (Build.VERSION.SDK_INT < 29) {
			return "it needs Android 10";
		}
		ContentResolver phone = context.getContentResolver();
		Uri at = null;
		try {
			ContentValues v = new ContentValues();
			v.put(MediaStore.MediaColumns.DISPLAY_NAME, title);
			v.put(MediaStore.MediaColumns.MIME_TYPE, "image/jpeg");
			v.put(MediaStore.MediaColumns.RELATIVE_PATH, "Pictures/Paper Racers");
			v.put(MediaStore.MediaColumns.IS_PENDING, 1);
			at = phone.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, v);
			if (at == null) {
				return "no room in the gallery";
			}
			try (InputStream in = new FileInputStream(path); OutputStream out = phone.openOutputStream(at)) {
				byte[] some = new byte[65536];
				for (int n = in.read(some); n > 0; n = in.read(some)) {
					out.write(some, 0, n);
				}
			}
			ContentValues done = new ContentValues();
			done.put(MediaStore.MediaColumns.IS_PENDING, 0);
			phone.update(at, done, null, null);
			return at.toString();
		} catch (Exception e) {
			if (at != null) {
				try {
					phone.delete(at, null, null);
				} catch (Exception ignored) {
				}
			}
			return e.getClass().getSimpleName() + ": " + e.getMessage();
		}
	}

	public static void share(Activity from, String address) {
		try {
			Intent send = new Intent(Intent.ACTION_SEND);
			send.setType("image/jpeg");
			send.putExtra(Intent.EXTRA_STREAM, Uri.parse(address));
			send.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
			from.startActivity(Intent.createChooser(send, "Share the picture"));
		} catch (Exception ignored) {
		}
	}
}
