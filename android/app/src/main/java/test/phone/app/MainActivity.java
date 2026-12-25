package test.phone.app;
import android.annotation.SuppressLint;
import android.content.Context;
import android.graphics.Color;
import android.graphics.drawable.Drawable;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.webkit.RenderProcessGoneDetail;
import android.webkit.WebView;
import android.widget.FrameLayout;
import android.widget.ImageView;
import androidx.activity.EdgeToEdge;
import androidx.activity.OnBackPressedCallback;
import androidx.activity.SystemBarStyle;
import androidx.core.content.ContextCompat;
import androidx.core.splashscreen.SplashScreen;
import com.getcapacitor.BridgeActivity;
import com.getcapacitor.WebViewListener;
public class MainActivity extends BridgeActivity {
    private View cover;
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        SplashScreen.installSplashScreen(this).setOnExitAnimationListener(screen -> screen.remove());
        registerPlugin(PhonePlugin.class);
        super.onCreate(savedInstanceState);
        EdgeToEdge.enable(this, SystemBarStyle.dark(Color.TRANSPARENT), SystemBarStyle.dark(Color.TRANSPARENT));
        if (getBridge() == null) return;
        cover = cover(this);
        addContentView(cover, new ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        getBridge().addWebViewListener(
            new WebViewListener() {
                @Override
                public boolean onRenderProcessGone(WebView view, RenderProcessGoneDetail detail) {
                    view.post(MainActivity.this::recreate);
                    return true;
                }
                @Override
                public void onPageCommitVisible(WebView view, String url) {
                    if (cover == null) return;
                    view.postVisualStateCallback(
                        1,
                        new WebView.VisualStateCallback() {
                            @Override
                            public void onComplete(long requestId) {
                                view.evaluateJavascript("location.protocol", kind -> {
                                    if (kind == null || !kind.contains("chrome-error")) lift();
                                });
                            }
                        }
                    );
                }
            }
        );
        getOnBackPressedDispatcher().addCallback(
            this,
            new OnBackPressedCallback(true) {
                @Override
                public void handleOnBackPressed() {
                    getBridge()
                        .getWebView()
                        .evaluateJavascript("window.phoneBack?phoneBack():0", answer -> {
                            if (!"1".equals(answer)) moveTaskToBack(true);
                        });
                }
            }
        );
        cover.postDelayed(this::lift, 12000);
    }
    private void lift() {
        final View c = cover;
        if (c == null) return;
        cover = null;
        c
            .animate()
            .alpha(0f)
            .setStartDelay(60)
            .setDuration(180)
            .withEndAction(() -> {
                if (c.getParent() instanceof ViewGroup) ((ViewGroup) c.getParent()).removeView(c);
            })
            .start();
    }
    @SuppressLint("ClickableViewAccessibility")
    private static View cover(Context context) {
        FrameLayout box = new FrameLayout(context);
        box.setBackgroundColor(ContextCompat.getColor(context, R.color.night));
        ImageView c = new ImageView(context);
        Drawable mark = ContextCompat.getDrawable(context, R.drawable.mark);
        c.setImageDrawable(mark);
        int size = Math.round(64 * context.getResources().getDisplayMetrics().density);
        box.addView(c, new FrameLayout.LayoutParams(size, size, Gravity.CENTER));
        box.setImportantForAccessibility(View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS);
        return box;
    }
}
