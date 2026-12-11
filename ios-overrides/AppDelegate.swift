import UIKit
import Capacitor
import WebKit
import AuthenticationServices
import CryptoKit

@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        return true
    }

    func applicationWillTerminate(_ application: UIApplication) {
    }

    // Cycle de vie UIScene : requis par le SDK iOS 26/27, sinon l'app plante au lancement.
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
    }
}

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    // La fenêtre et le contrôleur racine (le pont Capacitor) sont chargés automatiquement
    // à partir de Main.storyboard grâce à UISceneStoryboardFile dans l'Info.plist.
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        let urlContexts = connectionOptions.urlContexts
        let userActivities = connectionOptions.userActivities
        DispatchQueue.main.async {
            if !urlContexts.isEmpty {
                self.handleURLContexts(urlContexts)
            }
            for activity in userActivities {
                self.handleUserActivity(activity)
            }
        }
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        handleURLContexts(URLContexts)
    }

    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        handleUserActivity(userActivity)
    }

    private func handleURLContexts(_ URLContexts: Set<UIOpenURLContext>) {
        for context in URLContexts {
            var options: [UIApplication.OpenURLOptionsKey: Any] = [:]
            if let sourceApplication = context.options.sourceApplication {
                options[.sourceApplication] = sourceApplication
            }
            _ = ApplicationDelegateProxy.shared.application(UIApplication.shared, open: context.url, options: options)
        }
    }

    private func handleUserActivity(_ userActivity: NSUserActivity) {
        _ = ApplicationDelegateProxy.shared.application(UIApplication.shared, continue: userActivity, restorationHandler: { _ in })
    }
}

// Cadre de l'app : bande sombre sous l'heure et la batterie, puis la page jusqu'au bord bas de l'écran.
// La page gère elle-même la zone de la barre d'accueil (env(safe-area-inset-bottom)) : rien de noir en bas.
// Déclaré dans Main.storyboard à la place de CAPBridgeViewController (voir codemagic.yaml).
@objc(FaitageConteneur)
class FaitageConteneur: UIViewController {

    private let page = FaitageViewController()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 10.0 / 255.0, green: 16.0 / 255.0, blue: 32.0 / 255.0, alpha: 1)
        addChild(page)
        guard let vuePage = page.view else { return }
        vuePage.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(vuePage)
        NSLayoutConstraint.activate([
            vuePage.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            vuePage.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            vuePage.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            vuePage.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        page.didMove(toParent: self)
    }

    // L'apparence de la barre d'état reste pilotée par Capacitor.
    override var childForStatusBarStyle: UIViewController? { return page }
    override var childForStatusBarHidden: UIViewController? { return page }
}

// La page web de Faîtage, avec le retour par glissement.
@objc(FaitageViewController)
class FaitageViewController: CAPBridgeViewController {

    // WKWebView ne garde qu'une référence faible vers son délégué : il faut le conserver ici.
    private var filtre: FiltreNavigation?

    override func capacitorDidLoad() {
        super.capacitorDidLoad()
        bridge?.registerPluginInstance(FaitageGoogle())
        bridge?.registerPluginInstance(FaitageApple())
        guard let vue = webView else { return }
        // Pas de rebond : la barre d'onglets reste collée en bas, sans laisser voir le fond de l'app.
        vue.scrollView.bounces = false
        vue.scrollView.decelerationRate = .normal
        vue.allowsBackForwardNavigationGestures = true
        if let origine = vue.navigationDelegate as? WebViewDelegationHandler {
            let f = FiltreNavigation(origine)
            filtre = f
            vue.navigationDelegate = f
        }
    }
}

// Capacitor affiche l'écran « Pas de connexion » au moindre chargement interrompu, même quand il est
// seulement remplacé par un autre (double appui, redirection). Ces faux échecs sont ignorés ici ;
// tout le reste est transmis à Capacitor sans changement.
class FiltreNavigation: NSObject, WKNavigationDelegate {

    private let origine: WebViewDelegationHandler

    init(_ origine: WebViewDelegationHandler) {
        self.origine = origine
        super.init()
    }

    private func fauxEchec(_ error: Error) -> Bool {
        let e = error as NSError
        if e.domain == NSURLErrorDomain && e.code == NSURLErrorCancelled { return true }
        return e.domain == "WebKitErrorDomain" && e.code == 102
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        if fauxEchec(error) { return }
        origine.webView(webView, didFail: navigation, withError: error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if fauxEchec(error) { return }
        origine.webView(webView, didFailProvisionalNavigation: navigation, withError: error)
    }

    override func responds(to aSelector: Selector!) -> Bool {
        return super.responds(to: aSelector) || origine.responds(to: aSelector)
    }

    override func forwardingTarget(for aSelector: Selector!) -> Any? {
        return origine.responds(to: aSelector) ? origine : nil
    }
}

// Connexion Google : fenêtre sécurisée d'iOS (Google refuse les pages web intégrées aux apps).
// Échange standard « code + PKCE », sans secret dans l'app. Le jeton d'identité obtenu est remis à la page
// faitage.fr, qui le fait vérifier par le serveur avant d'ouvrir la session.
@objc(FaitageGoogle)
class FaitageGoogle: CAPPlugin, CAPBridgedPlugin, ASWebAuthenticationPresentationContextProviding {

    let identifier = "FaitageGoogle"
    let jsName = "FaitageGoogle"
    let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "connecter", returnType: CAPPluginReturnPromise)
    ]

    private var session: ASWebAuthenticationSession?

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        return self.bridge?.webView?.window ?? ASPresentationAnchor()
    }

    private func alea() -> String {
        // deux identifiants aléatoires du système : 64 caractères
        return (UUID().uuidString + UUID().uuidString).replacingOccurrences(of: "-", with: "").lowercased()
    }

    @objc func connecter(_ call: CAPPluginCall) {
        let client = call.getString("clientId") ?? ""
        let suffixe = ".apps.googleusercontent.com"
        guard client.range(of: "^[0-9]+-[a-z0-9]+\\.apps\\.googleusercontent\\.com$", options: .regularExpression) != nil else {
            call.reject("Connexion Google indisponible.", "CONFIG")
            return
        }
        let schema = "com.googleusercontent.apps." + String(client.dropLast(suffixe.count))
        let retour = schema + ":/oauth2redirect"
        let secret = alea()
        let etat = alea()
        let empreinte = Data(SHA256.hash(data: Data(secret.utf8))).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")

        var adresse = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")!
        adresse.queryItems = [
            URLQueryItem(name: "client_id", value: client),
            URLQueryItem(name: "redirect_uri", value: retour),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: "openid email profile"),
            URLQueryItem(name: "prompt", value: "select_account"),
            URLQueryItem(name: "code_challenge", value: empreinte),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "state", value: etat)
        ]
        guard let url = adresse.url else {
            call.reject("Connexion Google indisponible.", "CONFIG")
            return
        }

        DispatchQueue.main.async {
            let s = ASWebAuthenticationSession(url: url, callbackURLScheme: schema) { [weak self] reponse, erreur in
                self?.session = nil
                if let e = erreur as? ASWebAuthenticationSessionError, e.code == .canceledLogin {
                    call.reject("Connexion annulée.", "ANNULE")
                    return
                }
                let champs = reponse.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems } ?? []
                let lire: (String) -> String? = { nom in champs.first(where: { $0.name == nom })?.value }
                guard let code = lire("code"), lire("state") == etat else {
                    call.reject("Google n'a pas confirmé la connexion. Réessayez.", "REFUS")
                    return
                }
                self?.echanger(code: code, client: client, retour: retour, secret: secret, call: call)
            }
            s.presentationContextProvider = self
            self.session = s
            if !s.start() {
                self.session = nil
                call.reject("La fenêtre Google n'a pas pu s'ouvrir. Réessayez.", "FENETRE")
            }
        }
    }

    private func echanger(code: String, client: String, retour: String, secret: String, call: CAPPluginCall) {
        var corps = URLComponents()
        corps.queryItems = [
            URLQueryItem(name: "client_id", value: client),
            URLQueryItem(name: "code", value: code),
            URLQueryItem(name: "code_verifier", value: secret),
            URLQueryItem(name: "grant_type", value: "authorization_code"),
            URLQueryItem(name: "redirect_uri", value: retour)
        ]
        var demande = URLRequest(url: URL(string: "https://oauth2.googleapis.com/token")!)
        demande.httpMethod = "POST"
        demande.timeoutInterval = 20
        demande.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        demande.httpBody = (corps.percentEncodedQuery ?? "").replacingOccurrences(of: "+", with: "%2B").data(using: .utf8)
        URLSession.shared.dataTask(with: demande) { donnees, _, _ in
            guard let donnees = donnees,
                  let objet = try? JSONSerialization.jsonObject(with: donnees) as? [String: Any],
                  let jeton = objet["id_token"] as? String else {
                call.reject("Google n'a pas confirmé la connexion. Réessayez.", "REFUS")
                return
            }
            call.resolve(["credential": jeton])
        }.resume()
    }
}

// Connexion avec Apple : fenêtre d'iOS. Le jeton signé par Apple est remis à la page faitage.fr,
// qui le fait vérifier par le serveur avant d'ouvrir la session.
@objc(FaitageApple)
class FaitageApple: CAPPlugin, CAPBridgedPlugin, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {

    let identifier = "FaitageApple"
    let jsName = "FaitageApple"
    let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "connecter", returnType: CAPPluginReturnPromise)
    ]

    private var appel: CAPPluginCall?
    private var fenetre: ASAuthorizationController?

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        return self.bridge?.webView?.window ?? ASPresentationAnchor()
    }

    @objc func connecter(_ call: CAPPluginCall) {
        guard let defi = call.getString("defi"), !defi.isEmpty else {
            call.reject("Connexion Apple indisponible.", "CONFIG")
            return
        }
        DispatchQueue.main.async {
            let demande = ASAuthorizationAppleIDProvider().createRequest()
            demande.requestedScopes = [.fullName, .email]
            demande.nonce = defi
            let c = ASAuthorizationController(authorizationRequests: [demande])
            c.delegate = self
            c.presentationContextProvider = self
            self.appel = call
            self.fenetre = c
            c.performRequests()
        }
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        let call = appel
        appel = nil
        fenetre = nil
        guard let identite = authorization.credential as? ASAuthorizationAppleIDCredential,
              let donnees = identite.identityToken,
              let jeton = String(data: donnees, encoding: .utf8) else {
            call?.reject("Apple n'a pas confirmé la connexion. Réessayez.", "REFUS")
            return
        }
        let nom = [identite.fullName?.givenName, identite.fullName?.familyName].compactMap { $0 }.joined(separator: " ")
        call?.resolve(["credential": jeton, "nom": nom])
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        let call = appel
        appel = nil
        fenetre = nil
        if let e = error as? ASAuthorizationError, e.code == .canceled {
            call?.reject("Connexion annulée.", "ANNULE")
            return
        }
        call?.reject("Connexion Apple impossible pour le moment. Réessayez.", "REFUS")
    }
}
