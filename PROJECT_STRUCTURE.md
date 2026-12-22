# 📂 Complete Project Structure Overview

## Directory Tree

```
lib/
├── main.dart                                    # App entry point with GetX setup
├── app/
│   ├── bindings/
│   │   ├── app_binding.dart                    # Global dependency injection
│   │   └── home_binding.dart                   # Home page dependencies
│   │
│   ├── controllers/
│   │   ├── app_controller.dart                 # Main app state
│   │   ├── theme_controller.dart               # Theme switching logic
│   │   ├── internet_controller.dart            # Internet connectivity
│   │   └── home_controller.dart                # Home page logic
│   │
│   ├── data/
│   │   ├── api_service.dart                    # HTTP client & API calls
│   │   └── models.dart                         # Data models (User, ApiResponse, etc)
│   │
│   ├── routes/
│   │   └── app_pages.dart                      # Route definitions & navigation
│   │
│   ├── themes/
│   │   ├── app_colors.dart                     # Color definitions
│   │   └── app_themes.dart                     # Light & Dark themes
│   │
│   ├── utils/
│   │   ├── app_utils.dart                      # Utility functions
│   │   └── app_constants.dart                  # App constants
│   │
│   └── views/
│       └── home_view.dart                      # Home screen UI
│
├── pubspec.yaml                                 # Dependencies & project config
├── analysis_options.yaml                        # Lint rules
└── [other platform folders: android, ios, etc]
```

## File Descriptions

### Core Files

#### `lib/main.dart`
- **Purpose**: App entry point
- **Contains**: 
  - GetStorage initialization
  - GetMaterialApp configuration
  - Theme setup
  - Route initialization
- **Key Functions**:
  - `main()` - Async entry point
  - `defaultLogWriterCallback()` - Custom logging

#### `lib/app/routes/app_pages.dart`
- **Purpose**: Route definitions and navigation
- **Contains**:
  - `Routes` - Route constants
  - `AppPages` - Page configurations
  - Unknown route handler
- **Usage**: `Get.toNamed(Routes.home)`

### State Management - Controllers

#### `lib/app/controllers/theme_controller.dart`
- **Purpose**: Light/Dark theme management
- **Reactive Variables**:
  - `isDarkTheme` - Current theme state
- **Methods**:
  - `toggleTheme()` - Switch between themes
  - `currentTheme` - Get current theme data
- **Features**:
  - Persists theme preference
  - Automatically updates UI

#### `lib/app/controllers/internet_controller.dart`
- **Purpose**: Monitor internet connectivity
- **Reactive Variables**:
  - `isConnected` - Connection status
  - `connectionStatus` - ConnectivityResult
- **Methods**:
  - `hasConnection` - Check if online
- **Features**:
  - Real-time connection monitoring
  - Automatic updates

#### `lib/app/controllers/home_controller.dart`
- **Purpose**: Home page state management
- **Reactive Variables**:
  - `counter` - Example counter
- **Methods**:
  - `increment()` - Increase counter
  - `decrement()` - Decrease counter
  - `reset()` - Reset counter

#### `lib/app/controllers/app_controller.dart`
- **Purpose**: Global app state
- **Contains**: References to other controllers

### Dependency Injection - Bindings

#### `lib/app/bindings/app_binding.dart`
- **Purpose**: Initialize global controllers
- **Controllers Registered**:
  - `InternetController`
  - `ThemeController`
  - `AppController`

#### `lib/app/bindings/home_binding.dart`
- **Purpose**: Initialize home page controllers
- **Controllers Registered**:
  - `HomeController`

### Themes & Colors

#### `lib/app/themes/app_colors.dart`
- **Purpose**: Centralized color definitions
- **Color Categories**:
  - Light theme colors
  - Dark theme colors
  - Semantic colors
  - Neutral colors

#### `lib/app/themes/app_themes.dart`
- **Purpose**: Theme configurations
- **Contains**:
  - `lightTheme` - Light theme definition
  - `darkTheme` - Dark theme definition
- **Customizations**:
  - AppBar styling
  - Button styling
  - Text styles
  - Input field styling

### Data & API

#### `lib/app/data/api_service.dart`
- **Purpose**: HTTP client and API calls
- **Methods**:
  - `get(endpoint)` - GET request
  - `post(endpoint, body)` - POST request
  - `put(endpoint, body)` - PUT request
  - `delete(endpoint)` - DELETE request
- **Features**:
  - Singleton pattern
  - Automatic internet check
  - Error handling
  - Request timeout (30s)

#### `lib/app/data/models.dart`
- **Purpose**: Data models for API responses
- **Included Models**:
  - `User` - User data model
  - `ApiResponse<T>` - Generic API response wrapper
  - `PaginationData<T>` - Paginated list wrapper

### Utilities

#### `lib/app/utils/app_utils.dart`
- **Purpose**: Common utility functions
- **Categories**:
  - UI feedback (snackbars, dialogs, toasts)
  - Date/time formatting
  - Validation functions
  - Number formatting
  - Text utilities
  - Logging functions

#### `lib/app/utils/app_constants.dart`
- **Purpose**: App-wide constants
- **Includes**:
  - API configuration
  - Storage keys
  - Error messages
  - Validation rules
  - Durations
  - Asset paths

### Views

#### `lib/app/views/home_view.dart`
- **Purpose**: Home screen UI
- **Features**:
  - Counter with Obx reactivity
  - Internet status indicator
  - Theme toggle button
  - Responsive layout

## 🔄 Data Flow

```
User Interaction
        ↓
View (Widget)
        ↓
GetView -> Controller
        ↓
Reactive Variable (Rx)
        ↓
Obx() Updates UI
```

## 🚀 How Everything Works Together

### 1. App Startup
```
main() 
  → GetStorage.init() 
  → GetMaterialApp 
  → initialBinding: AppBinding() 
  → Initializes all controllers
```

### 2. Theme System
```
ThemeController.toggleTheme()
  → Saves to GetStorage
  → Get.changeTheme()
  → UI updates automatically
```

### 3. Internet Connectivity
```
InternetController monitors
  → connectionStatus changes
  → ApiService checks before API calls
  → UI shows status with Obx
```

### 4. State Management
```
User Action
  → HomeController.increment()
  → counter.value++
  → Obx detects change
  → UI rebuilds (only counter)
```

### 5. Navigation
```
User taps button
  → Get.toNamed(Routes.page)
  → Route matched
  → Binding dependencies injected
  → Page loads
```

## 📊 File Size Reference

- **Controllers**: ~50-200 lines each
- **Views**: ~100-300 lines each
- **Themes**: ~200-400 lines
- **Models**: ~100-200 lines
- **API Service**: ~150 lines
- **Utils**: ~300-400 lines
- **Constants**: ~150 lines

## ✅ Checklist for New Features

When adding new features, follow this checklist:

- [ ] Create Controller in `controllers/`
- [ ] Create Binding in `bindings/`
- [ ] Create View in `views/`
- [ ] Register Binding in `app_binding.dart` (if global) or create new binding
- [ ] Add Route in `routes/app_pages.dart`
- [ ] Add Models in `data/models.dart` if needed
- [ ] Use `AppColors`, `AppConstants`, `AppUtils` for consistency

## 🔗 Import Path Examples

```dart
// Controllers
import 'app/controllers/home_controller.dart';

// Colors
import 'app/themes/app_colors.dart';

// API
import 'app/data/api_service.dart';

// Utils
import 'app/utils/app_utils.dart';
import 'app/utils/app_constants.dart';

// Models
import 'app/data/models.dart';

// Routes
import 'app/routes/app_pages.dart';
```

## 📝 Notes

- All controllers use GetX reactive pattern
- All views use GetView or Obx for updates
- All styles use centralized colors
- All API calls check internet first
- All constants defined in one place
- All utilities are static methods

---

**This structure follows GetX best practices and ensures scalability!**
