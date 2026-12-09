# Réglages iOS à ajouter dans le projet généré

Ces valeurs vont dans `ios/App/App/Info.plist` (créé par `npx cap add ios` sur le Mac
de compilation, ou par Codemagic). Elles expliquent à l'utilisateur pourquoi l'app
demande une autorisation : **sans ces textes, Apple refuse l'application.**

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Votre position sert à centrer la carte sur le chantier où vous vous trouvez, pour mesurer le toit sans taper l'adresse.</string>

<key>NSCameraUsageDescription</key>
<string>L'appareil photo sert à joindre une photo du toit à votre devis.</string>

<key>NSPhotoLibraryAddUsageDescription</key>
<string>Pour enregistrer vos devis et rapports en PDF dans vos photos.</string>
```

- La caméra et les photos ne sont utiles que si vous ajoutez ces fonctions plus tard ;
  gardez quand même les textes, ils ne gênent pas.
- Chargement HTTPS uniquement (faitage.fr) : aucune exception « App Transport
  Security » n'est nécessaire.
