# OhoEnokri - Flutter GetX Project Setup

A complete Flutter project setup with GetX for state management, routing, theming, and internet connectivity management.

## 📁 Project Structure

```
lib/
├── main.dart                          # Entry point
├── app/
│   ├── bindings/                     # Dependency Injection
│   │   ├── app_binding.dart         # Global bindings
│   │   └── home_binding.dart        # Home page bindings
│   ├── controllers/                 # GetX Controllers
│   │   ├── app_controller.dart      # Main app controller
│   │   ├── theme_controller.dart    # Theme management
│   │   ├── internet_controller.dart # Internet connectivity
│   │   └── home_controller.dart     # Home page controller
│   ├── data/                        # Data layer
│   │   └── api_service.dart         # API/HTTP service
│   ├── routes/                      # Route definitions
│   │   └── app_pages.dart          # GetX routes configuration
│   ├── themes/                      # Theme & Color system
│   │   ├── app_colors.dart         # Color definitions
│   │   └── app_themes.dart         # Light/Dark themes
│   └── views/                       # UI Screens
│       └── home_view.dart          # Home screen
```

## 🚀 Features

- ✅ **GetX State Management** - Simple and efficient state management
- ✅ **Theme System** - Light & Dark theme support with persistence
- ✅ **Color Management** - Centralized color system
- ✅ **Internet Connectivity** - Real-time internet status monitoring
- ✅ **Dependency Injection** - Automatic controller initialization
- ✅ **Routing System** - GetX named routes
- ✅ **API Service** - Singleton HTTP client with error handling
- ✅ **Local Storage** - GetStorage for data persistence

## 📦 Dependencies

```yaml
get: ^4.6.6                    # State Management & Routing
get_storage: ^2.1.1           # Local Storage
connectivity_plus: ^5.0.2     # Internet Connectivity
http: ^1.1.0                  # HTTP Client
logger: ^2.1.0                # Logging
```

## 🎯 Usage Examples

### Using Controllers in Views

```dart
// In any View
class MyView extends GetView<MyController> {
  @override
  Widget build(BuildContext context) {
    return Obx(() => Text(controller.myVariable.value));
  }
}
```

### Navigate Between Screens

```dart
// Named navigation
Get.toNamed(Routes.home);

// With arguments
Get.toNamed(Routes.home, arguments: {'id': 123});

// Back
Get.back();

// Replace current screen
Get.offNamed(Routes.home);

// Clear stack and go to
Get.offAllNamed(Routes.home);
```

### Check Internet Connection

```dart
// In any controller
final internetCtrl = Get.find<InternetController>();

if (internetCtrl.hasConnection) {
  // Make API call
} else {
  // Show error
}

// In UI
GetX<InternetController>(
  builder: (ctrl) => Text(
    ctrl.isConnected.value ? 'Online' : 'Offline'
  ),
)
```

### Toggle Theme

```dart
// Get theme controller
final themeCtrl = Get.find<ThemeController>();

// Toggle theme
themeCtrl.toggleTheme();

// Check current theme
if (themeCtrl.isDarkTheme.value) {
  // Dark theme is active
}
```

### Making API Calls

```dart
// In your controller
final apiService = ApiService();

try {
  final data = await apiService.get('/users');
  // Handle success
} catch (e) {
  // Handle error
  Get.snackbar('Error', e.toString());
}
```

### Add New Page/Screen

1. **Create Controller** (`lib/app/controllers/my_controller.dart`):
```dart
class MyController extends GetxController {
  final RxString message = 'Hello'.obs;
}
```

2. **Create View** (`lib/app/views/my_view.dart`):
```dart
class MyView extends GetView<MyController> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Obx(() => Text(controller.message.value)),
    );
  }
}
```

3. **Create Binding** (`lib/app/bindings/my_binding.dart`):
```dart
class MyBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MyController>(() => MyController());
  }
}
```

4. **Add Route** (in `lib/app/routes/app_pages.dart`):
```dart
abstract class Routes {
  static const String my = '/my';
}

// In AppPages.pages:
GetPage(
  name: Routes.my,
  page: () => const MyView(),
  binding: MyBinding(),
),
```

## 🎨 Using Colors in Your App

```dart
// Light theme
import 'app/themes/app_colors.dart';

Container(
  color: AppColors.lightPrimary,
  child: Text(
    'Hello',
    style: TextStyle(color: AppColors.lightOnPrimary),
  ),
)

// Or use theme colors which adapt to theme
Container(
  color: Get.theme.primaryColor,
  child: Text('Hello'),
)
```

## 📱 Responsive Widgets

All UI uses `Get.textTheme`, `Get.theme` etc., which automatically adapt to:
- Light/Dark theme
- Device screen size
- System theme changes

## ⚙️ Configuration

### Change API Base URL

Edit `lib/app/data/api_service.dart`:
```dart
static const String baseUrl = 'https://your-api.com';
```

### Add Authorization Headers

Edit `_getHeaders()` method in `api_service.dart`:
```dart
Map<String, String> _getHeaders() {
  return {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $yourToken',
  };
}
```

### Add More Routes

Edit `lib/app/routes/app_pages.dart`:
```dart
abstract class Routes {
  static const String home = '/home';
  static const String profile = '/profile';
  static const String settings = '/settings';
}

abstract class AppPages {
  static final pages = [
    GetPage(name: Routes.home, page: () => HomeView(), binding: HomeBinding()),
    GetPage(name: Routes.profile, page: () => ProfileView(), binding: ProfileBinding()),
    // ... more pages
  ];
}
```

## 🔒 Error Handling

The API service includes built-in error handling for:
- No internet connection
- Network timeouts
- HTTP status codes (401, 403, 404, 500, etc.)
- JSON parsing errors

## 📝 Logging

The app includes GetX logging. Check console output for:
```
✓ Route navigation logs
✓ API request/response logs (when enabled)
✓ Controller lifecycle logs
```

## 🧪 Best Practices

1. **Always use GetX for state** - Avoid StatefulWidget when possible
2. **Lazy load controllers** - Use `Get.lazyPut()` in bindings
3. **Use Obx for reactivity** - Wrap observable variables with `Obx()`
4. **Handle internet status** - Check connectivity before API calls
5. **Keep colors centralized** - Use `AppColors` class
6. **Organize by feature** - Each feature in its own binding/controller/view

## 🐛 Troubleshooting

### Controllers not initializing
- Ensure bindings are registered in `AppBinding`
- Check `initialBinding: AppBinding()` in `GetMaterialApp`

### Theme not switching
- Make sure `GetStorage.init()` is called in `main()`
- Check `ThemeController` is in `AppBinding`

### Internet status always false
- Check `connectivity_plus` is installed
- Android: Ensure `INTERNET` permission in `AndroidManifest.xml`
- iOS: Check privacy permissions in `Info.plist`

### Routes not working
- Verify route names in `Routes` class
- Ensure bindings are in `AppPages.pages`
- Check initial route matches a defined route

## 📚 Resources

- [GetX Documentation](https://github.com/jonataslaw/getx)
- [Flutter Theming Guide](https://flutter.dev/docs/cookbook/design/themes)
- [Dart Async/Await](https://dart.dev/guides/language/language-tour#asynchrony-support)

## 📄 License

This project is provided as-is for learning and development purposes.

---

**Happy Coding! 🎉**
