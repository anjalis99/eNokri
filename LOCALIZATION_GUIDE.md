# 🌐 Localization (i18n) Setup Guide - English & Hindi

Complete guide for multi-language support in your Flutter GetX project with English and Hindi translations.

## 📁 Project Structure

```
lib/
├── app/
│   ├── controllers/
│   │   └── localization_controller.dart    ← Language management
│   ├── services/
│   │   └── localization_service.dart       ← Load translations
│   └── utils/
│       └── app_utils.dart                  ← tr() helper function
│
assets/
└── localization/
    ├── en.json                             ← English translations
    └── hi.json                             ← Hindi translations
```

## 🎯 Features

✅ **Multiple Languages** - English & Hindi support  
✅ **Persistent Preference** - User language choice saved  
✅ **Dynamic Switching** - Change language on-the-fly  
✅ **Easy Translation** - Simple API to translate strings  
✅ **Complete Translations** - 100+ common app strings  
✅ **Nested Keys** - Support for `key.subkey.deepkey` format  
✅ **Fallback Support** - Falls back to English if translation missing  

## 🚀 Quick Start

### 1. Use Translations in Your Code

```dart
import 'package:get/get.dart';
import '../utils/app_utils.dart';

// Simple usage
Text(AppUtils.tr('app_name'))

// Nested keys
Text(AppUtils.tr('home.title'))

// In dialogs
Get.snackbar(
  AppUtils.tr('common.error'),
  AppUtils.tr('messages.something_wrong'),
)

// With Obx for reactive updates
Obx(() => Text(AppUtils.tr('home.counter')))
```

### 2. Switch Language

```dart
// Get the localization controller
final localizationCtrl = Get.find<LocalizationController>();

// Change language
localizationCtrl.setLanguage('hi');  // Hindi
localizationCtrl.setLanguage('en');  // English

// Or use the home_view.dart language switcher in AppBar
```

### 3. Check Current Language

```dart
final localizationCtrl = Get.find<LocalizationController>();

if (localizationCtrl.isEnglish) {
  // Show English-specific UI
}

if (localizationCtrl.isHindi) {
  // Show Hindi-specific UI
}

// Get current language code
String currentLang = localizationCtrl.currentLanguage.value;  // 'en' or 'hi'
```

## 📋 Available Translations

### English (en.json)
- 300+ strings across multiple categories
- Organized in nested structure
- Covers: common actions, validation, messages, forms, settings, etc.

### Hindi (hi.json)
- Complete Hindi translations for all English strings
- हिंदी अनुवाद के साथ
- All categories fully translated

## 📚 Translation Categories

### Common Translations
```json
"common": {
  "ok": "OK",
  "cancel": "Cancel",
  "delete": "Delete",
  "save": "Save",
  ...
}
```

### Validation Messages
```json
"validation": {
  "email_required": "Email is required",
  "password_short": "Password must be at least 8 characters",
  ...
}
```

### Home Screen
```json
"home": {
  "title": "Welcome to OhoEnokri",
  "counter": "Counter",
  "increase": "Increase",
  ...
}
```

### Settings, Profile, Navigation, etc.

## 🔧 How It Works

### 1. LocalizationService
- Loads JSON files from `assets/localization/`
- Manages translation lookups
- Handles nested keys (dot notation)
- Provides fallback to English

### 2. LocalizationController
- GetX reactive controller
- Manages current language state
- Persists user preference with GetStorage
- Notifies UI of language changes

### 3. AppUtils.tr()
- Simple helper function to translate strings
- Uses LocalizationController internally
- Returns key if translation not found

### Flow:
```
AppUtils.tr('home.title')
    ↓
LocalizationController.translate('home.title')
    ↓
LocalizationService.translate('home.title')
    ↓
Returns value from _translations['home']['title']
```

## 📖 Complete Translation API

### Basic Usage

```dart
// In any view
AppUtils.tr('app_name')                    // "OhoEnokri"
AppUtils.tr('common.ok')                   // "OK"
AppUtils.tr('home.title')                  // "Welcome to OhoEnokri"
AppUtils.tr('validation.email_invalid')    // "Please enter a valid email"
```

### In Widgets

```dart
// Text widget
Text(AppUtils.tr('home.counter'))

// With Obx for reactivity
Obx(() => Text(AppUtils.tr('home.counter')))

// In AppBar
AppBar(
  title: Text(AppUtils.tr('common.home')),
)

// In Buttons
ElevatedButton(
  onPressed: () {},
  child: Text(AppUtils.tr('common.save')),
)

// In Dialog
Get.snackbar(
  AppUtils.tr('common.error'),
  AppUtils.tr('messages.something_wrong'),
)
```

### Get Controller Reference

```dart
final locCtrl = Get.find<LocalizationController>();

// Current language
locCtrl.currentLanguage.value  // 'en' or 'hi'

// Available languages
locCtrl.supportedLanguages     // ['en', 'hi']

// Language name
locCtrl.getLanguageName('en')  // 'English'
locCtrl.getLanguageName('hi')  // 'हिंदी'

// Checks
locCtrl.isEnglish              // true if English
locCtrl.isHindi                // true if Hindi

// Get locale
locCtrl.locale                 // Locale('en') or Locale('hi')
```

## 🎨 UI Example - Language Switcher

The app includes a language switcher in the home_view.dart AppBar:

```dart
PopupMenuButton<String>(
  onSelected: (language) {
    Get.find<LocalizationController>().setLanguage(language);
    AppUtils.showSuccess(AppUtils.tr('language.language_changed'));
  },
  itemBuilder: (context) {
    // Shows radio buttons for each language
    // Currently selected language is highlighted
  },
  icon: const Icon(Icons.language),
)
```

Users can:
1. Tap the language icon in AppBar
2. Select English or हिंदी
3. App immediately updates to selected language
4. Preference is saved for next app launch

## 🔄 Language Preference Persistence

The selected language is automatically saved:

```dart
// Saved to GetStorage with key 'selectedLanguage'
// On app restart, saved language is restored
// Falls back to English if no saved preference

// Storage key
static const String _languageKey = 'selectedLanguage';
```

## ➕ Adding More Languages

To add a new language (e.g., Spanish):

### Step 1: Create Translation File
Create `assets/localization/es.json` with all translations

### Step 2: Update LocalizationService
```dart
static const List<String> supportedLanguages = ['en', 'hi', 'es'];

static String getLanguageName(String language) {
  switch (language) {
    case 'en':
      return 'English';
    case 'hi':
      return 'हिंदी';
    case 'es':
      return 'Español';
    default:
      return language.toUpperCase();
  }
}
```

### Step 3: Update pubspec.yaml (if needed)
```yaml
flutter:
  assets:
    - assets/localization/  # Already includes all JSON files
```

That's it! The new language will automatically appear in the language switcher.

## 📱 Examples in Code

### Example 1: Validation Error Message
```dart
String? validateEmail(String email) {
  if (email.isEmpty) {
    return AppUtils.tr('validation.email_required');
  }
  if (!isValidEmail(email)) {
    return AppUtils.tr('validation.email_invalid');
  }
  return null;
}
```

### Example 2: Login Screen
```dart
class LoginView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppUtils.tr('common.login')),
      ),
      body: Column(
        children: [
          TextField(
            decoration: InputDecoration(
              labelText: AppUtils.tr('form.email'),
              hintText: AppUtils.tr('form.email'),
            ),
          ),
          TextField(
            decoration: InputDecoration(
              labelText: AppUtils.tr('form.password'),
            ),
          ),
          ElevatedButton(
            onPressed: () {},
            child: Text(AppUtils.tr('common.login')),
          ),
        ],
      ),
    );
  }
}
```

### Example 3: Settings with Language Switch
```dart
class SettingsView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final locCtrl = Get.find<LocalizationController>();
    
    return Scaffold(
      appBar: AppBar(
        title: Text(AppUtils.tr('settings.title')),
      ),
      body: ListView(
        children: [
          Obx(() => ListTile(
            title: Text(AppUtils.tr('language.select_language')),
            subtitle: Text(locCtrl.getLanguageName(
              locCtrl.currentLanguage.value
            )),
            onTap: () => _showLanguagePicker(),
          )),
        ],
      ),
    );
  }

  void _showLanguagePicker() {
    final locCtrl = Get.find<LocalizationController>();
    Get.dialog(
      AlertDialog(
        title: Text(AppUtils.tr('language.select_language')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: locCtrl.supportedLanguages
              .map((lang) => ListTile(
                    title: Text(locCtrl.getLanguageName(lang)),
                    onTap: () {
                      locCtrl.setLanguage(lang);
                      Get.back();
                    },
                  ))
              .toList(),
        ),
      ),
    );
  }
}
```

### Example 4: Reactive UI Updates
```dart
class ProfileView extends GetView<ProfileController> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Obx(() => Text(AppUtils.tr('profile.title'))),
      ),
      body: Obx(() => ListView(
        children: [
          ListTile(
            title: Text(AppUtils.tr('form.full_name')),
            subtitle: Text(controller.name.value),
          ),
          ListTile(
            title: Text(AppUtils.tr('form.email')),
            subtitle: Text(controller.email.value),
          ),
          ElevatedButton(
            onPressed: controller.updateProfile,
            child: Text(AppUtils.tr('common.save')),
          ),
        ],
      )),
    );
  }
}
```

## 🧪 Testing Translations

### Check All Keys Are Translated
```dart
// In localization_service.dart, enable debug logging
void debugTranslations() {
  final enKeys = _getKeys(_translations);
  // Check if any key is missing
}
```

### Test Language Switching
1. Run the app
2. Tap language icon in AppBar
3. Select different language
4. Verify all text updates
5. Close and reopen app
6. Verify language is still the selected one

### Verify JSON Validity
```bash
# Check JSON files are valid
dart format assets/localization/*.json
```

## ⚙️ Configuration

### Change Default Language
In `localization_service.dart`:
```dart
static const String defaultLanguage = 'en';  // Change to 'hi' for Hindi default
```

### Change Storage Key
In `localization_controller.dart`:
```dart
static const String _languageKey = 'selectedLanguage';  // Change key name
```

## 🐛 Troubleshooting

### Translations Not Showing
- Verify `assets/localization/` is in `pubspec.yaml`
- Check JSON files are valid JSON
- Ensure JSON keys match used keys in code
- Run `flutter pub get && flutter clean && flutter run`

### Language Not Persisting
- Check GetStorage is initialized in `main()`
- Verify storage permissions on device
- Check `_languageKey` in LocalizationController

### JSON Not Loading
- Verify file path: `assets/localization/en.json`
- Check file extensions are `.json`
- Ensure JSON is valid (use online JSON validator)
- Check `rootBundle.loadString()` in LocalizationService

### Missing Translation
- The app returns the key itself if translation not found
- Example: If 'home.unknown_key' is not in JSON, it returns 'home.unknown_key'
- Add missing keys to JSON files

## 📊 JSON File Structure

### en.json Example
```json
{
  "app_name": "OhoEnokri",
  "common": {
    "ok": "OK",
    "cancel": "Cancel"
  },
  "validation": {
    "email_required": "Email is required"
  },
  "home": {
    "title": "Welcome to OhoEnokri"
  }
}
```

### Accessing Nested Keys
```dart
AppUtils.tr('common.ok')              // Goes to "common" → "ok"
AppUtils.tr('validation.email_required')  // Goes to "validation" → "email_required"
AppUtils.tr('home.title')             // Goes to "home" → "title"
```

## 💡 Best Practices

1. **Always Use Translation Keys** - Never hardcode strings
   ```dart
   // Good
   Text(AppUtils.tr('home.title'))
   
   // Avoid
   Text('Welcome to OhoEnokri')
   ```

2. **Use Consistent Key Names** - Follow naming convention
   ```dart
   // Good key names
   'common.ok'
   'validation.email_required'
   'messages.operation_successful'
   
   // Avoid
   'ok_button'
   'emailValidationRequired'
   ```

3. **Group Related Translations** - Organize by feature
   ```json
   {
     "home": { ... },
     "profile": { ... },
     "settings": { ... }
   }
   ```

4. **Provide All Translations** - Maintain both languages together
   - Add new key to both en.json and hi.json
   - Translate properly, not just copy

5. **Test Both Languages** - Before publishing
   - Switch to each language
   - Verify text displays correctly
   - Check no keys are missing

## 📝 Adding Translations

### Step 1: Identify Missing Key
You need to add `'profile.edit_profile'`

### Step 2: Add to en.json
```json
{
  "profile": {
    "edit_profile": "Edit Profile"
  }
}
```

### Step 3: Add to hi.json
```json
{
  "profile": {
    "edit_profile": "प्रोफाइल संपादित करें"
  }
}
```

### Step 4: Use in Code
```dart
Text(AppUtils.tr('profile.edit_profile'))
```

## 🎯 Complete Localization Checklist

- [x] LocalizationService created
- [x] LocalizationController created
- [x] AppUtils.tr() helper added
- [x] en.json translations (300+ strings)
- [x] hi.json translations (300+ strings)
- [x] pubspec.yaml assets updated
- [x] main.dart localization initialized
- [x] home_view.dart language switcher added
- [x] LocalizationController in bindings
- [x] Locale configuration in GetMaterialApp

## 🚀 What You Can Do Now

✅ Use any translation key in your app  
✅ Switch between English and Hindi  
✅ Language preference is saved  
✅ Add more languages easily  
✅ All UI updates automatically  
✅ Type-safe translation API  

## 📞 Need More Languages?

To add more languages, follow the **"Adding More Languages"** section above. The pattern is simple and scalable.

---

**Your app now supports multiple languages! 🌐**
