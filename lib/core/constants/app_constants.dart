// ─── App-wide Constants ───────────────────────────────────────────────────

class AppConstants {
  AppConstants._();

  static const String appName = 'LifeVault';
  static const String appVersion = '1.0.0';
  static const String appBuildNumber = '1';
  static const String appDescription =
      'Personal Life Management & Document Intelligence App';

  // Database
  static const String dbName = 'life_vault.db';
  static const int dbVersion = 1;

  // SharedPreferences keys
  static const String prefKeyOnboardingDone = 'onboarding_done';
  static const String prefKeyLoggedInUserId = 'logged_in_user_id';
  static const String prefKeyThemeMode = 'theme_mode';
  static const String prefKeyAiConsentGiven = 'ai_consent_given';
  static const String prefKeyNotificationsEnabled = 'notifications_enabled';
  static const String prefKeyReminderDaysBefore = 'reminder_days_before';

  // Secure storage keys
  static const String secureKeyAuthToken = 'auth_token';
  static const String secureKeyUserPassword = 'user_password';

  // Document storage directory name (inside app documents dir)
  static const String documentStorageDirName = 'lifevault_docs';

  // AI
  static const String geminiModel = 'gemini-1.5-flash';
  static const String geminiApiKeyEnv = 'GEMINI_API_KEY';

  // Expiry thresholds (days)
  static const int expiryWarnDays = 30;

  // Notification channels
  static const String notifChannelId = 'lifevault_reminders';
  static const String notifChannelName = 'LifeVault Reminders';
  static const String notifChannelDescription =
      'Document expiry and personal reminders';

  // Document categories (display names)
  static const List<String> documentCategories = [
    'Identity Documents',
    'Academic Documents',
    'Financial Documents',
    'Professional Documents',
    'Medical Records',
    'Legal Documents',
    'Other Documents',
  ];

  // Task priorities
  static const List<String> taskPriorities = ['Low', 'Medium', 'High'];

  // Important date types
  static const List<String> importantDateTypes = [
    'Birthday',
    'Anniversary',
    'Medical Appointment',
    'Meeting',
    'Deadline',
    'Holiday',
    'Custom',
  ];
}
