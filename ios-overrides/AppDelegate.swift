import UIKit
import Capacitor
import WebKit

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

// Écran principal : la page web de Faîtage, avec un défilement naturel et le retour par glissement.
// Déclaré dans Main.storyboard à la place de CAPBridgeViewController (voir codemagic.yaml).
@objc(FaitageViewController)
class FaitageViewController: CAPBridgeViewController {

    // WKWebView ne garde qu'une référence faible vers son délégué : il faut le conserver ici.
    private var filtre: FiltreNavigation?

    override func capacitorDidLoad() {
        super.capacitorDidLoad()
        guard let vue = webView else { return }
        vue.scrollView.bounces = true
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
