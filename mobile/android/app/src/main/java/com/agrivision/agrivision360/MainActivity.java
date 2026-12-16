package com.agrivision.agrivision360;

import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.json.JSONObject;

public class MainActivity extends FlutterActivity {
  private MethodChannel reminders;
  private MethodChannel.Result photoResult;
  private static final int PICK_LISTING_PHOTO = 7105;
  private static final int REQUEST_NOTIFICATIONS = 7104;
  @Override
  public void configureFlutterEngine(FlutterEngine engine) {
    super.configureFlutterEngine(engine);
    new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), "agrivision360/knowledge")
        .setMethodCallHandler((call, result) -> {
          if (!"open".equals(call.method)) { result.notImplemented(); return; }
          Uri uri = Uri.parse((String) call.arguments);
          if (!("https".equals(uri.getScheme()) || "http".equals(uri.getScheme()))
              || uri.getHost() == null || uri.getUserInfo() != null) {
            result.success(false);
            return;
          }
          try {
            startActivity(new Intent(Intent.ACTION_VIEW, uri).addCategory(Intent.CATEGORY_BROWSABLE));
            result.success(true);
          } catch (android.content.ActivityNotFoundException | SecurityException error) {
            result.success(false);
          }
        });
    new MethodChannel(engine.getDartExecutor().getBinaryMessenger(),"agrivision360/reports")
        .setMethodCallHandler((call,result)->{
          if(!"print".equals(call.method)){result.notImplemented();return;}
          String html=call.argument("html"), title=call.argument("title");
          android.print.PrintManager manager=(android.print.PrintManager)getSystemService(PRINT_SERVICE);
          if(manager==null || html==null || title==null || isFinishing()){result.error("print_unavailable","",null);return;}
          android.webkit.WebView page=new android.webkit.WebView(this);
          page.getSettings().setBlockNetworkLoads(true);
          page.getSettings().setAllowFileAccess(false);
          page.getSettings().setAllowContentAccess(false);
          page.setWebViewClient(new android.webkit.WebViewClient(){
            private boolean handedOff;
            @Override public void onPageFinished(android.webkit.WebView view,String url){
              if(handedOff)return;
              handedOff=true;
              try {
                manager.print(title,new ReportPrintAdapter(view,title),new android.print.PrintAttributes.Builder().build());
                result.success(null);
              } catch(RuntimeException failure){view.destroy();result.error("print_unavailable","",null);}
            }
          });
          page.loadDataWithBaseURL(null,html,"text/html","UTF-8",null);
        });
    new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), "agrivision360/market_contact")
        .setMethodCallHandler((call, result) -> {
          String phone = call.argument("phone");
          if (phone == null || !phone.matches("\\+?[0-9]{7,15}")) {
            result.error("invalid_phone", "", null);
            return;
          }
          Intent intent;
          if ("dial".equals(call.method)) {
            intent = new Intent(Intent.ACTION_DIAL, Uri.fromParts("tel", phone, null));
          } else if ("whatsapp".equals(call.method)) {
            String number = phone.startsWith("+") ? phone.substring(1) : phone;
            if (number.matches("03[0-9]{9}")) number = "92" + number.substring(1);
            intent = new Intent(Intent.ACTION_VIEW, Uri.parse("https://wa.me/" + number));
          } else {
            result.notImplemented();
            return;
          }
          try {
            startActivity(intent);
            result.success(null);
          } catch (android.content.ActivityNotFoundException e) {
            result.error("unavailable", "", null);
          }
        });
    new MethodChannel(engine.getDartExecutor().getBinaryMessenger(),"agrivision360/listing_photos")
        .setMethodCallHandler((call,result)->{
          if (!"pick".equals(call.method)) {result.notImplemented(); return;}
          if (photoResult != null) { result.error("busy","",null); return; }
          Intent picker=new Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
              .setType("image/*").putExtra(Intent.EXTRA_MIME_TYPES,new String[]{"image/jpeg","image/png","image/webp"});
          photoResult=result;
          try {startActivityForResult(picker,PICK_LISTING_PHOTO);}
          catch(android.content.ActivityNotFoundException error){photoResult=null;result.error("picker_unavailable","",null);}
        });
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
  protected void onActivityResult(int request,int status,Intent data){
    super.onActivityResult(request,status,data);
    if(request!=PICK_LISTING_PHOTO || photoResult==null)return;
    MethodChannel.Result result=photoResult;
    photoResult=null;
    if(status!=RESULT_OK || data==null || data.getData()==null){result.success(null);return;}
    Uri uri=data.getData();
    new Thread(()->{
      try(InputStream input=getContentResolver().openInputStream(uri)){
        if(input==null)throw new java.io.IOException();
        ByteArrayOutputStream output=new ByteArrayOutputStream();
        byte[] buffer=new byte[8192];
        int count;
        while((count=input.read(buffer))!=-1){
          if(output.size()+count>2*1024*1024){runOnUiThread(()->result.error("too_large","",null));return;}
          output.write(buffer,0,count);
        }
        byte[] bytes=output.toByteArray();
        runOnUiThread(()->result.success(bytes));
      }catch(Exception error){runOnUiThread(()->result.error("unreadable","",null));}
    }).start();
  }
  @Override
  protected void onNewIntent(Intent intent) {
    super.onNewIntent(intent);
    setIntent(intent);
    if (reminders != null && intent.hasExtra("reminder_id"))
      reminders.invokeMethod("opened", null);
  }
}
