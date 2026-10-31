# Requirements Document

## Introduction

LifeVault is a Flutter-based mobile application that serves as a centralized, secure personal life management system. It enables users to store and organize important documents, track expiry dates, manage personal records and tasks, receive timely reminders, and interact with an AI-powered assistant for intelligent queries about their stored data. The application operates primarily offline with local SQLite storage, supports optional cloud AI via Gemini, and targets Android deployment with a Material Design 3 interface.

The project is structured in eight development phases covering setup, UI, database, state management, API integration, security, deployment, and documentation. It must demonstrate coverage of all five academic syllabus units.

---

## Glossary

- **App**: The LifeVault Flutter mobile application.
- **User**: An authenticated person who has registered and logged into the App.
- **Document**: A digital record stored in LifeVault, consisting of file metadata (name, category, dates, tags) and optionally a local file (PDF or image).
- **Document_Category**: A classification for a Document; one of: Identity Documents, Academic Documents, Financial Documents, Professional Documents, Medical Records, Legal Documents, Other Documents.
- **Expiry_Status**: A computed classification for a Document based on its expiry date — Active (more than 30 days remaining or no expiry), Expiring_Soon (1–30 days remaining), or Expired (past expiry date).
- **Reminder**: A scheduled notification associated with a document expiry or a custom user-defined event.
- **Task**: A personal to-do item with an optional deadline and priority level (Low, Medium, High).
- **Important_Date**: A recurring or one-time personal date event (e.g., birthday, anniversary).
- **Note**: A free-form text record stored by the User in the Personal Life Manager.
- **AI_Assistant**: The in-app chat interface powered by Gemini API (cloud) or deterministic local fallback.
- **Auth_Provider**: The state management object responsible for authentication state.
- **Document_Provider**: The state management object responsible for document list, filters, and statistics.
- **Reminder_Provider**: The state management object responsible for reminder state.
- **Task_Provider**: The state management object responsible for task state.
- **Database**: The local SQLite database managed via the sqflite package.
- **Notification_Service**: The service responsible for scheduling and cancelling local notifications via flutter_local_notifications.
- **Storage_Service**: The service responsible for saving, compressing, and deleting document files in local app storage.
- **Gemini_API**: Google's generative AI REST API used for cloud-based AI features.
- **Gemini_Nano**: Google's on-device AI model available on supported Android devices via the Google AI Edge SDK.
- **Dashboard**: The main home screen displaying summary statistics, recent documents, upcoming reminders, and quick actions.
- **Repository**: A data access layer class that mediates between providers and the Database.
- **Session**: A persisted login state stored via SharedPreferences keyed to a user ID.

---

## Requirements

### Requirement 1: User Registration and Authentication

**User Story:** As a new user, I want to register an account and log in securely, so that my personal data is protected and accessible only to me.

#### Acceptance Criteria

1. WHEN a user submits a registration form with a unique email, a name, and a password of at least 8 characters, THE App SHALL create a new User record in the Database with a SHA-256 hashed password and navigate to the Dashboard.
2. IF a user submits a registration form with an email address already present in the Database, THEN THE App SHALL display the message "An account with this email already exists." without creating a new record.
3. IF a user submits a registration form with a password fewer than 8 characters, THEN THE App SHALL display a validation error before submitting to the Database.
4. WHEN a registered user submits correct credentials on the login screen, THE Auth_Provider SHALL store the user ID in SharedPreferences and set authentication state to authenticated.
5. IF a user submits login credentials where the email does not exist in the Database, THEN THE App SHALL display "No account found with this email."
6. IF a user submits login credentials with an incorrect password, THEN THE App SHALL display "Incorrect password."
7. WHEN the App launches and a valid Session exists in SharedPreferences, THE Auth_Provider SHALL restore the authenticated state and navigate directly to the Dashboard without requiring re-login.
8. WHEN a User taps the logout action, THE App SHALL clear the Session from SharedPreferences and navigate to the login screen.
9. THE App SHALL display an onboarding screen to first-time users before presenting the registration or login options.

---

### Requirement 2: User Profile Management

**User Story:** As a user, I want to manage my profile information including a photo, so that my personal identity within the App is up to date.

#### Acceptance Criteria

1. THE App SHALL display the User's name, email address, phone number, and profile photo on the profile screen.
2. WHEN a User submits changes on the edit profile screen, THE Auth_Provider SHALL persist the updated UserModel to the Database and reflect the changes in the UI without requiring re-login.
3. WHEN a User selects a new profile photo using the image picker, THE App SHALL compress the selected image and store it in local app storage before saving the file path to the User record.
4. IF a User submits an edit profile form with an empty name field, THEN THE App SHALL display a validation error and not persist the change.
5. THE App SHALL display the User's account creation date and app version on the profile screen.

---

### Requirement 3: Dashboard Overview

**User Story:** As a user, I want a dashboard that summarizes my vault status at a glance, so that I can quickly understand what needs my attention.

#### Acceptance Criteria

1. WHEN the Dashboard screen loads for an authenticated User, THE Dashboard SHALL display the total document count, active document count, expiring-soon count, and expired count sourced from Document_Provider statistics.
2. WHEN the Dashboard screen loads, THE Dashboard SHALL display up to 5 recently added Documents in chronological order of their date_added field.
3. WHEN the Dashboard screen loads, THE Dashboard SHALL display up to 5 upcoming incomplete Reminders sorted by remind_at ascending.
4. THE Dashboard SHALL provide quick action buttons for: Add Document, Scan Document, View Documents, and Add Reminder, each navigating to the corresponding screen.
5. WHEN there are zero documents with Expiring_Soon status, THE Dashboard SHALL not display an expiry warning banner.
6. WHEN there is at least one Document with Expiring_Soon status, THE Dashboard SHALL display a prominent warning banner indicating the count of documents expiring within 30 days.

---

### Requirement 4: Document CRUD Operations

**User Story:** As a user, I want to create, view, edit, and delete documents across multiple categories, so that I can maintain an organized and current document vault.

#### Acceptance Criteria

1. WHEN a User submits the add document form with a name and category, THE Document_Provider SHALL persist a new DocumentModel to the Database and add it to the in-memory document list.
2. WHEN a User attaches a file (PDF or image) while adding or editing a document, THE Storage_Service SHALL copy the selected file into local app storage and THE Document_Provider SHALL store the resulting file path in the DocumentModel.
3. WHEN a User submits an edit document form with updated fields, THE Document_Provider SHALL update the existing DocumentModel in the Database and in the in-memory list.
4. WHEN a User confirms deletion of a document, THE Document_Provider SHALL soft-delete the DocumentModel by setting is_deleted to 1 in the Database and remove it from the in-memory list.
5. IF a User attempts to delete a document, THEN THE App SHALL display a confirmation dialog before performing the deletion.
6. THE Document_Provider SHALL support filtering documents by Document_Category and by a free-text search query matching document name, category, tags, or description.
7. THE Document_Provider SHALL support sorting documents by date added (default), name (A–Z), or expiry date (ascending).
8. THE App SHALL display document details including name, category, description, issue date, expiry date, tags, Expiry_Status badge, and a viewer for attached PDF or image files.
9. WHEN a User adds a document with custom tags, THE App SHALL display the tags as chip widgets on the document detail and list screens.

---

### Requirement 5: Document Categories

**User Story:** As a user, I want to browse documents organized by category, so that I can quickly locate specific document types.

#### Acceptance Criteria

1. THE App SHALL provide a document categories screen displaying all seven Document_Category values with the count of documents in each category.
2. WHEN a User selects a Document_Category, THE App SHALL navigate to a filtered document list showing only documents in that category.
3. THE App SHALL display category-specific icons and colors to visually distinguish the seven Document_Category values.

---

### Requirement 6: Expiry Tracking and Status Classification

**User Story:** As a user, I want my documents automatically classified by expiry status, so that I always know which documents need renewal attention.

#### Acceptance Criteria

1. THE Document_Provider SHALL classify each Document into exactly one Expiry_Status: Active if expiry_date is null or more than 30 days in the future, Expiring_Soon if expiry_date is between 1 and 30 days from today (inclusive), or Expired if expiry_date is in the past.
2. WHEN a Document has Expiring_Soon status, THE App SHALL display an amber/orange visual indicator on all document list and detail views for that document.
3. WHEN a Document has Expired status, THE App SHALL display a red visual indicator on all document list and detail views for that document.
4. THE Document_Repository SHALL compute Expiry_Status statistics (total, active, expiring_soon, expired) using a single SQL query and return the result as a Map to the Document_Provider.
5. WHEN a User views the document list, THE App SHALL support filtering to show only Expiring_Soon or only Expired documents.

---

### Requirement 7: Reminder System

**User Story:** As a user, I want to create, manage, and receive reminders for document expiry and personal events, so that I never miss an important deadline.

#### Acceptance Criteria

1. WHEN a User saves a new Reminder with a future remind_at date and time, THE Notification_Service SHALL schedule a local notification for that exact date and time via flutter_local_notifications.
2. WHEN a User saves a new Reminder, THE Reminder_Provider SHALL persist the ReminderModel to the Database and add it to the in-memory reminder list.
3. WHEN a User marks a Reminder as complete, THE Reminder_Provider SHALL update is_completed to 1 in the Database and THE Notification_Service SHALL cancel the corresponding scheduled notification.
4. WHEN a User edits an existing Reminder and changes the remind_at date, THE Notification_Service SHALL cancel the old scheduled notification and schedule a new one with the updated date.
5. WHEN a User deletes a Reminder, THE Reminder_Provider SHALL remove the ReminderModel from the Database and THE Notification_Service SHALL cancel the associated notification.
6. THE App SHALL display reminders grouped by status: Upcoming (future, not completed) and History (past or completed).
7. WHILE a Reminder's remind_at date is in the past and is_completed is false, THE App SHALL visually mark it as overdue.
8. IF a User attempts to schedule a Reminder with a remind_at date in the past, THEN THE App SHALL display a validation error and not persist the Reminder.
9. THE App SHALL allow a Reminder to be optionally linked to a Document, displaying the document name alongside the reminder.

---

### Requirement 8: Personal Life Manager — Tasks

**User Story:** As a user, I want to manage personal tasks with deadlines and priorities, so that I can stay organized beyond just documents.

#### Acceptance Criteria

1. WHEN a User creates a Task with a title, THE Task_Provider SHALL persist the TaskModel to the Database with the specified priority (defaulting to Medium) and add it to the in-memory task list.
2. WHEN a User marks a Task as complete, THE Task_Provider SHALL update is_completed to 1 in the Database and visually differentiate the completed task from pending tasks.
3. THE App SHALL display pending Tasks sorted by priority (High first) then by deadline (earliest first).
4. WHEN a Task's deadline has passed and is_completed is false, THE App SHALL display it with an overdue visual indicator.
5. WHEN a User deletes a Task, THE Task_Provider SHALL remove the TaskModel from the Database and from the in-memory list.
6. THE App SHALL allow filtering tasks by All, Pending, or Completed status.

---

### Requirement 9: Personal Life Manager — Important Dates

**User Story:** As a user, I want to record important recurring dates like birthdays and anniversaries, so that I receive timely awareness of upcoming events.

#### Acceptance Criteria

1. WHEN a User creates an Important_Date with a title, type, and date, THE App SHALL persist the ImportantDateModel to the Database and display the next occurrence date computed from the current year.
2. THE App SHALL display Important_Dates sorted by the number of days until the next occurrence, ascending.
3. WHEN an Important_Date is marked as recurring annually, THE App SHALL compute and display the next annual occurrence rather than the original stored date.
4. WHEN a User deletes an Important_Date, THE App SHALL display a confirmation dialog before removing it from the Database.

---

### Requirement 10: Personal Life Manager — Notes

**User Story:** As a user, I want to store free-form personal notes, so that I can keep important information like account details or emergency contacts in one secure place.

#### Acceptance Criteria

1. WHEN a User creates a Note with a title and content, THE App SHALL persist the NoteModel to the Database and display it in the notes list sorted by updated_at descending.
2. WHEN a User edits an existing Note, THE App SHALL update the NoteModel in the Database with the new content and set updated_at to the current timestamp.
3. WHEN a User deletes a Note, THE App SHALL display a confirmation dialog before removing it from the Database.
4. THE App SHALL display notes in a searchable list, filtering by title or content substring.

---

### Requirement 11: Search and Filtering

**User Story:** As a user, I want to search across my documents, so that I can quickly locate specific records without browsing manually.

#### Acceptance Criteria

1. THE Document_Provider SHALL filter the in-memory document list in real time as the User types a search query, matching against document name, category, tags, and description fields (case-insensitive).
2. WHEN a search query is cleared, THE Document_Provider SHALL restore the full unfiltered document list.
3. THE Document_Repository SHALL provide a database-level search method using SQL LIKE queries for name, category, tags, and description fields.

---

### Requirement 12: AI-Powered Assistant

**User Story:** As a user, I want to ask natural language questions about my stored data, so that I can get quick answers without navigating through multiple screens.

#### Acceptance Criteria

1. WHEN a User submits a query in the AI_Assistant screen, THE AI_Assistant SHALL attempt to answer using the Gemini_API if an API key is configured and the device has internet connectivity.
2. IF the Gemini_API is unavailable or returns an error, THEN THE AI_Assistant SHALL fall back to a deterministic local engine that can answer common queries about document counts, expiry status, pending tasks, and upcoming reminders using data from the Database.
3. WHERE the device supports Gemini_Nano and the Google AI Edge SDK is available, THE AI_Assistant SHALL use on-device inference instead of the Gemini_API for supported queries.
4. WHEN a User enables cloud AI features for the first time, THE App SHALL present a consent dialog explaining that document summaries and queries may be sent to Google's servers and SHALL require explicit User acceptance before enabling cloud AI features.
5. THE AI_Assistant SHALL display the source of each answer (Cloud AI, On-Device AI, or Local).
6. WHEN the AI_Assistant generates a document summary, THE App SHALL include the document name, category, expiry status, and days until expiry in the summary context provided to the AI model.
7. THE App SHALL not log or transmit User-entered sensitive document content to any external service without explicit consent.

---

### Requirement 13: Local Notifications and Expiry Alerts

**User Story:** As a user, I want to receive local notifications when documents are expiring, so that I am proactively alerted before a renewal deadline.

#### Acceptance Criteria

1. WHEN the App initializes, THE Notification_Service SHALL request the necessary Android notification permissions.
2. WHEN a Document with an expiry_date is saved, THE App SHALL offer to automatically create an associated Reminder set to 30 days before the expiry_date.
3. THE Notification_Service SHALL schedule notifications using timezone-aware scheduling via the timezone package.
4. WHEN the App is opened after a notification is tapped, THE App SHALL navigate to the Reminder or Document associated with the notification payload.

---

### Requirement 14: Data Persistence and State Management

**User Story:** As a developer and user, I want data to be reliably persisted to SQLite and UI state to be managed via Provider, so that the app is consistent and survives restarts.

#### Acceptance Criteria

1. THE Database SHALL define separate tables for users, documents, reminders, tasks, important_dates, and notes, with appropriate foreign key constraints and indexes.
2. THE App SHALL use the Provider pattern with ChangeNotifier for all shared UI state across Auth_Provider, Document_Provider, Reminder_Provider, Task_Provider, and ThemeProvider.
3. WHEN the App restarts after a session is active, THE respective Providers SHALL reload their data from the Database for the authenticated User without requiring manual refresh.
4. THE Document_Repository, Reminder_Repository, Task_Repository, and User_Repository SHALL encapsulate all Database access and expose typed methods to Providers.
5. THE App SHALL use FutureBuilder widgets to display loading indicators while async data operations are in progress.
6. WHEN a Database write operation fails, THE corresponding Provider SHALL set an error state and THE App SHALL display a user-visible error message.

---

### Requirement 15: Theme and UI Foundation

**User Story:** As a user, I want the app to support both light and dark themes with a consistent Material Design 3 visual language, so that I can use it comfortably in any lighting condition.

#### Acceptance Criteria

1. THE App SHALL provide a light theme and a dark theme conforming to Material Design 3 specifications using the ThemeData.colorScheme and useMaterial3 settings.
2. WHEN a User toggles the theme preference in Settings, THE ThemeProvider SHALL persist the selection in SharedPreferences and apply it immediately without requiring an App restart.
3. THE App SHALL use the Inter font family (loaded from local assets) for all text rendering.
4. THE App SHALL use a bottom NavigationBar with five destinations: Dashboard, Documents, Reminders, Life Manager, and AI Assistant.
5. THE App SHALL apply consistent border radius (12–16 dp), padding, and elevation values across all Card, Button, and Input widgets.

---

### Requirement 16: File Handling and Security

**User Story:** As a user, I want my stored files to be handled securely, so that sensitive documents are protected on my device.

#### Acceptance Criteria

1. WHEN a User attaches a file to a Document, THE Storage_Service SHALL save the file inside the app's private documents directory (not publicly accessible).
2. WHEN a User attaches an image file, THE Storage_Service SHALL compress the image to a maximum quality of 80% and maximum dimension of 1080px before storing it.
3. THE App SHALL request and verify the required Android permissions (READ_EXTERNAL_STORAGE or READ_MEDIA_IMAGES, camera, notification) before accessing device resources.
4. THE App SHALL display a PDF viewer for documents with fileType equal to 'pdf' and an image viewer for documents with fileType equal to 'image'.
5. THE App SHALL not include any User credential, password hash, or sensitive field value in application logs.
6. WHEN a User chooses to delete a Document, THE Storage_Service SHALL delete the associated local file after the Database soft-delete is confirmed.

---

### Requirement 17: Android Deployment and Distribution

**User Story:** As a developer, I want the app packaged for Android distribution, so that it can be installed and submitted to the Play Store.

#### Acceptance Criteria

1. THE App SHALL be compilable and runnable on Android API level 23 (Android 6.0) and above.
2. THE App SHALL lock screen orientation to portrait mode on launch.
3. THE App SHALL configure a custom notification channel with id "lifevault_reminders" on Android.
4. THE App SHALL support generation of a signed APK and an Android App Bundle (AAB) using Gradle build configurations with a release keystore.
5. WHEN the CI/CD pipeline runs, THE App SHALL execute flutter build appbundle via GitHub Actions on every push to the main branch.

---

### Requirement 18: Testing

**User Story:** As a developer, I want unit and widget tests for critical components, so that regressions are detected early.

#### Acceptance Criteria

1. THE App SHALL include unit tests for DocumentModel serialization: for all valid DocumentModel instances, calling fromMap(toMap()) SHALL produce an equivalent DocumentModel (round-trip property).
2. THE App SHALL include unit tests for the Expiry_Status classification logic covering all three status values and the no-expiry case.
3. THE App SHALL include unit tests for AuthProvider login and registration flows using mock Repository dependencies.
4. THE App SHALL include widget tests for the Dashboard screen verifying that document statistics and the expiry warning banner render correctly given mock provider data.
5. THE App SHALL include unit tests for the deterministic local AI fallback engine covering document count, expiry, and task queries.

---

### Requirement 19: Documentation and Deliverables

**User Story:** As a developer and evaluator, I want complete project documentation, so that the implementation decisions and progress are clearly recorded.

#### Acceptance Criteria

1. THE App repository SHALL include a README.md with setup instructions, dependency list, and run/build commands.
2. THE App repository SHALL include a DEVELOPMENT_PROGRESS.md tracking completed phases and remaining work.
3. THE App repository SHALL include a TECHNICAL_DECISIONS.md documenting architecture choices, package selections, and trade-offs.
4. THE App repository SHALL include a BUGS_AND_TESTS.md documenting known issues, test results, and test coverage summary.
5. THE App repository SHALL include a syllabus mapping document demonstrating how each of the five academic units is covered by specific files and features in the codebase.

---

### Requirement 20: Syllabus Unit Coverage

**User Story:** As a student developer, I want every academic syllabus unit demonstrated in the codebase, so that the project satisfies all five unit requirements.

#### Acceptance Criteria

1. THE App SHALL demonstrate Unit 1 (Dart basics, OOP, StatelessWidget, StatefulWidget) through the model classes (DocumentModel, UserModel, ReminderModel, TaskModel) and at least one StatelessWidget and one StatefulWidget screen.
2. THE App SHALL demonstrate Unit 2 (Layouts, setState, Provider, input controls) through use of Row, Column, Stack, ListView, GridView, TextFormField widgets and Provider-based state management across all feature screens.
3. THE App SHALL demonstrate Unit 3 (SQLite, Navigator, routing, Future/FutureBuilder, SharedPreferences) through AppDatabase, AppRoutes, all Repository classes, FutureBuilder usage in screens, and SharedPreferences-based session management.
4. THE App SHALL demonstrate Unit 4 (REST API, JSON parsing, HTTP, Gemini AI) through the Gemini_API integration using the google_generative_ai package, HTTP request handling, and JSON response parsing in the AI_Assistant feature.
5. THE App SHALL demonstrate Unit 5 (Android deployment, signing, APK/AAB, CI/CD) through the Android Gradle build configuration, keystore signing setup, and GitHub Actions workflow for automated AAB generation.
