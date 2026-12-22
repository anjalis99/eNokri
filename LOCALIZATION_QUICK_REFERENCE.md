# 🌐 Localization Quick Reference

## Translation Files

### JSON Structure
```
assets/localization/
├── en.json    (English - 300+ strings)
└── hi.json    (Hindi - 300+ strings)
```

### JSON Format
```json
{
  "category": {
    "key": "value"
  }
}
```

## Available Keys

### Common
```
common.ok
common.cancel
common.save
common.delete
common.login
common.logout
common.home
common.settings
common.loading
common.error
common.success
```

### Validation
```
validation.email_required
validation.email_invalid
validation.password_required
validation.password_short
validation.field_required
```

### Messages
```
messages.no_internet
messages.server_error
messages.operation_successful
messages.login_successful
messages.data_saved
```

### Home Screen
```
home.title
home.counter
home.increase
home.decrease
home.reset
home.connected
home.disconnected
```

### Language
```
language.english
language.hindi
language.select_language
language.language_changed
```

### Theme
```
theme.dark_mode
theme.light_mode
```

### Form
```
form.email
form.password
form.confirm_password
form.full_name
form.phone
```

### Settings
```
settings.title
settings.general
settings.account
settings.notifications
```

## Usage Examples

### Basic Translation
```dart
Text(AppUtils.tr('home.title'))
```

### With Obx (Reactive)
```dart
Obx(() => Text(AppUtils.tr('home.counter')))
```

### In Buttons
```dart
ElevatedButton(
  onPressed: () {},
  child: Text(AppUtils.tr('common.save')),
)
```

### In Dialogs
```dart
Get.snackbar(
  AppUtils.tr('common.error'),
  AppUtils.tr('messages.something_wrong'),
)
```

### In AppBar
```dart
AppBar(
  title: Text(AppUtils.tr('common.home')),
)
```

## Language Switching

### Get Controller
```dart
final locCtrl = Get.find<LocalizationController>();
```

### Change Language
```dart
locCtrl.setLanguage('en');  // English
locCtrl.setLanguage('hi');  // Hindi
```

### Check Language
```dart
locCtrl.isEnglish
locCtrl.isHindi
locCtrl.currentLanguage.value  // 'en' or 'hi'
```

### Get Language Name
```dart
locCtrl.getLanguageName('en')  // 'English'
locCtrl.getLanguageName('hi')  // 'हिंदी'
```

### List All Languages
```dart
locCtrl.supportedLanguages  // ['en', 'hi']
```

## Core Classes

### LocalizationService
- **Purpose**: Load and manage translations
- **Location**: `lib/app/services/localization_service.dart`
- **Methods**:
  - `init(language)` - Initialize with language
  - `setLanguage(language)` - Change language
  - `translate(key)` - Get translation

### LocalizationController
- **Purpose**: GetX state for language management
- **Location**: `lib/app/controllers/localization_controller.dart`
- **Properties**:
  - `currentLanguage` - RxString with current language
  - `supportedLanguages` - RxList of available languages
- **Methods**:
  - `setLanguage(language)` - Change and persist language
  - `translate(key)` - Get translation

### AppUtils.tr()
- **Purpose**: Helper function for translations
- **Location**: `lib/app/utils/app_utils.dart`
- **Usage**: `AppUtils.tr('key.subkey')`

## File Structure

```
lib/
├── app/
│   ├── controllers/
│   │   └── localization_controller.dart
│   ├── services/
│   │   └── localization_service.dart
│   ├── utils/
│   │   └── app_utils.dart (tr() function)
│   └── views/
│       └── home_view.dart (language switcher)

assets/
└── localization/
    ├── en.json (English translations)
    └── hi.json (Hindi translations)
```

## Configuration

### pubspec.yaml
```yaml
flutter:
  assets:
    - assets/localization/
```

### main.dart
```dart
// Initialize localization
await LocalizationService().init();

// Use locale in GetMaterialApp
locale: Obx(() => 
  Get.find<LocalizationController>().locale
),
```

## Translation Categories

| Category | Keys | Examples |
|----------|------|----------|
| common | 30+ | ok, cancel, save, delete |
| validation | 10+ | email_required, password_short |
| messages | 15+ | no_internet, operation_successful |
| home | 10+ | title, counter, increase |
| form | 15+ | email, password, phone, address |
| theme | 4+ | dark_mode, light_mode |
| language | 4+ | english, hindi, select_language |
| settings | 10+ | general, account, notifications |
| profile | 5+ | edit_profile, change_password |

## Common Tasks

### Translate a String
```dart
String translated = AppUtils.tr('home.title');
```

### Switch to Hindi
```dart
Get.find<LocalizationController>().setLanguage('hi');
```

### Check Current Language
```dart
bool isEnglish = Get.find<LocalizationController>().isEnglish;
```

### Translate with Fallback
```dart
// If key doesn't exist, the key itself is returned
String text = AppUtils.tr('unknown.key');  // Returns 'unknown.key'
```

### Get All Supported Languages
```dart
List<String> languages = Get.find<LocalizationController>().supportedLanguages;
// Returns: ['en', 'hi']
```

### Show Language Changed Message
```dart
AppUtils.showSuccess(AppUtils.tr('language.language_changed'));
```

## Important Notes

1. **Persistence**: Language choice is automatically saved
2. **Fallback**: Missing translations fall back to English
3. **Reactive**: UI updates automatically when language changes
4. **Async**: Localization initializes asynchronously in main()
5. **Storage**: Uses GetStorage for persistence

## Debugging

### Check if Localization Initialized
```dart
final locCtrl = Get.find<LocalizationController>();
print(locCtrl.currentLanguage.value);
```

### Check Translation Value
```dart
String value = AppUtils.tr('home.title');
print('Translation: $value');
```

### List All Translations (Dev Only)
```dart
// In localization_service.dart
print(LocalizationService().translations);
```

## Adding New Translation

1. Add to en.json
2. Add to hi.json (Hindi translation)
3. Use with `AppUtils.tr('category.key')`

Example:
```json
// en.json
{
  "new_category": {
    "new_key": "English Text"
  }
}

// hi.json
{
  "new_category": {
    "new_key": "हिंदी टेक्स्ट"
  }
}

// Usage
Text(AppUtils.tr('new_category.new_key'))
```

## Supported Languages

| Code | Language | Script |
|------|----------|--------|
| en | English | Latin |
| hi | Hindi | Devanagari (देवनागरी) |

To add more languages, follow the pattern above.

---

**Quick, easy, and powerful localization! 🌍**
