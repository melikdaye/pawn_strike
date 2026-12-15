import 'dart:ui';

import '../models/chess_piece.dart';

/// Bilingual (Turkish / English) strings helper.
class AppStrings {
  AppStrings(this.isTurkish);

  final bool isTurkish;

  factory AppStrings.resolve(String? preferredCode, Locale deviceLocale) {
    final code = preferredCode ?? deviceLocale.languageCode;
    return AppStrings(code.toLowerCase().startsWith('tr'));
  }

  String get appTitle => 'PAWN STRIKE';
  String get subtitle =>
      isTurkish ? 'Gizli Kralları Avla' : 'Hunt the Hidden Kings';

  // Main Menu
  String get playClassic => isTurkish ? 'KLASİK MOD' : 'CLASSIC MODE';
  String get dailyChallenge =>
      isTurkish ? 'GÜNLÜK MEYDAN OKUMA' : 'DAILY CHALLENGE';
  String get dailyDone => isTurkish ? 'Bugün Tamamlandı' : 'Completed Today';
  String get howToPlay => isTurkish ? 'NASIL OYNANIR' : 'HOW TO PLAY';
  String get settings => isTurkish ? 'AYARLAR' : 'SETTINGS';
  String get bestScore => isTurkish ? 'EN İYİ SKOR' : 'BEST SCORE';
  String get streak => isTurkish ? 'SERİ' : 'STREAK';

  // Game HUD
  String get moves => isTurkish ? 'HAMLE' : 'MOVES';
  String get level => isTurkish ? 'SEVİYE' : 'LEVEL';
  String get kings => isTurkish ? 'KRAL' : 'KINGS';
  String get radar => isTurkish ? 'MESAFE' : 'RADAR';
  String get comboLabel => isTurkish ? 'KOMBO' : 'COMBO';
  String get kingFoundToast => isTurkish ? 'Kral Yakalandı!' : 'King Captured!';
  String get exitTitle =>
      isTurkish ? 'Ana Menüye Dön?' : 'Return to Main Menu?';
  String get exitBody => isTurkish
      ? 'Mevcut oyundaki ilerlemen kaybolacak.'
      : 'Your current run progress will be lost.';
  String get cancel => isTurkish ? 'Devam Et' : 'Keep Playing';
  String get confirmExit => isTurkish ? 'Menüye Dön' : 'Main Menu';

  // Proximity Radar labels
  String proximityLabel(int distance) {
    if (distance <= 0) return '—';
    if (distance == 1) return isTurkish ? 'ÇOK YAKIN (1)' : 'HOT (1)';
    if (distance == 2) return isTurkish ? 'YAKIN (2)' : 'WARM (2)';
    return isTurkish ? 'UZAK ($distance)' : 'COOL ($distance)';
  }

  // Piece names & movement rules
  String pieceName(ChessPiece piece) {
    switch (piece) {
      case ChessPiece.pawn:
        return isTurkish ? 'Piyon' : 'Pawn';
      case ChessPiece.bishop:
        return isTurkish ? 'Fil' : 'Bishop';
      case ChessPiece.knight:
        return isTurkish ? 'At' : 'Knight';
      case ChessPiece.rook:
        return isTurkish ? 'Kale' : 'Rook';
      case ChessPiece.queen:
        return isTurkish ? 'Vezir' : 'Queen';
    }
  }

  String pieceRule(ChessPiece piece) {
    switch (piece) {
      case ChessPiece.pawn:
        return isTurkish
            ? 'Yatay veya dikey 1 kare hareket eder.'
            : 'Moves 1 square orthogonally.';
      case ChessPiece.bishop:
        return isTurkish
            ? 'Çapraz sınırsız veya 1 kare düz hareket eder.'
            : 'Moves any distance diagonally, or 1 square orthogonally.';
      case ChessPiece.knight:
        return isTurkish
            ? 'Klasik satranç atı gibi L şeklinde zıplar.'
            : 'Jumps in an L-shape like a chess knight.';
      case ChessPiece.rook:
        return isTurkish
            ? 'Yatay veya dikey sınırsız hareket eder.'
            : 'Slides any distance horizontally or vertically.';
      case ChessPiece.queen:
        return isTurkish
            ? 'Yatay, dikey veya çapraz sınırsız hareket eder.'
            : 'Slides any distance in any straight or diagonal line.';
    }
  }

  // Level Complete
  String levelComplete(int lvl) =>
      isTurkish ? 'SEVİYE $lvl TAMAMLANDI!' : 'LEVEL $lvl COMPLETE!';
  String get dailyCompleteTitle =>
      isTurkish ? 'GÜNLÜK GÖREV TAMAM!' : 'DAILY CHALLENGE COMPLETE!';
  String get nextLevel => isTurkish ? 'SONRAKİ SEVİYE' : 'NEXT LEVEL';
  String get mainMenu => isTurkish ? 'ANA MENÜ' : 'MAIN MENU';
  String get nextUnlock => isTurkish ? 'SIRADAKİ TAŞ' : 'NEXT PIECE';
  String get masterRank =>
      isTurkish ? 'USTA SEVİYESİ (SONSUZ)' : 'MASTER RANK (ENDLESS)';
  String get watchAdBonus =>
      isTurkish ? 'Reklam İzle (+5 Hamle)' : 'Watch Ad (+5 Moves)';
  String get adNotReady =>
      isTurkish ? 'Reklam şu an hazır değil.' : 'Ad is not ready right now.';
  String get bonusEarned =>
      isTurkish ? '+5 Ekstra Hamle Kazandın!' : '+5 Bonus Moves Earned!';

  // Second Chance & Game Over
  String get outOfMovesTitle => isTurkish ? 'HAMLE BİTTİ!' : 'OUT OF MOVES!';
  String get secondChanceBody => isTurkish
      ? 'Kısa bir reklam izleyerek +8 hamle kazanıp kaldığın yerden devam etmek ister misin?'
      : 'Watch a short ad to earn +8 extra moves and continue your run?';
  String get watchAdContinue =>
      isTurkish ? 'Reklam İzle (+8 Hamle)' : 'Watch Ad (+8 Moves)';
  String get finishRun => isTurkish ? 'Oyunu Bitir' : 'End Run';
  String get gameOverTitle => isTurkish ? 'OYUN BİTTİ' : 'GAME OVER';
  String get newRecord => isTurkish ? 'YENİ REKOR!' : 'NEW HIGH SCORE!';
  String get playAgain => isTurkish ? 'TEKRAR OYNA' : 'PLAY AGAIN';
  String get kingsCaptured => isTurkish ? 'Yakalanan Kral' : 'Kings Captured';
  String get reachedLevel => isTurkish ? 'Ulaşılan Seviye' : 'Level Reached';

  // Settings & Privacy
  String get soundEffects => isTurkish ? 'Ses Efektleri' : 'Sound Effects';
  String get haptics => isTurkish ? 'Titreşim' : 'Haptic Feedback';
  String get language => isTurkish ? 'Dil' : 'Language';
  String get langSystem => isTurkish ? 'Sistem' : 'System';
  String get privacyOptions =>
      isTurkish ? 'Reklam Gizlilik Seçenekleri' : 'Ad Privacy Options';
  String get privacyPolicy =>
      isTurkish ? 'Gizlilik Politikası' : 'Privacy Policy';
  String get privacySummary => isTurkish
      ? 'Pawn Strike hesap gerektirmez ve kişisel verilerinizi sunuculara göndermez. Oyun skorları ve tercihler cihazınızda saklanır. Reklam sunumu için Google AdMob kullanılır; AB/BK kullanıcıları reklam onay tercihlerini Ayarlar üzerinden güncelleyebilir.'
      : 'Pawn Strike requires no account and stores scores and preferences locally on your device. Ads are served by Google AdMob; users in the EEA/UK can manage their ad consent preferences anytime in Settings.';
  String get openOnlinePolicy =>
      isTurkish ? 'Web Sayfasında Aç' : 'Open Online Policy';
  String get close => isTurkish ? 'Kapat' : 'Close';

  // Tutorial
  List<(String, String)> get tutorialSteps => isTurkish
      ? [
          (
            'Gizli Kralları Bul',
            'Tahtada gizlenmiş kralları hamlelerin bitmeden yakala. Her yakalanan kral sana ekstra hamle kazandırır!',
          ),
          (
            'Satranç Taşı Kuralları',
            'Altın nokta ile işaretli karelere hamle yapabilirsin. Toplam kral sayın arttıkça Piyon → Fil → At → Kale → Vezir olarak terfi edersin.',
          ),
          (
            'Sıcaklık Radarı & Kombo',
            'Bastığın her kare, en yakın gizli krala olan mesafeyi renk ve sayı olarak gösterir (1 = Çok Yakın). Üst üste kral bulmak kombo hamle bonusu verir!',
          ),
        ]
      : [
          (
            'Find the Hidden Kings',
            'Capture every king hidden on the board before your moves run out. Each captured king rewards extra moves!',
          ),
          (
            'Chess Piece Progression',
            'Gold dots show your legal moves. As you capture more kings, your piece promotes: Pawn → Bishop → Knight → Rook → Queen.',
          ),
          (
            'Proximity Radar & Combos',
            'Every stepped square reveals the distance to the nearest hidden king (1 = Hot!). Consecutive captures trigger combo bonus moves.',
          ),
        ];
}
