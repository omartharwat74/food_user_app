# دليل تطبيق المستخدم (food_user_app): Alababk

> الملف ده معمول عشان أي agent أو developer جديد يفهم المشروع من غير ما يعيد اكتشافه.
> اتكتب 2026-12-02. لو لقيت حاجة في الكود مختلفة عن المكتوب هنا، **صدّق الكود** وصلّح الملف ده.
> سجل كل اللي اتعمل خطوة بخطوة موجود في [`docs/ALABABK_PROGRESS.md`](ALABABK_PROGRESS.md). اقراه بعد الملف ده.

---

## 0. القواعد اللي لازم تمشي عليها (اقرأها قبل أي حاجة)

دي قرارات صاحب المشروع، ومش اقتراحات:

1. **ممنوع أي أمر git بيغيّر حاجة:** لا `commit`، ولا `amend`، ولا `reset`، ولا `checkout`، ولا `branch`، ولا `stash` (ولا `stash pop`)، ولا `push`، ولا `pull`. كل التعديلات بتفضل **uncommitted**. الأوامر اللي بتقرا بس مسموحة: `git status` و `git diff` و `git show HEAD:path`. لو حاجة محتاجة git، قول ووقف.
2. **ملكش دعوة بـ GitHub أو GitLab خالص:** مفيش `gh`، ومفيش PRs، ومفيش issues.
3. **ما تلمسش الباك إند، وما تخمّنش شكل أي response.** الشكل لازم ييجي من مصدر من دول:
   - الـ Postman اللي صاحب المشروع بعته. آخر نسخة: `Allpostman.postman_collection_2.json`، وفيها `User/...` و `Delivery/...`.
   - رد مكتوب من الباك.
   - تجربة live بـ `curl` على endpoint **public** وبيقرا بس.

   أي مهمة شكل الرد بتاعها مش معروف بتفضل ⛔ Blocked لحد ما الباك يرد.
4. **القرارات المفتوحة ما تتاخدش لوحدك. اسأل.** (المحسوم منها مكتوب في §13.)
5. **ما تمسحش أي كود مش مستخدم.** علّم عليه comment في نفس مكانه، بالشكل ده:
   ```dart
   // LEGACY (<task-id>): <السبب> — removed from build, kept for reference.
   // ...الكود القديم كله commented...
   ```
   - لو ملف كامل بقى ميت، يفضل موجود وكله comment، وفي أوله header `LEGACY`.
   - الـ imports اللي مابقتش مستخدمة بتتعمل comment برضه بـ prefix `// LEGACY (...)`.
   - **كل خطوة بتتسجل أول بأول في `docs/ALABABK_PROGRESS.md`.**
6. **أي تعديل في الكود مقبول** طالما ماشي على القواعد اللي فوق.
7. **مفاتيح Google Maps أسرار:** ما تتكتبش في أي ملف متتبَّع في git، وما تتبعتش لأي حد غير Google. مكانها في §2.3.
8. **ما تشغّلش التطبيق على الموبايل** غير لو صاحب المشروع طلب ده صراحةً.

---

## 1. نظرة عامة

- **التطبيق:** تطبيق العميل لمنصة توصيل أكل وماركت اسمها **Alababk** (اللبابك). العميل بيتصفح المطاعم والماركتات، وبيضيف للسلة، وبيطلب **توصيل** أو **استلام من الفرع (self pickup)**، وبيدفع **كاش** أو من **المحفظة**، وبيتابع طلباته.
- **منطقة الخدمة حاليًا:** مدينة واحدة بس، **دمياط الجديدة**. الباك بيرجّع المدن المفعّلة وحدودها من `GET /api/v1/cities`، والحكم النهائي على أي نقطة بييجي من `check-coverage`.
- **فيه تطبيق تاني للمندوب:** `C:\Users\hp\StudioProjects\delivery_app_project`، وله دليل في `docs/AGENT_GUIDE.md` جوه المشروع ده.
- **الباك:** Laravel على `https://api.alababk.net`. مسارات اليوزر تحت `/api/v1/...`، ومسارات المندوب تحت `/api/delivery/v1/...`.
- **الـ branch الحالي:** `apis`. فيه حوالي 190 ملف متعدّل uncommitted. ده مقصود، **ما تعملش commit**.
- **الـ package id:** `com.example.food_user_app`، والنسخة `1.0.0+1`.

---

## 2. البيئة والتشغيل

### 2.1 المسارات

| الحاجة | المسار |
|---|---|
| المشروع | `C:\Users\hp\StudioProjects\food_user_app` |
| المندوب | `C:\Users\hp\StudioProjects\delivery_app_project` |
| adb (مش متضاف للـ PATH) | `C:\Users\hp\AppData\Local\Android\Sdk\platform-tools\adb.exe` |
| الخطة الأصلية (ملف مرفوع) | `Alababk_Apps_Plan.md`. الخطة بتقول `E:\`، والمسار الصح هو اللي فوق |

### 2.2 الأدوات

- Flutter 3.44.x على Windows 10. الـ Bash tool هو Git Bash.
- **ما تستخدمش `python`:** اللي على الجهاز هو stub بتاع Windows Store ومش شغال. لو محتاج سكريبت، استخدم `node` أو `perl`.
- **ملفات كتير CRLF:** لو بتعمل replace بسكريبت node، حوّل `\r\n` لـ `\n` الأول، وبعدين رجّعها. وإلا الـ match هيفشل. الـ Edit tool بيتعامل معاها لوحده.
- **ما تحطش backticks جوه `node -e "..."` في bash:** الـ shell بيعتبرها أوامر وبينفّذها. اكتب السكريبت في ملف (heredoc بـ `'EOF'`) وشغّله.
- **الذاكرة:** الجهاز 16GB. الـ debug build بالـ Gradle بياكل رامات كتير، وحصل قبل كده إن العملية اتقتلت. اقفل الـ daemons قبل build تقيل: `cd android && ./gradlew --stop`.
- **التسطيب على الموبايل wireless بطيء جدًا:** الـ debug APK خد حوالي 16 دقيقة مرة. الموبايل المستخدم Samsung SM A346E (Android 17)، متوصل wireless، والـ id بتاعه `adb-RKCW60097WX-g3KZgS._adb-tls-connect._tcp`.

### 2.3 الأسرار والمفاتيح (gitignored، ما تتكتبش في أي مكان تاني)

| المفتاح | مكانه | بيستخدمه |
|---|---|---|
| `GOOGLE_MAPS_WEB_API_KEY` | `.env` في جذر المشروع (متضاف كـ asset ومتحمّل في `main.dart` بـ `flutter_dotenv`) | Geocoding، و Places API (New). ده "Maps Web Services Dev Key" في مشروع Google Cloud اسمه `lababk` |
| `MAPS_API_KEY` | `android/local.properties` | Google Maps SDK على Android |
| مفتاح iOS | `ios/Flutter/Env.xcconfig` | Google Maps SDK على iOS |

- مفتاح الويب الـ API restrictions بتاعته: Places API، و Places API (New)، و Geocoding API، و Maps JavaScript API.
- لو `.env` ناقص، التطبيق بيشتغل عادي، بس البحث والـ geocoding مش هيشتغلوا، وهيطبع `⚠️ .env not loaded`.

### 2.4 الأوامر

```bash
flutter pub get
flutter gen-l10n                 # بعد أي تعديل في lib/l10n/*.arb
flutter analyze                  # المتوقع: 17 warning قدام بالظبط (§12)
flutter test                     # 201 اختبار، كلهم ناجحين (2026-12-02)
flutter run -d <device-id>       # بس لو اتطلب
flutter build apk --release      # APK متوقّع بمفتاح الـ debug (مفيش keystore). للتجربة بس
flutter build apk --release --dart-define=ENABLE_TEST_TOOLS=true   # release وفيه زرار TEST GPS
```

- `ApiEndpoints.baseUrl` بيتغيّر بـ `--dart-define`، والـ default هو `https://api.alababk.net`.
- **`build_runner` ما بيتشغّلش عادةً:** المشروع فيه freezed و json_serializable، وتشغيله ممكن يعيد توليد ملفات كتير ويطلّع diff ضخم. لو ضفت field لـ DTO من نوع `@JsonSerializable`، عدّل الـ `.g.dart` بإيدك بنفس شكل الـ generator. ده اتعمل في `cart_response_dto.g.dart`. ولو لازم تشغّله، اسأل الأول.

---

## 3. المعمارية

**Clean Architecture** مقسومة على features في `lib/features/<feature>/`:

```
data/
  datasources/   ← Dio calls (remote) + SharedPreferences/secure storage (local)
  models/        ← DTOs (freezed / json_serializable) + toEntity()
  repositories/  ← *_repository_impl.dart: exceptions → Either<Failure, T>
domain/
  entities/      ← Equatable entities
  repositories/  ← abstract contracts
  usecases/      ← UseCase<T, Params> (lib/core/usecases/usecase.dart), NoParams
presentation/
  bloc/ أو cubit/  ← flutter_bloc
  pages/           ← screens
  widgets/
```

- **State management:** `flutter_bloc` (Bloc و Cubit). بعض الـ states معمولة بـ freezed، زي `CartState.loaded(cart:, appliedPromo:)` و `maybeWhen`.
- **DI:** `get_it` في `lib/core/di/injection_container.dart`. الـ instance اسمه `sl`، وبيتعمل import بـ `as di` ويتنادى `di.sl<T>()`.
  - `init({SharedPreferences? prefs})` بيتنادى من `main.dart`.
  - الـ Cubits العامة متسجّلة في `App` (`lib/app.dart`) بـ `MultiBlocProvider`: AuthBloc، و ProfileBloc، و Sections/Spotlights/Banner، و Search، و Favorite، و Cart، و PaymentMethod، و Checkout، و Wallet.
- **الأخطاء:**
  - الـ datasource بيرمي `ServerException` / `NetworkException` / `TimeoutException` / `UnauthorizedException` / `ValidationException` / `UnknownException` (في `lib/core/errors/exceptions.dart`).
  - الـ repository بيحوّلهم لـ `Failure` (في `lib/core/errors/failures.dart`): ServerFailure، و NetworkFailure، و ValidationFailure، و UnauthorizedFailure، و TimeoutFailure، و UnknownFailure، و CacheFailure، و AuthFailure.
- **`Either` من `dartz`:** كل repository بيرجّع `Future<Either<Failure, T>>`.
- **Routing:** `go_router` في `lib/core/router/app_router.dart`، وأسماء المسارات في `route_names.dart`.
- **ترتيب `main.dart`:**
  1. `dotenv.load('.env')`
  2. `Firebase.initializeApp`
  3. `SharedPreferences.getInstance`
  4. `di.init(prefs:)`
  5. `TestLocation.load(prefs)`
  6. LocaleController و ThemeController (`hydrate`)
  7. `PushNotificationService().init(dio:)` (من غير `await`)
  8. `SavedAddressesController`
  9. `runApp(App(...))`

  كله ملفوف في `runZonedGuarded`.

---

## 4. طبقة الشبكة

### 4.1 `DioClient` (`lib/core/network/dio_client.dart`)

- الـ `baseUrl` هو `ApiEndpoints.baseUrl`، والـ timeout 30 ثانية لكل حاجة.
- الـ headers الافتراضية: `Accept: application/json` و `Content-Type: application/json` و `local: ar`.
- الـ interceptors بالترتيب:
  1. **`LanguageInterceptor`:** بيحط `Accept-Language` و `local` و `locale` بلغة التطبيق. اللغة بتتحدد من `AppLanguage.resolve(prefs)`. **الباك بيقرا header `local`.**
  2. **`AuthInterceptor`:**
     - بيضيف `Authorization: Bearer <token>` لأي path مش موجود في `ApiEndpoints.publicAuthPaths`.
     - لما ييجي 401 بيعمل refresh، وبيستخدم mutex و queue: الطلبات اللي بتوصل والـ refresh شغال بتستنى.
     - لو الـ 401 جه على طلب من غير توكن، ما بيعملش refresh ولا logout.
     - لو الـ refresh نفسه فشل، بيعمل logout.
  3. **`LoggingInterceptor`:** في الـ debug بس، وبيخفي التوكنات. شكل اللوج: `[HTTP →]` و `[HTTP X]` و `[AUTH] → GET ... | public=true`.
  4. **`RetryInterceptor`**
  5. **`GlobalErrorHandlerInterceptor`**

### 4.2 شكل الرد (envelope)

```json
{ "status": 200, "msg": "رسالة مترجمة حسب header local", "data": ... }
```

### 4.3 تحويل الأخطاء (`DioErrorMapper`)

| الحالة | بتتحول لـ |
|---|---|
| timeouts | `TimeoutException` |
| connectionError | `NetworkException` |
| 401 / 403 | `UnauthorizedException` |
| 422 | `ValidationException`، ومعاها `[422 ValidationError]` في اللوج |
| 404 وأي حاجة تانية | `ServerException`، و**رقم الـ status بيضيع** |

- الرسالة بتتاخد من `msg` بتاع الرد.
- **التطبيق بيوصله `msg` بس، ومن غير `key`.** عشان كده بعض الحالات بتتعرف بمطابقة النص (شوف `CartAddressIssue` في §7.4).

### 4.4 الـ endpoints العامة

- **`publicAuthPaths`:** paths بتتبعت من غير توكن. فيها login و register و OTP و refresh و sections و tags و banners و spotlights و stores و storeShow و products و general-settings و search-keywords و `cities` و `userAddressesCheckCoverage`.
- **أي endpoint public جديد لازم يتضاف هنا،** وإلا الضيف هياخد 401.

---

## 5. الأوث والجلسة والراوتر

### 5.1 `AuthBloc` (`features/auth/presentation/bloc`)

- **الـ events:**
  - `AuthCheckRequested`
  - `PhoneOtpRequested` و `PhoneOtpVerifySubmitted`
  - `CompleteRegistrationSubmitted`
  - `SocialLoginRequested` (google / apple / facebook، من خلال `SocialAuthService` و Firebase Auth)
  - `EnterGuestMode`
  - `LogoutRequested`
- **الـ states المهمة:**
  - `Authenticated`، ومنها `PhoneOtpLoginSuccess` و `CompleteRegistrationSuccess`
  - `Unauthenticated`
  - `AuthGuest`
  - `LogoutInProgress`
  - `PhoneOtpSent`
  - `PhoneOtpCompleteProfile`: يوزر جديد لازم يكمّل بياناته
  - `SocialLoginNewUser`
- **الـ flow:** `/auth` (اختيار الطريقة) ← `/auth/phone` ← `/auth/otp` ← لو يوزر جديد `/auth/complete-profile` ← الهوم أو الـ onboarding.
- **الـ logout:** `AuthRepositoryImpl.logout` بيعمل محاولة على الـ API، و**بيمسح الجلسة المحلية في كل الأحوال**.

### 5.2 `AuthSession` (`core/router/auth_session.dart`) والمهمة L10

- بيحتفظ بـ flag ثابت "هل اليوزر داخل" من غير ما يتأثر بالـ states اللي بتعدّي أثناء الـ OTP.
- **بيبلّغ الراوتر في حالة الـ logout بس.**
- اللوجين نفسه ما بيعملش redirect. شاشات اللوجين هي اللي بتقرر بين الـ onboarding والهوم بعد ما تحمّل العناوين، وبتنادي `goAfterLogin`.
- **`ReturnTarget`:** المكان اللي اليوزر يرجعله بعد اللوجين. بيتبعت كـ query param اسمه `returnTo`.
- **الضيف (القرار D-2):** لما يضغط "أضف للسلة" أو أي حاجة محمية، بيظهرله `guest_gate_bottom_sheet`، وبعدها بيروح اللوجين ومعاه `returnTo`.
- في `MainLayout`، الضيف بيشوف `HomeScreen` بس، من غير bottom tabs.

### 5.3 `MainLayout` (`features/main/presentation/pages/main_layout.dart`)

- الـ tabs معمولة بـ `IndexedStack`.
- `MainLayout.globalKey.currentState?.changeIndex(i)` بيغيّر التاب من برة الشاشة. **index 2 هو تاب الطلبات**، والإشعارات بتستخدمه.
- لما اليوزر يدخل، بيتحمّل: السلة، والمفضلة، والبروفايل.
- لما اللغة تتغير، بيتعاد تحميل: البانرز، والأقسام، والـ spotlights، والسلة.
- لما يحصل logout، بيتمسح: البروفايل، والسلة المحلية، والعناوين المحفوظة، وبعدين بيروح `/auth`.

### 5.4 المسارات (`route_names.dart`)

| المسار | الشاشة |
|---|---|
| `/` | Splash |
| `/onboarding` | Onboarding |
| `/auth`، `/auth/phone`، `/auth/otp`، `/auth/complete-profile` | الأوث |
| `/home` | MainLayout (tabs) |
| `/search`، `/search-results`، `/unified-results` | البحث |
| `/service-listing/:type` | قايمة مطاعم أو ماركتات قسم معيّن |
| `/restaurant/:id`، `/restaurant/:id/search` | تفاصيل المطعم والبحث جواه |
| `/market/:id`، `/market-details/:id`، `/market-details/:id/search` | الماركت |
| `/spotlight/:id` | متاجر الـ spotlight (C11) |
| `/cart`، `/cart/product-details` | السلة |
| `/checkout`، `/checkout/address`، `/checkout/map`، `/checkout/payment`، `/checkout/confirmation/:id` | الدفع |
| `/order/:id`، `/orders`، `/order/:id/rate` | الطلبات |
| `/profile`، `/profile/edit`، `/profile/change-phone`، `/profile/change-phone/otp` | البروفايل |
| `/profile/addresses`، و `/profile/address-book/{add,edit}/{map,details}` | دفتر العناوين |
| `/profile/favourites`، `/profile/wallet`، `/profile/discount-points` | |
| `/settings`، `/help`، `/about`، `/notifications`، `/terms-and-conditions` | |

- فيه helpers بتبني المسارات: `RouteNames.orderDetailFor(id)` و `restaurantDetailFor(id)` و `marketDetailsFor(id)`، والباقي بنفس الطريقة.
- `AppRouter.scaffoldMessengerKey` بيستخدمه `SnackbarService` (`showMessage` / `showError` / `showSuccess`).
- شاشة التتبع (`order_tracking_screen.dart`) **اتشالت من الـ routes** (المهمة L9) ومتسابة LEGACY. "تأكيد الطلب" بيفتح تفاصيل الطلب.

---

## 6. خريطة الـ features (`lib/features`)

| الـ feature | المحتوى |
|---|---|
| `auth` | phone OTP، و social login، والضيف، و complete profile، والشروط |
| `onboarding` | أول دخول، أو يوزر داخل ومالوش عنوان (L10) |
| `home` | الهوم: البانرز، والأقسام (sections)، والـ spotlights، والتاجات، والبحث |
| `search` | نتايج موحّدة، و search logs، و search keywords |
| `restaurant` | قايمة المطاعم، وتفاصيل المطعم (`RestaurantDetailCubit`)، والمنيو، والتقييمات (C12)، والمفضلة (`FavoriteCubit`) |
| `market` / `store` | الماركتات وتفاصيل المتجر، بنفس `stores/*` endpoints |
| `product` | تفاصيل المنتج، والإضافات، والملاحظات |
| `cart` | السلة (`CartCubit`) |
| `checkout` | شاشة الدفع، واختيار العنوان، والخريطة (`map_picker_screen.dart`)، وطريقة الدفع، وتأكيد الطلب |
| `payment` | الكروت (`user-cards`)، و `CheckoutCubit` اللي بيعمل الطلب |
| `order` | قايمة الطلبات (`OrderHistoryCubit`)، وتفاصيل الطلب، والتقييم |
| `address` | data layer لعناوين اليوزر (`user-addresses`) |
| `cities` | المدن المفعّلة (`CitiesRepository`) والتغطية (`CoverageRepository`) |
| `location` | `LocationService` (geolocator) |
| `profile` | البروفايل، والإعدادات، وحذف الحساب، وتغيير الرقم، ودفتر العناوين، والمحفظة (UI) |
| `user` | data layer للبروفايل والإعدادات وحذف الحساب |
| `wallet` | `WalletCubit` (`GET /api/v1/wallet`) |
| `notifications` | شاشة الإشعارات (C10) |
| `support` | الدعم: شات بـ `firebase_database` (`SupportCubit`) و `/api/v1/support` |
| `service_listing` | قايمة متاجر قسم |
| `splash` | |

فيه حاجات مشتركة في `core`:
- `pagination/paged_list_cubit.dart` و `paged_list_view.dart`: الـ pagination العام (C10–C12).
- `widgets/guest_gate_bottom_sheet.dart` و `app_search_field.dart` و `keyboard_dismiss_on_tap.dart`.

---

## 7. الـ flows المهمة بالتفصيل

### 7.1 السلة (`features/cart`)

- **الـ endpoints:**
  - `GET /api/v1/cart?address_id=..` أو `?self_pickup=1`
  - `POST /cart/items`
  - `PATCH /cart/items/{id}`
  - `DELETE /cart/items/{id}`
  - `DELETE /cart`
  - `GET /cart/extras?store_id=`
  - `POST /cart/coupon`
- **`CartCubit`:** `loadCart({addressId})`، و `addItem`، و `clearAndAddToCart` (لو المنتج من متجر تاني)، و `updateItemQuantity`، و `removeItem`، و `clearCart`، و `clearLocalCart`.
- **الـ entity `Cart`:** فيه `store` (`CartStore`)، و items، و summary، و `deliveryFee`. الـ `deliveryFee` بيبقى null لو التوصيل لسه ما اتسعّرش، و**عمره ما بيتفترض صفر**.
- **`pricedAddressId`:** العنوان اللي السلة اتسعّرت عليه.
- **`addressRequired` و `addressIssue`:** شوف §7.4.
- **`CartStore` (Q6):**
  - `address`: نص، ولو مفيش عنوان بيرجع `""`.
  - `lat` و `lng`: `double?`، ولو المتجر ملوش إحداثيات بيرجعوا null.
  - الـ DTO اسمه `CartStoreBriefDto`، والـ `.g.dart` بتاعه **اتعدّل بإيدي**.

### 7.2 الـ Checkout (`features/checkout/presentation/pages/checkout_screen.dart`)

- **التوصيل أو الاستلام:** لو `selfPickup`، الشاشة بتعرض بانر الاستلام و `_BranchAddressSection`. العنوان جاي من `cart.store.address`، وبعده `cart.restaurantAddress`، وبعده العنوان اللي اتبعت للشاشة.
  - الـ fallback القديم `GET stores/show` **متعلّم LEGACY (L5 / Q6)**.
  - **ما تستخدمش `RestaurantDetailCubit.lastLoadedRestaurant` للعنوان أبدًا:** ممكن يكون متجر تاني، وفيه اختبار بيتأكد من ده.
- **التوصيل:** العنوان المختار، وبعد كده السلة بتتسعّر على `address_id` ده. التسعير بيتطلب مرة واحدة لكل تغيير (`_pricingRequestedFor`)، والطلب ما بيتعملش غير لو العنوان المعروض هو اللي هيتبعت (`_displayedAddressId`).
- **الدفع:** `CheckoutPaymentOption.cash` أو `.wallet`، وده اللي بيتبعت في `payment_method`.
- **إنشاء الطلب:**
  - `CheckoutCubit.checkout(paymentMethod, addressId, selfPickup, couponCode, note)` ← `PlaceOrderUseCase` ← `POST /api/v1/orders`.
  - لو نجح، بيروح `/checkout/confirmation/:id`.
  - لو `POST /orders` رفض العنوان، السلة بتتسعّر تاني والدفع بيتقفل.

### 7.3 العناوين والخريطة: أهم جزء اتشغل عليه

**الـ endpoints:**
- `user-addresses/all`، و `create` و `edit` (form-data)، و `show?id=`، و `delete?id=`
- `is_default` بيتبعت `1`/`0`
- الـ create والـ edit بيرفضوا بـ **422** لو النقطة برة النطاق

**`MapPickerScreen` (`features/checkout/presentation/pages/map_picker_screen.dart`):**

- **الـ modes:** `add`، و `edit`، و `select`، و `onboarding` (`MapPickerArgs`).
- **الناتج `MapPickerResult`:** فيه `latitude` و `longitude` و `address`، وكمان `covered` و `regionName` من COV.
  - في `add` و `onboarding` بيعمل push لـ `addressBookAddDetails` ومعاه الـ result.
  - في الباقي بيعمل `pop(result)`.
- **المدينة (C18 / Q8):**
  - `CitiesRepository.getActiveCities()` بيحمّل `GET /api/v1/cities` (public)، وبيعمل cache طول الجلسة.
  - `ActiveCity` فيه `id` و `name` و `center` و `boundary` (`List<LatLng>`)، و `bounds`، و `contains()`. الـ `contains()` معمول بـ point-in-polygon (ray casting)، ولو مفيش boundary بيرجع true.
  - الـ GeoJSON جاي **`[lng, lat]`**.
  - **سلوك الشاشة:**
    - من غير عنوان محفوظ، الخريطة بتستنى المدينة، وبعدين بتفتح على `center` وبتعمل fit على الحدود.
    - حدود المدينة مرسومة كـ `Polygon('active-city')`.
    - لو القائمة رجعت **فاضية**، بتظهر رسالة "مفيش نطاق خدمة"، والتأكيد بيتقفل، **ومفيش أي fallback ثابت** (قرار الباك: ممنوع القاهرة أو نقطة ثابتة).
    - لو الطلب **فشل** (نت أو 404)، الخريطة بتفتح على موقع اليوزر الحقيقي (أو TEST GPS) لو متاح، وإلا بتظهر رسالة وزرار "حاول تاني". ده في `_moveCameraTo`، و`_hasMapAnchor` هو اللي بيحدد.
  - `AppConstants.defaultCityLat/Lng/Center` **متعلّمين LEGACY**، وفاضل بس `defaultCityZoom = 13`.
- **التغطية (COV / Q1):** **الحكم النهائي.**
  - `CoverageRepository.checkCoverage(LatLng)` بيطلب `GET /api/v1/user-addresses/check-coverage?lat=&long=` (public، ودايمًا 200).
  - شكل الرد: `data: {covered, city_id, city_name, region_id, region_name, motorcycle_delivery_price, regular_bike_delivery_price}`.
  - **السيرفر live لما النقطة برة النطاق ما بيرجّعش مفاتيح الأسعار خالص.**
  - `covered` هو الحقل الوحيد اللي بيتحكم عليه.
  - الفحص بيتنادى في `_onCameraIdle` وبعد اختيار نتيجة بحث (`_scheduleCoverageCheck`)، بـ debounce 300ms و `_coverageRequestId` عشان الردود القديمة تتجاهل.
  - **الـ UI:**
    - "جارٍ التحقق..."، بعدها "التوصيل متاح — {المنطقة}" بالأخضر، أو "لا يتوفر التوصيل لهذا المكان" بالأحمر.
    - **التأكيد بيتقفل** وهو بيفحص، ولو `covered: false`.
    - لو الفحص فشل، التأكيد **مش بيتقفل**، لأن الباك بيرفض بـ 422 وقت الحفظ.
  - تنبيه حدود المدينة (`_outsideCity`) بيظهر بس لو رد التغطية مش معروف.
  - الأسعار بتتقري بس **ما بتتعرضش**، لأن مش معروف أنهي واحد يخص اليوزر.
- **البحث (C14):** **Places API (New)** في `lib/core/maps/places_new_api.dart`.
  - `POST https://places.googleapis.com/v1/places:autocomplete`، والرد `suggestions[].placePrediction{placeId,text.text}`. الـ body فيه `includedRegionCodes:['eg']`، و `locationBias` دايرة 50 كم حوالين مركز المدينة لو معروف.
  - `GET /v1/places/{id}` ومعاه `X-Goog-FieldMask: location,formattedAddress,displayName`.
  - المفتاح بيتبعت في `X-Goog-Api-Key`.
  - لو اليوزر غيّر الكلمة، نتايج الكلمة القديمة بتتجاهل.
  - الكود القديم بتاع Places Legacy متساب `LEGACY (C14)`.
- **عنوان النقطة:** Geocoding API (`maps.googleapis.com/maps/api/geocode/json`). التأكيد مسموح بس لو الكاميرا لسه على نفس النقطة اللي اتعرف نصها (`_resolvedLatLng`)، عشان النص والإحداثيات يفضلوا متطابقين.
- **"موقعي":** geolocator. لو الخدمة مقفولة أو الصلاحية مرفوضة، بتظهر snackbar وفيها زرار للإعدادات.

### 7.4 مشاكل عنوان التوصيل في السلة (OOZ / Q2)

- `CartAddressIssue.fromFailure(failure, sentAddressId:)` في `features/cart/domain/entities/cart_address_issue.dart` بيتعرف على الحالة **بمطابقة النص**، لأن الـ `key` ما بيوصلش:

  | الحالة | النصوص اللي بتتطابق |
  |---|---|
  | `outsideDeliveryArea` | "خارج نطاق التوصيل" / "outside the delivery area" / `cart_outside_delivery_area` |
  | `missingCoordinates` | "يحتاج إحداثيات" / `cart_address_coordinates_required` |
  | `notFound` | "العنوان غير موجود" / `address_not_found` |
  | `required` | 422 فيه `cart_address_required` أو "أضف عنوان"، أو 422 من غير `address_id` |

- لو فيه issue، `CartCubit.loadCart` بيعمل emit لسلة loaded فيها `addressRequired: true` و `addressIssue`، ومن غير رسوم توصيل.
- الـ checkout بيعرض الرسالة (`_addressIssueMessage`) وبيقفل الدفع.
- **الـ self pickup ما بيتفحصش.**

### 7.5 الطلبات (`features/order`)

- **الـ endpoints:** `GET /api/v1/orders` و `GET /orders/{id}` و `POST /orders` و `POST /orders/{id}/cancel` و `POST /api/v1/reviews`.
- **حالات الطلب اللي الباك بيبعتها:** confirmed، و rejected، و ready_for_pickup، و assigned، و on_the_way، و delivered.
- **تفاصيل الطلب:** عنوان الفرع جاي من `order.store.address` بس (L5). الشاشة بتعمل reload لما ييجي push لنفس الطلب أو `anyOrder`.

### 7.6 الإشعارات (`core/services/push_notification_service.dart`)

- **الوضع الحالي من الباك (Q5):** **مفيش `data` خالص**، بس `notification.title/body`.
- **لما اليوزر يضغط على إشعار:**
  - `orderIdFromPayload(data)` بيدوّر على `order_id`، وبعده `orderId`، وبعده `id` (لو `type` فيه كلمة order).
  - لو لقى رقم: `push(RouteNames.orderDetailFor(id))`.
  - لو مالقاش: `_openOrdersList()` بيعمل refresh لـ `OrderHistoryCubit`، وبعدين `go(home)`، وبعدين `changeIndex(2)`.
  - بيشتغل حتى من cold start (`_pendingOrderId` / `_pendingOpenOrders`).
- **في الـ foreground:** `orderUpdates` stream بيضيف `orderId ?? PushNotificationService.anyOrder` (`'*'`)، وقايمة الطلبات بتتحدث، وبتظهر snackbar فيها زرار (الطلب، أو "الطلبات").
- **الباك عرض يضيف** `data: {"type":"order_status","order_id":"15","status":"on_the_way"}`. لو اتعمل، الكود هيفتح الطلب لوحده **من غير أي تعديل**.
- **FCM token:** `POST /api/v1/auth/update-fcm`.
- **شاشة الإشعارات (C10):** `GET /api/v1/notifications` بـ pagination، ومتجمّعة اليوم / أمس / بالتاريخ، والجرس في الهوم.

### 7.7 الدفع والكروت والمحفظة

- **الكروت (`user-cards/*`):**
  - **الـ CVV تحقق محلي بس وما بيتبعتش** (D-1).
  - **`is_default` مش مدعوم** (Q7)، والـ field متعلّم LEGACY.
  - الفورم بياخد `MM/YY`، و`SaveCardRequestDto.apiExpiry` بيحوّلها لـ **`MM/YYYY`** وقت الإرسال.
  - الرد: `{id, card_number_masked, last_four, expiry_date}`، والرقم بيتعرض masked.
  - الحذف optimistic، وبيرجع لو فشل.
- **المحفظة:** `WalletCubit` (`GET /api/v1/wallet`). `WalletData` فيه `balance` (String) و `currency` والحركات (pagination).

### 7.8 البروفايل والإعدادات وحذف الحساب

- **البروفايل:** `profile/show`، و `profile/edit`، و `profile/notifications` (تشغيل وإيقاف)، وتغيير الرقم على 4 خطوات OTP (`phone/send-current-otp` ← `verify-current-otp` ← `send-otp` ← `verify-otp`).
- **حذف الحساب (B1 / Q9):**
  - `DELETE /api/v1/profile/delete-account` من غير body.
  - **200:** `data: null`.
  - **422:** "لا يمكنك حذف الحساب وعندك طلب لم يكتمل بعد."، والنص ده بيتعرض زي ما هو.
  - **401:** من غير توكن.
  - **الـ dialog** (`settings_screen.dart` ← `_showDeleteAccountDialog`) بيحذّر إن رصيد المحفظة هيضيع، ولو المحفظة متحمّلة والرصيد أكبر من صفر بيعرض الرقم.
  - **لو نجح:** `LogoutRequested`، وبعدها شاشة الدخول.
  - `ApiEndpoints.user` (`DELETE /user` القديم) متعلّم LEGACY.

### 7.9 زرار TEST GPS (للتجربة بس)

- الكود في `lib/core/testing/test_location.dart`. فيه `TestLocation` و `TestLocationToggle`، ومتركّب في `MaterialApp.router(builder:)` جوه `app.dart`.
- **ON:** أي قراءة لموقع الموبايل بترجع دمياط الجديدة `31.4432597, 31.67881495`، من غير GPS ولا صلاحية. ده بيشمل `map_picker._goToMyLocation` و `LocationServiceImpl.getCurrentLocation`.
- **OFF:** الموقع الحقيقي.
- الحالة بتتحفظ في SharedPreferences تحت المفتاح `test_location_new_damietta`.
- **الزرار بيظهر في debug و profile بس.** في release بيظهر بس لو اتبنى بـ `--dart-define=ENABLE_TEST_TOOLS=true`. نسخة المتجر العادية ما بيظهرش فيها ومالوش أي تأثير.
- **لو هتضيف مكان جديد بيقرا الموقع، حط فيه check على `TestLocation.active`.**

---

## 8. جدول الـ API (اليوزر)

المصدر: `lib/core/constants/api_endpoints.dart`. الـ Base هو `https://api.alababk.net`.

| المجموعة | المسارات |
|---|---|
| Auth | `/api/v1/auth/phone/send-otp`، `verify-otp`، `complete-profile`، `social/login`، `me`، `refresh`، `logout`، `update-fcm` |
| Profile | `/api/v1/profile/show`، `edit`، `notifications`، `phone/*`، `delete-account` |
| Addresses | `/api/v1/user-addresses/all`، `create`، `edit`، `show?id=`، `delete?id=`، `check-coverage?lat=&long=` (public) |
| Cities | `/api/v1/cities` (public) |
| Home | `/api/v1/banners`، `sections`، `tags`، `spotlights`، `spotlights/stores`، `general-settings`، `search-keywords` |
| Stores | `/api/v1/stores`، `stores/major`، `stores/self-pickup`، `stores/show`، `stores/banners`، `stores/products/{all,categories,category-sections,search,show}` |
| Cart | `/api/v1/cart`، `cart/items`، `cart/extras`، `cart/coupon` |
| Orders | `/api/v1/orders`، `orders/{id}`، `orders/{id}/cancel`، `/api/v1/reviews` |
| Cards | `/api/v1/user-cards/{all,create,edit,show,delete}` |
| Others | `/api/v1/favorites`، `favorites/toggle`، `/api/v1/wallet`، `/api/v1/notifications`، `/api/v1/support`، `support/messages`، `/api/v1/user-search-logs/*` |

**مسارات قديمة من غير `/api/v1`** (زي `/user/addresses`، و `/restaurants`، و `/markets`، و `/search`، و `/payments/checkout`، و `/cart/promo`، و `/user/cards`): غالبًا ميتة أو LEGACY، **فاتأكد قبل ما تستخدم أي واحد منها.** من الأمثلة: عروض الماركت كانت جاية من endpoint ميت.

---

## 9. اللغة والثيم

- **الـ l10n:** `lib/l10n/app_en.arb` هو الـ template، ومعاه `app_ar.arb`. بعد أي تعديل شغّل `flutter gen-l10n`، وده بيطلّع `app_localizations*.dart`.
  - الـ placeholders بتتعرّف في الـ en بس: `"@key": {"placeholders": {"x": {"type": "String"}}}`.
  - اللغة بتتحفظ في `LocaleController`، و`AppLocaleScope.of(context).locale`. فيه لغتين بس: ar و en، والـ default هو ar.
  - النصوص العربي في الـ arb أغلبها فصحى، وفيه شوية عامية (زي رسايل العنوان في الـ checkout).
- **الثيم:** `AppTheme.lightArabic` / `lightEnglish` / `darkArabic` / `darkEnglish`، والخط بيختلف حسب اللغة.
  - الألوان: `AppColors.primary`، و `success` (`0xFF0C9D61`)، و `error`، و `onSurface(context)`، و `paragraph(context)`، و `surfaceCard(context)`، و `darkMapStyle`.
  - النصوص: `AppTextStyles.caption`، و `body`، و `heading4`، وغيرهم.
  - `ThemeController` و `AppThemeScope`.
- **RTL:** استخدم `EdgeInsetsDirectional` و `PositionedDirectional` و `AppDirectionalIcons.backChevron(context)`.

---

## 10. الاختبارات

- **الأدوات:** `flutter_test` و `mocktail` و `bloc_test`.
- **مكانها:** `test/core/...` و `test/features/<feature>/...`.
- **أمثلة مهمة:**
  - `test/features/cities/cities_repository_test.dart` و `coverage_repository_test.dart`: مكتوبين على أمثلة الباك نفسها.
  - `test/features/cart/cart_address_issue_test.dart` و `cart_store_location_test.dart` و `cart_self_pickup_test.dart`.
  - `test/features/checkout/checkout_self_pickup_test.dart`: widget test لعنوان الفرع.
  - `test/core/maps/places_new_api_test.dart`.
  - `test/features/user/delete_account_test.dart`: بيستخدم `HttpClientAdapter` بيسجّل الطلب.
  - `test/core/testing/test_location_test.dart`.
- **قاعدة:** أي parsing جديد يتعمله اختبار على **مثال الباك الحقيقي** (Postman)، وعلى حالات null والحقول الناقصة.
- **آخر تشغيل:** 201 ناجح.

---

## 11. الكود القديم (LEGACY)

- **ازاي تلاقيه:** `grep -rn "LEGACY (" lib`. التاج بيقولك المهمة (C14، C15، C17، C18، C22، L5، L9، Q6، Q7، Q8، B1، وغيرهم).
- **ملفات كاملة متعلّمة comment:** `core/utils/formatters.dart`، و `validators.dart`، و `store_address_cache.dart`، و `order_tracking_screen.dart`، وفولدرات `bloc` القديمة في checkout و home و order و restaurant، و `checkout_remote_data_source.dart`، و `profile_remote_data_source.dart`، وغيرهم.
- **الـ routes والـ DI القديمة** متعلّمة comment في `app_router.dart` و `route_names.dart` و `injection_container.dart` و `api_endpoints.dart`.
- **ما ترجّعش أي حاجة من دول** غير لو اتطلب.

---

## 12. الـ analyze

- `flutter analyze` لازم يطلّع **17 warning بالظبط**، وكلهم قدام: `isArabic` غير مستخدم، وحاجات في ملفات `.g.dart`، و `search_screen`. فيه كمان infos كتير قديمة.
- **أي warning جديد غلط ولازم يتصلّح.** للتأكد: `flutter analyze 2>&1 | grep -cE "^ *(error|warning) -"` المفروض يطلّع `17`.

---

## 13. القرارات المحسومة (ما تتسألش تاني)

| القرار | الحكم |
|---|---|
| D-1 | الـ CVV تحقق محلي بس، وشاشة الكروت فاضلة. |
| D-2 | الضيف لما يضغط "أضف للسلة" يروح اللوجين ومعاه `returnTo`. |
| D-3 | عنوان الفرع كان من `stores/show` لحد ما Q6 يتحل. **اتحل، والـ fallback بقى LEGACY.** |
| D-4 | `AboutScreen` و `RateOrderScreen` ما يتلمسوش (C8 متأجل). |
| Q8 | ممنوع أي fallback ثابت للمدينة في تطبيق اليوزر. لو القائمة فاضية، تظهر رسالة. |
| Q1 | `check-coverage` هو الحكم النهائي، وحدود المدينة مجرد تنبيه. |

---

## 14. المفتوح والملاحظات (لحد 2026-12-02)

- **اتنفّذ في الدفعة الأخيرة:** COV، و B1، و L5 (أ)، و cities. الباك رفع `cities` و `check-coverage` live، واتأكد إنهم بيرجعوا 200.
- **محتاج تجربة على جهاز:**
  - الخريطة: المدينة والحدود والتغطية وقفل التأكيد.
  - البحث.
  - حذف الحساب: 422 لو فيه طلب شغال.
  - عنوان الفرع في الاستلام.
  - الإشعارات من غير data.
- **L10:** اليوزر اللي مالوش عنوان بيروح الـ onboarding، والـ `returnTo` ما بيتطبقش في الحالة دي.
- **C21** (rename) اختياري، و **C13** أولوية منخفضة.
- **ملاحظات على Google Cloud:**
  - Maps JavaScript API متفعّل على مفتاح الويب، والتطبيقين مش بيستخدموه. لازم يتعرف مين بيستخدمه.
  - "Admin Dashboard Key" مالوش أي قيود.
- **الـ APK:** متوقّع بمفتاح الـ debug لأن مفيش keystore. للتجربة بس.
- **لو الباك ضاف `data` للإشعارات:** مفيش حاجة تتعمل، الكود جاهز.
