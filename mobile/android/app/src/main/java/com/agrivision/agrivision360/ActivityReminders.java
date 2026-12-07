package com.agrivision.agrivision360;

import android.Manifest;
import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import java.text.SimpleDateFormat;
import java.util.Calendar;
import java.util.Locale;
import org.json.JSONException;
import org.json.JSONObject;

/** Stores only the routing keys and local delivery state required for an alarm. */
public class ActivityReminders extends BroadcastReceiver {
  static final String CHANNEL = "crop_activities";
  private static final String FIRE = "com.agrivision.agrivision360.ACTIVITY_DUE";
  private static SharedPreferences prefs(Context c) {
    return c.getSharedPreferences("crop_reminders", Context.MODE_PRIVATE);
  }
  private static NotificationManager notifications(Context c) {
    return c.getSystemService(NotificationManager.class);
  }
  private static AlarmManager alarms(Context c) {
    return c.getSystemService(AlarmManager.class);
  }

  static String access(Context c) {
    if (Build.VERSION.SDK_INT >= 26) {
      notifications(c).createNotificationChannel(new NotificationChannel(
          CHANNEL, c.getString(R.string.reminder_channel), NotificationManager.IMPORTANCE_DEFAULT));
      if (notifications(c).getNotificationChannel(CHANNEL).getImportance()
          == NotificationManager.IMPORTANCE_NONE)
        return "notifications";
    }
    if (!notifications(c).areNotificationsEnabled()
        || (Build.VERSION.SDK_INT >= 33
            && c.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)
                != PackageManager.PERMISSION_GRANTED))
      return "notifications";
    if (Build.VERSION.SDK_INT >= 31 && !alarms(c).canScheduleExactAlarms())
      return "exact";
    return "ready";
  }
  static synchronized void account(Context c, String owner) {
    SharedPreferences settings = prefs(c);
    if (owner.equals(settings.getString("owner", "")))
      return;
    for (String key : settings.getAll().keySet())
      if (key.startsWith("a:"))
        cancel(c, key);
    settings.edit().clear().putString("owner", owner).commit();
  }
  static synchronized String synchronize(Context c, String owner, JSONObject rows, boolean complete)
      throws JSONException {
    if (owner.isEmpty() || !owner.equals(prefs(c).getString("owner", "")))
      return "session";
    if (complete)
      for (String key : prefs(c).getAll().keySet())
        if (key.startsWith("a:") && !rows.has(key))
          cancel(c, key);
    java.util.Iterator<String> keys = rows.keys();
    while (keys.hasNext()) {
      String key = keys.next();
      JSONObject row = rows.getJSONObject(key);
      JSONObject before = read(c, key);
      if (before != null && before.optInt("version") > row.optInt("version"))
        continue;
      if (!row.optBoolean("active")) {
        cancel(c, key);
        continue;
      }
      if (before != null && row.getString("date").equals(before.optString("date")))
        row.put("delivered", before.optBoolean("delivered"));
      if (!row.optBoolean("delivered"))
        notifications(c).cancel(key, 1);
      prefs(c).edit().putString(key, row.toString()).commit();
      schedule(c, key, row);
    }
    return access(c);
  }
  private static JSONObject read(Context c, String key) {
    try {
      return new JSONObject(prefs(c).getString(key, ""));
    } catch (JSONException ex) {
      return null;
    }
  }
  private static PendingIntent alarmIntent(Context c, String key) {
    Intent intent = new Intent(c, ActivityReminders.class)
                        .setAction(FIRE)
                        .setData(Uri.fromParts("agrireminder", key, null));
    return PendingIntent.getBroadcast(
        c, 0, intent, PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
  }
  private static void cancel(Context c, String key) {
    alarms(c).cancel(alarmIntent(c, key));
    notifications(c).cancel(key, 1);
    prefs(c).edit().remove(key).commit();
  }
  private static Calendar atEight(String date) {
    Calendar at = Calendar.getInstance();
    at.clear();
    at.set(Integer.parseInt(date.substring(0, 4)), Integer.parseInt(date.substring(5, 7)) - 1,
        Integer.parseInt(date.substring(8, 10)), 8, 0, 0);
    return at;
  }
  private static void schedule(Context c, String key, JSONObject row) {
    PendingIntent intent = alarmIntent(c, key);
    alarms(c).cancel(intent);
    String date = row.optString("date");
    String today = new SimpleDateFormat("yyyy-MM-dd", Locale.US).format(new java.util.Date());
    if (row.optBoolean("delivered") || date.compareTo(today) < 0 || !"ready".equals(access(c)))
      return;
    long target = atEight(date).getTimeInMillis();
    if (target <= System.currentTimeMillis()) {
      deliver(c, key, row);
      return;
    }
    try {
      alarms(c).setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, target, intent);
    } catch (SecurityException ignored) { /* Access can be revoked during the call. The next sync
                                             reports the current permission. */
    }
  }
  private static void deliver(Context c, String key, JSONObject row) {
    Intent open = new Intent(c, MainActivity.class)
                      .setAction("com.agrivision.agrivision360.OPEN." + key)
                      .putExtra("reminder_id", row.optLong("id"))
                      .putExtra("reminder_owner", prefs(c).getString("owner", ""))
                      .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);
    PendingIntent tap = PendingIntent.getActivity(
        c, 0, open, PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
    Notification.Builder builder = Build.VERSION.SDK_INT >= 26
        ? new Notification.Builder(c, CHANNEL)
        : new Notification.Builder(c);
    boolean ur = "ur".equals(row.optString("language"));
    builder.setSmallIcon(R.drawable.ic_activity_reminder)
        .setContentTitle(c.getString(ur ? R.string.activity_title_ur : R.string.activity_title))
        .setContentText(c.getString(ur ? R.string.activity_body_ur : R.string.activity_body))
        .setContentIntent(tap)
        .setAutoCancel(true)
        .setVisibility(Notification.VISIBILITY_PRIVATE);
    try {
      notifications(c).notify(key, 1, builder.build());
      row.put("delivered", true);
      prefs(c).edit().putString(key, row.toString()).commit();
    } catch (SecurityException
        | JSONException ignored) { /* Keep a denied reminder eligible when permission returns. */
    }
  }
  @Override
  public void onReceive(Context c, Intent intent) {
    synchronized (ActivityReminders.class) {
      if (FIRE.equals(intent.getAction())) {
        if (intent.getData() == null)
          return;
        String key = intent.getData().getSchemeSpecificPart();
        JSONObject row = read(c, key);
        if (row != null)
          schedule(c, key, row);
      } else {
        for (String key : prefs(c).getAll().keySet())
          if (key.startsWith("a:")) {
            JSONObject row = read(c, key);
            if (row != null)
              schedule(c, key, row);
          }
      }
    }
  }
}
