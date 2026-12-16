# Application Android Faîtage : guide de A à Z (Google Play)

C'est **la même coque que l'app iPhone** : elle affiche faitage.fr/metre. Tout ce que vous
changez sur le site arrive aussitôt dans l'app Android. Elle est compilée dans le nuage par
**Codemagic** (workflow « Faîtage Android »), à partir du même dépôt GitHub `ItsAD33/faitage-app`.

Ce que contient l'app Android :
- identifiant `fr.faitage.app`, nom « Faîtage », icône et écran de démarrage bleu nuit ;
- le bouton **« Mesurer le toit où je suis »** (GPS du téléphone) ;
- la **connexion Google** native (fenêtre « Se connecter avec Google » d'Android) ;
- « Enregistrer le PDF » ouvre le partage d'Android (e-mail, WhatsApp, Drive…) ;
- **aucun achat** : comme sur iPhone, l'abonnement se prend seulement sur le site. Le site masque
  déjà les formules et les prix dans l'app (même détection que pour iPhone). Il n'y a rien à changer
  sur le site.

> Google exige que les nouvelles apps visent **Android 16 (API 36)**. L'app iPhone reste en
> Capacitor 6 ; seule la compilation Android passe en Capacitor 8, qui vise l'API 36.
> Le workflow iOS n'est pas modifié.

---

## Ce qu'il vous faut

- **Un téléphone Android** (le vôtre ou un téléphone prêté). Google demande aux nouveaux comptes
  personnels de prouver qu'ils ont accès à un vrai téléphone Android (avec l'app « Google Play
  Console »). Il servira aussi à tester l'app.
- **25 $**, une seule fois, pour le compte développeur.
- Une **pièce d'identité**.

---

## Étape 1 : créer le compte développeur Google Play (vous)

1. Allez sur **play.google.com/console/signup** avec le compte Google de Faîtage.
2. **Choisissez le type de compte.** C'est la décision importante :
   - **Organisation** (votre entreprise) : il faut un **numéro D-U-N-S** (gratuit, à demander sur
     le site de Dun & Bradstreet, compter quelques jours à 2 semaines). Avantage : **pas de test
     fermé obligatoire** de 14 jours.
   - **Personnel** (à votre nom) : plus rapide à ouvrir, mais **test fermé obligatoire** avant
     la publication (12 testeurs pendant 14 jours, voir l'étape 5).
3. Remplissez les coordonnées, payez **25 $** et faites la **vérification d'identité** (photo de
   la pièce d'identité). Comptez de quelques heures à quelques jours.
4. Installez l'app **Google Play Console** sur le téléphone Android et confirmez l'accès quand la
   console le demande.
5. Comme pour Apple, déclarez-vous **commerçant (« trader »)** : vous vendez un service
   professionnel. Votre adresse et votre téléphone professionnels apparaîtront sur la fiche (règle
   européenne DSA).

## Étape 2 : créer la clé de signature (vous, une seule fois)

Google demande que chaque version soit signée avec **votre clé d'envoi** (*upload key*). C'est un
fichier `.jks` avec un mot de passe. **Vous le créez et vous le gardez : je ne le vois jamais.**
(Si vous le perdez, Google peut le remplacer : ce n'est pas catastrophique, mais gardez-en une
copie sur une clé USB.)

1. Installez Java (outil `keytool`). Dans PowerShell :
   ```powershell
   winget install Microsoft.OpenJDK.21
   ```
2. **Fermez puis rouvrez PowerShell**, puis lancez :
   ```powershell
   keytool -genkeypair -v -keystore "$HOME\Desktop\faitage-upload.jks" -alias faitage -keyalg RSA -keysize 2048 -validity 10000
   ```
   Il demande un **mot de passe** (choisissez-en un solide et notez-le dans votre gestionnaire de
   mots de passe), puis nom, entreprise, ville, pays (`FR`). Répondez `oui` à la fin.
3. Le fichier `faitage-upload.jks` est sur votre Bureau. **Ne l'envoyez jamais par e-mail et ne le
   mettez pas dans le dossier du projet.**

## Étape 3 : donner la clé à Codemagic et compiler

1. Codemagic → **Team settings → codemagic.yaml settings → Code signing identities → Android
   keystores** → **Add keystore** :
   - fichier : `faitage-upload.jks`
   - *Keystore password* et *Key password* : votre mot de passe
   - *Key alias* : `faitage`
   - *Reference name* : **`faitage_upload`** (exactement ce nom)
2. Envoyez le nouveau code sur GitHub (commande donnée dans la conversation).
3. Codemagic → app `faitage-app` → **Start new build** → workflow **« Faîtage Android »**.
4. À la fin (≈ 10 min), téléchargez dans *Artifacts* :
   - `app-release.aab` : le fichier pour Google Play ;
   - `app-release.apk` : pour essayer l'app directement sur le téléphone Android.

## Étape 4 : créer l'app dans la Play Console (vous)

1. Play Console → **Créer une application** : nom **Faîtage**, langue **Français (France)**,
   **Application**, **Gratuite**, cochez les déclarations.
2. **Configurer l'application** (tableau de bord, liste « Configurer votre application ») :
   - **Accès à l'application** : « Tout ou partie de l'application est soumise à des
     restrictions » → donnez le **compte de démonstration** (le même que pour Apple) et la
     consigne : *« Touchez Mesurer, tapez 12 rue Notre-Dame Bordeaux, choisissez une suggestion,
     puis Mesurer le toit. »*
   - **Annonces** : non, l'app ne contient pas d'annonces.
   - **Classification du contenu** : catégorie « Utilitaire, productivité… », répondez non à
     tout → PEGI 3.
   - **Public cible** : 18 ans et plus.
   - **Appli d'actualités** : non. **Applis gouvernementales** : non. **Fonctionnalités
     financières** : aucune. **Santé** : non.
   - **Sécurité des données** : voir l'encadré ci-dessous.
   - **Règles de confidentialité** : `https://faitage.fr/confidentialite/`
3. **Fiche Play Store principale** : textes et images ci-dessous.

### Sécurité des données (à cocher)

- Données collectées : **oui**. Chiffrées pendant le transfert : **oui**. Les utilisateurs
  peuvent demander la suppression : **oui**.
- **Position** (approximative et précise) : collectée, **facultative**, pour les
  *fonctionnalités de l'appli* (mesurer le toit où l'on se trouve). Non partagée.
- **Informations personnelles → Adresse e-mail et Nom** : collectés, obligatoires, pour la
  *gestion du compte* et les *fonctionnalités de l'appli*. Non partagés.
- **Activité dans l'appli → Autre contenu généré par l'utilisateur** (adresses de chantiers,
  rapports, devis) : collecté, pour les *fonctionnalités de l'appli*. Non partagé.
- **Identifiants d'appareil, données financières, photos, contacts** : **non** (le paiement se
  fait sur le site, pas dans l'app).
- **Suppression du compte** : dans l'app (Mon compte → Supprimer mon compte) **et** un lien
  web. Google demande une page web qui explique comment supprimer son compte. Le plus simple est
  d'ajouter ce paragraphe à la page Confidentialité, puis de donner le lien
  `https://faitage.fr/confidentialite/` :
  > **Supprimer votre compte.** Dans Faîtage (site ou application), ouvrez *Mon compte* puis
  > touchez *Supprimer mon compte*. L'abonnement éventuel est arrêté, vos rapports, devis et
  > données de compte sont effacés. Les factures sont conservées 10 ans (obligation légale).
  > Vous pouvez aussi demander la suppression par e-mail à l'adresse de contact de Faîtage.

### Fiche Play Store (textes prêts)

- **Nom (30 car. max)** : `Faîtage – Métré de toiture`
- **Description courte (80 car. max)** :
  `Mesurez un toit depuis son adresse : surface, pentes, longueurs et matériaux.`
- **Description complète** :

```
Faîtage, c'est le métré de toiture pour les couvreurs, sans monter sur le toit.

Tapez l'adresse du chantier : en 30 secondes, Faîtage calcule la toiture à partir du relevé laser 3D de l'IGN (LiDAR HD).

CE QUE VOUS OBTENEZ
• La surface réelle de la toiture, débords compris
• La pente de chaque pan, en % et en degrés
• Les longueurs : faîtage, arêtiers, noues, égouts, rives, solins
• Les hauteurs à l'égout et au faîtage
• La liste des matériaux et les quantités
• Le plan de la toiture et la précision de la mesure

SUR LE CHANTIER
Touchez « Mesurer le toit où je suis » : le GPS du téléphone trouve le bâtiment où vous êtes.

POUR LE DEVIS
Corrigez un pan si besoin, choisissez vos matériaux et préparez votre devis. Le rapport s'enregistre en PDF et s'envoie au client en un geste.

COMPTE
Créez votre compte dans l'app (e-mail ou Google) : 2 métrés sont offerts. Si votre entreprise utilise déjà Faîtage, connectez-vous avec le même compte pour retrouver vos chantiers.

Faîtage fonctionne en France métropolitaine. Là où le relevé laser n'est pas encore publié, l'app vous laisse dessiner le toit sur la photo aérienne.

Données : © IGN (Licence Ouverte Etalab).
```

- **Catégorie** : Entreprise (ou Productivité). **E-mail de contact** : celui de Faîtage.
  **Site web** : `https://faitage.fr`.
- **Icône 512 × 512** : `faitage/app-store/google-play/icone-512.png`
- **Image de présentation 1024 × 500** : `faitage/app-store/google-play/banniere-1024x500.png`
- **Captures téléphone** (2 à 8) : `faitage/app-store/google-play/captures-1080x1920/`
  (les visuels App Store mis au format 9:16). Elles montrent un cadre d'iPhone : Google le tolère
  en général, mais **le mieux est de les remplacer par des captures prises sur le téléphone
  Android** pendant le test fermé.

> Ne mentionnez **ni les prix ni « abonnez-vous sur le site »** dans la fiche ni dans l'app :
> Google, comme Apple, accepte une app « consultation seule » (l'achat se fait ailleurs), à
> condition qu'elle ne pousse pas vers un autre moyen de paiement.

## Étape 5 : le test fermé (obligatoire pour un compte personnel)

Règle Google actuelle (vérifiée en décembre 2026) : un **compte personnel créé après le
13 novembre 2023** doit faire un **test fermé avec au moins 12 testeurs inscrits pendant 14 jours
d'affilée** avant de pouvoir demander la mise en production. (Un compte **organisation** n'est
pas concerné : passez directement à l'étape 6.)

1. Play Console → **Tester et publier → Tests → Test fermé** → **Créer un canal** (ou utiliser
   « Alpha »).
2. **Testeurs** : créez une liste d'adresses Gmail (au moins **12**, mieux 15 pour avoir de la
   marge : collègues couvreurs, famille, amis avec un téléphone Android).
3. **Créer une version** → envoyez le fichier **`app-release.aab`** de Codemagic → acceptez la
   **signature d'application par Google Play** (Google garde la clé finale, vous gardez la clé
   d'envoi) → nom de version `1.0` → **Enregistrer → Vérifier → Lancer le déploiement**.
4. Envoyez aux testeurs le **lien d'inscription** (page Testeurs). Chacun doit cliquer
   « Devenir testeur », puis **installer l'app** depuis le Play Store.
5. Gardez les 12 testeurs inscrits **14 jours sans interruption**. Demandez-leur d'ouvrir l'app
   plusieurs fois et de faire un métré : Google regarde si l'app est vraiment utilisée.
6. Au bout des 14 jours : tableau de bord → **Demander l'accès à la production** → répondez au
   questionnaire (comment vous avez recruté les testeurs, ce que vous avez corrigé…). Réponse de
   Google en 7 jours environ.

## Étape 6 : connexion Google dans l'app Android (vous, 5 minutes)

Pour que « Continuer avec Google » marche sur Android, Google doit reconnaître l'app :

1. Play Console → **Tester et publier → Intégrité de l'application → Signature de l'application**
   → copiez l'**empreinte SHA-1** de la *clé de signature d'application*.
2. **console.cloud.google.com** → le projet qui contient déjà les identifiants « Faîtage » (site
   et iPhone) → **API et services → Identifiants → Créer des identifiants → ID client OAuth** →
   type **Android** → nom `Faîtage Android`, package **`fr.faitage.app`**, empreinte SHA-1 collée.
3. (Pour l'APK installé hors Play Store : créez un 2ᵉ ID client Android avec l'empreinte de votre
   clé d'envoi, obtenue par
   `keytool -list -v -keystore "$HOME\Desktop\faitage-upload.jks" -alias faitage`.)

Aucun changement n'est nécessaire sur le site ni dans l'app : le serveur vérifie déjà ce type de
jeton Google.

## Étape 7 : publier

Une fois l'accès à la production accordé : **Production → Créer une version** → réutilisez le
même `.aab` (ou un plus récent) → pays : **France** → **Envoyer pour examen**. Vérification
Google : de quelques heures à quelques jours.

---

## Mises à jour plus tard

Comme sur iPhone, les améliorations du site arrivent sans recompiler. On ne recompile (workflow
« Faîtage Android ») que pour changer l'icône, les autorisations, le code natif ou quand Google
relève l'API exigée (chaque année, fin août). Chaque compilation prend un numéro de version plus
grand automatiquement.

Plus tard, l'envoi automatique sur la Play Console pourra être activé (compte de service Google
Play, voir la fin de `codemagic.yaml`).
