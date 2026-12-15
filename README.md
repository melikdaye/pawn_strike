# Pawn Strike v2.0

A tactical chess-inspired hidden-king puzzle game built with Flutter.

## What's New in v2.0
- **Google Play Policy & Target API 36 Compliance**: Upgraded to Flutter 3.50 / Dart 3, Android Gradle Plugin 9.3.1, Gradle 9.5, Kotlin 2.4, `compileSdk = 36`, `targetSdk = 36`, `minSdk = 24`, and `com.mad.pawnstrike` namespace.
- **AdMob 9.x + UMP Consent (GDPR/EEA)**: Integrated Google User Messaging Platform (UMP) consent flow, in-app Privacy Options in Settings, interstitial cooldowns, and voluntary rewarded ads (Second Chance / Bonus Moves).
- **Fixed Chess Movement & Endless Progression**: True Rook/Queen/Knight rules, valid move highlights, proximity heat radar on every stepped square, combo move bonuses, and endless Master Rank scaling.
- **Daily Challenge Mode**: Deterministic daily board with streak tracking.
- **Bilingual UI (TR / EN)**: Automatic device locale detection with manual language switching in Settings.
- **Responsive Portrait & Landscape Layout**: Modern Royal Dark Chess UI designed for phones and tablets.

## Privacy Policy (GitHub Pages)
Enable GitHub Pages from the `/docs` folder on your default branch to serve the Privacy Policy at:
`https://melikdaye.github.io/pawn_strike/privacy-policy.html`

## Release Build (Android App Bundle)
1. Place your upload keystore and `android/key.properties` locally (do not commit them).
2. Run:
   ```bash
   flutter build appbundle --release
   ```
3. Upload `build/app/outputs/bundle/release/app-release.aab` to Google Play Console.
