import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Oynatılabilecek yaprak çevirme sesi türleri.
enum PageSoundKind {
  forward('forward'),
  back('back'),
  cancel('cancel');

  const PageSoundKind(this.wireName);
  final String wireName;
}

/// Android yerleşik `SoundPool` üzerinden düşük gecikmeli (<10 ms) yaprak çevirme sesi oynatır.
abstract final class PageSoundService {
  static const MethodChannel _channel =
      MethodChannel('com.ahmetdemirci.pdfbook/page_sound');
  static final math.Random _random = math.Random();

  /// Testlerde ses tetiklenmesini doğrulamak için isteğe bağlı kanca.
  @visibleForTesting
  static void Function(PageSoundKind kind)? debugOnPlay;

  /// Belirtilen türde yaprak sesini doğal ton varyasyonuyla oynatır.
  static Future<void> play(
    PageSoundKind kind, {
    double intensity = 0.85,
  }) async {
    debugOnPlay?.call(kind);
    final volume = kind == PageSoundKind.cancel
        ? (0.55 * intensity).clamp(0.20, 0.70)
        : intensity.clamp(0.45, 1.0);
    // Ardışık sayfa çevirmelerinin mekanik duyulmaması için hafif ton hızı varyasyonu.
    final rate = 0.94 + _random.nextDouble() * 0.13;
    try {
      await _channel.invokeMethod<void>('play', <String, Object>{
        'kind': kind.wireName,
        'volume': volume,
        'rate': rate,
      });
    } on MissingPluginException {
      // Test veya desteklenmeyen platformlarda sessizce yoksay.
    } on PlatformException {
      // Native ses oynatma hatasında okuyucuyu kesintiye uğratma.
    }
  }

  static void playTurnForward({double intensity = 0.85}) {
    unawaited(play(PageSoundKind.forward, intensity: intensity));
  }

  static void playTurnBackward({double intensity = 0.82}) {
    unawaited(play(PageSoundKind.back, intensity: intensity));
  }

  static void playTurnCancel() {
    unawaited(play(PageSoundKind.cancel, intensity: 0.65));
  }
}
