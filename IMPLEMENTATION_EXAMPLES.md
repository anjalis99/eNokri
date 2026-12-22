# 🎯 Implementation Examples

## Common Patterns & Examples

### 1. Creating a Login Feature

#### Step 1: Create Model
```dart
// lib/app/data/models.dart
class LoginRequest {
  final String email;
  final String password;

  LoginRequest({required this.email, required this.password});

  Map<String, dynamic> toJson() {
    return {'email': email, 'password': password};
  }
}

class LoginResponse {
  final String token;
  final User user;

  LoginResponse({required this.token, required this.user});

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      token: json['token'],
      user: User.fromJson(json['user']),
    );
  }
}
```

#### Step 2: Create Controller
```dart
// lib/app/controllers/login_controller.dart
import 'package:get/get.dart';
import '../data/api_service.dart';
import '../utils/app_utils.dart';

class LoginController extends GetxController {
  final emailCtrl = TextEditingController();
  final passwordCtrl = TextEditingController();
  final RxBool isLoading = false.obs;

  Future<void> login() async {
    if (!_validateInputs()) return;

    isLoading.value = true;
    try {
      final apiService = ApiService();
      final response = await apiService.post(
        '/auth/login',
        body: {
          'email': emailCtrl.text,
          'password': passwordCtrl.text,
        },
      );

      final loginResponse = LoginResponse.fromJson(response);
      // Save token to storage
      GetStorage().write('authToken', loginResponse.token);
      
      AppUtils.showSuccess('Login successful');
      Get.offAllNamed('/home');
    } catch (e) {
      AppUtils.showError(e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  bool _validateInputs() {
    if (emailCtrl.text.isEmpty) {
      AppUtils.showError('Email is required');
      return false;
    }
    if (!AppUtils.isValidEmail(emailCtrl.text)) {
      AppUtils.showError('Invalid email format');
      return false;
    }
    if (passwordCtrl.text.isEmpty) {
      AppUtils.showError('Password is required');
      return false;
    }
    return true;
  }

  @override
  void onClose() {
    emailCtrl.dispose();
    passwordCtrl.dispose();
    super.onClose();
  }
}
```

#### Step 3: Create Binding
```dart
// lib/app/bindings/login_binding.dart
import 'package:get/get.dart';
import '../controllers/login_controller.dart';

class LoginBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LoginController>(() => LoginController());
  }
}
```

#### Step 4: Create View
```dart
// lib/app/views/login_view.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/login_controller.dart';

class LoginView extends GetView<LoginController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: controller.emailCtrl,
              decoration: InputDecoration(
                labelText: 'Email',
                hintText: 'Enter your email',
                prefixIcon: const Icon(Icons.email),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller.passwordCtrl,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Password',
                hintText: 'Enter your password',
                prefixIcon: const Icon(Icons.lock),
              ),
            ),
            const SizedBox(height: 32),
            Obx(
              () => controller.isLoading.value
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      onPressed: controller.login,
                      child: const Text('Login'),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
```

#### Step 5: Add Routes
```dart
// In lib/app/routes/app_pages.dart
abstract class Routes {
  static const String login = '/login';
  // ... other routes
}

abstract class AppPages {
  static final pages = [
    GetPage(
      name: Routes.login,
      page: () => const LoginView(),
      binding: LoginBinding(),
    ),
    // ... other pages
  ];
}
```

---

### 2. Creating a List with Pagination

#### Controller with Pagination
```dart
class ProductsController extends GetxController {
  final RxList<Product> products = <Product>[].obs;
  final RxBool isLoading = false.obs;
  final RxInt currentPage = 1.obs;
  final RxInt totalPages = 1.obs;
  final RxBool hasMoreData = true.obs;

  @override
  void onInit() {
    super.onInit();
    loadProducts();
  }

  Future<void> loadProducts() async {
    isLoading.value = true;
    try {
      final apiService = ApiService();
      final response = await apiService.get(
        '/products?page=${currentPage.value}&limit=20',
      );

      final paginationData = PaginationData<Product>.fromJson(
        response,
        (json) => Product.fromJson(json),
      );

      if (currentPage.value == 1) {
        products.value = paginationData.items;
      } else {
        products.addAll(paginationData.items);
      }

      totalPages.value = paginationData.totalPages;
      hasMoreData.value = paginationData.hasNextPage;
    } catch (e) {
      AppUtils.showError(e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  void loadMore() {
    if (hasMoreData.value && !isLoading.value) {
      currentPage.value++;
      loadProducts();
    }
  }
}
```

---

### 3. Handling File Upload

```dart
class FileUploadController extends GetxController {
  final RxString fileName = ''.obs;
  final RxDouble uploadProgress = 0.0.obs;
  final RxBool isUploading = false.obs;

  Future<void> uploadFile(File file) async {
    isUploading.value = true;
    fileName.value = file.path.split('/').last;

    try {
      // Manual file upload with progress tracking
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiService.baseUrl}/upload'),
      );

      request.files.add(
        await http.MultipartFile.fromPath('file', file.path),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        AppUtils.showSuccess('File uploaded successfully');
      } else {
        AppUtils.showError('Upload failed');
      }
    } catch (e) {
      AppUtils.showError(e.toString());
    } finally {
      isUploading.value = false;
    }
  }
}
```

---

### 4. Using GetStorage for Data Persistence

```dart
class UserPreferencesController extends GetxController {
  final GetStorage _storage = GetStorage();

  final RxString userName = ''.obs;
  final RxString userEmail = ''.obs;
  final RxBool notificationsEnabled = true.obs;

  @override
  void onInit() {
    super.onInit();
    loadUserPreferences();
  }

  void loadUserPreferences() {
    userName.value = _storage.read('userName') ?? '';
    userEmail.value = _storage.read('userEmail') ?? '';
    notificationsEnabled.value = _storage.read('notificationsEnabled') ?? true;
  }

  void saveUserPreferences() {
    _storage.write('userName', userName.value);
    _storage.write('userEmail', userEmail.value);
    _storage.write('notificationsEnabled', notificationsEnabled.value);
    AppUtils.showSuccess('Preferences saved');
  }

  void clearPreferences() {
    _storage.erase();
    userName.value = '';
    userEmail.value = '';
    notificationsEnabled.value = true;
    AppUtils.showSuccess('Preferences cleared');
  }
}
```

---

### 5. Working with Real-time Data (Streams)

```dart
class ChatController extends GetxController {
  final RxList<ChatMessage> messages = <ChatMessage>[].obs;
  final RxBool isLoading = false.obs;

  StreamSubscription? _messageSubscription;

  @override
  void onInit() {
    super.onInit();
    loadMessages();
  }

  void loadMessages() {
    isLoading.value = true;
    // Simulate stream (replace with actual WebSocket/Stream)
    _messageSubscription = _getMessageStream().listen((message) {
      messages.add(message);
    }, onError: (e) {
      AppUtils.showError(e.toString());
    }, onDone: () {
      isLoading.value = false;
    });
  }

  Stream<ChatMessage> _getMessageStream() async* {
    // Your stream implementation
  }

  @override
  void onClose() {
    _messageSubscription?.cancel();
    super.onClose();
  }
}
```

---

### 6. Search with Debounce

```dart
class SearchController extends GetxController {
  final searchCtrl = TextEditingController();
  final RxList<SearchResult> results = <SearchResult>[].obs;
  final RxBool isSearching = false.obs;

  Timer? _debounce;

  @override
  void onInit() {
    super.onInit();
    searchCtrl.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    // Cancel previous timer
    if (_debounce?.isActive ?? false) _debounce?.cancel();

    // Set new timer
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (searchCtrl.text.isNotEmpty) {
        _performSearch();
      } else {
        results.clear();
      }
    });
  }

  Future<void> _performSearch() async {
    isSearching.value = true;
    try {
      final apiService = ApiService();
      final response = await apiService.get(
        '/search?q=${searchCtrl.text}',
      );

      results.value = (response['results'] as List)
          .map((item) => SearchResult.fromJson(item))
          .toList();
    } catch (e) {
      AppUtils.showError(e.toString());
    } finally {
      isSearching.value = false;
    }
  }

  @override
  void onClose() {
    _debounce?.cancel();
    searchCtrl.dispose();
    super.onClose();
  }
}
```

---

### 7. Caching API Responses

```dart
class CachedDataController extends GetxController {
  final RxList<Product> products = <Product>[].obs;
  final RxBool isLoading = false.obs;
  final GetStorage _storage = GetStorage();
  final int _cacheValidityMinutes = 5;

  @override
  void onInit() {
    super.onInit();
    loadProducts();
  }

  Future<void> loadProducts({bool forceRefresh = false}) async {
    if (forceRefresh) {
      _storage.remove('products_cache');
      _storage.remove('products_cache_time');
    }

    // Check cache first
    final cachedData = _storage.read('products_cache');
    if (cachedData != null && _isCacheValid()) {
      products.value = (cachedData as List)
          .map((item) => Product.fromJson(item))
          .toList();
      return;
    }

    // Fetch from API
    isLoading.value = true;
    try {
      final apiService = ApiService();
      final response = await apiService.get('/products');

      products.value = (response['products'] as List)
          .map((item) => Product.fromJson(item))
          .toList();

      // Cache the data
      _storage.write('products_cache', response['products']);
      _storage.write('products_cache_time', DateTime.now().toString());
    } catch (e) {
      AppUtils.showError(e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  bool _isCacheValid() {
    final cacheTime = _storage.read('products_cache_time');
    if (cacheTime == null) return false;

    final lastCacheTime = DateTime.parse(cacheTime);
    final now = DateTime.now();
    final difference = now.difference(lastCacheTime).inMinutes;

    return difference < _cacheValidityMinutes;
  }
}
```

---

### 8. Custom Middleware for Route Protection

```dart
class AuthMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final token = GetStorage().read('authToken');
    if (token == null) {
      return RouteSettings(name: Routes.login);
    }
    return null;
  }
}

// Add to app_pages.dart:
GetPage(
  name: Routes.profile,
  page: () => const ProfileView(),
  binding: ProfileBinding(),
  middlewares: [AuthMiddleware()],
),
```

---

## 📌 Tips & Best Practices

1. **Always dispose resources** - Use `onClose()` for TextEditingController, StreamSubscription, etc.
2. **Use lazy loading** - Use `Get.lazyPut()` in bindings for better performance
3. **Separate concerns** - Keep API logic in ApiService, business logic in Controller, UI in View
4. **Use constants** - Define all magic strings in AppConstants
5. **Handle errors** - Always use try-catch and show user-friendly error messages
6. **Validate inputs** - Validate user input before API calls
7. **Check internet** - Always check internet before making API calls
8. **Use proper types** - Avoid dynamic, use specific types and models
9. **Use Obx wisely** - Only wrap the widgets that change, not the entire view
10. **Profile performance** - Use Get.log() for debugging and performance monitoring

---

These examples demonstrate real-world patterns that you can adapt to your specific use cases!
