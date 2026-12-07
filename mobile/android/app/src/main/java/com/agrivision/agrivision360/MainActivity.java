package com.agrivision.agrivision360;

import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.json.JSONObject;

public class MainActivity extends FlutterActivity {
  private MethodChannel reminders;
  private static final int REQUEST_NOTIFICATIONS = 7104;
  @Override
  public void configureFlutterEngine(FlutterEngine engine) {
    super.configureFlutterEngine(engine);
    reminders = new MethodChannel(
        engine.getDartExecutor().getBinaryMessenger(), "agrivision360/activities");
    reminders.setMethodCallHandler((call, result) -> {
      try {
        switch (call.method) {
          case "account":
            ActivityReminders.account(this, call.argument("owner"));
            result.success(null);
            break;
          case "sync":
            JSONObject rows = new JSONObject();
            List<Map<String, Object>> input = call.argument("rows");
            for (Map<String, Object> row : input)
              rows.put("a:" + row.get("id"), new JSONObject(row));
            result.success(ActivityReminders.synchronize(
                this, call.argument("owner"), rows, Boolean.TRUE.equals(call.argument("full"))));
            break;
          case "access":
            result.success(ActivityReminders.access(this));
            break;
          case "settings":
            String access = ActivityReminders.access(this);
            if ("exact".equals(access) && Build.VERSION.SDK_INT >= 31) {
              startActivity(new Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                  Uri.parse("package:" + getPackageName())));
            } else if ("notifications".equals(access)) {
              if (Build.VERSION.SDK_INT >= 33
                  && checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS)
                      != android.content.pm.PackageManager.PERMISSION_GRANTED
                  && !getPreferences(0).getBoolean("notifications_asked", false)) {
                getPreferences(0).edit().putBoolean("notifications_asked", true).apply();
                requestPermissions(new String[] {android.Manifest.permission.POST_NOTIFICATIONS},
                    REQUEST_NOTIFICATIONS);
              } else if (Build.VERSION.SDK_INT >= 26) {
                startActivity(new Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                  .putExtra(Settings.EXTRA_APP_PACKAGE, getPackageName()));
              } else {
                startActivity(new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    Uri.parse("package:" + getPackageName())));
              }
            }
            result.success(null);
            break;
          case "tap":
            Intent intent = getIntent();
            if (intent == null || !intent.hasExtra("reminder_id")) {
              result.success(null);
              break;
            }
            Map<String, Object> tap = new HashMap<>();
            tap.put("id", intent.getLongExtra("reminder_id", 0));
            tap.put("owner", intent.getStringExtra("reminder_owner"));
            intent.removeExtra("reminder_id");
            result.success(tap);
            break;
          default:
            result.notImplemented();
        }
      } catch (Exception ex) {
        result.error("reminder_unavailable", "Device reminder unavailable", null);
      }
    });
  }
  @Override
  protected void onNewIntent(Intent intent) {
    super.onNewIntent(intent);
    setIntent(intent);
    if (reminders != null && intent.hasExtra("reminder_id"))
      reminders.invokeMethod("opened", null);
  }
}
