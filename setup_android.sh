cat <<'EOF' > "$APP_DIR/app/src/main/java/$PKG_PATH/MainActivity.java"
package com.marathicalendar.app2027;

import android.Manifest;
import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Bundle;
import android.os.Environment;
import android.print.PrintAttributes;
import android.print.PrintDocumentAdapter;
import android.print.PrintJob;
import android.print.PrintManager;
import android.provider.MediaStore;
import android.webkit.JavascriptInterface;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;
import androidx.core.content.FileProvider;
import java.io.File;
import java.io.IOException;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.List;
import java.util.Locale;

public class MainActivity extends AppCompatActivity {
  private static final int FILE_CHOOSER_REQUEST_CODE = 1001;
  private static final int PERMISSION_REQUEST_CODE = 1002;

  private WebView webView;
  private ValueCallback<Uri[]> filePathCallback;
  private Uri cameraPhotoUri;
  private PrintJob activePrintJob;

  public class PrintBridge {
    @JavascriptInterface
    public void print() {
      runOnUiThread(() -> createWebPrintJob(webView));
    }
  }

  @Override
  protected void onCreate(Bundle savedInstanceState) {
    super.onCreate(savedInstanceState);
    setContentView(R.layout.activity_main);

    webView = findViewById(R.id.webview);
    WebSettings settings = webView.getSettings();
    settings.setJavaScriptEnabled(true);
    settings.setDomStorageEnabled(true);
    settings.setAllowFileAccess(true);
    settings.setMediaPlaybackRequiresUserGesture(false);

    webView.addJavascriptInterface(new PrintBridge(), "AndroidPrint");

    webView.setWebViewClient(new WebViewClient() {
      @Override
      public void onPageFinished(WebView view, String url) {
        super.onPageFinished(view, url);
        view.evaluateJavascript(
            "window.print = function() { if (window.AndroidPrint) { window.AndroidPrint.print(); } };",
            null);
      }
    });

    webView.setWebChromeClient(new WebChromeClient() {
      @Override
      public boolean onShowFileChooser(
          WebView view,
          ValueCallback<Uri[]> callback,
          FileChooserParams fileChooserParams) {
        if (filePathCallback != null) {
          filePathCallback.onReceiveValue(null);
        }
        filePathCallback = callback;

        List<Intent> extraIntents = new ArrayList<>();
        Intent takePictureIntent = createCameraIntent();
        if (takePictureIntent != null) {
          extraIntents.add(takePictureIntent);
        }

        Intent contentIntent = new Intent(Intent.ACTION_GET_CONTENT);
        contentIntent.addCategory(Intent.CATEGORY_OPENABLE);
        contentIntent.setType("*/*");
        String[] acceptTypes = fileChooserParams.getAcceptTypes();
        if (acceptTypes != null && acceptTypes.length > 0 && acceptTypes[0] != null && !acceptTypes[0].isEmpty()) {
          contentIntent.putExtra(Intent.EXTRA_MIME_TYPES, acceptTypes);
        }

        Intent chooserIntent = new Intent(Intent.ACTION_CHOOSER);
        chooserIntent.putExtra(Intent.EXTRA_INTENT, contentIntent);
        if (!extraIntents.isEmpty()) {
          chooserIntent.putExtra(Intent.EXTRA_INITIAL_INTENTS, extraIntents.toArray(new Intent[0]));
        }

        try {
          startActivityForResult(chooserIntent, FILE_CHOOSER_REQUEST_CODE);
          return true;
        } catch (Exception e) {
          cancelFileChooser();
          return false;
        }
      }
    });

    ensureRuntimePermissions();
    webView.loadUrl("file:///android_asset/index.html");
  }

  private void createWebPrintJob(WebView view) {
    PrintManager printManager = (PrintManager) getSystemService(Context.PRINT_SERVICE);
    if (printManager == null || view == null) {
      return;
    }
    String jobName = getString(R.string.app_name) + " Document";
    PrintDocumentAdapter printAdapter = view.createPrintDocumentAdapter(jobName);
    activePrintJob = printManager.print(
        jobName,
        printAdapter,
        new PrintAttributes.Builder().build());
  }

  private void ensureRuntimePermissions() {
    List<String> needed = new ArrayList<>();
    if (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA)
        != PackageManager.PERMISSION_GRANTED) {
      needed.add(Manifest.permission.CAMERA);
    }
    if (!needed.isEmpty()) {
      ActivityCompat.requestPermissions(
          this,
          needed.toArray(new String[0]),
          PERMISSION_REQUEST_CODE);
    }
  }

  private Intent createCameraIntent() {
    Intent takePictureIntent = new Intent(MediaStore.ACTION_IMAGE_CAPTURE);
    if (takePictureIntent.resolveActivity(getPackageManager()) == null) {
      return null;
    }
    try {
      File photoFile = createImageFile();
      cameraPhotoUri = FileProvider.getUriForFile(
          this,
          getPackageName() + ".fileprovider",
          photoFile);
      takePictureIntent.putExtra(MediaStore.EXTRA_OUTPUT, cameraPhotoUri);
      takePictureIntent.addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION);
      takePictureIntent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
      return takePictureIntent;
    } catch (IOException e) {
      cameraPhotoUri = null;
      return null;
    }
  }

  private File createImageFile() throws IOException {
    String timeStamp = new SimpleDateFormat("yyyyMMdd_HHmmss", Locale.US).format(new Date());
    File storageDir = getExternalFilesDir(Environment.DIRECTORY_PICTURES);
    return File.createTempFile("IMG_" + timeStamp + "_", ".jpg", storageDir);
  }

  private void cancelFileChooser() {
    if (filePathCallback != null) {
      filePathCallback.onReceiveValue(null);
      filePathCallback = null;
    }
    cameraPhotoUri = null;
  }

  @Override
  protected void onActivityResult(int requestCode, int resultCode, Intent data) {
    super.onActivityResult(requestCode, resultCode, data);
    if (requestCode != FILE_CHOOSER_REQUEST_CODE) {
      return;
    }
    if (filePathCallback == null) {
      return;
    }

    Uri[] results = null;
    if (resultCode == Activity.RESULT_OK) {
      if (data != null && data.getClipData() != null) {
        int count = data.getClipData().getItemCount();
        results = new Uri[count];
        for (int i = 0; i < count; i++) {
          results[i] = data.getClipData().getItemAt(i).getUri();
        }
      } else if (data != null && data.getData() != null) {
        results = new Uri[] { data.getData() };
      } else if (cameraPhotoUri != null) {
        results = new Uri[] { cameraPhotoUri };
      }
    }

    filePathCallback.onReceiveValue(results);
    filePathCallback = null;
    cameraPhotoUri = null;
  }

  @Override
  public void onBackPressed() {
    if (webView != null && webView.canGoBack()) {
      webView.goBack();
    } else {
      super.onBackPressed();
    }
  }
}
EOF
