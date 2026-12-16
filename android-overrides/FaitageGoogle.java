package fr.faitage.app;

import android.os.CancellationSignal;
import androidx.core.content.ContextCompat;
import androidx.credentials.Credential;
import androidx.credentials.CredentialManager;
import androidx.credentials.CredentialManagerCallback;
import androidx.credentials.CustomCredential;
import androidx.credentials.GetCredentialRequest;
import androidx.credentials.GetCredentialResponse;
import androidx.credentials.exceptions.GetCredentialCancellationException;
import androidx.credentials.exceptions.GetCredentialException;
import androidx.credentials.exceptions.NoCredentialException;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption;
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential;

/**
 * Connexion Google sur Android : fenêtre « Se connecter avec Google » du système (Credential Manager).
 * Même interface que le module iOS : connecter() renvoie { credential: jeton d'identité }, que la page faitage.fr
 * fait vérifier par le serveur (destinataire = ID client Web de faitage.fr) avant d'ouvrir la session.
 * Côté Google Cloud, un ID client de type « Android » (fr.faitage.app + empreinte SHA-1) doit exister dans le même projet.
 */
@CapacitorPlugin(name = "FaitageGoogle")
public class FaitageGoogle extends Plugin {

    /** ID client Web de faitage.fr (public, le même que sur le site). */
    private static final String CLIENT_WEB = "998730539419-l0uakb616ss4jk0kil69aseh7jgltujq.apps.googleusercontent.com";

    @PluginMethod
    public void connecter(PluginCall call) {
        // La page envoie l'ID client iOS ; sur Android, c'est l'ID client Web qui est attendu par le serveur.
        String client = call.getString("clientIdWeb", CLIENT_WEB);
        if (client == null || !client.matches("^[0-9]+-[a-z0-9]+\\.apps\\.googleusercontent\\.com$")) {
            call.reject("Connexion Google indisponible.", "CONFIG");
            return;
        }
        GetSignInWithGoogleOption option = new GetSignInWithGoogleOption.Builder(client).build();
        GetCredentialRequest demande = new GetCredentialRequest.Builder().addCredentialOption(option).build();
        CredentialManager gestionnaire = CredentialManager.create(getContext());
        gestionnaire.getCredentialAsync(
            getActivity(),
            demande,
            new CancellationSignal(),
            ContextCompat.getMainExecutor(getContext()),
            new CredentialManagerCallback<GetCredentialResponse, GetCredentialException>() {
                @Override
                public void onResult(GetCredentialResponse reponse) {
                    Credential c = reponse.getCredential();
                    if (c instanceof CustomCredential && GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL.equals(c.getType())) {
                        try {
                            GoogleIdTokenCredential g = GoogleIdTokenCredential.Companion.createFrom(c.getData());
                            JSObject o = new JSObject();
                            o.put("credential", g.getIdToken());
                            call.resolve(o);
                            return;
                        } catch (Exception e) {
                            // jeton illisible : traité comme un refus
                        }
                    }
                    call.reject("Google n'a pas confirmé la connexion. Réessayez.", "REFUS");
                }

                @Override
                public void onError(GetCredentialException e) {
                    if (e instanceof GetCredentialCancellationException) {
                        call.reject("Connexion annulée.", "ANNULE");
                    } else if (e instanceof NoCredentialException) {
                        call.reject("Aucun compte Google n'est disponible sur ce téléphone.", "AUCUN");
                    } else {
                        call.reject("Connexion Google impossible pour le moment. Réessayez.", "REFUS");
                    }
                }
            }
        );
    }
}
