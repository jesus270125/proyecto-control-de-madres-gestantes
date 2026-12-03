package com.example.control_gestantes

import android.content.ActivityNotFoundException
import android.content.Intent
import android.app.Activity
import android.media.MediaPlayer
import android.provider.CalendarContract
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var voicePlayer: MediaPlayer? = null
    private var voiceResult: MethodChannel.Result? = null
    private var pendingPdf: ByteArray? = null
    private var pendingPdfResult: MethodChannel.Result? = null
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rimaykullayki/quechua")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "stop" -> {
                        finishVoice()
                        result.success(null)
                    }
                    "play" -> {
                        val id = call.argument<String>("id")
                        if (id == null || !id.matches(Regex("[0-9a-f]{1,8}"))) {
                            result.error("VOICE", "Audio no disponible", null)
                            return@setMethodCallHandler
                        }
                        finishVoice()
                        val player = MediaPlayer()
                        voicePlayer = player
                        voiceResult = result
                        try {
                            assets.openFd("flutter_assets/assets/quechua/$id.mp3").use {
                                player.setDataSource(it.fileDescriptor, it.startOffset, it.length)
                            }
                            val volume = call.argument<Double>("volume")?.toFloat()?.coerceIn(0f, 1f) ?: 1f
                            player.setVolume(volume, volume)
                            player.setOnPreparedListener { if (voicePlayer === it) it.start() }
                            player.setOnCompletionListener { if (voicePlayer === it) finishVoice(completed = true) }
                            player.setOnErrorListener { source, _, _ ->
                                if (voicePlayer === source) finishVoice(error = true)
                                true
                            }
                            player.prepareAsync()
                        } catch (e: Exception) {
                            finishVoice(error = true)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rimaykullayki/files")
            .setMethodCallHandler { call, result ->
                if (call.method != "savePdf") { result.notImplemented(); return@setMethodCallHandler }
                val bytes = call.argument<ByteArray>("bytes")
                if (bytes == null || pendingPdfResult != null) { result.error("UNAVAILABLE", "No se pudo guardar el archivo", null); return@setMethodCallHandler }
                pendingPdf = bytes
                pendingPdfResult = result
                val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
                    .setType("application/pdf").putExtra(Intent.EXTRA_TITLE, "carne-prenatal.pdf")
                try { startActivityForResult(intent, 7251) }
                catch (e: ActivityNotFoundException) { pendingPdf = null; pendingPdfResult = null; result.error("NO_DOCUMENTS", "No hay selector de archivos", null) }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rimaykullayki/calendar")
            .setMethodCallHandler { call, result ->
                if (call.method != "addEvent") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val start = call.argument<Number>("start")?.toLong()
                if (start == null) {
                    result.error("INVALID_DATE", "Fecha no válida", null)
                    return@setMethodCallHandler
                }
                val intent = Intent(Intent.ACTION_INSERT).setData(CalendarContract.Events.CONTENT_URI)
                    .putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, start)
                    .putExtra(CalendarContract.EXTRA_EVENT_END_TIME, start + 30 * 60 * 1000L)
                    .putExtra(CalendarContract.Events.TITLE, call.argument<String>("title") ?: "Recordatorio de salud")
                if (call.argument<Boolean>("daily") == true) {
                    intent.putExtra(CalendarContract.Events.RRULE, "FREQ=DAILY")
                }
                try {
                    startActivity(intent)
                    result.success(true)
                } catch (e: ActivityNotFoundException) {
                    result.error("NO_CALENDAR", "No hay aplicación de calendario disponible", null)
                }
            }
    }

    private fun finishVoice(error: Boolean = false, completed: Boolean = false) {
        val player = voicePlayer
        val callback = voiceResult
        voicePlayer = null
        voiceResult = null
        player?.release()
        if (error) callback?.error("VOICE", "Audio no disponible", null)
        else callback?.success(completed)
    }

    override fun onStop() {
        finishVoice()
        super.onStop()
    }

    @Deprecated("Deprecated in Android")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 7251) return
        val callback = pendingPdfResult
        val bytes = pendingPdf
        pendingPdfResult = null
        pendingPdf = null
        if (resultCode != Activity.RESULT_OK || data?.data == null || bytes == null) { callback?.success(false); return }
        try {
            val stream = contentResolver.openOutputStream(data.data!!) ?: throw IllegalStateException("Archivo no disponible")
            stream.use { it.write(bytes) }
            callback?.success(true)
        } catch (e: Exception) { callback?.error("SAVE_FAILED", "No se pudo guardar el archivo", null) }
    }
}
