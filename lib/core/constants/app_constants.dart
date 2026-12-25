class AppConstants {
  AppConstants._();

  static const String appName = 'OPEN IT';
  static const String packageId = 'com.openit.player';
  static const String appVersion = '1.1.0';
  static const String appBuildNumber = '8';

  // Developer Details (displayed in Settings -> About)
  static const String developerName = 'Hirogitch';
  static const String developerRole = 'Mobile App Developer';
  static const String developerEmail = 'hirogitch@gmail.com';
  static const String developerTelegram = 't.me/Nezume774';
  static const String developerGithub =
      'https://github.com/hirogitch-sketch/open-it';
  static const String databaseName = 'open_it.db';
  static const int databaseVersion = 1;

  // SharedPreferences keys
  static const String prefThemePresetId = 'theme_preset_id';
  static const String prefCustomAccentHex = 'custom_accent_hex';
  static const String prefUseCustomAccent = 'use_custom_accent';
  static const String prefAmoledMode = 'amoled_mode';
  static const String prefGradientIntensity = 'gradient_intensity';
  static const String prefLocaleCode = 'locale_code';
  static const String prefWatchedFolders = 'watched_folders';
  static const String prefSkipShortClips = 'skip_short_clips';
  static const String prefTrackSortOption = 'track_sort_option';
  static const String prefResumeLastSession = 'resume_last_session';
  static const String prefSessionQueueIds = 'session_queue_ids';
  static const String prefSessionTrackIndex = 'session_track_index';
  static const String prefSessionPositionMs = 'session_position_ms';
  static const String prefSessionShuffle = 'session_shuffle';
  static const String prefSessionRepeat = 'session_repeat';
  static const String prefEqEnabled = 'eq_enabled';
  static const String prefEqPresetId = 'eq_preset_id';
  static const String prefEqCustomGains = 'eq_custom_gains';
  static const String prefCrossfadeSeconds = 'crossfade_seconds';
  static const String prefPlaybackSpeed = 'playback_speed';
  static const String prefAutoScanOnLaunch = 'auto_scan_on_launch';

  // Supported offline audio extensions (used in Phase 1 scanner/importer)
  static const List<String> supportedAudioExtensions = [
    '.mp3',
    '.m4a',
    '.flac',
    '.wav',
    '.ogg',
    '.opus',
    '.aac',
  ];

  static const int defaultMinTrackDurationMs = 15000;
}
