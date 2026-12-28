package com.fahmcodes.fahmtools

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Typeface
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import android.media.MediaMuxer
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.media.projection.MediaProjectionManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.media3.common.Effect
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.BitmapOverlay
import androidx.media3.effect.OverlayEffect
import androidx.media3.effect.Presentation
import androidx.media3.effect.TextureOverlay
import androidx.media3.transformer.Composition
import androidx.media3.transformer.DefaultEncoderFactory
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.Transformer
import androidx.media3.transformer.VideoEncoderSettings
import com.google.common.collect.ImmutableList
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.Executors

@UnstableApi
class MediaBridge(
    private val activity: Activity,
    private val channel: MethodChannel
) : MethodChannel.MethodCallHandler {

    companion object {
        private const val REQ_PICK_FILE = 4101
        private const val REQ_SAVE_FILE = 4102
        private const val REQ_SCREEN_CAPTURE = 4103
        private const val REQ_PERM_MIC = 4201
        private const val REQ_PERM_NOTIF = 4202
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val executor = Executors.newSingleThreadExecutor()

    private var pendingPickResult: MethodChannel.Result? = null
    private var pendingSaveResult: MethodChannel.Result? = null
    private var pendingSaveSource: File? = null
    private var pendingSaveBytes: ByteArray? = null
    private var pendingPermResult: MethodChannel.Result? = null
    private var pendingScreenResult: MethodChannel.Result? = null
    private var pendingScreenParams: Map<String, Any?>? = null

    private var voiceRecorder: MediaRecorder? = null
    private var voiceOutputFile: File? = null
    private var voicePaused = false
    private var voiceStartMs = 0L

    private var mediaPlayer: MediaPlayer? = null
    private var playingPath: String? = null

    private var speechRecognizer: SpeechRecognizer? = null
    private var activeTransformer: Transformer? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "pickFile" -> {
                    val mime = call.argument<String>("mime") ?: "*/*"
                    pickFile(mime, result)
                }
                "saveFile" -> {
                    val src = call.argument<String>("sourcePath")
                    val name = call.argument<String>("suggestedName") ?: "fahmtools_out"
                    val mime = call.argument<String>("mime") ?: "*/*"
                    if (src == null) {
                        result.error("ARG", "Missing sourcePath", null)
                    } else {
                        saveFile(File(src), name, mime, result)
                    }
                }
                "saveBytes" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val name = call.argument<String>("suggestedName") ?: "fahmtools_out"
                    val mime = call.argument<String>("mime") ?: "*/*"
                    if (bytes == null) {
                        result.error("ARG", "Missing bytes", null)
                    } else {
                        saveBytes(bytes, name, mime, result)
                    }
                }
                "inspectMedia" -> {
                    val path = call.argument<String>("path") ?: return result.error("ARG", "Missing path", null)
                    runBg(result) { inspectMedia(path) }
                }
                "extractFrame" -> {
                    val path = call.argument<String>("path") ?: return result.error("ARG", "Missing path", null)
                    val timeMs = (call.argument<Number>("timeMs") ?: 0).toLong()
                    val maxW = (call.argument<Number>("maxWidth") ?: 720).toInt()
                    runBg(result) { extractFramePng(path, timeMs, maxW) }
                }
                "buildContactSheet" -> {
                    val path = call.argument<String>("path") ?: return result.error("ARG", "Missing path", null)
                    val cols = (call.argument<Number>("cols") ?: 3).toInt().coerceIn(1, 6)
                    val rows = (call.argument<Number>("rows") ?: 3).toInt().coerceIn(1, 6)
                    val tileW = (call.argument<Number>("tileWidth") ?: 320).toInt().coerceIn(120, 640)
                    val showTs = call.argument<Boolean>("showTimestamps") ?: true
                    runBg(result) { buildContactSheet(path, cols, rows, tileW, showTs) }
                }
                "extractFramesForGif" -> {
                    val path = call.argument<String>("path") ?: return result.error("ARG", "Missing path", null)
                    val startMs = (call.argument<Number>("startMs") ?: 0).toLong()
                    val endMs = (call.argument<Number>("endMs") ?: 3000).toLong()
                    val fps = (call.argument<Number>("fps") ?: 8).toInt().coerceIn(2, 15)
                    val maxW = (call.argument<Number>("maxWidth") ?: 320).toInt().coerceIn(120, 640)
                    runBg(result) { extractFramesForGif(path, startMs, endMs, fps, maxW) }
                }
                "extractAudio" -> {
                    val path = call.argument<String>("videoPath") ?: return result.error("ARG", "Missing videoPath", null)
                    runBg(result) { extractAudio(path) }
                }
                "muteVideo" -> {
                    val path = call.argument<String>("videoPath") ?: return result.error("ARG", "Missing videoPath", null)
                    runBg(result) { muteVideo(path) }
                }
                "trimVideo" -> {
                    val path = call.argument<String>("videoPath") ?: return result.error("ARG", "Missing videoPath", null)
                    val startMs = (call.argument<Number>("startMs") ?: 0).toLong()
                    val endMs = (call.argument<Number>("endMs") ?: 5000).toLong()
                    runBg(result) { trimVideo(path, startMs, endMs) }
                }
                "compressVideo" -> {
                    val path = call.argument<String>("videoPath") ?: return result.error("ARG", "Missing videoPath", null)
                    val maxHeight = (call.argument<Number>("maxHeight") ?: 720).toInt().coerceIn(240, 2160)
                    val bitrateBps = (call.argument<Number>("bitrateBps") ?: 2_000_000).toInt().coerceIn(200_000, 20_000_000)
                    compressVideo(path, maxHeight, bitrateBps, result)
                }
                "burnSubtitles" -> {
                    val path = call.argument<String>("videoPath") ?: return result.error("ARG", "Missing videoPath", null)
                    val cues = call.argument<List<Map<String, Any?>>>("cues") ?: emptyList()
                    val fontSize = (call.argument<Number>("fontSize") ?: 26).toFloat()
                    val textColor = (call.argument<Number>("textColor") ?: 0xFFFFFFFF.toInt()).toInt()
                    val bgColor = (call.argument<Number>("bgColor") ?: 0xAA000000.toInt()).toInt()
                    val bottomMargin = (call.argument<Number>("bottomMargin") ?: 0.08).toFloat()
                    burnSubtitles(path, cues, fontSize, textColor, bgColor, bottomMargin, result)
                }
                "cancelTransform" -> {
                    activeTransformer?.cancel()
                    activeTransformer = null
                    result.success(true)
                }
                "decodeAudioToWav" -> {
                    val path = call.argument<String>("path") ?: return result.error("ARG", "Missing path", null)
                    val maxSeconds = (call.argument<Number>("maxSeconds") ?: 180).toInt().coerceIn(5, 600)
                    runBg(result) { decodeAudioToWav(path, maxSeconds) }
                }
                "requestMicPermission" -> requestMicPermission(result)
                "startVoiceRecord" -> startVoiceRecord(result)
                "pauseVoiceRecord" -> pauseVoiceRecord(result)
                "resumeVoiceRecord" -> resumeVoiceRecord(result)
                "stopVoiceRecord" -> stopVoiceRecord(result)
                "getVoiceAmplitude" -> result.success(mapOf(
                    "amplitude" to (try { voiceRecorder?.maxAmplitude ?: 0 } catch (_: Throwable) { 0 }),
                    "paused" to voicePaused,
                    "elapsedMs" to if (voiceStartMs > 0) System.currentTimeMillis() - voiceStartMs else 0L
                ))
                "listVoiceMemos" -> result.success(listLocalDir("voice_memos"))
                "listScreenRecordings" -> result.success(listLocalDir("screen_recordings"))
                "deleteLocalFile" -> {
                    val path = call.argument<String>("path")
                    if (path != null) {
                        val f = File(path)
                        val allowed = f.canonicalPath.startsWith(activity.filesDir.canonicalPath) ||
                                f.canonicalPath.startsWith(activity.cacheDir.canonicalPath)
                        if (allowed && f.exists()) {
                            if (playingPath == path) stopAudio()
                            result.success(f.delete())
                        } else {
                            result.success(false)
                        }
                    } else {
                        result.success(false)
                    }
                }
                "playAudio" -> {
                    val path = call.argument<String>("path") ?: return result.error("ARG", "Missing path", null)
                    playAudio(path, result)
                }
                "pauseAudio" -> {
                    try { mediaPlayer?.pause() } catch (_: Throwable) {}
                    result.success(true)
                }
                "resumeAudio" -> {
                    try { mediaPlayer?.start() } catch (_: Throwable) {}
                    result.success(true)
                }
                "stopAudio" -> {
                    stopAudio()
                    result.success(true)
                }
                "seekAudio" -> {
                    val ms = (call.argument<Number>("ms") ?: 0).toInt()
                    try { mediaPlayer?.seekTo(ms) } catch (_: Throwable) {}
                    result.success(true)
                }
                "getAudioState" -> {
                    val mp = mediaPlayer
                    result.success(mapOf(
                        "playing" to (mp?.isPlaying ?: false),
                        "path" to playingPath,
                        "positionMs" to (try { mp?.currentPosition ?: 0 } catch (_: Throwable) { 0 }),
                        "durationMs" to (try { mp?.duration ?: 0 } catch (_: Throwable) { 0 })
                    ))
                }
                "startScreenRecord" -> {
                    val params = mapOf(
                        "width" to (call.argument<Number>("width") ?: 720).toInt(),
                        "height" to (call.argument<Number>("height") ?: 1280).toInt(),
                        "fps" to (call.argument<Number>("fps") ?: 30).toInt(),
                        "bitrateMbps" to (call.argument<Number>("bitrateMbps") ?: 4).toInt(),
                        "withMic" to (call.argument<Boolean>("withMic") ?: false)
                    )
                    requestScreenRecord(params, result)
                }
                "stopScreenRecord" -> {
                    val intent = Intent(activity, ScreenRecordService::class.java).apply {
                        action = ScreenRecordService.ACTION_STOP
                    }
                    activity.startService(intent)
                    mainHandler.postDelayed({
                        result.success(mapOf(
                            "outputPath" to ScreenRecordService.lastOutputPath,
                            "error" to ScreenRecordService.lastError,
                            "recording" to ScreenRecordService.isRecording
                        ))
                    }, 500)
                }
                "isScreenRecording" -> result.success(mapOf(
                    "recording" to ScreenRecordService.isRecording,
                    "lastOutputPath" to ScreenRecordService.lastOutputPath,
                    "lastError" to ScreenRecordService.lastError
                ))
                "startSpeechDictation" -> {
                    val locale = call.argument<String>("locale") ?: "en-US"
                    startSpeechDictation(locale, result)
                }
                "stopSpeechDictation" -> {
                    try { speechRecognizer?.stopListening() } catch (_: Throwable) {}
                    result.success(true)
                }
                "readFileBytes" -> {
                    val path = call.argument<String>("path") ?: return result.error("ARG", "Missing path", null)
                    val maxBytes = (call.argument<Number>("maxBytes") ?: (24 * 1024 * 1024)).toInt()
                    runBg(result) {
                        val f = File(path)
                        if (!f.exists()) throw IllegalStateException("File not found")
                        if (f.length() > maxBytes) throw IllegalStateException("File exceeds ${maxBytes / (1024 * 1024)} MB buffer limit")
                        f.readBytes()
                    }
                }
                "writeTempBytes" -> {
                    val bytes = call.argument<ByteArray>("bytes") ?: return result.error("ARG", "Missing bytes", null)
                    val ext = call.argument<String>("ext") ?: "bin"
                    runBg(result) {
                        val f = newTempFile("ft_export", ext)
                        f.writeBytes(bytes)
                        f.absolutePath
                    }
                }
                else -> result.notImplemented()
            }
        } catch (t: Throwable) {
            result.error("ERR", t.message ?: t.toString(), null)
        }
    }

    private fun <T> runBg(result: MethodChannel.Result, block: () -> T) {
        executor.execute {
            try {
                val value = block()
                mainHandler.post { result.success(value) }
            } catch (t: Throwable) {
                mainHandler.post { result.error("MEDIA_ERR", t.message ?: t.toString(), null) }
            }
        }
    }

    private fun newTempFile(prefix: String, ext: String): File {
        val dir = File(activity.cacheDir, "fahmtools_media").apply { mkdirs() }
        val stamp = SimpleDateFormat("yyyyMMdd_HHmmss_SSS", Locale.US).format(Date())
        return File(dir, "${prefix}_$stamp.$ext")
    }

    private fun pickFile(mime: String, result: MethodChannel.Result) {
        pendingPickResult?.error("CANCEL", "Replaced by new picker request", null)
        pendingPickResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = mime
        }
        activity.startActivityForResult(intent, REQ_PICK_FILE)
    }

    private fun saveFile(source: File, suggestedName: String, mime: String, result: MethodChannel.Result) {
        if (!source.exists()) {
            return result.error("MISSING", "Output file not found", null)
        }
        pendingSaveResult?.error("CANCEL", "Replaced by new save request", null)
        pendingSaveResult = result
        pendingSaveSource = source
        pendingSaveBytes = null
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = mime
            putExtra(Intent.EXTRA_TITLE, suggestedName)
        }
        activity.startActivityForResult(intent, REQ_SAVE_FILE)
    }

    private fun saveBytes(bytes: ByteArray, suggestedName: String, mime: String, result: MethodChannel.Result) {
        pendingSaveResult?.error("CANCEL", "Replaced by new save request", null)
        pendingSaveResult = result
        pendingSaveSource = null
        pendingSaveBytes = bytes
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = mime
            putExtra(Intent.EXTRA_TITLE, suggestedName)
        }
        activity.startActivityForResult(intent, REQ_SAVE_FILE)
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        when (requestCode) {
            REQ_PICK_FILE -> {
                val res = pendingPickResult ?: return true
                pendingPickResult = null
                if (resultCode != Activity.RESULT_OK || data?.data == null) {
                    res.success(null)
                    return true
                }
                val uri = data.data!!
                runBg(res) { copyUriToCache(uri) }
                return true
            }
            REQ_SAVE_FILE -> {
                val res = pendingSaveResult ?: return true
                val src = pendingSaveSource
                val bytes = pendingSaveBytes
                pendingSaveResult = null
                pendingSaveSource = null
                pendingSaveBytes = null
                if (resultCode != Activity.RESULT_OK || data?.data == null) {
                    res.success(false)
                    return true
                }
                val uri = data.data!!
                runBg(res) {
                    activity.contentResolver.openOutputStream(uri)?.use { out ->
                        if (bytes != null) {
                            out.write(bytes)
                        } else if (src != null) {
                            FileInputStream(src).use { it.copyTo(out) }
                        }
                    } ?: throw IllegalStateException("Could not open destination stream")
                    true
                }
                return true
            }
            REQ_SCREEN_CAPTURE -> {
                val res = pendingScreenResult ?: return true
                val params = pendingScreenParams ?: emptyMap()
                pendingScreenResult = null
                pendingScreenParams = null
                if (resultCode != Activity.RESULT_OK || data == null) {
                    res.error("DENIED", "Screen capture permission denied", null)
                    return true
                }
                val metrics = activity.resources.displayMetrics
                val reqW = (params["width"] as? Int) ?: 720
                val aspect = metrics.heightPixels.toDouble() / metrics.widthPixels.coerceAtLeast(1).toDouble()
                val targetW = ((reqW.coerceAtMost(metrics.widthPixels)) / 2) * 2
                val targetH = ((((targetW * aspect).toInt()).coerceAtLeast(360)) / 2) * 2
                val fps = (params["fps"] as? Int) ?: 30
                val mbps = (params["bitrateMbps"] as? Int) ?: 4
                val withMic = (params["withMic"] as? Boolean) ?: false

                val svcIntent = Intent(activity, ScreenRecordService::class.java).apply {
                    action = ScreenRecordService.ACTION_START
                    putExtra(ScreenRecordService.EXTRA_RESULT_CODE, resultCode)
                    putExtra(ScreenRecordService.EXTRA_RESULT_DATA, data)
                    putExtra(ScreenRecordService.EXTRA_WIDTH, targetW)
                    putExtra(ScreenRecordService.EXTRA_HEIGHT, targetH)
                    putExtra(ScreenRecordService.EXTRA_DPI, metrics.densityDpi)
                    putExtra(ScreenRecordService.EXTRA_FPS, fps)
                    putExtra(ScreenRecordService.EXTRA_BITRATE, mbps * 1_000_000)
                    putExtra(ScreenRecordService.EXTRA_MIC, withMic)
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    activity.startForegroundService(svcIntent)
                } else {
                    activity.startService(svcIntent)
                }
                res.success(mapOf("started" to true, "width" to targetW, "height" to targetH))
                return true
            }
        }
        return false
    }

    fun onRequestPermissionsResult(requestCode: Int, grantResults: IntArray): Boolean {
        if (requestCode == REQ_PERM_MIC || requestCode == REQ_PERM_NOTIF) {
            val res = pendingPermResult ?: return true
            pendingPermResult = null
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            res.success(granted)
            return true
        }
        return false
    }

    private fun copyUriToCache(uri: Uri): Map<String, Any?> {
        var name = "picked_file"
        var size = 0L
        activity.contentResolver.query(uri, null, null, null, null)?.use { c ->
            if (c.moveToFirst()) {
                val nIdx = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                val sIdx = c.getColumnIndex(OpenableColumns.SIZE)
                if (nIdx >= 0) name = c.getString(nIdx) ?: name
                if (sIdx >= 0) size = c.getLong(sIdx)
            }
        }
        val mime = activity.contentResolver.getType(uri) ?: "application/octet-stream"
        val ext = name.substringAfterLast('.', "").takeIf { it.isNotEmpty() && it.length <= 6 } ?: "bin"
        val out = newTempFile("in", ext)
        activity.contentResolver.openInputStream(uri)?.use { input ->
            FileOutputStream(out).use { output -> input.copyTo(output) }
        } ?: throw IllegalStateException("Cannot open selected file")
        if (size <= 0L) size = out.length()
        return mapOf(
            "path" to out.absolutePath,
            "name" to name,
            "size" to size,
            "mime" to mime
        )
    }

    private fun inspectMedia(path: String): Map<String, Any?> {
        val f = File(path)
        if (!f.exists()) throw IllegalStateException("File does not exist")
        val ret = MediaMetadataRetriever()
        val info = mutableMapOf<String, Any?>()
        info["path"] = path
        info["name"] = f.name
        info["size"] = f.length()
        try {
            ret.setDataSource(path)
            info["durationMs"] = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 0L
            info["bitrate"] = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_BITRATE)?.toLongOrNull() ?: 0L
            info["width"] = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)?.toIntOrNull() ?: 0
            info["height"] = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)?.toIntOrNull() ?: 0
            info["rotation"] = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)?.toIntOrNull() ?: 0
            info["mime"] = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_MIMETYPE) ?: ""
            info["hasAudio"] = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_HAS_AUDIO) == "yes"
            info["hasVideo"] = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_HAS_VIDEO) == "yes"
            info["title"] = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_TITLE) ?: ""
            info["artist"] = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ARTIST) ?: ""
            info["album"] = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ALBUM) ?: ""
            info["genre"] = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_GENRE) ?: ""
            info["year"] = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_YEAR) ?: ""
            info["date"] = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DATE) ?: ""
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                info["frameCount"] = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_FRAME_COUNT)?.toIntOrNull() ?: 0
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                info["sampleRate"] = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_SAMPLERATE)?.toIntOrNull() ?: 0
                info["bitsPerSample"] = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_BITS_PER_SAMPLE)?.toIntOrNull() ?: 0
            }
        } finally {
            ret.release()
        }

        val extractor = MediaExtractor()
        val tracks = mutableListOf<Map<String, Any?>>()
        try {
            extractor.setDataSource(path)
            for (i in 0 until extractor.trackCount) {
                val fmt = extractor.getTrackFormat(i)
                val tMime = fmt.getString(MediaFormat.KEY_MIME) ?: ""
                val track = mutableMapOf<String, Any?>("index" to i, "mime" to tMime)
                if (fmt.containsKey(MediaFormat.KEY_SAMPLE_RATE)) {
                    track["sampleRate"] = fmt.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                    info["sampleRate"] = fmt.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                }
                if (fmt.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) {
                    track["channels"] = fmt.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                    info["channels"] = fmt.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                }
                if (fmt.containsKey(MediaFormat.KEY_FRAME_RATE)) {
                    try {
                        val fps = fmt.getInteger(MediaFormat.KEY_FRAME_RATE)
                        track["fps"] = fps
                        info["fps"] = fps
                    } catch (_: Throwable) {
                        val fps = fmt.getFloat(MediaFormat.KEY_FRAME_RATE)
                        track["fps"] = fps
                        info["fps"] = fps
                    }
                }
                if (fmt.containsKey(MediaFormat.KEY_WIDTH)) {
                    track["width"] = fmt.getInteger(MediaFormat.KEY_WIDTH)
                }
                if (fmt.containsKey(MediaFormat.KEY_HEIGHT)) {
                    track["height"] = fmt.getInteger(MediaFormat.KEY_HEIGHT)
                }
                if (fmt.containsKey(MediaFormat.KEY_BIT_RATE)) {
                    track["bitrate"] = fmt.getInteger(MediaFormat.KEY_BIT_RATE)
                }
                tracks.add(track)
            }
        } finally {
            extractor.release()
        }
        info["tracks"] = tracks
        return info
    }

    private fun scaleBitmap(src: Bitmap, maxWidth: Int): Bitmap {
        if (src.width <= maxWidth) return src
        val h = ((src.height.toDouble() / src.width.toDouble()) * maxWidth).toInt().coerceAtLeast(1)
        return Bitmap.createScaledBitmap(src, maxWidth, h, true)
    }

    private fun extractFramePng(path: String, timeMs: Long, maxWidth: Int): ByteArray? {
        val ret = MediaMetadataRetriever()
        return try {
            ret.setDataSource(path)
            val raw = ret.getFrameAtTime(timeMs * 1000L, MediaMetadataRetriever.OPTION_CLOSEST_SYNC)
                ?: ret.getFrameAtTime(timeMs * 1000L)
                ?: return null
            val scaled = scaleBitmap(raw, maxWidth)
            val bos = ByteArrayOutputStream()
            scaled.compress(Bitmap.CompressFormat.PNG, 92, bos)
            if (scaled !== raw) scaled.recycle()
            raw.recycle()
            bos.toByteArray()
        } finally {
            ret.release()
        }
    }

    private fun formatTs(ms: Long): String {
        val s = (ms / 1000L).toInt()
        val m = s / 60
        val h = m / 60
        val sec = s % 60
        return if (h > 0) String.format(Locale.US, "%d:%02d:%02d", h, m % 60, sec)
        else String.format(Locale.US, "%02d:%02d", m % 60, sec)
    }

    private fun buildContactSheet(path: String, cols: Int, rows: Int, tileW: Int, showTs: Boolean): Map<String, Any?> {
        val ret = MediaMetadataRetriever()
        try {
            ret.setDataSource(path)
            val durationMs = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 1000L
            val vw = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)?.toIntOrNull() ?: 16
            val vh = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)?.toIntOrNull() ?: 9
            val tileH = ((tileW.toDouble() * vh.toDouble()) / vw.coerceAtLeast(1).toDouble()).toInt().coerceAtLeast(90)
            val gap = 6
            val count = cols * rows
            val sheetW = cols * tileW + (cols + 1) * gap
            val sheetH = rows * tileH + (rows + 1) * gap

            val sheet = Bitmap.createBitmap(sheetW, sheetH, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(sheet)
            canvas.drawColor(Color.parseColor("#11151C"))
            val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.argb(190, 0, 0, 0) }
            val txtPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.WHITE
                textSize = (tileW * 0.065f).coerceIn(12f, 22f)
                typeface = Typeface.MONOSPACE
            }

            for (i in 0 until count) {
                val frac = if (count == 1) 0.5 else (i + 0.5) / count.toDouble()
                val tMs = (durationMs * frac).toLong()
                val raw = ret.getFrameAtTime(tMs * 1000L, MediaMetadataRetriever.OPTION_CLOSEST_SYNC)
                val r = i / cols
                val c = i % cols
                val left = gap + c * (tileW + gap)
                val top = gap + r * (tileH + gap)
                if (raw != null) {
                    val dst = Rect(left, top, left + tileW, top + tileH)
                    canvas.drawBitmap(raw, null, dst, null)
                    raw.recycle()
                }
                if (showTs) {
                    val label = formatTs(tMs)
                    val tw = txtPaint.measureText(label)
                    val rect = RectF(left + 6f, top + tileH - txtPaint.textSize - 12f, left + tw + 16f, top + tileH - 4f)
                    canvas.drawRect(rect, bgPaint)
                    canvas.drawText(label, left + 11f, top + tileH - 9f, txtPaint)
                }
            }

            val out = newTempFile("contact_sheet", "png")
            FileOutputStream(out).use { sheet.compress(Bitmap.CompressFormat.PNG, 92, it) }
            val bytes = out.readBytes()
            sheet.recycle()
            return mapOf("path" to out.absolutePath, "width" to sheetW, "height" to sheetH, "bytes" to bytes)
        } finally {
            ret.release()
        }
    }

    private fun extractFramesForGif(path: String, startMs: Long, endMs: Long, fps: Int, maxW: Int): Map<String, Any?> {
        val ret = MediaMetadataRetriever()
        try {
            ret.setDataSource(path)
            val durationMs = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 1000L
            val s = startMs.coerceIn(0, durationMs)
            val e = endMs.coerceIn(s + 200, durationMs)
            val stepMs = (1000.0 / fps).toLong().coerceAtLeast(66L)
            val paths = mutableListOf<String>()
            var width = 0
            var height = 0
            var t = s
            var count = 0
            while (t <= e && count < 60) {
                val raw = ret.getFrameAtTime(t * 1000L, MediaMetadataRetriever.OPTION_CLOSEST_SYNC)
                    ?: ret.getFrameAtTime(t * 1000L)
                if (raw != null) {
                    val scaled = scaleBitmap(raw, maxW)
                    width = scaled.width
                    height = scaled.height
                    val out = newTempFile("gif_f_$count", "png")
                    FileOutputStream(out).use { scaled.compress(Bitmap.CompressFormat.PNG, 85, it) }
                    paths.add(out.absolutePath)
                    if (scaled !== raw) scaled.recycle()
                    raw.recycle()
                    count++
                }
                t += stepMs
            }
            return mapOf(
                "frames" to paths,
                "width" to width,
                "height" to height,
                "delayMs" to stepMs.toInt()
            )
        } finally {
            ret.release()
        }
    }

    private fun extractAudio(videoPath: String): Map<String, Any?> {
        val out = newTempFile("audio", "m4a")
        remuxTracks(videoPath, out, keepVideo = false, keepAudio = true, startMs = 0L, endMs = -1L)
        return mapOf("path" to out.absolutePath, "name" to out.name, "size" to out.length())
    }

    private fun muteVideo(videoPath: String): Map<String, Any?> {
        val out = newTempFile("muted", "mp4")
        remuxTracks(videoPath, out, keepVideo = true, keepAudio = false, startMs = 0L, endMs = -1L)
        return mapOf("path" to out.absolutePath, "name" to out.name, "size" to out.length())
    }

    private fun trimVideo(videoPath: String, startMs: Long, endMs: Long): Map<String, Any?> {
        val out = newTempFile("trimmed", "mp4")
        remuxTracks(videoPath, out, keepVideo = true, keepAudio = true, startMs = startMs, endMs = endMs)
        return mapOf("path" to out.absolutePath, "name" to out.name, "size" to out.length())
    }

    private fun remuxTracks(
        sourcePath: String,
        outFile: File,
        keepVideo: Boolean,
        keepAudio: Boolean,
        startMs: Long,
        endMs: Long
    ) {
        val extractor = MediaExtractor()
        val muxer = MediaMuxer(outFile.absolutePath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        var muxerStarted = false
        try {
            extractor.setDataSource(sourcePath)
            val indexMap = mutableMapOf<Int, Int>()
            var maxBuf = 1024 * 1024

            for (i in 0 until extractor.trackCount) {
                val fmt = extractor.getTrackFormat(i)
                val mime = fmt.getString(MediaFormat.KEY_MIME) ?: continue
                val isVid = mime.startsWith("video/")
                val isAud = mime.startsWith("audio/")
                if ((isVid && keepVideo) || (isAud && keepAudio)) {
                    extractor.selectTrack(i)
                    val dstTrack = muxer.addTrack(fmt)
                    indexMap[i] = dstTrack
                    if (fmt.containsKey(MediaFormat.KEY_MAX_INPUT_SIZE)) {
                        maxBuf = maxOf(maxBuf, fmt.getInteger(MediaFormat.KEY_MAX_INPUT_SIZE))
                    }
                }
            }
            if (indexMap.isEmpty()) {
                throw IllegalStateException("No matching ${if (keepVideo) "video" else "audio"} track found in file")
            }

            if (keepVideo) {
                val ret = MediaMetadataRetriever()
                try {
                    ret.setDataSource(sourcePath)
                    val rot = ret.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)?.toIntOrNull() ?: 0
                    muxer.setOrientationHint(rot)
                } finally {
                    ret.release()
                }
            }

            if (startMs > 0L) {
                extractor.seekTo(startMs * 1000L, MediaExtractor.SEEK_TO_CLOSEST_SYNC)
            }

            val startUs = if (startMs > 0L) startMs * 1000L else 0L
            val endUs = if (endMs > startMs) endMs * 1000L else Long.MAX_VALUE
            val buf = ByteBuffer.allocate(maxBuf)
            val info = MediaCodec.BufferInfo()
            var basePts = -1L

            muxer.start()
            muxerStarted = true

            while (true) {
                info.offset = 0
                info.size = extractor.readSampleData(buf, 0)
                if (info.size < 0) break
                val pts = extractor.sampleTime
                if (pts < startUs && endMs > 0) {
                    extractor.advance()
                    continue
                }
                if (pts > endUs) break
                val srcTrack = extractor.sampleTrackIndex
                val dstTrack = indexMap[srcTrack]
                if (dstTrack != null) {
                    if (basePts < 0L) basePts = pts
                    info.presentationTimeUs = (pts - basePts).coerceAtLeast(0L)
                    val sampleFlags = extractor.sampleFlags
                    info.flags = if ((sampleFlags and MediaExtractor.SAMPLE_FLAG_SYNC) != 0) {
                        MediaCodec.BUFFER_FLAG_KEY_FRAME
                    } else 0
                    muxer.writeSampleData(dstTrack, buf, info)
                }
                extractor.advance()
            }
        } finally {
            try { extractor.release() } catch (_: Throwable) {}
            if (muxerStarted) {
                try { muxer.stop() } catch (_: Throwable) {}
            }
            try { muxer.release() } catch (_: Throwable) {}
        }
    }

    private fun compressVideo(
        videoPath: String,
        maxHeight: Int,
        bitrateBps: Int,
        result: MethodChannel.Result
    ) {
        mainHandler.post {
            try {
                val out = newTempFile("compressed", "mp4")
                val encoderFactory = DefaultEncoderFactory.Builder(activity)
                    .setRequestedVideoEncoderSettings(
                        VideoEncoderSettings.Builder()
                            .setBitrate(bitrateBps)
                            .build()
                    )
                    .build()

                val listener = object : Transformer.Listener {
                    override fun onCompleted(composition: Composition, exportResult: ExportResult) {
                        activeTransformer = null
                        result.success(mapOf(
                            "path" to out.absolutePath,
                            "name" to out.name,
                            "size" to out.length(),
                            "durationMs" to exportResult.durationMs
                        ))
                    }

                    override fun onError(
                        composition: Composition,
                        exportResult: ExportResult,
                        exportException: ExportException
                    ) {
                        activeTransformer = null
                        result.error("COMPRESS_ERR", exportException.message ?: "Compression failed", null)
                    }
                }

                val transformer = Transformer.Builder(activity)
                    .setVideoMimeType(MimeTypes.VIDEO_H264)
                    .setAudioMimeType(MimeTypes.AUDIO_AAC)
                    .setEncoderFactory(encoderFactory)
                    .addListener(listener)
                    .build()

                activeTransformer = transformer
                val mediaItem = MediaItem.fromUri(Uri.fromFile(File(videoPath)))
                val effects = Effects(
                    ImmutableList.of(),
                    ImmutableList.of<Effect>(Presentation.createForHeight(maxHeight))
                )
                val edited = EditedMediaItem.Builder(mediaItem)
                    .setEffects(effects)
                    .build()
                transformer.start(edited, out.absolutePath)
            } catch (t: Throwable) {
                activeTransformer = null
                result.error("COMPRESS_ERR", t.message ?: t.toString(), null)
            }
        }
    }

    private fun burnSubtitles(
        videoPath: String,
        cues: List<Map<String, Any?>>,
        fontSizeSp: Float,
        textColor: Int,
        bgColor: Int,
        bottomMarginFrac: Float,
        result: MethodChannel.Result
    ) {
        mainHandler.post {
            try {
                val out = newTempFile("subtitled", "mp4")
                val meta = inspectMedia(videoPath)
                val rawW = (meta["width"] as? Int) ?: 720
                val rawH = (meta["height"] as? Int) ?: 1280
                val rot = (meta["rotation"] as? Int) ?: 0
                val vw = if (rot == 90 || rot == 270) rawH else rawW
                val vh = if (rot == 90 || rot == 270) rawW else rawH
                val overlayW = vw.coerceIn(320, 1280)
                val overlayH = (vh * 0.30f).toInt().coerceIn(100, 420)

                val parsedCues = cues.map {
                    Triple(
                        ((it["startMs"] as? Number) ?: 0).toLong() * 1000L,
                        ((it["endMs"] as? Number) ?: 0).toLong() * 1000L,
                        (it["text"] as? String) ?: ""
                    )
                }

                val transparentBmp = Bitmap.createBitmap(overlayW, overlayH, Bitmap.Config.ARGB_8888)
                val cacheBmp = Bitmap.createBitmap(overlayW, overlayH, Bitmap.Config.ARGB_8888)
                val cacheCanvas = Canvas(cacheBmp)
                val textPaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = textColor
                    textSize = (fontSizeSp * (overlayW / 540f)).coerceIn(16f, 68f)
                    typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
                }
                val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = bgColor }
                var lastText = ""

                val overlay = object : BitmapOverlay() {
                    override fun getBitmap(presentationTimeUs: Long): Bitmap {
                        val active = parsedCues.firstOrNull {
                            presentationTimeUs >= it.first && presentationTimeUs <= it.second
                        }?.third ?: ""
                        if (active.isEmpty()) return transparentBmp
                        if (active == lastText) return cacheBmp
                        lastText = active
                        cacheBmp.eraseColor(Color.TRANSPARENT)
                        val maxTextW = (overlayW * 0.88f).toInt()
                        val layout = StaticLayout.Builder.obtain(active, 0, active.length, textPaint, maxTextW)
                            .setAlignment(Layout.Alignment.ALIGN_CENTER)
                            .setIncludePad(false)
                            .build()
                        val boxW = (0 until layout.lineCount).maxOfOrNull { layout.getLineWidth(it) } ?: 0f
                        val padX = 20f
                        val padY = 12f
                        val left = (overlayW - boxW) / 2f - padX
                        val right = (overlayW + boxW) / 2f + padX
                        val bottom = overlayH - (overlayH * bottomMarginFrac).coerceAtLeast(8f)
                        val top = bottom - layout.height - padY * 2f
                        cacheCanvas.drawRoundRect(RectF(left, top, right, bottom), 8f, 8f, bgPaint)
                        cacheCanvas.save()
                        cacheCanvas.translate((overlayW - maxTextW) / 2f, top + padY)
                        layout.draw(cacheCanvas)
                        cacheCanvas.restore()
                        return cacheBmp
                    }
                }

                val listener = object : Transformer.Listener {
                    override fun onCompleted(composition: Composition, exportResult: ExportResult) {
                        activeTransformer = null
                        result.success(mapOf(
                            "path" to out.absolutePath,
                            "name" to out.name,
                            "size" to out.length()
                        ))
                    }

                    override fun onError(
                        composition: Composition,
                        exportResult: ExportResult,
                        exportException: ExportException
                    ) {
                        activeTransformer = null
                        result.error("BURN_ERR", exportException.message ?: "Subtitle burn-in failed", null)
                    }
                }

                val transformer = Transformer.Builder(activity)
                    .setVideoMimeType(MimeTypes.VIDEO_H264)
                    .setAudioMimeType(MimeTypes.AUDIO_AAC)
                    .addListener(listener)
                    .build()

                activeTransformer = transformer
                val mediaItem = MediaItem.fromUri(Uri.fromFile(File(videoPath)))
                val effects = Effects(
                    ImmutableList.of(),
                    ImmutableList.of<Effect>(OverlayEffect(ImmutableList.of<TextureOverlay>(overlay)))
                )
                val edited = EditedMediaItem.Builder(mediaItem)
                    .setEffects(effects)
                    .build()
                transformer.start(edited, out.absolutePath)
            } catch (t: Throwable) {
                activeTransformer = null
                result.error("BURN_ERR", t.message ?: t.toString(), null)
            }
        }
    }

    private fun decodeAudioToWav(path: String, maxSeconds: Int): Map<String, Any?> {
        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        val out = newTempFile("decoded", "wav")
        try {
            extractor.setDataSource(path)
            var audioTrack = -1
            var format: MediaFormat? = null
            for (i in 0 until extractor.trackCount) {
                val fmt = extractor.getTrackFormat(i)
                val mime = fmt.getString(MediaFormat.KEY_MIME) ?: ""
                if (mime.startsWith("audio/")) {
                    audioTrack = i
                    format = fmt
                    break
                }
            }
            if (audioTrack < 0 || format == null) {
                throw IllegalStateException("No audio track found in file")
            }
            extractor.selectTrack(audioTrack)
            val mime = format.getString(MediaFormat.KEY_MIME)!!
            var sampleRate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            var channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
            val durationUs = if (format.containsKey(MediaFormat.KEY_DURATION)) {
                format.getLong(MediaFormat.KEY_DURATION)
            } else maxSeconds * 1_000_000L
            val maxUs = maxSeconds * 1_000_000L

            codec = MediaCodec.createDecoderByType(mime)
            codec.configure(format, null, null, 0)
            codec.start()

            val fos = FileOutputStream(out)
            fos.write(ByteArray(44)) // placeholder WAV header
            var totalBytes = 0L
            var inputDone = false
            var outputDone = false
            val info = MediaCodec.BufferInfo()
            val maxTotalBytes = maxSeconds.toLong() * sampleRate.toLong() * channels.toLong() * 2L

            while (!outputDone && totalBytes < maxTotalBytes) {
                if (!inputDone) {
                    val inIdx = codec.dequeueInputBuffer(10_000)
                    if (inIdx >= 0) {
                        val inBuf = codec.getInputBuffer(inIdx)!!
                        val sampleSize = extractor.readSampleData(inBuf, 0)
                        val pts = extractor.sampleTime
                        if (sampleSize < 0 || pts > maxUs) {
                            codec.queueInputBuffer(inIdx, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                            inputDone = true
                        } else {
                            codec.queueInputBuffer(inIdx, 0, sampleSize, pts, 0)
                            extractor.advance()
                        }
                    }
                }
                val outIdx = codec.dequeueOutputBuffer(info, 10_000)
                if (outIdx == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    val outFmt = codec.outputFormat
                    if (outFmt.containsKey(MediaFormat.KEY_SAMPLE_RATE)) {
                        sampleRate = outFmt.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                    }
                    if (outFmt.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) {
                        channels = outFmt.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                    }
                } else if (outIdx >= 0) {
                    if (info.size > 0) {
                        val outBuf = codec.getOutputBuffer(outIdx)!!
                        val chunk = ByteArray(info.size)
                        outBuf.get(chunk)
                        outBuf.clear()
                        fos.write(chunk)
                        totalBytes += chunk.size
                    }
                    codec.releaseOutputBuffer(outIdx, false)
                    if ((info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                        outputDone = true
                    }
                }
            }
            fos.flush()
            fos.close()

            writeWavHeader(out, sampleRate, channels, totalBytes)
            return mapOf(
                "path" to out.absolutePath,
                "sampleRate" to sampleRate,
                "channels" to channels,
                "pcmBytes" to totalBytes,
                "durationMs" to (if (sampleRate > 0 && channels > 0) (totalBytes * 1000L) / (sampleRate * channels * 2L) else durationUs / 1000L)
            )
        } finally {
            try { codec?.stop() } catch (_: Throwable) {}
            try { codec?.release() } catch (_: Throwable) {}
            try { extractor.release() } catch (_: Throwable) {}
        }
    }

    private fun writeWavHeader(file: File, sampleRate: Int, channels: Int, dataSize: Long) {
        val byteRate = sampleRate * channels * 2
        val blockAlign = (channels * 2).toShort()
        val buf = ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN)
        buf.put("RIFF".toByteArray())
        buf.putInt((36 + dataSize).toInt())
        buf.put("WAVE".toByteArray())
        buf.put("fmt ".toByteArray())
        buf.putInt(16)
        buf.putShort(1) // PCM
        buf.putShort(channels.toShort())
        buf.putInt(sampleRate)
        buf.putInt(byteRate)
        buf.putShort(blockAlign)
        buf.putShort(16)
        buf.put("data".toByteArray())
        buf.putInt(dataSize.toInt())
        RandomAccessFile(file, "rw").use { raf ->
            raf.seek(0)
            raf.write(buf.array())
        }
    }

    private fun requestMicPermission(result: MethodChannel.Result) {
        val ok = ContextCompat.checkSelfPermission(activity, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED
        if (ok) {
            result.success(true)
        } else {
            pendingPermResult = result
            ActivityCompat.requestPermissions(activity, arrayOf(Manifest.permission.RECORD_AUDIO), REQ_PERM_MIC)
        }
    }

    private fun startVoiceRecord(result: MethodChannel.Result) {
        if (ContextCompat.checkSelfPermission(activity, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            return result.error("PERM", "Microphone permission required", null)
        }
        stopVoiceRecorderQuiet()
        val dir = File(activity.filesDir, "voice_memos").apply { mkdirs() }
        val stamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.US).format(Date())
        val out = File(dir, "memo_$stamp.m4a")
        val rec = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            MediaRecorder(activity)
        } else {
            @Suppress("DEPRECATION")
            MediaRecorder()
        }
        rec.apply {
            setAudioSource(MediaRecorder.AudioSource.MIC)
            setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            setAudioSamplingRate(44_100)
            setAudioEncodingBitRate(128_000)
            setOutputFile(out.absolutePath)
            prepare()
            start()
        }
        voiceRecorder = rec
        voiceOutputFile = out
        voicePaused = false
        voiceStartMs = System.currentTimeMillis()
        result.success(mapOf("path" to out.absolutePath, "name" to out.name))
    }

    private fun pauseVoiceRecord(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            voiceRecorder?.pause()
            voicePaused = true
        }
        result.success(voicePaused)
    }

    private fun resumeVoiceRecord(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            voiceRecorder?.resume()
            voicePaused = false
        }
        result.success(!voicePaused)
    }

    private fun stopVoiceRecord(result: MethodChannel.Result) {
        val out = voiceOutputFile
        try {
            voiceRecorder?.stop()
        } catch (_: Throwable) {}
        stopVoiceRecorderQuiet()
        if (out != null && out.exists() && out.length() > 0) {
            result.success(mapOf("path" to out.absolutePath, "name" to out.name, "size" to out.length()))
        } else {
            result.success(null)
        }
    }

    private fun stopVoiceRecorderQuiet() {
        try { voiceRecorder?.reset() } catch (_: Throwable) {}
        try { voiceRecorder?.release() } catch (_: Throwable) {}
        voiceRecorder = null
        voicePaused = false
        voiceStartMs = 0L
    }

    private fun listLocalDir(name: String): List<Map<String, Any?>> {
        val dir = File(activity.filesDir, name)
        if (!dir.exists()) return emptyList()
        return dir.listFiles()
            ?.filter { it.isFile && it.length() > 0 }
            ?.sortedByDescending { it.lastModified() }
            ?.map {
                mapOf(
                    "path" to it.absolutePath,
                    "name" to it.name,
                    "size" to it.length(),
                    "modifiedMs" to it.lastModified()
                )
            } ?: emptyList()
    }

    private fun playAudio(path: String, result: MethodChannel.Result) {
        stopAudio()
        val mp = MediaPlayer()
        mp.setDataSource(path)
        mp.prepare()
        mp.start()
        mp.setOnCompletionListener {
            mainHandler.post { channel.invokeMethod("onAudioComplete", path) }
        }
        mediaPlayer = mp
        playingPath = path
        result.success(mapOf("durationMs" to mp.duration))
    }

    private fun stopAudio() {
        try { mediaPlayer?.stop() } catch (_: Throwable) {}
        try { mediaPlayer?.release() } catch (_: Throwable) {}
        mediaPlayer = null
        playingPath = null
    }

    private fun requestScreenRecord(params: Map<String, Any?>, result: MethodChannel.Result) {
        pendingScreenParams = params
        pendingScreenResult = result
        val mpm = activity.getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
        activity.startActivityForResult(mpm.createScreenCaptureIntent(), REQ_SCREEN_CAPTURE)
    }

    private fun startSpeechDictation(locale: String, result: MethodChannel.Result) {
        if (ContextCompat.checkSelfPermission(activity, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            return result.error("PERM", "Microphone permission required", null)
        }
        if (!SpeechRecognizer.isRecognitionAvailable(activity)) {
            return result.error("UNAVAILABLE", "No Android SpeechRecognizer service available on this device", null)
        }
        mainHandler.post {
            try {
                speechRecognizer?.destroy()
                val sr = SpeechRecognizer.createSpeechRecognizer(activity)
                sr.setRecognitionListener(object : RecognitionListener {
                    override fun onReadyForSpeech(params: Bundle?) {}
                    override fun onBeginningOfSpeech() {}
                    override fun onRmsChanged(rmsdB: Float) {}
                    override fun onBufferReceived(buffer: ByteArray?) {}
                    override fun onEndOfSpeech() {}
                    override fun onError(error: Int) {
                        channel.invokeMethod("onSpeechError", error)
                    }
                    override fun onResults(results: Bundle?) {
                        val list = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        val text = list?.firstOrNull() ?: ""
                        channel.invokeMethod("onSpeechResult", mapOf("text" to text, "final" to true))
                    }
                    override fun onPartialResults(partialResults: Bundle?) {
                        val list = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        val text = list?.firstOrNull() ?: ""
                        channel.invokeMethod("onSpeechResult", mapOf("text" to text, "final" to false))
                    }
                    override fun onEvent(eventType: Int, params: Bundle?) {}
                })
                val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                    putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE, locale)
                }
                speechRecognizer = sr
                sr.startListening(intent)
                result.success(true)
            } catch (t: Throwable) {
                result.error("SPEECH_ERR", t.message ?: t.toString(), null)
            }
        }
    }

    fun dispose() {
        stopVoiceRecorderQuiet()
        stopAudio()
        try { speechRecognizer?.destroy() } catch (_: Throwable) {}
        activeTransformer?.cancel()
        executor.shutdownNow()
    }
}
