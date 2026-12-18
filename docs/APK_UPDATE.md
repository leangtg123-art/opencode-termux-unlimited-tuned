# APK Update & Notification Contract

`update.json` on `main` is the single update manifest for both the Termux installer and the Android APK (the custom Termux fork/companion app).

## Manifest fields

| Field | Purpose |
| --- | --- |
| `schema` | Manifest format version (`1`). |
| `channel` | `stable` or `beta`. |
| `repo` | GitHub `owner/name` that owns releases. |
| `version` | Human version, e.g. `1.0.0`. |
| `version_code` | Monotonic integer used by Android for comparison. Always increase it. |
| `released_at` | ISO date (`YYYY-MM-DD`). |
| `release_page` | GitHub Release page URL for manual fallback. |
| `apk_url` | Direct HTTPS URL to the APK asset. Empty until an APK is published. |
| `apk_sha256` | SHA-256 of the APK file. Required whenever `apk_url` is set. |
| `notes` | Short changelog shown in the notification / update dialog. |

Raw URL:

```text
https://raw.githubusercontent.com/leangtg123-art/opencode-termux-unlimited-tuned/main/update.json
```

Termux users can check the same manifest with:

```bash
~/.local/bin/opencode update
# or, without installing:
curl -sSL https://raw.githubusercontent.com/leangtg123-art/opencode-termux-unlimited-tuned/main/scripts/check-update.sh | bash
# local repo copy:
scripts/check-update.sh
```

## APK update flow

1. Bundle the manifest URL above (and current `versionCode` from `BuildConfig`) in the APK.
2. Check on app launch and periodically with `WorkManager` (for example every 12 hours, network-connected only).
3. Fetch `update.json` over HTTPS with `Cache-Control: no-cache` (or append a timestamp query). Use a short timeout.
4. If `version_code > BuildConfig.VERSION_CODE` and `apk_url` is a non-empty HTTPS URL with a 64-hex `apk_sha256`:
   - Save `last_notified_version_code` so the same version does not spam notifications.
   - Post a notification on channel `updates` with title `Update available: v<version>`, body `notes`, and a `PendingIntent` to your update screen/activity.
   - On Android 13+, request `POST_NOTIFICATIONS`; use an existing notification channel with `IMPORTANCE_DEFAULT`.
5. In the update screen or when the user taps Download:
   - Download with `DownloadManager` (or OkHttp) to app-specific storage.
   - Verify the downloaded file's SHA-256 equals `apk_sha256` before offering install.
   - Install with `PackageManager` / `FileProvider`:
     - `FileProvider.getUriForFile(context, "${applicationId}.fileprovider", apkFile)`
     - `Intent(Intent.ACTION_VIEW).setDataAndType(uri, "application/vnd.android.package-archive").addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_ACTIVITY_NEW_TASK)`
   - The manifest must declare `android.permission.REQUEST_INSTALL_PACKAGES`. On Android 8+ guide the user to allow "Install unknown apps" if needed.
   - The new APK must be signed with the same keystore as the installed APK; otherwise Android rejects the update. Never commit the keystore.
6. If `apk_url` is empty, show the release page link instead of a download button.

### Minimal Kotlin manifest checker

```kotlin
data class UpdateManifest(
    val version: String,
    val versionCode: Int,
    val apkUrl: String?,
    val apkSha256: String?,
    val notes: String?,
    val releasePage: String?
)

fun fetchUpdateManifest(url: String): UpdateManifest? {
    val conn = (URL(url).openConnection() as HttpURLConnection).apply {
        connectTimeout = 10_000
        readTimeout = 15_000
        setRequestProperty("Cache-Control", "no-cache")
    }
    return try {
        if (conn.responseCode != 200) return null
        val root = JSONObject(conn.inputStream.bufferedReader().use { it.readText() })
        UpdateManifest(
            version = root.optString("version"),
            versionCode = root.optInt("version_code", 0),
            apkUrl = root.optString("apk_url").takeIf { it.startsWith("https://") },
            apkSha256 = root.optString("apk_sha256").takeIf { it.length == 64 },
            notes = root.optString("notes"),
            releasePage = root.optString("release_page").takeIf { it.startsWith("https://") }
        )
    } catch (_: Exception) {
        null
    } finally {
        conn.disconnect()
    }
}
```

## Release checklist

1. Bump `version` and `version_code` in `update.json` (and in the APK's `versionCode`/`versionName`).
2. Build and sign the APK with the release keystore.
3. Compute the checksum: `sha256sum app-release.apk`.
4. Update `update.json`:
   - `released_at` = release date
   - `release_page` = `https://github.com/leangtg123-art/opencode-termux-unlimited-tuned/releases/tag/vX.Y.Z`
   - `apk_url` = `https://github.com/leangtg123-art/opencode-termux-unlimited-tuned/releases/download/vX.Y.Z/opencode-tuned-X.Y.Z.apk`
   - `apk_sha256` = the 64-char SHA-256
   - `notes` = user-facing changelog
5. Commit `update.json`, tag `vX.Y.Z`, create the GitHub Release, and upload the APK. Users' APKs will see the new manifest on their next check and show the update notification.
6. Keep `update.json` valid JSON and run `scripts/scan-secrets.sh` and the static tests before pushing.
