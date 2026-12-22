package com.samirkahlawy.moamenpro

import android.content.Context
import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.PI
import kotlin.math.sin

/** Creates compact original alarm tones on first use; generated WAVs stay in cache. */
object AlarmToneGenerator {
    private const val SAMPLE_RATE = 22050
    private data class Note(val hz: Double, val millis: Int)

    private fun notes(toneId: String): List<Note> = when (toneId) {
        "dawn" -> listOf(
            Note(523.25, 260), Note(0.0, 90), Note(659.25, 260),
            Note(0.0, 90), Note(783.99, 420), Note(0.0, 180),
            Note(659.25, 260), Note(0.0, 90), Note(783.99, 520)
        )
        "bells" -> listOf(
            Note(880.0, 300), Note(1174.66, 420), Note(0.0, 140),
            Note(880.0, 300), Note(1174.66, 520), Note(0.0, 180),
            Note(987.77, 300), Note(1318.51, 520)
        )
        else -> listOf(
            Note(659.25, 170), Note(0.0, 70), Note(783.99, 170),
            Note(0.0, 70), Note(932.33, 210), Note(0.0, 90),
            Note(1046.50, 250), Note(0.0, 100), Note(1318.51, 360),
            Note(0.0, 120), Note(1046.50, 220), Note(1318.51, 420)
        )
    }

    fun getFile(context: Context, toneId: String): File? {
        if (toneId !in setOf("dawn", "bells", "pulse")) return null
        val directory = File(context.cacheDir, "alarm_tones")
        if (!directory.exists() && !directory.mkdirs()) return null
        val output = File(directory, "$toneId-v1.wav")
        if (output.exists() && output.length() > 44) return output
        return try {
            writeWave(output, notes(toneId))
            output.takeIf { it.exists() && it.length() > 44 }
        } catch (_: Exception) {
            output.delete()
            null
        }
    }

    private fun writeWave(file: File, sequence: List<Note>) {
        val pcm = ArrayList<Short>()
        for (note in sequence) {
            val count = SAMPLE_RATE * note.millis / 1000
            for (index in 0 until count) {
                if (note.hz <= 0.0) {
                    pcm.add(0)
                    continue
                }
                val envelope = minOf(
                    1.0,
                    index / (SAMPLE_RATE * 0.018),
                    (count - index) / (SAMPLE_RATE * 0.045)
                ).coerceAtLeast(0.0)
                val sample = sin(2.0 * PI * note.hz * index / SAMPLE_RATE) *
                    envelope * 0.42 * Short.MAX_VALUE
                pcm.add(sample.toInt().toShort())
            }
        }

        val dataSize = pcm.size * 2
        val header = ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN).apply {
            put("RIFF".toByteArray(Charsets.US_ASCII))
            putInt(36 + dataSize)
            put("WAVE".toByteArray(Charsets.US_ASCII))
            put("fmt ".toByteArray(Charsets.US_ASCII))
            putInt(16)
            putShort(1)
            putShort(1)
            putInt(SAMPLE_RATE)
            putInt(SAMPLE_RATE * 2)
            putShort(2)
            putShort(16)
            put("data".toByteArray(Charsets.US_ASCII))
            putInt(dataSize)
        }

        RandomAccessFile(file, "rw").use { output ->
            output.setLength(0)
            output.write(header.array())
            val chunk = ByteBuffer.allocate(8192).order(ByteOrder.LITTLE_ENDIAN)
            for (sample in pcm) {
                if (chunk.remaining() < 2) {
                    output.write(chunk.array(), 0, chunk.position())
                    chunk.clear()
                }
                chunk.putShort(sample)
            }
            if (chunk.position() > 0) output.write(chunk.array(), 0, chunk.position())
        }
    }
}
