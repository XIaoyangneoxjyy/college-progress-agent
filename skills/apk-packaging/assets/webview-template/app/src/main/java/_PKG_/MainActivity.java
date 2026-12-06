package %%PACKAGE%%;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.view.KeyEvent;
import android.view.View;
import android.webkit.JavascriptInterface;
import android.webkit.ValueCallback;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

/**
 * H5 壳工程 MainActivity。
 * 说明：全部可能抛异常的新特性（沉浸式 / JS 桥 / 外链跳转）都做防御处理，
 * 任何一步失败都不能影响 APP 启动（v2.1.0 闪退修复版）。
 */
public class MainActivity extends Activity {

    private WebView webView;
    private static final String LAUNCH_URL = "%%LAUNCH_URL%%";
    // 资产模式(true)：http/https 链接一律跳系统浏览器（官网/搜索引擎外跳）
    // URL 模式(false)：http/https 留在 WebView 内加载
    private static final boolean OPEN_EXTERNAL = %%OPEN_EXTERNAL%%;

    @SuppressLint("SetJavaScriptEnabled")
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        try {
            webView = new WebView(this);
            setContentView(webView);
        } catch (Throwable t) {
            // WebView 创建失败时直接结束，避免启动闪退
            finish();
            return;
        }

        setupImmersive();
        setupWebSettings();
        setupWebClient();

        try {
            webView.loadUrl(LAUNCH_URL);
        } catch (Throwable ignored) {
            finish();
        }
    }

    /** WebView 基础设置 + JS 桥（全部防御，失败不影响启动） */
    @SuppressLint("SetJavaScriptEnabled")
    private void setupWebSettings() {
        try {
            WebSettings s = webView.getSettings();
            s.setJavaScriptEnabled(true);
            s.setDomStorageEnabled(true);
            s.setDatabaseEnabled(true);
            // 真 APP 感：按 device-width 渲染，禁用一切缩放（捏合/双击/内建缩放控件）
            s.setUseWideViewPort(false);
            s.setLoadWithOverviewMode(false);
            s.setSupportZoom(false);
            s.setBuiltInZoomControls(false);
            s.setDisplayZoomControls(false);
            s.setTextZoom(100);
            s.setAllowFileAccess(true);
            s.setMixedContentMode(WebSettings.MIXED_CONTENT_ALWAYS_ALLOW);
            // 真机调试：开启 WebView 调试，logcat 可看页面 console 报错（定位交互问题用）
            if (android.os.Build.VERSION.SDK_INT >= 19) {
                WebView.setWebContentsDebuggingEnabled(true);
            }

            // H5 可读取状态栏高度（沉浸式适配）
            webView.addJavascriptInterface(new Object() {
                @JavascriptInterface
                public int getStatusBarHeight() {
                    try {
                        int id = getResources().getIdentifier("status_bar_height", "dimen", "android");
                        return id > 0 ? getResources().getDimensionPixelSize(id) : 0;
                    } catch (Throwable ignored) {
                        return 0;
                    }
                }
            }, "AndroidBridge");
        } catch (Throwable ignored) {
        }
    }

    private void setupWebClient() {
        try {
            webView.setWebViewClient(new WebViewClient() {
                @Override
                public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                    return handleUrl(request == null ? null : request.getUrl());
                }
            });
        } catch (Throwable ignored) {
        }
    }

    /** 外链处理：http/https 在资产模式跳系统浏览器；tel/mailto 等也外跳 */
    private boolean handleUrl(Uri u) {
        if (u == null) {
            return false;
        }
        try {
            String scheme = u.getScheme();
            if (scheme != null && !scheme.equals("file")) {
                boolean isHttp = scheme.equals("http") || scheme.equals("https");
                if (OPEN_EXTERNAL && isHttp) {
                    startActivity(new Intent(Intent.ACTION_VIEW, u));
                    return true;
                }
                if (!isHttp) {
                    startActivity(new Intent(Intent.ACTION_VIEW, u));
                    return true;
                }
            }
        } catch (Throwable ignored) {
        }
        return false;
    }

    /** 沉浸式：状态栏透明，页面内容延伸到状态栏之下（失败不影响启动） */
    private void setupImmersive() {
        try {
            if (Build.VERSION.SDK_INT >= 21) {
                getWindow().setStatusBarColor(0);
                getWindow().getDecorView().setSystemUiVisibility(
                        View.SYSTEM_UI_FLAG_LAYOUT_STABLE | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN);
            }
        } catch (Throwable ignored) {
        }
    }

    /** 系统返回（手势/导航条/实体键全版本兼容）：
        先让 H5 的 window.__appBack() 决定是否留在 APP，返回 false 才退出 */
    @Override
    public void onBackPressed() {
        tryBack();
    }

    /** 物理返回键兜底 */
    @Override
    public boolean onKeyDown(int keyCode, KeyEvent event) {
        if (keyCode == KeyEvent.KEYCODE_BACK) {
            tryBack();
            return true;
        }
        return super.onKeyDown(keyCode, event);
    }

    /** 询问 H5：window.__appBack() 返回 true=已处理（留在 APP），false=退出 APP */
    private void tryBack() {
        if (webView == null) {
            finish();
            return;
        }
        try {
            webView.evaluateJavascript(
                    "window.__appBack ? window.__appBack() : 'false'",
                    new ValueCallback<String>() {
                        @Override
                        public void onReceiveValue(String value) {
                            if (value == null || value.equals("false") || value.equals("null")) {
                                runOnUiThread(() -> finish());
                            }
                        }
                    });
        } catch (Throwable ignored) {
            finish();
        }
    }

    @Override
    protected void onDestroy() {
        try {
            if (webView != null) {
                webView.destroy();
            }
        } catch (Throwable ignored) {
        }
        super.onDestroy();
    }
}
