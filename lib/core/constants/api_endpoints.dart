class ApiEndpoints {
  ApiEndpoints._();

  /// Base URL is overridable at build/run time via:
  ///   flutter run --dart-define=API_BASE_URL=https://...
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.alababk.net',
  );

  /// Base URL for v2 API if needed.
  static const String baseUrlV2 = String.fromEnvironment(
    'API_BASE_URL_V2',
    defaultValue: 'https://api.alababk.net',
  );

  // ── Auth (v1) ─────────────────────────────────────────────────────────────

  // ── Phone OTP Flow ────────────────────────────────────────────────────────
  /// `POST /api/v1/auth/phone/send-otp` body: `{ phone }`
  static const String sendOtp = '/api/v1/auth/phone/send-otp';

  /// `POST /api/v1/auth/phone/verify-otp` body: `{ phone, otp, device_id, platform }`
  /// Returns `status: "authenticated"` or `status: "complete_profile"`.
  static const String verifyOtp = '/api/v1/auth/phone/verify-otp';

  /// `POST /api/v1/auth/complete-profile` body: `{ registration_token, first_name, last_name, email }`
  static const String completeProfile = '/api/v1/auth/complete-profile';

  /// `POST /api/v1/auth/logout` body: `{ device_id }`
  static const String logout = '/api/v1/auth/logout';

  /// `PATCH /api/v1/auth/update-fcm` body: `{ device_id, fcm_token, platform }`
  static const String updateFcm = '/api/v1/auth/update-fcm';

  /// `POST /api/v1/auth/social/login` social login handshake
  static const String socialLogin = '/api/v1/auth/social/login';

  static const String me = '/api/v1/auth/me';
  static const String refreshToken = '/api/v1/auth/refresh';

  // Legacy aliases (kept for compatibility with old code)
  static const String login = '/api/v1/auth/login';
  static const String register = '/api/v1/auth/register';
  static const String registerV2 = '/api/v1/auth/register';
  static const String setPassword = '/api/v1/auth/set-password';
  static String v2(String path) => '$baseUrl$path';

  // ── User addresses ────────────────────────────────────────────────────────
  static const String userAddressesAll = '/api/v1/user-addresses/all';
  static const String userAddressesCreate = '/api/v1/user-addresses/create';
  static const String userAddressesEdit = '/api/v1/user-addresses/edit';
  static String userAddressShow(String id) =>
      '/api/v1/user-addresses/show?id=$id';
  static String userAddressDelete(String id) =>
      '/api/v1/user-addresses/delete?id=$id';

  // Legacy aliases
  static const String userAddresses = '/user/addresses';
  static String userAddress(String id) => '$userAddresses/$id';
  static String userAddressDefault(String id) => '$userAddresses/$id/default';

  // ── User Profile & Settings ───────────────────────────────────────────────
  /// `GET /api/v1/profile/show`
  static const String profileShow = '/api/v1/profile/show';

  /// `PUT /api/v1/profile/edit`
  static const String profileEdit = '/api/v1/profile/edit';

  /// `PUT /api/v1/profile/notifications`
  static const String profileNotifications = '/api/v1/profile/notifications';

  /// Change Phone Flow
  static const String phoneSendCurrentOtp =
      '/api/v1/profile/phone/send-current-otp';
  static const String phoneVerifyCurrentOtp =
      '/api/v1/profile/phone/verify-current-otp';
  static const String phoneSendOtp = '/api/v1/profile/phone/send-otp';
  static const String phoneVerifyOtp = '/api/v1/profile/phone/verify-otp';

  /// `DELETE /api/v1/profile/delete-account` — no body (B1 / Q9).
  /// 200 `data: null`; 422 while an order is unfinished; 401 without token.
  static const String profileDeleteAccount =
      '/api/v1/profile/delete-account';

  // Legacy user profile endpoints
  static const String userProfile = '/user/profile';
  static const String userSettings = '/user/settings';
  // LEGACY (B1 / Q9): `DELETE /user` never existed on the backend — account
  // deletion now uses [profileDeleteAccount]. Kept for reference.
  // static const String user = '/user';

  // ── Cart ──────────────────────────────────────────────────────────────────
  static const String cart = '/api/v1/cart';
  static const String cartItems = '/api/v1/cart/items';
  static const String cartExtras = '/api/v1/cart/extras';
  static const String cartCoupon = '/api/v1/cart/coupon';
  static const String applyPromo = '/cart/promo';

  // ── Payment & Checkout ────────────────────────────────────────────────────
  static const String userCardsAll = '/api/v1/user-cards/all';
  static const String userCardsCreate = '/api/v1/user-cards/create';
  static const String userCardsEdit = '/api/v1/user-cards/edit';
  static String userCardShow(String id) => '/api/v1/user-cards/show?id=$id';
  static String userCardDelete(String id) => '/api/v1/user-cards/delete?id=$id';

  // Legacy
  static const String userCards = '/user/cards';
  static String userCard(String id) => '$userCards/$id';
  static const String checkout = '/payments/checkout';

  // ── Orders ────────────────────────────────────────────────────────────────
  static const String orders = '/api/v1/orders';
  static String orderDetail(String id) => '$orders/$id';
  static String cancelOrder(String id) => '$orders/$id/cancel';
  // LEGACY (L9/B5c): tracking screen removed — kept for reference.
  // static String orderTracking(String id) => '$orders/$id/tracking';

  // ── Reviews ───────────────────────────────────────────────────────────────
  /// `POST /api/v1/reviews` — submit store & delivery reviews
  static const String reviews = '/api/v1/reviews';

  // ── Notifications ──────────────────────────────────────────────────────────
  /// `GET /api/v1/notifications` — inbox of the last 30 days (personal +
  /// admin broadcasts). No unread count or mark-as-read by design (C10).
  static const String notifications = '/api/v1/notifications';
  // LEGACY (C10): old endpoints, not in the API docs — kept for reference.
  // static const String notifications = '/notifications';
  // static String notificationRead(String id) => '$notifications/$id/read';
  // static const String notificationsReadAll = '/notifications/read-all';
  // static const String notificationsToken = '/notifications/token';

  // ── General Settings ──────────────────────────────────────────────────────
  /// `GET /api/v1/general-settings` — public, no auth.
  static const String generalSettings = '/api/v1/general-settings';

  // ── Cities ────────────────────────────────────────────────────────────────
  /// `GET /api/v1/cities` — public. Active app cities (`is_app_active`) with
  /// `center_lat/center_lng` and a GeoJSON `boundary` (Q8 / C18).
  static const String cities = '/api/v1/cities';

  /// `GET /api/v1/user-addresses/check-coverage?lat=&long=` — public (COV /
  /// Q1). Always 200; `data.covered` is the only decision field.
  static const String userAddressesCheckCoverage =
      '/api/v1/user-addresses/check-coverage';

  // ── Banners ────────────────────────────────────────────────────────────────
  /// `GET /api/v1/banners` — public, no auth.
  static const String banners = '/api/v1/banners';

  // ── Sections ──────────────────────────────────────────────────────────────
  /// `GET /api/v1/sections` — returns active home sections.
  static const String sections = '/api/v1/sections';

  // ── Tags ──────────────────────────────────────────────────────────────────
  /// `GET /api/v1/tags?section_id={id}` — tags scoped to a section.
  static const String tags = '/api/v1/tags';

  // ── Stores ────────────────────────────────────────────────────────────────
  /// `GET /api/v1/stores?section_id={id}&search=&tag_ids[]=&page=&per_page=`
  static const String stores = '/api/v1/stores';

  /// `GET /api/v1/stores/self-pickup?section_id=&search=&tag_ids[]=&has_offers=&fast_prep=&top_rated=&page=&per_page=`
  static const String selfPickupStores = '/api/v1/stores/self-pickup';

  /// `GET /api/v1/stores/major?section_id={id}&page=&per_page=`
  static const String majorStores = '/api/v1/stores/major';

  /// `GET /api/v1/stores/show?id={storeId}` — full store details.
  static const String storeShow = '/api/v1/stores/show';

  /// `GET /api/v1/stores/banners?store_id={store_id}`
  static const String storeBanners = '/api/v1/stores/banners';

  /// `GET /api/v1/stores/products/all?store_id={storeId}` — menu sections.
  static const String storeProducts = '/api/v1/stores/products/all';

  /// `GET /api/v1/stores/products/categories?store_id={store_id}`
  static const String storeProductCategories =
      '/api/v1/stores/products/categories';

  /// `GET /api/v1/stores/products/category-sections?store_id={store_id}&menu_category_id={menu_category_id}`
  static const String storeProductCategorySections =
      '/api/v1/stores/products/category-sections';

  /// `GET /api/v1/stores/products/search?store_id={id}&search={query}&page=1&per_page=10`
  static const String storeProductSearch = '/api/v1/stores/products/search';

  /// `GET /api/v1/stores/products/show?id={productId}` — single product details.
  static const String storeProductShow = '/api/v1/stores/products/show';

  // ── Spotlights ────────────────────────────────────────────────────────────
  /// `GET /api/v1/spotlights`
  static const String spotlights = '/api/v1/spotlights';

  /// `GET /api/v1/spotlights/stores?id=&per_page=&page=` — "show more"
  /// list of one spotlight (C11).
  static const String spotlightStores = '/api/v1/spotlights/stores';

  // ── Search Logs ───────────────────────────────────────────────────────────
  static const String userSearchLogsAll = '/api/v1/user-search-logs/all';
  static const String userSearchLogsCreate = '/api/v1/user-search-logs/create';
  static const String userSearchLogsDelete = '/api/v1/user-search-logs/delete';
  static const String userSearchLogsClear = '/api/v1/user-search-logs/clear';

  // ── Legacy search endpoint (kept for backward compat) ─────────────────────
  static const String search = '/search';
  static const String searchHistory = '/search/history';
  static const String searchKeywords = '/api/v1/search-keywords';

  // ── Restaurants ───────────────────────────────────────────────────────────
  static const String restaurants = '/restaurants';
  static String restaurantDetails(String id) => '$restaurants/$id';
  static String restaurantBranches(String id) => '$restaurants/$id/branches';
  static String restaurantOffers(String id) => '$restaurants/$id/offers';
  static String restaurantMenu(String id) => '$restaurants/$id/menu';
  static String branchMenu(String branchId) => '/menus/branch/$branchId';
  static String itemModifiers(String itemId) =>
      '/menus/items/$itemId/modifiers';

  // ── Favorites ───────────────────────────────────────────────────────────────
  static const String favoritesList = '/api/v1/favorites';
  static const String favoritesToggle = '/api/v1/favorites/toggle';

  // Legacy favorites (deprecated)
  // static const String favorites = '/restaurants/favorites';
  // static String toggleFavorite(String id) => '$restaurants/$id/favorite';

  // ── Markets ───────────────────────────────────────────────────────────────
  static const String markets = '/markets';
  static String marketDetails(String id) => '$markets/$id';
  static String marketCategories(String id) => '$markets/$id/categories';
  static String marketSubCategories(String id, String categoryId) =>
      '$markets/$id/categories/$categoryId/subcategories';
  static String marketProducts(
    String id,
    String categoryId,
    String subCategoryId,
  ) =>
      '$markets/$id/categories/$categoryId/subcategories/$subCategoryId/products';
  static String marketOffers(String id) => '$markets/$id/offers';
  static const String favoriteMarkets = '/markets/favorites';
  static String toggleFavoriteMarket(String id) => '$markets/$id/favorite';

  /// Public auth endpoints that must NOT receive an Authorization header.
  /// `/auth/set-password` is intentionally NOT listed here.
  // Note: [registerV2] shares the same path string as [register]
  // (`/auth/register`), so it is already covered here and not repeated.
  static const Set<String> publicAuthPaths = {
    login,
    register,
    sendOtp,
    verifyOtp,
    completeProfile,
    socialLogin,
    refreshToken,
    // Public browsing endpoints (accessible without auth)
    sections,
    tags,
    banners,
    spotlights,
    spotlightStores,
    stores,
    majorStores,
    storeProducts,
    storeProductCategories,
    storeProductCategorySections,
    storeShow,
    generalSettings,
    searchKeywords,
    cities,
    userAddressesCheckCoverage,
  };

  // ── Wallet ─────────────────────────────────────────────────────────────────
  /// `GET /api/v1/wallet?per_page={perPage}&page={page}`
  static const String wallet = '/api/v1/wallet';

  // ── Support Chat ───────────────────────────────────────────────────────────
  /// `GET /api/v1/support` — returns active conversation + messages (or null).
  static const String supportLoad = '/api/v1/support';

  /// `POST /api/v1/support/messages` — send a message (multipart/form-data).
  static const String supportSendMessage = '/api/v1/support/messages';

  /// `GET /api/v1/support/messages?after_id={id}` — poll for new messages.
  static String supportMessagesAfter(int afterId) =>
      '/api/v1/support/messages?after_id=$afterId';
}
