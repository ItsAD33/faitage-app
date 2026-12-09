import type { CapacitorConfig } from '@capacitor/cli';

/**
 * Configuration de l'application iOS Faîtage.
 *
 * L'application charge l'application web existante (faitage.fr/metre) dans la vue
 * native, tout en donnant accès aux fonctions natives (position GPS, partage,
 * réseau). Si le téléphone est hors ligne au démarrage, offline.html s'affiche.
 *
 * appId : identifiant unique de l'app chez Apple (Bundle ID). Il doit être
 * identique dans App Store Connect. Ne plus le changer une fois l'app publiée.
 */
const config: CapacitorConfig = {
  appId: 'fr.faitage.app',
  appName: 'Faîtage',
  webDir: 'www',
  server: {
    url: 'https://faitage.fr/metre/',
    cleartext: false,
    // Page locale affichée si le chargement échoue (téléphone hors ligne).
    errorPath: 'offline.html',
    // Pages qui restent dans l'application (le reste s'ouvre dans Safari).
    allowNavigation: [
      'faitage.fr',
      '*.faitage.fr'
    ]
  },
  ios: {
    contentInset: 'always',
    backgroundColor: '#0B1220',
    // Laisse l'application web gérer ses propres gestes de retour.
    limitsNavigationsToAppBoundDomains: false
  },
  plugins: {
    SplashScreen: {
      launchShowDuration: 1200,
      backgroundColor: '#0B1220',
      showSpinner: false
    },
    StatusBar: {
      style: 'DARK',
      backgroundColor: '#0B1220'
    }
  }
};

export default config;
