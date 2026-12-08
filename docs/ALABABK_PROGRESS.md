# سجل تنفيذ خطة Alababk

> بيتحدّث أول بأول. كل التعديلات **uncommitted**، ولا يوجد أي أمر git غيّر حاجة.
> آخر تحديث: 2026-12-02

> **أدلة الـ agents (2026-12-02):** `CLAUDE.md` و `docs/AGENT_GUIDE.md` في كل مشروع من الاتنين. الـ agent بيقرا CLAUDE.md لوحده، وهو بيوجّهه للدليل.

## القرارات المعتمدة
- **D-1:** الـ CVV تحقق محلي بس وما بيتبعتش. شاشة الكروت فضلت.
- **D-2:** الضيف لما يضغط "أضف للسلة" يروح على اللوجين بـ returnTo.
- **D-3:** عنوان الفرع من `GET /stores/show?id={cart.store.id}`.
- **D-4:** AboutScreen و RateOrderScreen ما اتلمسوش (C8 اتأجل).

---

## تطبيق المستخدم (food_user_app)

### ✅ اتنفّذ

| المهمة | اللي اتعمل |
|---|---|
| L5 | تفاصيل الطلب: عنوان الفرع من `order.store.address` بس. اتشال `StoreAddressCache`. لو جه push لنفس الطلب، الشاشة بتعيد التحميل. |
| L6 | الـ Geocoding شغال بمفتاح الويب (`.env`). |
| L9 + B5c | شاشة التتبع اتشالت، و"تأكيد الطلب" بيفتح تفاصيل الطلب. |
| L10 + D-2 | `AuthSession` + `ReturnTarget`: حماية المسارات، والرجوع للصفحة بعد اللوجين (`goAfterLogin`)، و`guest_gate_bottom_sheet` بيحفظ المكان. |
| Checkout | عنوان الفرع من `cart.store.address` / `cart.restaurantAddress`، ورسائل اختيار العنوان (arb). |
| P1–P5 / C19 | الكروت: الـ CVV ما بيتبعتش، والرقم معروض masked، والحذف optimistic وبيرجع لو فشل. |
| N1–N3 | `PushNotificationService`: فتح الطلب من الإشعار (حتى من cold start)، و snackbar في الـ foreground، و stream اسمه `orderUpdates`. |
| C10 | شاشة الإشعارات `/notifications` (pagination، وتجميع اليوم/أمس/تاريخ)، وجرس في الهوم. |
| C11 | شاشة متاجر الـ spotlight `/spotlight/:id` من `GET /api/v1/spotlights/stores`. |
| C12 | كل التقييمات (`RestaurantReviewsScreen`) من `GET /api/v1/reviews` مع pagination. |
| C10–C12 مشترك | `PagedListCubit<T>` و `PagedListView<T>` و `AppBackHeader`. |
| C17 | شاشة اختيار العنوان القديمة اتشالت من الـ build (checkout `add_edit_address_screen`، و `AddressMapSelectionScreen`)، ومتسابة كـ comment. |
| C22 | الملفات الميتة اتشالت من الـ build ومتسابة كـ comment: `formatters`، `validators`، فولدرات `bloc` في checkout/home/order/restaurant، و `checkout_remote_data_source`، و `profile_remote_data_source`. |
| الخرائط | مفاتيح Android/iOS/Web اتحطت في ملفات gitignored (`local.properties`، `ios/Flutter/Env.xcconfig`، `.env`). |
| C14 | البحث في شاشة الخريطة اتنقل من Places القديمة لـ **Places API (New)**:<br>• `POST places:autocomplete` و `GET places/{id}`، والمفتاح بيتبعت في header `X-Goog-Api-Key`.<br>• في التفاصيل بيتبعت `X-Goog-FieldMask: location,formattedAddress,displayName`.<br>• البحث جوه مصر بس (`includedRegionCodes: eg`)، ومنحاز لدمياط الجديدة (`locationBias` دايرة 50 كم حوالين `31.43, 31.68`).<br>• نتايج بحث قديم بتتجاهل لو اليوزر غيّر الكلمة.<br>الكود اتحط في `lib/core/maps/places_new_api.dart` ومعاه 8 اختبارات، والكود القديم متساب كـ comment عليه علامة `LEGACY (C14)`. أشكال الردود اتأكدت live من جوجل. |

| C15 | الكود الميت والـ endpoints القديمة اتشالوا من الـ build، لكن **ما اتحذفش منهم حاجة**: كله متساب كـ comment (التفاصيل تحت). |

**آخر تشغيل كامل (بعد C15):** 164 اختبار نجحوا، و `flutter analyze` من غير errors، ومن غير warnings جديدة (الـ 17 القديمين بس).

### ✅ C15: الكود الميت متعلّم كـ comment ومحتفظ بيه

**القاعدة الجديدة (بطلبك):** ما فيش حذف لأي حاجة مش مستخدمة. أي حاجة مش مستخدمة بترجع من HEAD وتتعمل comment في نفس مكانها، وكل سطر عليه علامة `LEGACY (C15)`. عشان تلاقيهم كلهم: `grep -rn "LEGACY (C15)" lib`.

**ملفات كاملة متعلّمة comment (موجودة في مكانها الأصلي، كل سطر فيها عليه `// `، ومن غير أي مستخدم أو طريق يوصل لها):**
- مطاعم:
  - `restaurant_list_screen`
  - `restaurant_list_cubit/state`
  - `get_nearby_restaurants_usecase`
  - `get_restaurants_by_category_usecase`
  - `get_restaurant_detail_usecase`
- منيو:
  - `menu_item_detail_screen`
  - `menu_cubit/state`
  - `modifier_selection_sheet`
- Store:
  - `store_details_screen`
  - `store_detail_cubit/state` (الشاشة ما كانتش بتتبني في أي مكان)
- ماركت:
  - `markets_list_screen`
  - `markets_list_cubit/state`
  - `market_catalog_cubit/state`
  - use cases: `get_markets`، `get_market_offers`، `get_market_products`، `get_market_sub_categories`
- دعم: كل سلسلة `/support/tickets`:
  - datasource و repository
  - use cases
  - `chat_cubit` و `support_ticket_cubit`
  - `ticket` / `support_message` models
  - الشات الشغال (`SupportCubit` + `support_conversation`) **ما اتلمسش**.
- دفع: `checkout_usecase` (`/payments/checkout`). الطلب الفعلي بيستخدم `POST /orders`.

**Methods اتشالت من الكلاس، وكودها الأصلي من HEAD متساب كـ comment في آخر نفس الملف:**
- `RestaurantRemoteDataSource` / Repository: `getRestaurants`، `getRestaurantDetail`، `getBranches`، `getOffers`
- `MenuRemoteDataSource` / Repository: `getRestaurantMenu`، `getBranchMenu`، `getItemModifiers`
- `PaymentRemoteDataSource` / Repository: `checkout`
- `CartRemoteDataSource` / Repository: `applyPromo` (`/cart/promo`)
  - `ApplyPromoUseCase` لسه موجود، لأنه بيستخدم `applyCoupon`.
- `MarketRemoteDataSource` / Repository: `getMarkets`، `getMarketSubCategories`، `getMarketProducts`، `getMarketOffers`
- `RestaurantDetailCubit.getRestaurantDetail` (القديمة)

**تعديلات تانية (كلها متسابة كـ comment في مكانها):**
- `MarketDetailsCubit` / `MarketDetailsState`: جلب العروض الميت اتشال (كان دايمًا `[]`)، وكمان حقل `offers`. الكود القديم موجود كـ comment في آخر `market_details_cubit.dart`.
- `restaurant_detail_screen`: `BlocProvider<MenuCubit>` اللي مش مستخدم متعلّم comment.
- Routes متعلّمة comment: `/markets` و `/menu-item/:id`، وأسماؤهم في `RouteNames`، والـ imports بتاعتهم.
  - `/restaurants` **فضل شغال**، لأنه بيفتح `ServiceListingScreen`.
- DI: تسجيلات كل اللي فوق والـ imports بتاعتها متعلّمة comment في `injection_container.dart`.
- الـ imports اللي بقت مش مستخدمة في ملفات data/domain (restaurant/menu/payment/cart/market) متعلّمة comment بعلامة `// LEGACY (C15): import ...`.
- `checkout_self_pickup_test`: الاختبار بقى يستخدم `RestaurantDetailCubit.lastLoadedRestaurant` بدل `StoreDetailCubit` (القاعدة نفسها: ما ناخدش عنوان متجر تاني).

### ✅ الملفات اللي اتحذفت قبل القاعدة رجعت كـ comment (2026-12-02، بموافقتك)

`git status` ما بقاش فيه ولا ملف محذوف (D). كل حاجة رجعت من HEAD وبقت comment في مكانها، والعلامة بتقول جاية من أنهي مهمة:

| العلامة | اللي رجع |
|---|---|
| `LEGACY (C22)` (16 ملف) | `formatters`، `validators`، `checkout_remote_data_source`، `profile_remote_data_source`، وفولدرات `bloc` في checkout/home/order/restaurant |
| `LEGACY (C17)` (5 ملفات + كود جوه ملفات) | `checkout/.../add_edit_address_screen`، `address_model`، `checkout/domain/entities/address`، `saved_addresses_remote_data_source`، `saved_address_dto`. وكمان كلاسات `AddressMapSelectionScreen` و `_SearchLocationField` في آخر `profile/.../add_edit_address_screen.dart`، و route `addEditAddress` واسمه والـ import بتاعه |
| `LEGACY (L9/B5c)` (9 ملفات + كود جوه ملفات) | شاشة التتبع والـ cubit والـ state والـ use case والـ entity والـ DTO. وكمان `trackOrder` في datasource/repository/domain، و route `orderTracking` واسمه و `orderTrackingFor`، و `ApiEndpoints.orderTracking`، وتسجيلات الـ DI والـ imports بتاعتها |
| `LEGACY (L5)` | `core/utils/store_address_cache.dart` |
| `LEGACY (C10)` | ثوابت الإشعارات القديمة (`/notifications`، `read`، `read-all`، `token`) في `ApiEndpoints` |

**ما رجعش كـ comment (مقصود):** دي مش كود مستقل مش مستخدم، دي سطور اتغيّرت جوه كود شغال وقت التنفيذ. نسختها الأصلية لسه موجودة في HEAD لأن مفيش commit:
- استدعاءات `StoreAddressCache.get/set` اتبدلت بالعنوان الجاي من الـ API (L5) في: checkout، و order_detail، و cart_screen، و restaurant datasource/cubit.
- `debugPrint` اللي كان بيطبع الـ response كله في `restaurant_rate_screen`، وسطر في `map_picker_screen`.

بعد ما رجّعت كل ده: `flutter analyze` (الـ 17 warning القديمين بس) و 164 اختبار نجحوا.

**ما اتلمسش في C15 (مقصود):**
- `ApiEndpoints` (الثوابت القديمة لسه موجودة)
- `DELETE /user` (B1)
- `about` / `rateOrder` (D-4)
- الـ DTOs / entities القديمة: `branch`، `offer`، `page_response_restaurant`، `item_modifier`، `menu_category_dto`، `market_offer`، `market_sub_category`، `product`، `page_response_market`، `checkout_request/response_dto`، `checkout_result`، `promo_preview_response_dto`

---

## تطبيق المندوب (delivery_app_project)

| المهمة | اللي اتعمل |
|---|---|
| D1–D3 | اتنفّذوا. |
| D4 | `MapConstants.defaultCityCenter` بدل الإحداثيات الثابتة (القاهرة / `30.095,31.63`). |
| cities (2026-12-02) | الباك قال: المندوب يستخدم `GET /api/v1/cities` العام. **`ActiveCityCenter`** (`lib/core/services/active_city_center.dart`): في `main` بيرجّع آخر مركز متحفظ، وبعدين بيحمّل `ApiConstants.publicCitiesUrl` من غير توكن ويحفظ `center_lat/center_lng` بتوع أول مدينة. `home_page` و `DriverMapView.fallbackLocation` بقوا ياخدوا `ActiveCityCenter.current` (القديم متعلّم `LEGACY (cities)`). `MapConstants.defaultCityCenter` فاضل بس كآخر احتياط لحد ما الـ endpoint يرد أول مرة (لسه 404 على السيرفر). ده fallback للكاميرا بس، ومش بيتبعت للباك. 3 اختبارات. |
| TEST GPS (2026-12-02، بطلبك) | نفس زرار تطبيق المستخدم (`lib/core/testing/test_location.dart`، والمفتاح `driver_test_location_new_damietta`، والمركز `31.4432597, 31.6783145`). بيأثر على `LocationServiceImpl` (`getCurrentPosition` و `getLastKnownPosition` و `getPositionStream`) و `LocationHelper`. الـ stream بيتبع الزرار **live** (`TestLocation.switchable`) وبيبعت النقطة كل 5 ثواني، وده بيحرّك **ماركر المندوب على الخريطة بس**. الموقع اللي بيتبعت للباك فعلًا (بدء الشيفت `toggleAvailability` → `/attendance/availability`، و `initHome` → `/auth/location`) جاي من `getCurrentPosition`، فهيبقى دمياط الجديدة وهو ON. الصلاحيات نفسها لسه حقيقية. مخفي في نسخة المتجر. اختبارين. |
| المفاتيح | `android/local.properties` و `ios/Flutter/Env.xcconfig`. |

**آخر تشغيل (2026-12-02):** 238 اختبار نجحوا، و analyze نضيف.

**مش متعمل (مش مطلوب):** الـ Postman الجديد فيه `DELETE /api/delivery/v1/profile/delete-account` للمندوب (422 أوردر شغال / رصيد بالسالب، و403 محظور).

---

## ⛔ ناقص / مستني


- ~~**Places API (New):** كان بيرجع 403.~~ ✅ اتحل (2026-12-02):
  - اتضاف للـ API restrictions بتاعة "Maps Web Services Dev Key"، ومعاه Maps JavaScript API عشان ما يتكسرش استخدام تاني موجود على المفتاح.
  - اتجرّب live ورجع 200، وبعدها C14 اتنفّذ.
  - ملاحظة: Maps JavaScript API مش بيستخدمه التطبيقين، فاسألوا مين بيستخدمه. وكمان "Admin Dashboard Key" مالوش أي قيود.
- **ردود الباك (وصلت 2026-12-02) واللي اتعمل بيها:**

| السؤال | رد الباك | اللي اتعمل |
|---|---|---|
| Q1 `check-coverage` | `GET /api/v1/user-addresses/check-coverage?lat=&long=` public، دايمًا 200، و `data: {covered, city_id, city_name, region_id, region_name, motorcycle_delivery_price, regular_bike_delivery_price}`. الحكم على `covered` بس (Postman 2) | ✅ **COV (2026-12-02):**<br>• `CoverageRepository` و `CoverageResult` في `features/cities`، و `ApiEndpoints.userAddressesCheckCoverage` في `publicAuthPaths`.<br>• `map_picker`: بيتنادى في `onCameraIdle` وبعد اختيار نتيجة بحث، بـ debounce 300ms، والردود القديمة بتتجاهل.<br>• بيعرض "التوصيل متاح — {المنطقة}" أو "لا يتوفر التوصيل..."، والتأكيد **مقفول** لو `covered: false` ولحد ما الرد يوصل. لو الفحص فشل (نت) مش بيقفل، والباك بيرفض بـ 422 وقت الحفظ.<br>• تنبيه حدود المدينة بقى يظهر بس لو رد `check-coverage` مش معروف.<br>• `MapPickerResult` بقى فيه `covered` و `regionName`.<br>• السيرفر live (اتجرّب): برة النطاق ما بيرجعش مفاتيح الأسعار خالص، واتعمل حسابها.<br>• أسعار التوصيل بتتقري بس **ما بتتعرضش**، لأن مش معروف أنهي سعر (موتوسيكل ولا عجلة) يخص اليوزر.<br>• 7 اختبارات. |
| Q2 برة النطاق | 422، `msg` = "العنوان خارج نطاق التوصيل" / "Address is outside the delivery area"، و `data: []`. ونفس المسار بيرجّع كمان: `cart_address_required` (422)، و `cart_address_coordinates_required` (422)، و `address_not_found` (404). الـ self pickup ما بيتفحصش | ✅ **OOZ:**<br>• `CartAddressIssue` (في `cart/domain/entities/cart_address_issue.dart`) بيتعرف على الحالة من النص بالظبط، لأن الـ `key` ما بيوصلش التطبيق، بيوصل `msg` بس.<br>• `Cart.addressIssue` جديد، والـ checkout بيعرض السبب ويقفل الدفع، وزرار "تغيير" العنوان موجود.<br>• لو `POST /orders` رفض العنوان، السلة بتتسعّر تاني والشاشة بتتقفل.<br>• الدالة القديمة `_isAddressRequired` متسابة كـ comment.<br>• 6 اختبارات. |
| Q3 العناوين القديمة | الداتابيز اتمسحت، فمفيش داتا قديمة | ✅ **L13 اتقفل** من غير شغل. |
| Q4 `is_default` في form-data | الاتنين شغالين (`FILTER_VALIDATE_BOOLEAN`) | ✅ **A4 اتأكد:** بنبعت `1`/`0`، فمفيش تغيير. |
| Q5 payload الإشعار | **مفيش data خالص**، `notification.title/body` بس. الحالات: confirmed، rejected، ready_for_pickup، assigned، on_the_way، delivered | ✅ **N1 اتظبط على الواقع:**<br>• الضغط على إشعار من غير رقم طلب بيفتح **تاب الطلبات** (حتى لو التطبيق كان مقفول)، وقبل كده كان مش بيعمل حاجة.<br>• في الـ foreground: أي شاشة طلب مفتوحة بتعمل reload (`anyOrder`)، وقايمة الطلبات بتتحدث، والـ snackbar فيه زرار "الطلبات".<br>• لو الباك ضاف `order_id` بعدين، الكود بيفتح الطلب نفسه من غير أي تعديل. |
| Q6 عنوان المتجر في السلة | `data.store.address` (نص، أو "" لو فاضي) و `lat`/`lng` (أرقام أو null) | ✅ **L5 (أ) (2026-12-02):** `CartStoreBriefDto`/`CartStore` بقى فيهم `lat` و `lng` (والـ `.g.dart` اتعدّل بإيدي بنفس شكل الـ generator). الـ fallback بتاع `stores/show` في `checkout_screen` (`_fetchStoreAddressIfNeeded` و `_cartStoreId` والـ fields والـ import) **متعلّم `LEGACY (L5 / Q6)`** زي قرار D-3. 3 اختبارات. |
| Q7 الكروت | الـ CVV مش بيتسجل. `is_default` **مش مدعوم**. `expiry_date` لازم `MM/YYYY` بس. الرد: `{id, card_number_masked, last_four, expiry_date}` من غير الرقم الكامل | ✅ **P6:** `is_default` متشال كـ comment.<br>✅ **P7:** الفورم لسه `MM/YY` زي ما مكتوب على الكارت، والتحويل لـ `MM/YYYY` بيحصل وقت الإرسال (`SaveCardRequestDto.apiExpiry`)، ومعاه اختبارين.<br>✅ شكل الرد مطابق للـ DTO. |
| Q8 مركز المدينة | endpoint جديد: `GET /api/v1/cities` (public) بيرجّع `[{id, name, center_lat, center_lng, boundary: GeoJSON Polygon [lng,lat]}]` للمدن اللي `is_app_active` بس | ✅ **C18 اتنفّذ (2026-12-02):**<br>• `CitiesRepository` (cache للجلسة) و `ActiveCity` (`bounds`، و `contains` = point-in-polygon)، و `ApiEndpoints.cities` اتضاف لـ `publicAuthPaths`.<br>• شاشة الخريطة: من غير عنوان محفوظ، الخريطة مستنية المدينة، وبعدين بتفتح على `center` وبتعمل fit على حدود المدينة، والموقع الحقيقي بيغلب لو متاح.<br>• حدود المدينة مرسومة على الخريطة، ولو البن برة الحدود بيظهر تنبيه **من غير ما يمنع**، لأن الحكم النهائي لـ `check-coverage`.<br>• لو `cities` رجعت فاضية: "مفيش نطاق خدمة متاح" والتأكيد مقفول، ومفيش أي fallback ثابت. لو فشل الطلب: رسالة وزرار "حاول تاني".<br>• Places (New) بقى منحاز لمركز المدينة الجاية من الـ API، ومن غيرها مفيش bias.<br>• `AppConstants.defaultCityLat/Lng/Center` متعلّمين comment (`LEGACY (C18 / Q8)`). معاينة الخريطة في تفاصيل العنوان مابقتش تقع على الثابت.<br>• 7 اختبارات على مثال الباك نفسه. |
| Q9 حذف الحساب | `DELETE /api/v1/profile/delete-account` من غير body. 200 `data: null`، و422 لو فيه أوردر لسه ماخلصش، و401 من غير توكن. ينبّه إن رصيد المحفظة هيضيع | ✅ **B1 (2026-12-02):**<br>• `ApiEndpoints.profileDeleteAccount`، و `ApiEndpoints.user` (`DELETE /user`) متعلّم `LEGACY (B1 / Q9)`.<br>• dialog التأكيد فيه تحذير المحفظة بالأحمر، وبيعرض الرصيد لو المحفظة متحمّلة وأكبر من صفر.<br>• النص القديم لـ `deleteAccountConfirmationMessage` كان "Delete account flow will be connected later." / "سيتم ربط تدفق حذف الحساب لاحقاً."، واتغيّر.<br>• بعد النجاح: `LogoutRequested` (بيمسح الجلسة حتى لو الـ logout API فشل)، فاليوزر بيرجع لشاشة الدخول. الـ 422 بيظهر بنص الباك.<br>• اختبارين. |
| الإشعارات (data) | الباك عرض يضيف `data: {"type":"order_status","order_id":"15","status":"on_the_way"}` | ✅ **من غير تعديل:** الوضع الحالي (title/body بس) بيفتح تاب الطلبات، ولو ضافوا الـ data، `orderIdFromPayload` بيقرا `order_id` كنص وبيفتح الطلب نفسه. |

- **زرار "TEST GPS" للتجربة بس (2026-12-02، بطلبك):**
  - pill ثابت فوق كل الشاشات (`MaterialApp.builder`). لما يبقى ON، أي قراءة لموقع الموبايل بترجع مركز دمياط الجديدة `31.4432597, 31.67881495` من غير GPS ولا صلاحية. ده بيشمل `map_picker` (زرار موقعي، وفتح الخريطة) و `LocationServiceImpl`.
  - الحالة بتتحفظ في SharedPreferences.
  - بيظهر في debug/profile بس، وفي release **بس** لو اتبنى بـ `--dart-define=ENABLE_TEST_TOOLS=true`. نسخة المتجر العادية ما بيظهرش فيها ومالوش أي تأثير.
  - الكود في `lib/core/testing/test_location.dart`، ومعاه اختبار.
- **تجربة على الموبايل (2026-12-02):** `GET /api/v1/cities` بيرجّع **404 route not found** على `api.alababk.net`، يعني الباك لسه ما رفعهوش. اتبعت للباك ومستنيين الرفع.
  - إصلاح في `map_picker` (`_moveCameraTo`): لو `cities` فشلت (404 أو مفيش نت)، الخريطة تفتح على موقع المستخدم أو TEST GPS بدل الشاشة الفاضية. لو القائمة رجعت فاضية (مفيش منطقة خدمة) القفل زي ما هو.
- **APKs على الديسك توب (2026-12-02، بعد `flutter clean` و `pub get` للاتنين):** `C:\Users\hp\OneDrive\Desktop\user.apk` (106.6MB) و `delivery.apk` (79.5MB). الاتنين release متوقّعين بمفتاح الـ debug، ومتبنيين بـ `--dart-define=ENABLE_TEST_TOOLS=true` (زرار TEST GPS ظاهر).
- **APK للتجربة (2026-12-02):**
  - `build/app/outputs/flutter-apk/app-release.apk` (106.6MB).
  - release متوقّع بمفتاح الـ debug، لأن مفيش keystore. ينفع للتجربة بس، مش للـ Play Store.
  - `.env` ومفتاح الخرائط بتاع Android موجودين جوه الـ APK.
- **لسه مستني من الباك:**
  - ~~Q1، Q6، Q9، cities للمندوب، والـ Postman الجديد~~ ✅ وصلوا واتنفّذوا (2026-12-02، `Allpostman.postman_collection_2.json`).
  - **رفع `GET /api/v1/cities` على السيرفر:** ✅ اترفع (2026-12-02): بيرجّع 200. و `check-coverage` شغال live كمان.
- **اختبار على جهاز:** الخرائط (تحميل المدينة، وحدودها، وتنبيه "برة النطاق")، والبحث بـ Places (New)، و N1/N3 (الإشعارات من غير data)، ورسالة "خارج النطاق" في الـ checkout، و D1.
- **`docs/backend`** مش موجود في المشروعين.
- **ملاحظات:**
  - ~~التعرف على `cart_address_required` تخمين~~ ✅ دلوقتي بيعتمد على النصوص اللي الباك أكّدها، وفاضل الاحتياط القديم: "422 من غير address_id يعني مطلوب عنوان".
  - L10: اليوزر اللي ما عندوش عنوان بيروح onboarding، والـ returnTo ما بيتطبقش.
  - ~~Postman لسه بيرجّع `card_number` كامل~~ ✅ الباك ظبطه.
  - عروض الماركت كانت جاية من endpoint ميت.
- **C21** (rename) اختياري، و **C13** أولوية منخفضة.
