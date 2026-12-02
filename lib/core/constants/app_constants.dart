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
  static const String prefKeyUserId = 'user_id';
  static const String prefKeyOnboardingDone = 'onboarding_done';
  static const String prefKeyAiConsentGiven = 'ai_consent_given';
  static const String prefKeyThemeMode = 'theme_mode';
  static const String prefKeyNotificationsEnabled = 'notifications_enabled';
  static const String prefKeyReminderDaysBefore = 'reminder_days_before';
  // Legacy alias kept for existing code that references the old key name
  static const String prefKeyLoggedInUserId = prefKeyUserId;

  // Secure storage keys
  static const String secureKeyAuthToken = 'auth_token';
  static const String secureKeyUserPassword = 'user_password';

  // Document storage directory name (inside app documents dir)
  static const String documentStorageDirName = 'lifevault_docs';

  // AI
  static const String geminiModel = 'gemini-1.5-flash';
  static const String geminiApiKeyEnv = 'GEMINI_API_KEY';

  // Expiry thresholds (days)
  static const int expiryWarningDays = 30;
  // Legacy alias kept for existing code that references the old name
  static const int expiryWarnDays = expiryWarningDays;

  // Notification channels
  static const String notifChannelId = 'lifevault_reminders';
  static const String notifChannelName = 'LifeVault Reminders';
  static const String notifChannelDescription =
      'Document expiry and personal reminders';

  // Document categories (display names) — 7 categories as per specification
  static const List<String> documentCategories = [
    'Identity Documents',
    'Academic Documents',
    'Financial Documents',
    'Professional Documents',
    'Medical Records',
    'Legal Documents',
    'Other Documents',
  ];

  // Reminder type constants
  static const String reminderTypeDocumentExpiry = 'document_expiry';
  static const String reminderTypeCustom = 'custom';
  static const List<String> reminderTypes = [
    reminderTypeDocumentExpiry,
    reminderTypeCustom,
  ];

  // Task priority constants
  static const String taskPriorityLow = 'Low';
  static const String taskPriorityMedium = 'Medium';
  static const String taskPriorityHigh = 'High';
  static const List<String> taskPriorities = [
    taskPriorityLow,
    taskPriorityMedium,
    taskPriorityHigh,
  ];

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
