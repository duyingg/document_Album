package com.documentalbum.document_album

import android.Manifest
import android.app.*
import android.content.*
import android.content.pm.PackageManager
import android.os.*
import android.provider.MediaStore
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.security.KeyStore
import java.security.SecureRandom
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.spec.GCMParameterSpec
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private var imageResult: MethodChannel.Result? = null
    private val imageRequest = 4101
    private val notificationRequest = 4102
    private var notificationReply: (() -> Unit)? = null
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "document_album/native").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "key" -> result.success(vaultKey())
                    "image" -> {
                        if (imageResult != null) { result.error("busy", "图片选择正在进行", null); return@setMethodCallHandler }
                        imageResult = result
                        val intent = if (call.argument<String>("source") == "camera") Intent(MediaStore.ACTION_IMAGE_CAPTURE)
                        else Intent(Intent.ACTION_GET_CONTENT).apply { type = "image/*"; addCategory(Intent.CATEGORY_OPENABLE) }
                        try {
                            startActivityForResult(intent, imageRequest)
                        } catch (e: ActivityNotFoundException) {
                            imageResult = null
                            result.error("unavailable", "没有可用的图片应用", null)
                        } catch (e: Exception) {
                            imageResult = null
                            throw e
                        }
                    }
                    "schedule" -> scheduleReminders(
                        call.argument<String>("id") ?: "",
                        call.argument<String>("expiry") ?: "",
                        call.argument<List<Int>>("days") ?: emptyList(),
                        result,
                    )
                    "cancel" -> { Reminders.cancel(this, call.argument<String>("id") ?: ""); result.success(null) }
                    "clear" -> { Reminders.clear(this); result.success(null) }
                    "excludeBackup" -> result.success(null)
                    else -> result.notImplemented()
                }
            } catch (e: Exception) { result.error("native_error", e.message ?: "本机操作失败", null) }
        }
    }

    private fun scheduleReminders(id: String, expiry: String, days: List<Int>, result: MethodChannel.Result) {
        check(notificationReply == null)
        Reminders.cancel(this, id)
        val upcoming = Reminders.upcoming(expiry, days)
        if (upcoming.isEmpty()) {
            result.success("datesPassed")
            return
        }
        val finish: () -> Unit = {
            try {
                val remaining = upcoming.filterValues { it > System.currentTimeMillis() }
                when {
                    remaining.isEmpty() -> result.success("datesPassed")
                    !Reminders.notificationsEnabled(this) -> result.success("permissionDenied")
                    else -> {
                        Reminders.schedule(this, id, expiry, remaining)
                        result.success("scheduled")
                    }
                }
            } catch (error: Exception) {
                result.error("reminder", "无法安排到期提醒", null)
            }
        }
        if (Build.VERSION.SDK_INT >= 33 &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            notificationReply = finish
            try {
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), notificationRequest)
            } catch (error: Exception) {
                notificationReply = null
                throw error
            }
        } else {
            finish()
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == notificationRequest) {
            val reply = notificationReply
            notificationReply = null
            reply?.invoke()
        }
    }

    private fun vaultKey(): String {
        val prefs = getSharedPreferences("vault_key", Context.MODE_PRIVATE)
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val alias = "document_album_master_v1"
        if (!store.containsAlias(alias)) {
            val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
            generator.init(KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).build())
            generator.generateKey()
        }
        val secret = store.getKey(alias, null) as javax.crypto.SecretKey
        val wrapped = prefs.getString("wrapped", null)
        val key = if (wrapped == null) ByteArray(32).also { SecureRandom().nextBytes(it) } else {
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.DECRYPT_MODE, secret, GCMParameterSpec(128, Base64.decode(prefs.getString("iv", ""), Base64.NO_WRAP)))
            cipher.doFinal(Base64.decode(wrapped, Base64.NO_WRAP))
        }
        if (wrapped == null) {
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.ENCRYPT_MODE, secret)
            prefs.edit().putString("wrapped", Base64.encodeToString(cipher.doFinal(key), Base64.NO_WRAP))
                .putString("iv", Base64.encodeToString(cipher.iv, Base64.NO_WRAP)).commit()
        }
        return Base64.encodeToString(key, Base64.NO_WRAP)
    }
    @Deprecated("Android activity result bridge")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != imageRequest) return
        val reply = imageResult ?: return
        if (resultCode != Activity.RESULT_OK) {
            imageResult = null
            reply.success(null)
            return
        }
        thread(name = "wallet-photo") {
            val photo = runCatching { WalletPhoto.encode(contentResolver, data) }
            runOnUiThread {
                imageResult = null
                photo.fold(
                    onSuccess = { reply.success(it) },
                    onFailure = { reply.error("image", "无法读取图片", null) },
                )
            }
        }
    }
}

object Reminders {
    private const val prefsName = "reminders_v1"
    private const val channel = "document_album_expiry"
    private fun cipher(mode: Int, iv: ByteArray? = null): Cipher {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val key = store.getKey("document_album_master_v1", null) as javax.crypto.SecretKey
        return Cipher.getInstance("AES/GCM/NoPadding").apply {
            if (iv == null) init(mode, key) else init(mode, key, GCMParameterSpec(128, iv))
        }
    }
    private fun records(context: Context): JSONArray {
        val prefs = context.getSharedPreferences(prefsName, 0)
        val encrypted = prefs.getString("body", null) ?: return JSONArray()
        val iv = Base64.decode(prefs.getString("iv", ""), Base64.NO_WRAP)
        val plain = cipher(Cipher.DECRYPT_MODE, iv).doFinal(Base64.decode(encrypted, Base64.NO_WRAP))
        return JSONArray(String(plain, Charsets.UTF_8))
    }
    private fun save(context: Context, list: JSONArray) {
        val encryptor = cipher(Cipher.ENCRYPT_MODE)
        val body = encryptor.doFinal(list.toString().toByteArray(Charsets.UTF_8))
        context.getSharedPreferences(prefsName, 0).edit()
            .putString("body", Base64.encodeToString(body, Base64.NO_WRAP))
            .putString("iv", Base64.encodeToString(encryptor.iv, Base64.NO_WRAP)).apply()
    }
    private fun code(id: String, day: Int) = "$id:$day".hashCode() and 0x7fffffff
    private fun pending(context: Context, id: String, day: Int): PendingIntent {
        val intent = Intent(context, ReminderReceiver::class.java).setAction("document_album.$id.$day")
        return PendingIntent.getBroadcast(context, code(id, day), intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }
    fun upcoming(expiry: String, days: List<Int>): Map<Int, Long> {
        val format = SimpleDateFormat("yyyy-MM-dd", Locale.US).apply { isLenient = false }
        val position = java.text.ParsePosition(0)
        val parsed = format.parse(expiry, position) ?: return emptyMap()
        if (position.index != expiry.length) return emptyMap()
        val now = System.currentTimeMillis()
        return days.distinct().filter { it >= 0 }.associateWith { day ->
            Calendar.getInstance().apply {
                time = parsed
                add(Calendar.DAY_OF_YEAR, -day)
                set(Calendar.HOUR_OF_DAY, 9)
            }.timeInMillis
        }.filterValues { it > now }
    }
    private fun alarm(context: Context, id: String, day: Int, time: Long) {
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, time, pending(context, id, day))
    }
    fun notificationsEnabled(context: Context): Boolean {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return manager.areNotificationsEnabled() &&
            (Build.VERSION.SDK_INT < 26 || manager.getNotificationChannel(channel)?.importance != NotificationManager.IMPORTANCE_NONE)
    }
    fun cancel(context: Context, id: String) {
        val all = records(context); val kept = JSONArray()
        for (i in 0 until all.length()) {
            val r = all.getJSONObject(i)
            if (r.getString("id") == id) {
                val days = r.getJSONArray("days")
                for (j in 0 until days.length()) (context.getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(pending(context, id, days.getInt(j)))
            } else kept.put(r)
        }
        if (kept.length() != all.length()) save(context, kept)
    }
    fun schedule(context: Context, id: String, expiry: String, upcoming: Map<Int, Long>) {
        val list = records(context)
        list.put(JSONObject().put("id", id).put("expiry", expiry).put("days", JSONArray(upcoming.keys)))
        save(context, list)
        try {
            for ((day, time) in upcoming) alarm(context, id, day, time)
        } catch (error: Exception) {
            runCatching { cancel(context, id) }
            throw error
        }
    }
    fun restore(context: Context) {
        val list = records(context)
        for (i in 0 until list.length()) {
            val r = list.getJSONObject(i)
            val days = r.getJSONArray("days")
            val upcoming = upcoming(r.getString("expiry"), (0 until days.length()).map { days.getInt(it) })
            for ((day, time) in upcoming) alarm(context, r.getString("id"), day, time)
        }
    }
    fun clear(context: Context) {
        val list = records(context)
        val ids = (0 until list.length()).map { list.getJSONObject(it).getString("id") }
        ids.forEach { cancel(context, it) }
    }
    fun notify(context: Context) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) manager.createNotificationChannel(NotificationChannel(channel, "证件到期提醒", NotificationManager.IMPORTANCE_DEFAULT))
        val launch = context.packageManager.getLaunchIntentForPackage(context.packageName) ?: return
        val click = PendingIntent.getActivity(context, 0, launch, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, channel) else Notification.Builder(context)
        manager.notify(System.currentTimeMillis().toInt(), builder.setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("证件到期提醒").setContentText("请打开证件集邮册查看即将到期的证件")
            .setAutoCancel(true).setContentIntent(click).build())
    }
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (Build.VERSION.SDK_INT >= 33 && context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return
        Reminders.notify(context)
    }
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) Reminders.restore(context)
    }
}
