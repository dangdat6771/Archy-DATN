package com.archy.student_app

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioRecord
import android.media.MediaRecorder
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.abs
import kotlin.math.sqrt

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.archy.student_app/voice"
        private const val REQ_RECORD_AUDIO = 2026
        private const val SAMPLE_RATE = 16000
    }

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var audioRecord: AudioRecord? = null
    private var recordingThread: Thread? = null
    private val isRecording = AtomicBoolean(false)
    private var currentOutputFile: File? = null
    private var recordingStartMs: Long = 0L

    @Volatile
    private var currentAmplitude: Double = 0.0

    @Volatile
    private var maxAmplitude: Double = 0.0

    @Volatile
    private var voiceFrameCount: Int = 0

    @Volatile
    private var totalFrameCount: Int = 0

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call: MethodCall, result: MethodChannel.Result ->
                when (call.method) {
                    "ensurePermission" -> {
                        if (hasMicPermission()) {
                            result.success(true)
                        } else {
                            pendingPermissionResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.RECORD_AUDIO),
                                REQ_RECORD_AUDIO
                            )
                        }
                    }
                    "startRecording" -> {
                        if (!hasMicPermission()) {
                            result.error("PERMISSION_DENIED", "Chưa cấp quyền Microphone", null)
                            return@setMethodCallHandler
                        }
                        val path = startWavRecording()
                        if (path != null) {
                            result.success(
                                mapOf(
                                    "started" to true,
                                    "filePath" to path
                                )
                            )
                        } else {
                            result.error("RECORDER_INIT_FAILED", "Không thể khởi tạo Microphone", null)
                        }
                    }
                    "getAmplitude" -> {
                        result.success(
                            mapOf(
                                "amplitude" to currentAmplitude,
                                "maxAmplitude" to maxAmplitude,
                                "isRecording" to isRecording.get()
                            )
                        )
                    }
                    "stopRecording" -> {
                        val info = stopWavRecording()
                        result.success(info)
                    }
                    "cancelRecording" -> {
                        cancelWavRecording()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasMicPermission(): Boolean {
        return ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.RECORD_AUDIO
        ) == PackageManager.PERMISSION_GRANTED
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_RECORD_AUDIO) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    private fun enableBluetoothHeadsetMicIfNeeded() {
        try {
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
            if (audioManager.isBluetoothScoAvailableOffCall) {
                @Suppress("DEPRECATION")
                audioManager.startBluetoothSco()
                @Suppress("DEPRECATION")
                audioManager.isBluetoothScoOn = true
            }
        } catch (_: Exception) {
        }
    }

    private fun restoreAudioOutputRouting() {
        try {
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
            @Suppress("DEPRECATION")
            if (audioManager.isBluetoothScoOn) {
                @Suppress("DEPRECATION")
                audioManager.isBluetoothScoOn = false
                @Suppress("DEPRECATION")
                audioManager.stopBluetoothSco()
            }
            audioManager.mode = AudioManager.MODE_NORMAL
        } catch (_: Exception) {
        }
    }

    private fun startWavRecording(): String? {
        stopWavRecording()

        val channelConfig = AudioFormat.CHANNEL_IN_MONO
        val audioFormat = AudioFormat.ENCODING_PCM_16BIT
        val minBufSize = AudioRecord.getMinBufferSize(SAMPLE_RATE, channelConfig, audioFormat)
        if (minBufSize == AudioRecord.ERROR || minBufSize == AudioRecord.ERROR_BAD_VALUE) {
            return null
        }
        val bufferSize = maxOf(minBufSize * 2, 4096)

        return try {
            enableBluetoothHeadsetMicIfNeeded()

            val recorder = try {
                AudioRecord(
                    MediaRecorder.AudioSource.VOICE_RECOGNITION,
                    SAMPLE_RATE,
                    channelConfig,
                    audioFormat,
                    bufferSize
                )
            } catch (_: Exception) {
                AudioRecord(
                    MediaRecorder.AudioSource.MIC,
                    SAMPLE_RATE,
                    channelConfig,
                    audioFormat,
                    bufferSize
                )
            }

            if (recorder.state != AudioRecord.STATE_INITIALIZED) {
                recorder.release()
                restoreAudioOutputRouting()
                return null
            }

            val outFile = File(cacheDir, "archy_rec_${System.currentTimeMillis()}.wav")
            currentOutputFile = outFile
            currentAmplitude = 0.0
            maxAmplitude = 0.0
            voiceFrameCount = 0
            totalFrameCount = 0
            recordingStartMs = System.currentTimeMillis()

            recorder.startRecording()
            audioRecord = recorder
            isRecording.set(true)

            recordingThread = Thread {
                writeWavDataToFile(outFile, bufferSize)
            }.apply {
                name = "ArchyWavRecorder"
                start()
            }

            outFile.absolutePath
        } catch (e: Exception) {
            restoreAudioOutputRouting()
            null
        }
    }

    private fun writeWavDataToFile(outFile: File, bufferSize: Int) {
        var totalAudioLen = 0L
        val shortBuffer = ShortArray(bufferSize / 2)

        try {
            FileOutputStream(outFile).use { fos ->
                // Ghi 44-byte WAV header tạm thời
                fos.write(ByteArray(44))

                while (isRecording.get()) {
                    val recorder = audioRecord ?: break
                    val readCount = recorder.read(shortBuffer, 0, shortBuffer.size)
                    if (readCount > 0) {
                        var sumSquares = 0.0
                        var peak = 0
                        val byteBuf = ByteBuffer.allocate(readCount * 2).order(ByteOrder.LITTLE_ENDIAN)
                        for (i in 0 until readCount) {
                            val sample = shortBuffer[i].toInt()
                            val absSample = abs(sample)
                            if (absSample > peak) peak = absSample
                            sumSquares += (sample * sample).toDouble()
                            byteBuf.putShort(shortBuffer[i])
                        }
                        fos.write(byteBuf.array())
                        totalAudioLen += readCount * 2

                        val rms = sqrt(sumSquares / readCount) / 32768.0
                        val normalized = (rms * 4.5).coerceIn(0.0, 1.0)
                        currentAmplitude = normalized
                        if (normalized > maxAmplitude) {
                            maxAmplitude = normalized
                        }
                        totalFrameCount++
                        if (normalized > 0.035 || peak > 750) {
                            voiceFrameCount++
                        }
                    }
                }
            }

            // Cập nhật RIFF WAV header với kích thước thực tế
            updateWavHeader(outFile, totalAudioLen)
        } catch (_: Exception) {
        }
    }

    private fun updateWavHeader(wavFile: File, totalAudioLen: Long) {
        if (!wavFile.exists()) return
        val totalDataLen = totalAudioLen + 36
        val channels = 1
        val byteRate = (SAMPLE_RATE * 16 * channels / 8).toLong()

        val header = ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN)
        header.put("RIFF".toByteArray(Charsets.US_ASCII))
        header.putInt(totalDataLen.toInt())
        header.put("WAVE".toByteArray(Charsets.US_ASCII))
        header.put("fmt ".toByteArray(Charsets.US_ASCII))
        header.putInt(16) // Subchunk1Size (16 for PCM)
        header.putShort(1.toShort()) // AudioFormat (1 = PCM)
        header.putShort(channels.toShort())
        header.putInt(SAMPLE_RATE)
        header.putInt(byteRate.toInt())
        header.putShort((channels * 16 / 8).toShort()) // BlockAlign
        header.putShort(16.toShort()) // BitsPerSample
        header.put("data".toByteArray(Charsets.US_ASCII))
        header.putInt(totalAudioLen.toInt())

        RandomAccessFile(wavFile, "rw").use { raf ->
            raf.seek(0)
            raf.write(header.array())
        }
    }

    private fun stopWavRecording(): Map<String, Any?> {
        val wasRecording = isRecording.getAndSet(false)
        try {
            recordingThread?.join(800)
        } catch (_: Exception) {
        }
        recordingThread = null

        try {
            audioRecord?.apply {
                if (state == AudioRecord.STATE_INITIALIZED) {
                    try {
                        stop()
                    } catch (_: Exception) {
                    }
                }
                release()
            }
        } catch (_: Exception) {
        }
        audioRecord = null
        currentAmplitude = 0.0
        restoreAudioOutputRouting()

        val file = currentOutputFile
        val durationMs = if (recordingStartMs > 0) {
            (System.currentTimeMillis() - recordingStartMs).coerceAtLeast(0L)
        } else {
            0L
        }

        if (!wasRecording || file == null || !file.exists()) {
            return mapOf(
                "filePath" to null,
                "fileSize" to 0,
                "durationMs" to durationMs,
                "maxAmplitude" to maxAmplitude,
                "hasVoice" to false
            )
        }

        val hasVoice = voiceFrameCount >= 2 || maxAmplitude >= 0.04
        return mapOf(
            "filePath" to file.absolutePath,
            "fileSize" to file.length(),
            "durationMs" to durationMs,
            "maxAmplitude" to maxAmplitude,
            "voiceFrames" to voiceFrameCount,
            "totalFrames" to totalFrameCount,
            "hasVoice" to hasVoice
        )
    }

    private fun cancelWavRecording() {
        val file = currentOutputFile
        stopWavRecording()
        try {
            if (file != null && file.exists()) {
                file.delete()
            }
        } catch (_: Exception) {
        }
        currentOutputFile = null
    }

    override fun onDestroy() {
        cancelWavRecording()
        super.onDestroy()
    }
}
