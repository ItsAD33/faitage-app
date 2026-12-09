# Application iOS Faîtage — guide de A à Z

Ce dossier contient **toute l'application iOS prête à compiler**. Elle réutilise
votre application web (faitage.fr/metre) dans une coque native **Capacitor** :
un seul code à entretenir, et les évolutions du site arrivent aussitôt dans l'app.

La compilation se fait **dans le nuage avec Codemagic** (aucun Mac nécessaire).
Vous avez déjà un compte développeur Apple : parfait, il sert à publier.

---

## ⚠️ Deux adaptations du code à faire AVANT de soumettre

Apple refuse deux choses très fréquemment. On les règle une fois pour toutes, côté
application web (je peux le faire, c'est une mise à jour du plugin WordPress) :

1. **Masquer l'achat d'abonnement dans l'app (règle Apple 3.1.1).**
   Apple interdit de vendre un abonnement en dehors de son propre système de
   paiement à l'intérieur d'une app. Dans l'app, on n'affiche donc **pas** les
   boutons « Passer à Plus / Pro » ni le paiement : l'app sert à **se connecter et
   travailler**. Les nouveaux abonnés souscrivent sur le site, au navigateur.
   → L'app détecte qu'elle tourne dans Capacitor et cache l'achat.

2. **Ajouter une vraie fonction native (règle Apple 4.2).**
   Une app qui n'est « qu'un site web » est souvent refusée. On ajoute donc la
   **position GPS native** : un bouton « Mesurer le toit où je suis » qui utilise
   le GPS du téléphone. C'est utile sur le terrain et ça satisfait Apple.

Ces deux points sont des modifications de `app.js` (déployées comme d'habitude via
le plugin). **Dites-moi « fais les adaptations » et je m'en occupe.**

---

## Ce qui est déjà prêt dans ce dossier

| Fichier | Rôle |
|---|---|
| `capacitor.config.ts` | Réglages de l'app : nom, identifiant `fr.faitage.app`, chargement de faitage.fr/metre, page hors-ligne |
| `package.json` | Capacitor et ses modules natifs (position, partage, réseau, barre d'état…) |
| `www/index.html`, `www/offline.html` | Page de secours et écran « pas de connexion » |
| `resources/icon.png` (1024²), `resources/splash.png` (2732²) | Icône et écran de démarrage, générés depuis votre logo |
| `codemagic.yaml` | La recette de compilation dans le nuage |
| `ios-reglages.md` | Textes d'autorisation à mettre dans le projet iOS |

---

## Étape A — Mettre ce projet sur GitHub

Codemagic lit le code depuis GitHub.
1. Créez un dépôt **privé** sur github.com (ex. `faitage-app`).
2. Envoyez-y le contenu de ce dossier `app-mobile/`.
   (Si vous n'êtes pas à l'aise avec Git, je peux vous préparer les commandes.)

## Étape B — Créer l'app dans App Store Connect

1. Allez sur **appstoreconnect.apple.com** → **Mes apps** → **＋** → **Nouvelle app**.
2. Plateforme **iOS**, nom **Faîtage**, langue **Français**.
3. **Identifiant de l'offre (Bundle ID)** : créez-en un égal à **`fr.faitage.app`**
   (sur developer.apple.com → Identifiers si besoin). Il doit être identique à
   celui de `capacitor.config.ts`.
4. Une fois l'app créée, notez son **Apple ID** (un nombre, dans « Informations
   générales »). Reportez-le dans `codemagic.yaml` à la place de `0000000000`.

## Étape C — Clé API pour la compilation

1. App Store Connect → **Utilisateurs et accès** → **Clés API** (onglet Integrations)
   → **＋**, rôle **App Manager**.
2. Téléchargez le fichier `.p8` (une seule fois possible), notez le **Key ID** et
   l'**Issuer ID**.

## Étape D — Codemagic (compilation dans le nuage)

1. Créez un compte sur **codemagic.io** (gratuit pour commencer) et connectez votre
   GitHub.
2. **Teams → Integrations → App Store Connect** : ajoutez la clé (.p8, Key ID,
   Issuer ID) et **nommez-la exactement `Faitage ASC Key`** (c'est le nom attendu
   par `codemagic.yaml`).
3. Ajoutez l'application (le dépôt `faitage-app`). Codemagic détecte `codemagic.yaml`.
4. Lancez le workflow **« Faîtage iOS »**. À la fin, l'app part automatiquement sur
   **TestFlight**.

## Étape E — Tester sur votre iPhone

1. Installez **TestFlight** depuis l'App Store sur votre iPhone.
2. Dans App Store Connect → votre app → **TestFlight**, ajoutez-vous comme testeur.
3. Ouvrez l'app, connectez-vous, mesurez un toit : vérifiez tout le parcours.

## Étape F — Remplir la fiche App Store

Dans App Store Connect → votre app :
- **Captures d'écran** (obligatoires) : prises depuis l'app sur iPhone (je peux vous
  préparer des visuels si besoin).
- **Description, mots-clés, catégorie** (Entreprise ou Utilitaires), **URL de
  l'assistance** et **URL de confidentialité** (page « politique de confidentialité »
  de faitage.fr).
- **Confidentialité des données** : déclarez la position (utilisée pour la fonction
  de localisation, non reliée à l'identité) et le compte (e-mail pour l'identification).

## Étape G — Soumettre

1. Dans `codemagic.yaml`, passez `submit_to_app_store` à `true` (ou faites-le à la
   main depuis App Store Connect en sélectionnant le build TestFlight).
2. Cliquez **Envoyer pour validation**. Délai Apple : en général 24–48 h.

---

## Mises à jour plus tard

L'app chargeant le site, **la plupart des améliorations (métré, devis…) arrivent
sans repasser par Apple** : il suffit de mettre à jour le plugin WordPress.
Vous ne recompilez l'app (nouvelle version Codemagic) que pour changer l'icône, les
autorisations, les modules natifs ou le numéro de version.

## Coûts

- Compte développeur Apple : **99 €/an** (déjà pris).
- Codemagic : offre gratuite (500 min/mois de compilation) suffisante au début ;
  au-delà, à partir d'environ 0,095 €/min ou un forfait.
- Aucun Mac à acheter.
