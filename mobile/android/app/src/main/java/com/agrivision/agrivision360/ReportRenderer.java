package com.agrivision.agrivision360;

import android.app.Activity;
import android.os.Handler;
import android.os.Looper;
import android.print.PrintAttributes;
import android.print.PrintManager;
import android.webkit.RenderProcessGoneDetail;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import io.flutter.plugin.common.MethodChannel;

// The Activity holds this client strongly until the system print adapter owns the page.
final class ReportRenderer extends WebViewClient {
    private final Handler handler = new Handler(Looper.getMainLooper());
    private final Runnable timeout = this::cancel;
    private WebView pending;
    private MethodChannel.Result callback;
    private PrintManager manager;
    private String title;

    void open(Activity owner, String html, String name, MethodChannel.Result result) {
        if (callback != null || html == null || name == null || owner.isFinishing()) {
            result.error("print_unavailable", "", null);
            return;
        }
        callback = result;
        title = name;
        try {
            manager = owner.getSystemService(PrintManager.class);
            if (manager == null) {
                cancel();
                return;
            }
            pending = new WebView(owner);
            pending.getSettings().setBlockNetworkLoads(true);
            pending.getSettings().setAllowFileAccess(false);
            pending.getSettings().setAllowContentAccess(false);
            pending.setWebViewClient(this);
            handler.postDelayed(timeout, 20000);
            pending.loadDataWithBaseURL(null, html, "text/html", "UTF-8", null);
        } catch (RuntimeException failure) {
            cancel();
        }
    }

    @Override public void onPageFinished(WebView view, String url) {
        if (pending != view) return;
        try {
            if (manager.print(title, new ReportPrintAdapter(view, title), new PrintAttributes.Builder().build()) == null) {
                cancel();
                return;
            }
        } catch (RuntimeException failure) {
            cancel();
            return;
        }
        finish(true);
    }

    @Override public void onReceivedError(WebView view, WebResourceRequest request, WebResourceError error) {
        if (pending == view && request.isForMainFrame()) cancel();
    }

    @Override public boolean onRenderProcessGone(WebView view, RenderProcessGoneDetail detail) {
        if (view == pending) cancel();
        return true;
    }

    void cancel() {
        if (callback != null) finish(false);
    }

    private void finish(boolean opened) {
        handler.removeCallbacks(timeout);
        WebView view = pending;
        MethodChannel.Result result = callback;
        pending = null;
        manager = null;
        callback = null;
        if (opened) {
            result.success(null);
        } else {
            result.error("print_unavailable", "", null);
            if (view != null) view.destroy();
        }
    }
}
