package test.phone.app;
import android.Manifest;
import android.content.ActivityNotFoundException;
import android.content.ContentResolver;
import android.content.ContentValues;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.ApplicationInfo;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.print.PagesToPdf;
import android.print.PrintAttributes;
import android.print.PrintManager;
import android.provider.MediaStore;
import android.view.View;
import android.view.ViewGroup;
import android.webkit.RenderProcessGoneDetail;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import androidx.core.content.FileProvider;
import androidx.webkit.WebViewCompat;
import androidx.webkit.WebViewFeature;
import com.getcapacitor.JSObject;
import com.getcapacitor.Logger;
import com.getcapacitor.PermissionState;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.WebViewListener;
import com.getcapacitor.annotation.CapacitorPlugin;
import com.getcapacitor.annotation.Permission;
import com.getcapacitor.annotation.PermissionCallback;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.Map;
@CapacitorPlugin(
    name = "Phone",
    permissions = {
        @Permission(alias = "notify", strings = { Manifest.permission.POST_NOTIFICATIONS }),
        @Permission(alias = "photos", strings = { Manifest.permission.WRITE_EXTERNAL_STORAGE })
    }
)
public class PhonePlugin extends Plugin {
    static final String HOST = "www.phonetest.test";
    private final Map<String, String> jobs = Collections.synchronizedMap(new LinkedHashMap<>());
    private volatile boolean away = false;
    private WebView printing;
    @Override
    public void load() {
        Notes.channels(getContext());
        tidy(86400000L);
        boolean testing = (getContext().getApplicationInfo().flags & ApplicationInfo.FLAG_DEBUGGABLE) != 0 || getContext().getPackageName().endsWith(".trial");
        String js = "window.__PHONE={os:'android',left:'" + marks().getString("left", "") + "'};" + (testing ? "try{localStorage.setItem('test-only','1')}catch(e){}" : "") + asset("public/phone.js");
        WebView web = getBridge().getWebView();
        if (WebViewFeature.isFeatureSupported(WebViewFeature.DOCUMENT_START_SCRIPT)) {
            WebViewCompat.addDocumentStartJavaScript(web, js, Collections.singleton("https://" + HOST));
        } else {
            getBridge()
                .addWebViewListener(
                    new WebViewListener() {
                        @Override
                        public void onPageStarted(WebView view) {
                            view.evaluateJavascript(js, null);
                        }
                    }
                );
        }
    }
    private SharedPreferences marks() {
        return getContext().getSharedPreferences("phone", Context.MODE_PRIVATE);
    }
    private void tidy(final long age) {
        final File box = new File(getContext().getCacheDir(), "out");
        new Thread(() -> {
            File[] all = box.listFiles();
            if (all == null) return;
            for (File f : all) if (f.isFile() && (age == 0 || System.currentTimeMillis() - f.lastModified() > age)) f.delete();
        }).start();
    }
    private String asset(String path) {
        try (InputStream in = getContext().getAssets().open(path); ByteArrayOutputStream out = new ByteArrayOutputStream()) {
            byte[] b = new byte[8192];
            int n;
            while ((n = in.read(b)) > 0) out.write(b, 0, n);
            return new String(out.toByteArray(), StandardCharsets.UTF_8);
        } catch (IOException e) {
            Logger.error("phone.js is missing from the app", e);
            return "";
        }
    }
    @Override
    public Boolean shouldOverrideLoad(Uri url) {
        if ("mailto".equals(url.getScheme())) {
            try {
                getActivity().startActivity(new Intent(Intent.ACTION_SENDTO, url));
            } catch (ActivityNotFoundException e) {
                say("There's no email app on this phone. Write to hello@phonetest.test from any email.");
            }
            return true;
        }
        String host = url.getHost() == null ? "" : url.getHost(), path = url.getPath() == null ? "" : url.getPath();
        boolean ours = host.equals(HOST) || host.equals("phonetest.test");
        boolean leaving = host.equals("billing.pay.test") && path.startsWith("/p/login/");
        if (!leaving && (host.equals("pay.test") || host.endsWith(".pay.test") || (ours && path.startsWith("/pricing")))) {
            say("Plans aren't sold in the app.");
            return true;
        }
        if (leaving || (ours && !path.startsWith("/pro"))) {
            try {
                Intent i = new Intent(Intent.ACTION_VIEW, url);
                i.addCategory(Intent.CATEGORY_BROWSABLE);
                getActivity().startActivity(i);
            } catch (ActivityNotFoundException e) {
                say("There's no browser on this phone. Write to hello@phonetest.test and we'll help.");
            }
            return true;
        }
        return null;
    }
    private void say(String words) {
        getBridge().getWebView().evaluateJavascript("window.phoneToast&&phoneToast(" + org.json.JSONObject.quote(words) + ")", null);
    }
    @PluginMethod
    public void savePhoto(PluginCall call) {
        if (Build.VERSION.SDK_INT < 29 && getPermissionState("photos") != PermissionState.GRANTED) {
            requestPermissionForAlias("photos", call, "photosAnswer");
            return;
        }
        put(call);
    }
    @PermissionCallback
    private void photosAnswer(PluginCall call) {
        if (getPermissionState("photos") == PermissionState.GRANTED) put(call);
        else call.reject("Not allowed to save to photos");
    }
    private void put(PluginCall call) {
        String uri = call.getString("uri"), name = call.getString("name", "phone-test"), type = call.getString("type", "image/png");
        if (uri == null) {
            call.reject("No file");
            return;
        }
        ContentResolver box = getContext().getContentResolver();
        Uri made = null;
        try {
            File file = ours(uri);
            boolean video = type.startsWith("video/");
            ContentValues v = new ContentValues();
            v.put(MediaStore.MediaColumns.DISPLAY_NAME, name);
            v.put(MediaStore.MediaColumns.MIME_TYPE, type);
            if (Build.VERSION.SDK_INT >= 29) {
                v.put(MediaStore.MediaColumns.RELATIVE_PATH, (video ? Environment.DIRECTORY_MOVIES : Environment.DIRECTORY_PICTURES) + "/Phone Test");
                v.put(MediaStore.MediaColumns.IS_PENDING, 1);
            }
            made = box.insert(video ? MediaStore.Video.Media.EXTERNAL_CONTENT_URI : MediaStore.Images.Media.EXTERNAL_CONTENT_URI, v);
            if (made == null) throw new IOException("The phone said no");
            try (InputStream in = new FileInputStream(file); OutputStream out = box.openOutputStream(made)) {
                if (out == null) throw new IOException("The phone said no");
                byte[] b = new byte[65536];
                int n;
                while ((n = in.read(b)) > 0) out.write(b, 0, n);
            }
            if (Build.VERSION.SDK_INT >= 29) {
                ContentValues done = new ContentValues();
                done.put(MediaStore.MediaColumns.IS_PENDING, 0);
                box.update(made, done, null, null);
            }
            file.delete();
            call.resolve();
        } catch (Exception e) {
            if (made != null) box.delete(made, null, null);
            call.reject("Could not save", e);
        }
    }
    private File ours(String uri) throws IOException {
        File file = new File(String.valueOf(Uri.parse(uri).getPath())).getCanonicalFile();
        if (!file.getPath().startsWith(getContext().getCacheDir().getCanonicalPath() + File.separator)) throw new IOException("Not our file");
        return file;
    }
    @PluginMethod
    public void openDays(PluginCall call) {
        try {
            Uri file = FileProvider.getUriForFile(getContext(), getContext().getPackageName() + ".fileprovider", ours(call.getString("uri", "")));
            Intent i = new Intent(Intent.ACTION_VIEW);
            i.setDataAndType(file, "text/calendar");
            i.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
            getActivity().startActivity(i);
            call.resolve();
        } catch (ActivityNotFoundException | IOException | IllegalArgumentException e) {
            call.reject("No calendar app", e);
        }
    }
    private static class Spare extends WebViewClient {
        @Override
        public boolean onRenderProcessGone(WebView view, RenderProcessGoneDetail detail) {
            return true;
        }
    }
    @PluginMethod
    public void print(PluginCall call) {
        final String title = call.getString("title", "Phone Test"), html = call.getString("html", "");
        getActivity()
            .runOnUiThread(() -> {
                printing = new WebView(getActivity());
                printing.setWebViewClient(
                    new Spare() {
                        @Override
                        public void onPageFinished(WebView view, String url) {
                            PrintManager pm = (PrintManager) getActivity().getSystemService(Context.PRINT_SERVICE);
                            if (pm == null) {
                                call.reject("No printer screen");
                                return;
                            }
                            pm.print(
                                title,
                                view.createPrintDocumentAdapter(title),
                                new PrintAttributes.Builder().setMediaSize(PrintAttributes.MediaSize.ISO_A4).build()
                            );
                            view.setWebViewClient(new Spare());
                            call.resolve();
                        }
                    }
                );
                printing.loadDataWithBaseURL("https://" + HOST + "/pro/", html, "text/html", "utf-8", null);
            });
    }
    @PluginMethod
    public void pdf(PluginCall call) {
        getActivity().runOnUiThread(() -> pdf(call, 1));
    }
    private void pdf(final PluginCall call, final int go) {
        final Handler clock = new Handler(Looper.getMainLooper());
        final String title = call.getString("title", "Phone Test"), html = call.getString("html", ""), name = new File(call.getString("name", "page.pdf")).getName();
        final File box = new File(getContext().getCacheDir(), "out"), file = new File(box, name), part = new File(box, name + "." + go);
        final ViewGroup glass = getActivity().findViewById(android.R.id.content);
        final WebView page = new WebView(getActivity());
        final long began = SystemClock.uptimeMillis();
        final boolean[] over = { false };
        final PagesToPdf.Done done = (made) -> {
            if (over[0]) return;
            over[0] = true;
            if (go > 1) glass.removeView(page);
            boolean good = made && part.length() > 0 && part.renameTo(file);
            Logger.info("Phone", "pdf go " + go + (good ? " made " : " gave up after ") + (SystemClock.uptimeMillis() - began) + " ms");
            if (good) {
                JSObject r = new JSObject();
                r.put("uri", Uri.fromFile(file).toString());
                r.put("bytes", file.length());
                call.resolve(r);
            } else {
                part.delete();
                if (go == 1) pdf(call, 2);
                else call.reject("No page made");
            }
        };
        if (!box.isDirectory() && !box.mkdirs()) {
            call.reject("No page made");
            return;
        }
        printing = page;
        if (go > 1) {
            page.setAlpha(0f);
            page.setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS);
            glass.addView(page, 0, new ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        }
        clock.postDelayed(() -> done.made(false), 8000);
        page.setWebViewClient(
            new Spare() {
                @Override
                public void onPageFinished(WebView view, String url) {
                    view.setWebViewClient(new Spare());
                    clock.postDelayed(
                        () -> {
                            if (over[0]) return;
                            PrintAttributes sheet = new PrintAttributes.Builder()
                                .setMediaSize(PrintAttributes.MediaSize.ISO_A4)
                                .setColorMode(PrintAttributes.COLOR_MODE_COLOR)
                                .setResolution(new PrintAttributes.Resolution("pdf", "pdf", 300, 300))
                                .setMinMargins(new PrintAttributes.Margins(500, 550, 500, 550))
                                .build();
                            try {
                                PagesToPdf.write(view.createPrintDocumentAdapter(title), sheet, part, done);
                            } catch (RuntimeException e) {
                                done.made(false);
                            }
                        },
                        300
                    );
                }
            }
        );
        page.loadDataWithBaseURL("https://" + HOST + "/pro/", html, "text/html", "utf-8", null);
    }
    @PluginMethod
    public void askNotify(PluginCall call) {
        if (Build.VERSION.SDK_INT < 33 || getPermissionState("notify") == PermissionState.GRANTED) {
            call.resolve(new JSObject().put("granted", true));
            return;
        }
        requestPermissionForAlias("notify", call, "notifyAnswer");
    }
    @PermissionCallback
    private void notifyAnswer(PluginCall call) {
        call.resolve(new JSObject().put("granted", getPermissionState("notify") == PermissionState.GRANTED));
    }
    @PluginMethod
    public void jobStart(PluginCall call) {
        jobs.put(call.getString("id", "j"), call.getString("label", "Your job"));
        call.resolve();
    }
    @PluginMethod
    public void jobEnd(PluginCall call) {
        boolean all = Boolean.TRUE.equals(call.getBoolean("all", false));
        String label = all ? null : jobs.remove(call.getString("id", "j"));
        if (all) jobs.clear();
        if (away) {
            if (!all && !Boolean.TRUE.equals(call.getBoolean("quiet", false))) Notes.done(
                getContext(),
                label == null ? call.getString("label", "Your job") : label,
                Boolean.TRUE.equals(call.getBoolean("ok", true)),
                Boolean.TRUE.equals(call.getBoolean("wait", false))
            );
            if (jobs.isEmpty()) WorkService.stop(getContext());
        }
        call.resolve();
    }
    @PluginMethod
    public void forget(PluginCall call) {
        jobs.clear();
        WorkService.stop(getContext());
        Notes.clear(getContext());
        tidy(0);
        String mark = call.getString("mark", "").replaceAll("[^a-z0-9.]", "");
        if (mark.length() > 1) marks().edit().putString("left", mark).commit();
        call.resolve();
    }
    @Override
    protected void handleOnPause() {
        super.handleOnPause();
        away = true;
        String first;
        synchronized (jobs) {
            first = jobs.isEmpty() ? null : jobs.values().iterator().next();
        }
        if (first != null) WorkService.start(getContext(), first);
    }
    @Override
    protected void handleOnResume() {
        super.handleOnResume();
        away = false;
        WorkService.stop(getContext());
        Notes.clear(getContext());
    }
}
