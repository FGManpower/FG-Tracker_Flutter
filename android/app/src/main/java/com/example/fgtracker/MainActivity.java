package com.example.fgtracker;

import android.app.PictureInPictureParams;
import android.content.ContentResolver;
import android.content.ContentValues;
import android.content.Intent;
import android.content.res.Configuration;
import android.database.Cursor;
import android.net.ConnectivityManager;
import android.net.Network;
import android.net.NetworkCapabilities;
import android.net.Uri;
import android.os.Build;
import android.Manifest;
import android.content.Context;
import android.content.pm.PackageManager;
import android.media.AudioManager;
import android.os.Bundle;
import android.os.Environment;
import android.os.Handler;
import android.os.Looper;
import android.provider.MediaStore;
import android.telephony.PhoneStateListener;
import android.telephony.TelephonyCallback;
import android.telephony.TelephonyManager;
import androidx.annotation.RequiresApi;
import androidx.core.content.ContextCompat;
import android.provider.OpenableColumns;
import android.util.Rational;
import android.webkit.MimeTypeMap;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.EventChannel;
import io.flutter.plugin.common.MethodChannel;

/**
 * Picture-in-picture for 1:1 video calls (calling doc 02, BUG-CALL-16)
 * + OS Share Sheet intake (ACTION_SEND / ACTION_SEND_MULTIPLE).
 */
public class MainActivity extends FlutterActivity {
    private static final String PIP_CHANNEL = "com.fgtracker/pip";
    private static final String SHARE_CHANNEL = "com.fgtracker/share_intake";
    private static final String SHARE_EVENTS = "com.fgtracker/share_intake_events";
    private static final String EXTRA_SHARE_HANDLED = "com.fgtracker.extra.SHARE_HANDLED";

    private MethodChannel pipChannel;
    private EventChannel.EventSink shareEventSink;
    private Map<String, Object> pendingSharePayload;
    private MethodChannel.Result pendingInitialShareResult;
    private boolean isProcessingShareIntent = false;
    private final ExecutorService shareExecutor = Executors.newSingleThreadExecutor();

    private boolean autoPip = false;
    private int aspectW = 9;
    private int aspectH = 16;

    private MethodChannel audioRouteChannel;
    private boolean callInterruptionMonitoring = false;
    private boolean telephonyCallActive = false;
    private boolean audioModeCallActive = false;
    private boolean lastNativeHoldSent = false;
    private Handler callMonitorHandler;
    private Runnable modePollRunnable;
    private AudioManager audioManagerRef;
    private Object audioModeListenerObj;
    private TelephonyManager telephonyManagerRef;
    private Object telephonyCallbackObj;
    @SuppressWarnings("deprecation")
    private PhoneStateListener phoneStateListenerObj;

    private boolean isOnWifiNetwork() {
        try {
            ConnectivityManager cm = (ConnectivityManager) getSystemService(Context.CONNECTIVITY_SERVICE);
            if (cm == null) return false;
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                Network active = cm.getActiveNetwork();
                if (active == null) return false;
                NetworkCapabilities caps = cm.getNetworkCapabilities(active);
                return caps != null && caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI);
            } else {
                @SuppressWarnings("deprecation")
                android.net.NetworkInfo info = cm.getActiveNetworkInfo();
                return info != null && info.isConnected() && info.getType() == ConnectivityManager.TYPE_WIFI;
            }
        } catch (Throwable ignored) {
            return false;
        }
    }

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        handleShareIntent(getIntent());
    }

    @Override
    protected void onNewIntent(@NonNull Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        handleShareIntent(intent);
    }

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        pipChannel = new MethodChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(), PIP_CHANNEL);
        pipChannel.setMethodCallHandler((call, result) -> {
            switch (call.method) {
                case "setAutoPip": {
                    Boolean enabled = call.argument("enabled");
                    Integer w = call.argument("width");
                    Integer h = call.argument("height");
                    autoPip = enabled != null && enabled;
                    if (w != null && h != null && w > 0 && h > 0) {
                        aspectW = w;
                        aspectH = h;
                    }
                    applyPipParams();
                    result.success(null);
                    break;
                }
                case "enterPip":
                    result.success(enterPip());
                    break;
                case "isSupported":
                    result.success(Build.VERSION.SDK_INT >= Build.VERSION_CODES.O);
                    break;
                default:
                    result.notImplemented();
            }
        });

        new MethodChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(),
                "com.fgtracker/network_type"
        ).setMethodCallHandler((call, result) -> {
            if ("isOnWifi".equals(call.method)) {
                result.success(isOnWifiNetwork());
            } else {
                result.notImplemented();
            }
        });

        new MethodChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(),
                "com.fgtracker/file_saver"
        ).setMethodCallHandler((call, result) -> {
            if ("needsLegacyStoragePermission".equals(call.method)) {
                result.success(Build.VERSION.SDK_INT < Build.VERSION_CODES.Q);
            } else if ("saveToDownloads".equals(call.method)) {
                final String filePath = call.argument("filePath");
                final String fileName = call.argument("fileName");
                final String mimeType = call.argument("mimeType");
                if (filePath == null || fileName == null || filePath.trim().isEmpty() || fileName.trim().isEmpty()) {
                    result.error("INVALID_ARGS", "filePath and fileName are required", null);
                    return;
                }
                shareExecutor.execute(() -> {
                    try {
                        Map<String, Object> saved = saveFileToDownloads(
                                filePath,
                                fileName,
                                (mimeType != null && !mimeType.trim().isEmpty()) ? mimeType : "application/pdf"
                        );
                        new Handler(Looper.getMainLooper()).post(() -> result.success(saved));
                    } catch (Exception e) {
                        new Handler(Looper.getMainLooper()).post(() ->
                                result.error("SAVE_FAILED", e.getMessage(), null));
                    }
                });
            } else {
                result.notImplemented();
            }
        });

        MethodChannel restartChannel = new MethodChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(), "app.restart.channel");
        restartChannel.setMethodCallHandler((call, result) -> {
            if ("restartApp".equals(call.method)) {
                try {
                    Intent intent = getPackageManager().getLaunchIntentForPackage(getPackageName());
                    if (intent != null) {
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
                        startActivity(intent);
                        Runtime.getRuntime().exit(0);
                    }
                    result.success(null);
                } catch (Exception e) {
                    result.error("RESTART_FAILED", e.getMessage(), null);
                }
            } else {
                result.notImplemented();
            }
        });

        MethodChannel shareChannel = new MethodChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(), SHARE_CHANNEL);
        shareChannel.setMethodCallHandler((call, result) -> {
            if ("getInitialSharedPayload".equals(call.method)) {
                if (pendingSharePayload != null) {
                    Map<String, Object> payload = pendingSharePayload;
                    pendingSharePayload = null;
                    result.success(payload);
                } else if (isProcessingShareIntent) {
                    pendingInitialShareResult = result;
                } else {
                    result.success(null);
                }
            } else {
                result.notImplemented();
            }
        });

        EventChannel shareEvents = new EventChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(), SHARE_EVENTS);
        shareEvents.setStreamHandler(new EventChannel.StreamHandler() {
            @Override
            public void onListen(Object arguments, EventChannel.EventSink events) {
                shareEventSink = events;
                if (pendingSharePayload != null) {
                    Map<String, Object> payload = pendingSharePayload;
                    pendingSharePayload = null;
                    events.success(payload);
                }
            }

            @Override
            public void onCancel(Object arguments) {
                shareEventSink = null;
            }
        });

        audioRouteChannel = new MethodChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(), "com.fgtracker.audio_route");
        audioRouteChannel.setMethodCallHandler((call, result) -> {
            switch (call.method) {
                case "startCallInterruptionMonitor":
                    startCallInterruptionMonitor();
                    result.success(true);
                    break;
                case "stopCallInterruptionMonitor":
                    stopCallInterruptionMonitor();
                    result.success(true);
                    break;
                default:
                    result.notImplemented();
            }
        });
    }

    private void handleShareIntent(@Nullable Intent intent) {
        if (intent == null) return;
        String action = intent.getAction();
        if (!Intent.ACTION_SEND.equals(action) && !Intent.ACTION_SEND_MULTIPLE.equals(action)) {
            return;
        }
        if (intent.getBooleanExtra(EXTRA_SHARE_HANDLED, false)) {
            return;
        }
        intent.putExtra(EXTRA_SHARE_HANDLED, true);

        final String intentType = intent.getType();
        final String sharedText = intent.getStringExtra(Intent.EXTRA_TEXT);
        final String sharedSubject = intent.getStringExtra(Intent.EXTRA_SUBJECT);
        final List<Uri> streamUris = new ArrayList<>();

        if (Intent.ACTION_SEND.equals(action)) {
            Uri uri = getParcelableUri(intent, Intent.EXTRA_STREAM);
            if (uri != null) {
                streamUris.add(uri);
            }
        } else {
            ArrayList<Uri> uris = getParcelableUriList(intent, Intent.EXTRA_STREAM);
            if (uris != null) {
                for (Uri uri : uris) {
                    if (uri != null) streamUris.add(uri);
                }
            }
        }

        isProcessingShareIntent = true;
        shareExecutor.execute(() -> {
            Map<String, Object> payload = buildSharePayload(
                    intentType,
                    sharedText,
                    sharedSubject,
                    streamUris
            );
            runOnUiThread(() -> {
                isProcessingShareIntent = false;
                if (pendingInitialShareResult != null) {
                    MethodChannel.Result res = pendingInitialShareResult;
                    pendingInitialShareResult = null;
                    res.success(payload);
                } else if (shareEventSink != null) {
                    shareEventSink.success(payload);
                } else {
                    pendingSharePayload = payload;
                }
            });
        });
    }

    @SuppressWarnings("deprecation")
    @Nullable
    private Uri getParcelableUri(Intent intent, String key) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            return intent.getParcelableExtra(key, Uri.class);
        }
        return intent.getParcelableExtra(key);
    }

    @SuppressWarnings("deprecation")
    @Nullable
    private ArrayList<Uri> getParcelableUriList(Intent intent, String key) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            return intent.getParcelableArrayListExtra(key, Uri.class);
        }
        return intent.getParcelableArrayListExtra(key);
    }

    private Map<String, Object> buildSharePayload(
            @Nullable String intentType,
            @Nullable String sharedText,
            @Nullable String sharedSubject,
            List<Uri> streamUris
    ) {
        Map<String, Object> map = new HashMap<>();
        map.put("source", "external");
        map.put("createdAtMs", System.currentTimeMillis());

        String effectiveText = sharedText != null ? sharedText.trim() : "";
        if (effectiveText.isEmpty() && sharedSubject != null) {
            effectiveText = sharedSubject.trim();
        }
        if (!effectiveText.isEmpty()) {
            map.put("text", effectiveText);
        }

        List<Map<String, Object>> copiedFiles = new ArrayList<>();
        String firstMime = intentType;
        boolean permissionDenied = false;
        boolean readFailed = false;

        for (Uri uri : streamUris) {
            try {
                Map<String, Object> fileInfo = copyUriToCache(uri, intentType);
                if (fileInfo != null) {
                    copiedFiles.add(fileInfo);
                    if (firstMime == null || "*/*".equals(firstMime)) {
                        Object mimeObj = fileInfo.get("mimeType");
                        if (mimeObj instanceof String) {
                            firstMime = (String) mimeObj;
                        }
                    }
                } else {
                    readFailed = true;
                }
            } catch (SecurityException se) {
                permissionDenied = true;
            } catch (Exception e) {
                readFailed = true;
            }
        }

        if (copiedFiles.isEmpty() && !streamUris.isEmpty()) {
            if (permissionDenied) {
                map.put("error", "permission_denied");
            } else if (readFailed) {
                map.put("error", "read_failed");
            }
        }

        map.put("files", copiedFiles);
        map.put("kind", resolveKind(copiedFiles, firstMime, effectiveText));
        return map;
    }

    @Nullable
    private Map<String, Object> copyUriToCache(Uri uri, @Nullable String fallbackMime) throws Exception {
        ContentResolver resolver = getContentResolver();
        String mime = resolver.getType(uri);
        if (mime == null || mime.trim().isEmpty()) {
            mime = fallbackMime;
        }

        String displayName = queryDisplayName(resolver, uri);
        if (displayName == null || displayName.trim().isEmpty()) {
            String ext = mime != null ? MimeTypeMap.getSingleton().getExtensionFromMimeType(mime) : null;
            displayName = "shared_" + System.currentTimeMillis() + (ext != null ? "." + ext : "");
        }
        displayName = displayName.replaceAll("[^a-zA-Z0-9._-]", "_");

        File shareDir = new File(getCacheDir(), "share_intake");
        if (!shareDir.exists()) {
            //noinspection ResultOfMethodCallIgnored
            shareDir.mkdirs();
        }

        File outFile = new File(shareDir, System.currentTimeMillis() + "_" + displayName);
        try (InputStream in = resolver.openInputStream(uri);
             FileOutputStream out = new FileOutputStream(outFile)) {
            if (in == null) return null;
            byte[] buffer = new byte[16 * 1024];
            int len;
            while ((len = in.read(buffer)) != -1) {
                out.write(buffer, 0, len);
            }
            out.flush();
        }

        Map<String, Object> item = new HashMap<>();
        item.put("path", outFile.getAbsolutePath());
        item.put("name", displayName);
        if (mime != null) item.put("mimeType", mime);
        item.put("sizeBytes", outFile.length());
        return item;
    }

    @Nullable
    private String queryDisplayName(ContentResolver resolver, Uri uri) {
        if ("file".equalsIgnoreCase(uri.getScheme())) {
            String path = uri.getPath();
            if (path != null) {
                return new File(path).getName();
            }
        }
        try (Cursor cursor = resolver.query(uri, new String[]{OpenableColumns.DISPLAY_NAME}, null, null, null)) {
            if (cursor != null && cursor.moveToFirst()) {
                int idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME);
                if (idx >= 0) return cursor.getString(idx);
            }
        } catch (Exception ignored) {
        }
        return uri.getLastPathSegment();
    }

    private String resolveKind(List<Map<String, Object>> files, @Nullable String mime, String text) {
        if (!files.isEmpty()) {
            String effectiveMime = mime != null ? mime.toLowerCase() : "";
            if (effectiveMime.startsWith("image/")) return "image";
            if (effectiveMime.startsWith("video/")) return "video";
            if (effectiveMime.startsWith("audio/")) return "audio";
            return "file";
        }
        if ((text.startsWith("http://") || text.startsWith("https://")) && !text.contains(" ")) {
            return "link";
        }
        return "text";
    }

    private PictureInPictureParams buildParams() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return null;
        PictureInPictureParams.Builder b = new PictureInPictureParams.Builder()
                .setAspectRatio(new Rational(aspectW, aspectH));
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            b.setAutoEnterEnabled(autoPip);
            b.setSeamlessResizeEnabled(true);
        }
        return b.build();
    }

    private void applyPipParams() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return;
        try {
            setPictureInPictureParams(buildParams());
        } catch (Exception ignored) {
            // PiP not allowed on this device: the call continues normally.
        }
    }

    private boolean enterPip() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false;
        try {
            return enterPictureInPictureMode(buildParams());
        } catch (Exception e) {
            return false;
        }
    }

    // public: newer Flutter declares FlutterActivity.onUserLeaveHint() public
    // (protected here fails to compile: "weaker access privileges").
    // public also compiles against older Flutter, where it was protected.
    @Override
    public void onUserLeaveHint() {
        super.onUserLeaveHint();
        // Android 12+ enters PiP by itself (setAutoEnterEnabled).
        if (autoPip
                && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
                && Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            enterPip();
        }
    }

    @Override
    public void onPictureInPictureModeChanged(boolean isInPictureInPictureMode,
                                              Configuration newConfig) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig);
        if (pipChannel != null) {
            pipChannel.invokeMethod("onPipChanged", isInPictureInPictureMode);
        }
    }

    private void startCallInterruptionMonitor() {
        if (callInterruptionMonitoring) return;
        callInterruptionMonitoring = true;
        telephonyCallActive = false;
        audioModeCallActive = false;
        lastNativeHoldSent = false;

        if (callMonitorHandler == null) {
            callMonitorHandler = new Handler(Looper.getMainLooper());
        }
        audioManagerRef = (AudioManager) getSystemService(Context.AUDIO_SERVICE);
        if (audioManagerRef != null) {
            checkAudioModeState(audioManagerRef.getMode());
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                AudioManager.OnModeChangedListener modeListener = mode -> checkAudioModeState(mode);
                audioModeListenerObj = modeListener;
                audioManagerRef.addOnModeChangedListener(getMainExecutor(), modeListener);
            } else {
                modePollRunnable = new Runnable() {
                    @Override
                    public void run() {
                        if (!callInterruptionMonitoring || audioManagerRef == null) return;
                        checkAudioModeState(audioManagerRef.getMode());
                        callMonitorHandler.postDelayed(this, 800);
                    }
                };
                callMonitorHandler.postDelayed(modePollRunnable, 800);
            }
        }

        if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_PHONE_STATE)
                == PackageManager.PERMISSION_GRANTED) {
            registerTelephonyMonitor();
        }
    }

    private void checkAudioModeState(int mode) {
        boolean isSystemCallMode = mode == AudioManager.MODE_IN_CALL
                || mode == AudioManager.MODE_RINGTONE
                || (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && mode == AudioManager.MODE_CALL_SCREENING);
        if (audioModeCallActive != isSystemCallMode) {
            audioModeCallActive = isSystemCallMode;
            dispatchNativeHoldChanged("android_audio_mode");
        }
    }

    @SuppressWarnings("deprecation")
    private void registerTelephonyMonitor() {
        try {
            telephonyManagerRef = (TelephonyManager) getSystemService(Context.TELEPHONY_SERVICE);
            if (telephonyManagerRef == null) return;
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                registerTelephonyCallbackApi31();
            } else {
                PhoneStateListener listener = new PhoneStateListener() {
                    @Override
                    public void onCallStateChanged(int state, String phoneNumber) {
                        onTelephonyCallState(state);
                    }
                };
                phoneStateListenerObj = listener;
                telephonyManagerRef.listen(listener, PhoneStateListener.LISTEN_CALL_STATE);
            }
        } catch (RuntimeException ignored) {
        }
    }

    @RequiresApi(api = Build.VERSION_CODES.S)
    private void registerTelephonyCallbackApi31() {
        try {
            TelephonyCallStateListener cb = new TelephonyCallStateListener();
            telephonyCallbackObj = cb;
            telephonyManagerRef.registerTelephonyCallback(getMainExecutor(), cb);
        } catch (RuntimeException ignored) {
        }
    }

    @RequiresApi(api = Build.VERSION_CODES.S)
    private final class TelephonyCallStateListener extends TelephonyCallback implements TelephonyCallback.CallStateListener {
        @Override
        public void onCallStateChanged(int state) {
            onTelephonyCallState(state);
        }
    }

    private void onTelephonyCallState(int state) {
        boolean active = state == TelephonyManager.CALL_STATE_RINGING
                || state == TelephonyManager.CALL_STATE_OFFHOOK;
        if (telephonyCallActive != active) {
            telephonyCallActive = active;
            dispatchNativeHoldChanged("android_telephony");
        }
    }

    private void dispatchNativeHoldChanged(String source) {
        final boolean nextHeld = telephonyCallActive || audioModeCallActive;
        if (nextHeld == lastNativeHoldSent) return;
        lastNativeHoldSent = nextHeld;
        if (audioRouteChannel == null) return;
        runOnUiThread(() -> {
            if (audioRouteChannel == null) return;
            Map<String, Object> args = new HashMap<>();
            args.put("held", nextHeld);
            args.put("source", source);
            audioRouteChannel.invokeMethod("onNativeCallHoldChanged", args);
        });
    }

    @SuppressWarnings("deprecation")
    private void stopCallInterruptionMonitor() {
        callInterruptionMonitoring = false;
        if (callMonitorHandler != null && modePollRunnable != null) {
            callMonitorHandler.removeCallbacks(modePollRunnable);
            modePollRunnable = null;
        }
        if (audioManagerRef != null && audioModeListenerObj != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                audioManagerRef.removeOnModeChangedListener((AudioManager.OnModeChangedListener) audioModeListenerObj);
            } catch (Exception ignored) {}
            audioModeListenerObj = null;
        }
        if (telephonyManagerRef != null) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && telephonyCallbackObj != null) {
                    telephonyManagerRef.unregisterTelephonyCallback((TelephonyCallback) telephonyCallbackObj);
                } else if (phoneStateListenerObj != null) {
                    telephonyManagerRef.listen(phoneStateListenerObj, PhoneStateListener.LISTEN_NONE);
                }
            } catch (Exception ignored) {}
        }
        telephonyCallbackObj = null;
        phoneStateListenerObj = null;
        telephonyCallActive = false;
        audioModeCallActive = false;
        lastNativeHoldSent = false;
    }

    private Map<String, Object> saveFileToDownloads(
            String sourcePath,
            String fileName,
            String mimeType
    ) throws Exception {
        File sourceFile = new File(sourcePath);
        if (!sourceFile.exists() || sourceFile.length() <= 0) {
            throw new IllegalStateException("Source PDF file does not exist");
        }

        Map<String, Object> out = new HashMap<>();
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ContentResolver resolver = getContentResolver();
            ContentValues values = new ContentValues();
            values.put(MediaStore.Downloads.DISPLAY_NAME, fileName);
            values.put(MediaStore.Downloads.MIME_TYPE, mimeType);
            values.put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS);
            values.put(MediaStore.Downloads.IS_PENDING, 1);

            Uri uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values);
            if (uri == null) {
                throw new IllegalStateException("Could not create file in Downloads");
            }

            try (InputStream in = new FileInputStream(sourceFile);
                 OutputStream os = resolver.openOutputStream(uri)) {
                if (os == null) {
                    throw new IllegalStateException("Could not open Downloads output stream");
                }
                byte[] buf = new byte[8192];
                int len;
                while ((len = in.read(buf)) != -1) {
                    os.write(buf, 0, len);
                }
                os.flush();
            } catch (Exception e) {
                resolver.delete(uri, null, null);
                throw e;
            }

            ContentValues doneValues = new ContentValues();
            doneValues.put(MediaStore.Downloads.IS_PENDING, 0);
            resolver.update(uri, doneValues, null, null);

            String displayName = fileName;
            String savedPath = null;
            try (Cursor c = resolver.query(
                    uri,
                    new String[]{OpenableColumns.DISPLAY_NAME, MediaStore.MediaColumns.DATA},
                    null,
                    null,
                    null
            )) {
                if (c != null && c.moveToFirst()) {
                    int nameIdx = c.getColumnIndex(OpenableColumns.DISPLAY_NAME);
                    if (nameIdx >= 0 && c.getString(nameIdx) != null) {
                        displayName = c.getString(nameIdx);
                    }
                    int dataIdx = c.getColumnIndex(MediaStore.MediaColumns.DATA);
                    if (dataIdx >= 0) {
                        savedPath = c.getString(dataIdx);
                    }
                }
            } catch (Exception ignored) {}

            out.put("uri", uri.toString());
            out.put("path", savedPath != null ? savedPath : "");
            out.put("displayName", displayName);
            return out;
        }

        File downloadsDir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS);
        if (downloadsDir == null || (!downloadsDir.exists() && !downloadsDir.mkdirs()) || !downloadsDir.canWrite()) {
            downloadsDir = getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS);
        }
        if (downloadsDir == null) {
            throw new IllegalStateException("Downloads directory unavailable");
        }
        if (!downloadsDir.exists()) {
            downloadsDir.mkdirs();
        }

        String finalName = fileName;
        File dest = new File(downloadsDir, finalName);
        int dotIdx = fileName.lastIndexOf('.');
        String base = dotIdx > 0 ? fileName.substring(0, dotIdx) : fileName;
        String ext = dotIdx > 0 ? fileName.substring(dotIdx) : "";
        int counter = 1;
        while (dest.exists()) {
            finalName = base + "_" + counter + ext;
            dest = new File(downloadsDir, finalName);
            counter++;
        }

        try (InputStream in = new FileInputStream(sourceFile);
             OutputStream os = new FileOutputStream(dest)) {
            byte[] buf = new byte[8192];
            int len;
            while ((len = in.read(buf)) != -1) {
                os.write(buf, 0, len);
            }
            os.flush();
        }

        out.put("uri", Uri.fromFile(dest).toString());
        out.put("path", dest.getAbsolutePath());
        out.put("displayName", finalName);
        return out;
    }

    @Override
    protected void onDestroy() {
        stopCallInterruptionMonitor();
        shareExecutor.shutdownNow();
        super.onDestroy();
    }
}
