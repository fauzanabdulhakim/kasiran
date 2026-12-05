package com.zantech.kasiran

import android.Manifest
import android.app.DownloadManager
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.content.BroadcastReceiver
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.Settings
import androidx.core.content.ContextCompat
import androidx.core.content.IntentCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.concurrent.atomic.AtomicBoolean

class MainActivity : FlutterFragmentActivity() {
    private val channelName = "kasiran/bluetooth"
    private val mainHandler = Handler(Looper.getMainLooper())
    private var discoveryReceiver: BroadcastReceiver? = null
    private var scanTimeoutRunnable: Runnable? = null

    private fun cleanupDiscovery(adapter: BluetoothAdapter?) {
        scanTimeoutRunnable?.let { mainHandler.removeCallbacks(it) }
        scanTimeoutRunnable = null
        try {
            if (adapter != null && adapter.isDiscovering) {
                adapter.cancelDiscovery()
            }
        } catch (_: Exception) {}
        discoveryReceiver?.let { receiver ->
            try {
                unregisterReceiver(receiver)
            } catch (_: Exception) {}
        }
        discoveryReceiver = null
    }

    override fun onDestroy() {
        val manager = getSystemService(BLUETOOTH_SERVICE) as? BluetoothManager
        cleanupDiscovery(manager?.adapter)
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAndroidSdkInt" -> {
                        try {
                            result.success(Build.VERSION.SDK_INT)
                        } catch (e: Exception) {
                            result.error("ERROR", e.message, null)
                        }
                    }
                    "getBondedDevices" -> {
                        try {
                            val manager = getSystemService(BLUETOOTH_SERVICE) as BluetoothManager
                            val adapter = manager.adapter

                            if (adapter == null || !adapter.isEnabled) {
                                result.success(emptyList<Map<String, String>>())
                                return@setMethodCallHandler
                            }

                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                                val granted = ContextCompat.checkSelfPermission(
                                    this,
                                    Manifest.permission.BLUETOOTH_CONNECT
                                ) == PackageManager.PERMISSION_GRANTED
                                if (!granted) {
                                    result.error(
                                        "PERMISSION_DENIED",
                                        "BLUETOOTH_CONNECT tidak diizinkan",
                                        null
                                    )
                                    return@setMethodCallHandler
                                }
                            }

                            val bonded = adapter.bondedDevices
                            val list = bonded.map { device ->
                                mapOf(
                                    "name" to (device.name ?: "Unknown"),
                                    "address" to device.address
                                )
                            }
                            result.success(list)
                        } catch (e: Exception) {
                            result.error("ERROR", e.message, null)
                        }
                    }
                    "scanDevices" -> {
                        val replied = AtomicBoolean(false)
                        val manager = getSystemService(BLUETOOTH_SERVICE) as BluetoothManager
                        val adapter: BluetoothAdapter? = manager.adapter

                        fun safeReplySuccess(data: List<Map<String, String>>) {
                            if (replied.compareAndSet(false, true)) {
                                result.success(data)
                            }
                        }

                        fun safeReplyError(code: String, message: String?) {
                            if (replied.compareAndSet(false, true)) {
                                result.error(code, message, null)
                            }
                        }

                        try {
                            if (adapter == null || !adapter.isEnabled) {
                                safeReplySuccess(emptyList())
                                return@setMethodCallHandler
                            }

                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                                val scanGranted = ContextCompat.checkSelfPermission(
                                    this,
                                    Manifest.permission.BLUETOOTH_SCAN
                                ) == PackageManager.PERMISSION_GRANTED
                                val connectGranted = ContextCompat.checkSelfPermission(
                                    this,
                                    Manifest.permission.BLUETOOTH_CONNECT
                                ) == PackageManager.PERMISSION_GRANTED
                                if (!scanGranted) {
                                    safeReplyError("PERMISSION_DENIED", "BLUETOOTH_SCAN tidak diizinkan")
                                    return@setMethodCallHandler
                                }
                                if (!connectGranted) {
                                    safeReplyError("PERMISSION_DENIED", "BLUETOOTH_CONNECT tidak diizinkan")
                                    return@setMethodCallHandler
                                }
                            }

                            // Bersihkan sesi discovery sebelumnya beserta timer lama
                            cleanupDiscovery(adapter)

                            val found = mutableListOf<Map<String, String>>()
                            val seen = HashSet<String>()

                            discoveryReceiver = object : BroadcastReceiver() {
                                override fun onReceive(context: Context?, intent: Intent?) {
                                    if (intent == null) return
                                    if (BluetoothDevice.ACTION_FOUND == intent.action) {
                                        val device = IntentCompat.getParcelableExtra(
                                            intent,
                                            BluetoothDevice.EXTRA_DEVICE,
                                            BluetoothDevice::class.java
                                        )
                                        if (device != null) {
                                            val address = device.address ?: return
                                            if (seen.add(address)) {
                                                val name = try {
                                                    device.name ?: "Unknown"
                                                } catch (_: SecurityException) {
                                                    "Unknown"
                                                }
                                                found.add(mapOf("name" to name, "address" to address))
                                            }
                                        }
                                    }
                                }
                            }

                            ContextCompat.registerReceiver(
                                this,
                                discoveryReceiver,
                                IntentFilter(BluetoothDevice.ACTION_FOUND),
                                ContextCompat.RECEIVER_EXPORTED
                            )

                            val started = adapter.startDiscovery()
                            if (!started) {
                                cleanupDiscovery(adapter)
                                safeReplySuccess(emptyList())
                                return@setMethodCallHandler
                            }

                            // Jadwalkan penghentian discovery hanya jika startDiscovery berhasil
                            val timeoutTask = Runnable {
                                cleanupDiscovery(adapter)
                                safeReplySuccess(found)
                            }
                            scanTimeoutRunnable = timeoutTask
                            mainHandler.postDelayed(timeoutTask, 8000L)
                        } catch (e: Exception) {
                            cleanupDiscovery(adapter)
                            safeReplyError("ERROR", e.message)
                        }
                    }
                    "pairDevice" -> {
                        val address = call.argument<String>("address")
                        try {
                            if (address.isNullOrEmpty()) {
                                result.error("ARG_ERROR", "address wajib diisi", null)
                                return@setMethodCallHandler
                            }
                            val manager = getSystemService(BLUETOOTH_SERVICE) as BluetoothManager
                            val adapter: BluetoothAdapter? = manager.adapter
                            if (adapter == null || !adapter.isEnabled) {
                                result.success(false)
                                return@setMethodCallHandler
                            }
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                                val connectGranted = ContextCompat.checkSelfPermission(
                                    this,
                                    Manifest.permission.BLUETOOTH_CONNECT
                                ) == PackageManager.PERMISSION_GRANTED
                                if (!connectGranted) {
                                    result.error("PERMISSION_DENIED", "BLUETOOTH_CONNECT tidak diizinkan", null)
                                    return@setMethodCallHandler
                                }
                            }
                            val device = adapter.getRemoteDevice(address)
                            val ok = device.createBond()
                            result.success(ok)
                        } catch (e: Exception) {
                            result.error("ERROR", e.message, null)
                        }
                    }
                    "openBluetoothSettings" -> {
                        try {
                            val intent = Intent(Settings.ACTION_BLUETOOTH_SETTINGS)
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // Channel suara untuk bunyi beep pemindaian barcode
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kasiran/sound")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "beep" -> {
                        try {
                            val tone = ToneGenerator(AudioManager.STREAM_MUSIC, 100)
                            tone.startTone(ToneGenerator.TONE_PROP_BEEP, 150)
                            mainHandler.postDelayed({
                                try { tone.release() } catch (_: Exception) {}
                            }, 200)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // Channel ekspor laporan ke folder publik Download/KasiranPOS (patuh Scoped Storage Android 10-16)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kasiran/export")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveToDownloads" -> {
                        val sourcePath = call.argument<String>("sourcePath")
                        val fileName = call.argument<String>("fileName")
                        val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                        if (sourcePath.isNullOrBlank() || fileName.isNullOrBlank()) {
                            result.error("ARG_ERROR", "sourcePath dan fileName wajib diisi", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val sourceFile = File(sourcePath)
                            if (!sourceFile.exists()) {
                                result.error("NOT_FOUND", "File sumber tidak ditemukan", null)
                                return@setMethodCallHandler
                            }

                            val safeFileName = File(fileName).name
                            if (safeFileName.isBlank() || safeFileName == "." || safeFileName == "..") {
                                result.error("ARG_ERROR", "Nama file tidak valid", null)
                                return@setMethodCallHandler
                            }

                            val displayPath = "Download/KasiranPOS/$safeFileName"
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                                val values = ContentValues().apply {
                                    put(MediaStore.Downloads.DISPLAY_NAME, safeFileName)
                                    put(MediaStore.Downloads.MIME_TYPE, mimeType)
                                    put(
                                        MediaStore.Downloads.RELATIVE_PATH,
                                        "${Environment.DIRECTORY_DOWNLOADS}/KasiranPOS"
                                    )
                                    put(MediaStore.Downloads.IS_PENDING, 1)
                                }
                                val resolver = contentResolver
                                val uri = resolver.insert(
                                    MediaStore.Downloads.EXTERNAL_CONTENT_URI,
                                    values
                                ) ?: throw IllegalStateException("Gagal membuat entri MediaStore Downloads")

                                resolver.openOutputStream(uri)?.use { outStream ->
                                    FileInputStream(sourceFile).use { inStream ->
                                        inStream.copyTo(outStream)
                                    }
                                    outStream.flush()
                                } ?: throw IllegalStateException("Gagal membuka output stream MediaStore")

                                val doneValues = ContentValues().apply {
                                    put(MediaStore.Downloads.IS_PENDING, 0)
                                }
                                resolver.update(uri, doneValues, null, null)

                                result.success(
                                    mapOf(
                                        "saved" to true,
                                        "displayPath" to displayPath,
                                        "uri" to uri.toString()
                                    )
                                )
                            } else {
                                @Suppress("DEPRECATION")
                                val downloadsDir = Environment.getExternalStoragePublicDirectory(
                                    Environment.DIRECTORY_DOWNLOADS
                                )
                                val targetDir = File(downloadsDir, "KasiranPOS")
                                if (!targetDir.exists()) {
                                    targetDir.mkdirs()
                                }
                                val destFile = File(targetDir, safeFileName)
                                // Validasi canonical path (defense-in-depth terhadap path traversal)
                                val canonicalTargetDir = targetDir.canonicalPath
                                val canonicalDestPath = destFile.canonicalPath
                                if (!canonicalDestPath.startsWith(canonicalTargetDir + File.separator)) {
                                    result.error("SECURITY_ERROR", "Jalur tujuan file tidak valid", null)
                                    return@setMethodCallHandler
                                }
                                FileInputStream(sourceFile).use { inStream ->
                                    FileOutputStream(destFile).use { outStream ->
                                        inStream.copyTo(outStream)
                                        outStream.flush()
                                    }
                                }
                                result.success(
                                    mapOf(
                                        "saved" to true,
                                        "displayPath" to displayPath,
                                        "uri" to destFile.absolutePath
                                    )
                                )
                            }
                        } catch (e: Exception) {
                            result.error("EXPORT_ERROR", e.message, null)
                        }
                    }
                    "openDownloadsFolder" -> {
                        try {
                            val intent = Intent(DownloadManager.ACTION_VIEW_DOWNLOADS).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            try {
                                val fallbackIntent = Intent(Intent.ACTION_GET_CONTENT).apply {
                                    type = "*/*"
                                    addCategory(Intent.CATEGORY_OPENABLE)
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(fallbackIntent)
                                result.success(true)
                            } catch (e: Exception) {
                                result.error("OPEN_FOLDER_ERROR", e.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
