package com.agrivision.agrivision360;

import android.os.Bundle;
import android.os.CancellationSignal;
import android.os.ParcelFileDescriptor;
import android.print.PageRange;
import android.print.PrintAttributes;
import android.print.PrintDocumentAdapter;
import android.webkit.WebView;

/** Retain the report renderer for the entire Android print or save dialog. */
final class ReportPrintAdapter extends PrintDocumentAdapter {
    private final WebView page;
    private final PrintDocumentAdapter delegate;

    ReportPrintAdapter(WebView page, String title) {
        this.page = page;
        delegate = page.createPrintDocumentAdapter(title);
    }

    @Override public void onStart() { delegate.onStart(); }

    @Override public void onLayout(PrintAttributes oldAttributes, PrintAttributes newAttributes,
            CancellationSignal signal, LayoutResultCallback callback, Bundle extras) {
        delegate.onLayout(oldAttributes, newAttributes, signal, callback, extras);
    }

    @Override public void onWrite(PageRange[] pages, ParcelFileDescriptor destination,
            CancellationSignal signal, WriteResultCallback callback) {
        delegate.onWrite(pages, destination, signal, callback);
    }

    @Override public void onFinish() {
        try { delegate.onFinish(); } finally { page.destroy(); }
    }
}
