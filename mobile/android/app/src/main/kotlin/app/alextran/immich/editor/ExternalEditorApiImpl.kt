package app.alextran.immich.editor

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import androidx.core.net.toUri
import app.alextran.immich.core.ImmichPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.PluginRegistry

class ExternalEditorApiImpl(context: Context) : ImmichPlugin(), ExternalEditorApi, ActivityAware {
  private val ctx = context.applicationContext
  private var activityBinding: ActivityPluginBinding? = null
  private var pendingResult: ((Result<Boolean>) -> Unit)? = null
  private val requestCode = 1004

  override fun openExternalEditor(contentUri: String, packageName: String?, callback: (Result<Boolean>) -> Unit) {
    val activity = activityBinding?.activity
    if (activity == null) {
      callback(Result.failure(FlutterError("NO_ACTIVITY", "Activity not available", null)))
      return
    }
    val uri = try {
      contentUri.toUri()
    } catch (e: Exception) {
      callback(Result.failure(FlutterError("INVALID_URI", contentUri, null)))
      return
    }
    val intent = Intent(Intent.ACTION_EDIT).apply {
      setDataAndType(uri, "image/*")
      addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    }
    packageName?.let { intent.setPackage(it) }
    pendingResult = callback
    if (!launch(activity, intent)) {
      pendingResult = null
      callback(Result.failure(FlutterError("NO_EDITOR", "No app can handle ACTION_EDIT", null)))
    }
  }

  override fun deleteContentUri(contentUri: String, callback: (Result<Boolean>) -> Unit) {
    val uri = try {
      contentUri.toUri()
    } catch (e: Exception) {
      callback(Result.failure(FlutterError("INVALID_URI", contentUri, null)))
      return
    }
    val deleted = try {
      ctx.contentResolver.delete(uri, null, null) > 0
    } catch (e: Exception) {
      false
    }
    callback(Result.success(deleted))
  }

  private fun launch(activity: Activity, intent: Intent): Boolean {
    return try {
      activity.startActivityForResult(intent, requestCode)
      true
    } catch (e: ActivityNotFoundException) {
      if (intent.`package` != null) {
        intent.`package` = null
        try {
          activity.startActivityForResult(intent, requestCode)
          return true
        } catch (_: ActivityNotFoundException) {
        }
      }
      false
    }
  }

  override fun onAttachedToActivity(binding: ActivityPluginBinding) {
    activityBinding = binding
    binding.addActivityResultListener(resultListener)
  }

  override fun onDetachedFromActivityForConfigChanges() {
    onDetachedFromActivity()
  }

  override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
    onAttachedToActivity(binding)
  }

  override fun onDetachedFromActivity() {
    val callback = pendingResult
    pendingResult = null
    callback?.invoke(Result.failure(FlutterError("ACTIVITY_DETACHED", "Activity detached before edit result", null)))
    activityBinding?.removeActivityResultListener(resultListener)
    activityBinding = null
  }

  private val resultListener = PluginRegistry.ActivityResultListener { code, resultCode, _ ->
    if (code == requestCode) {
      val callback = pendingResult
      pendingResult = null
      callback?.invoke(Result.success(resultCode == Activity.RESULT_OK))
      true
    } else {
      false
    }
  }
}
