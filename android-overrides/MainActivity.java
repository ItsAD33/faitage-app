package fr.faitage.app;

import android.content.Intent;
import android.graphics.Color;
import android.net.Uri;
import android.os.Bundle;
import android.util.Base64;
import android.view.View;
import android.webkit.JavascriptInterface;
import android.webkit.WebView;
import androidx.core.content.FileProvider;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.core.view.WindowInsetsControllerCompat;
import com.getcapacitor.BridgeActivity;
import com.getcapacitor.WebViewListener;
import java.io.File;
import java.io.FileOutputStream;
import org.json.JSONObject;

/**
 * Écran principal de l'app Android Faîtage : la page faitage.fr/metre/ dans la coque Capacitor.
 * - Bande bleu nuit sous l'heure et sous la barre de navigation ; la page reste entre les deux (et au-dessus du clavier).
 * - Connexion Google native (module FaitageGoogle).
 * - « Enregistrer le PDF » : le fichier créé par la page est proposé au partage (e-mail, WhatsApp, Drive…).
 */
public class MainActivity extends BridgeActivity {

    private static final int BLEU_NUIT = 0xFF0A1020;
    private static final int TAILLE_MAX_PDF = 40 * 1024 * 1024;

    @Override
    public void onCreate(Bundle savedInstanceState) {
        registerPlugin(FaitageGoogle.class);
        super.onCreate(savedInstanceState);
        cadre();
        pdf();
    }

    @SuppressWarnings("deprecation")
    private void cadre() {
        WindowCompat.setDecorFitsSystemWindows(getWindow(), false);
        getWindow().setStatusBarColor(Color.TRANSPARENT);
        getWindow().setNavigationBarColor(Color.TRANSPARENT);
        WindowInsetsControllerCompat barres = new WindowInsetsControllerCompat(getWindow(), getWindow().getDecorView());
        barres.setAppearanceLightStatusBars(false);
        barres.setAppearanceLightNavigationBars(false);

        WebView page = getBridge().getWebView();
        View cadre = (View) page.getParent();
        cadre.setBackgroundColor(BLEU_NUIT);
        ViewCompat.setOnApplyWindowInsetsListener(cadre, (v, marges) -> {
            Insets b = marges.getInsets(WindowInsetsCompat.Type.systemBars() | WindowInsetsCompat.Type.displayCutout());
            Insets clavier = marges.getInsets(WindowInsetsCompat.Type.ime());
            v.setPadding(b.left, b.top, b.right, Math.max(b.bottom, clavier.bottom));
            return WindowInsetsCompat.CONSUMED;
        });
        ViewCompat.requestApplyInsets(cadre);
    }

    private void pdf() {
        WebView page = getBridge().getWebView();
        page.addJavascriptInterface(new PontPdf(), "FaitagePdf");
        // Retient le nom du fichier choisi par la page (lien <a download="…">)
        getBridge().addWebViewListener(new WebViewListener() {
            @Override
            public void onPageLoaded(WebView webView) {
                webView.evaluateJavascript(
                    "document.addEventListener('click',function(e){var a=e.target&&e.target.closest&&e.target.closest('a[download]');if(a)window.__fxNom=a.getAttribute('download')||'';},true);",
                    null
                );
            }
        });
        page.setDownloadListener((url, agent, disposition, type, taille) -> {
            if (url.startsWith("blob:")) {
                String js = "(function(){var x=new XMLHttpRequest();x.open('GET'," + JSONObject.quote(url) + ",true);x.responseType='blob';"
                    + "x.onload=function(){var r=new FileReader();r.onloadend=function(){FaitagePdf.recevoir(String(r.result).split(',')[1]||'',window.__fxNom||'',x.response.type||'');};r.readAsDataURL(x.response);};x.send();})();";
                page.evaluateJavascript(js, null);
            } else if (url.startsWith("https://")) {
                startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse(url)));
            }
        });
    }

    private class PontPdf {
        @JavascriptInterface
        public void recevoir(String base64, String nom, String type) {
            if (base64 == null || base64.isEmpty() || base64.length() > TAILLE_MAX_PDF * 4 / 3 + 8) return;
            runOnUiThread(() -> {
                String adresse = getBridge().getWebView().getUrl();
                String hote = adresse == null ? null : Uri.parse(adresse).getHost();
                if (hote == null || !(hote.equals("faitage.fr") || hote.endsWith(".faitage.fr"))) return;
                try {
                    byte[] octets = Base64.decode(base64, Base64.DEFAULT);
                    String propre = (nom == null ? "" : nom).replaceAll("[^A-Za-z0-9._-]+", "-");
                    if (propre.isEmpty() || propre.startsWith(".")) propre = "Faitage.pdf";
                    if (propre.length() > 100) propre = propre.substring(0, 100);
                    File dossier = new File(getCacheDir(), "pdf");
                    if (!dossier.exists() && !dossier.mkdirs()) return;
                    File fichier = new File(dossier, propre);
                    try (FileOutputStream sortie = new FileOutputStream(fichier)) {
                        sortie.write(octets);
                    }
                    Uri lien = FileProvider.getUriForFile(MainActivity.this, getPackageName() + ".fileprovider", fichier);
                    Intent envoi = new Intent(Intent.ACTION_SEND);
                    envoi.setType(type == null || type.isEmpty() ? "application/pdf" : type);
                    envoi.putExtra(Intent.EXTRA_STREAM, lien);
                    envoi.putExtra(Intent.EXTRA_SUBJECT, propre);
                    envoi.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                    startActivity(Intent.createChooser(envoi, "Envoyer ou enregistrer le PDF"));
                } catch (Exception e) {
                    getBridge().getWebView().evaluateJavascript("alert('Le PDF n\\u2019a pas pu être ouvert. Réessayez.')", null);
                }
            });
        }
    }
}
