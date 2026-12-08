class RouteNames {
  RouteNames._();
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const authEntry = '/auth';
  static const phoneAuth = '/auth/phone';
  static const mockOtp = '/auth/otp';
  static const completeProfile = '/auth/complete-profile';
  static const termsAndConditions = '/terms-and-conditions';
  static const home = '/home';
  static const search = '/search';
  static const searchResults = '/search-results';
  static const serviceListing = '/service-listing/:type';
  static const restaurantList = '/restaurants';
  // LEGACY (C15): routes are commented out in app_router.dart.
  // static const menuItemDetail = '/menu-item/:id';
  // static const marketsList = '/markets';
  // LEGACY (C17): old checkout address editor — route commented in app_router.
  // static const addEditAddress = '/checkout/address/edit';
  // LEGACY (L9/B5c): tracking screen removed — route commented in app_router.
  // static const orderTracking = '/order/:id/tracking';
  // static String orderTrackingFor(String id) => '/order/$id/tracking';
  static const restaurantDetail = '/restaurant/:id';
  static const restaurantSearch = '/restaurant/:id/search';
  static const unifiedResults = '/unified-results';
  static const cart = '/cart';
  static const productDetails = '/cart/product-details';
  static const checkout = '/checkout';
  static const addressSelection = '/checkout/address';
  static const mapPicker = '/checkout/map';
  static const paymentMethod = '/checkout/payment';
  static const orderConfirmation = '/checkout/confirmation/:id';
  static const orderDetail = '/order/:id';
  static const orderHistory = '/orders';
  static const rateOrder = '/order/:id/rate';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
  static const changePhone = '/profile/change-phone';
  static const verifyPhoneOtp = '/profile/change-phone/otp';
  static const addressBook = '/profile/addresses';
  static const addressBookAddMap = '/profile/address-book/add/map';
  static const addressBookAddDetails = '/profile/address-book/add/details';
  static const addressBookEditMap = '/profile/address-book/edit/map';
  static const addressBookEditDetails = '/profile/address-book/edit/details';
  static const favourites = '/profile/favourites';
  static const wallet = '/profile/wallet';
  static const discountPoints = '/profile/discount-points';

  static const settings = '/settings';
  static const marketDetail = '/market/:id';
  static const marketDetails =
      '/market-details/:id'; // alias used by isMajor tap
  static const storeSearch = '/market-details/:id/search';

  static const helpSupport = '/help';

  static const about = '/about';

  static const spotlightStores = '/spotlight/:id';
  static const notifications = '/notifications';

  static String spotlightStoresFor(int id, String name) =>
      Uri(path: '/spotlight/$id', queryParameters: {'name': name}).toString();

  static String serviceListingFor(String type, int sectionId) =>
      '/service-listing/$type?sectionId=$sectionId';
  static String restaurantDetailFor(String id) => '/restaurant/$id';
  static String restaurantSearchFor(String id) => '/restaurant/$id/search';
  static String marketDetailFor(String id) => '/market/$id';
  static String marketDetailsFor(String id) => '/market-details/$id';
  static String storeSearchFor(String id) => '/market-details/$id/search';
  static String orderDetailFor(String id) => '/order/$id';
  static String orderConfirmationFor(String id) => '/checkout/confirmation/$id';
}
