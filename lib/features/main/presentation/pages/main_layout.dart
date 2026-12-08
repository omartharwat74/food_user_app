import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:food_user_app/core/constants/app_assets.dart';
import 'package:food_user_app/core/router/route_names.dart';
import 'package:food_user_app/core/theme/app_colors.dart';
import 'package:food_user_app/core/theme/text_styles.dart';
import 'package:food_user_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:food_user_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:food_user_app/features/cart/presentation/pages/cart_screen.dart';
import 'package:food_user_app/features/home/presentation/pages/home_screen.dart';
import 'package:food_user_app/features/main/presentation/pages/account_tab_page.dart';
import 'package:food_user_app/features/order/presentation/pages/order_history_screen.dart';
import 'package:food_user_app/l10n/app_localizations.dart';
import 'package:food_user_app/core/localization/app_locale_scope.dart';
import 'package:food_user_app/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:food_user_app/features/cart/presentation/cubit/cart_state.dart';
import 'package:food_user_app/features/home/presentation/cubit/home_cubits.dart';
import 'package:food_user_app/features/home/presentation/cubit/banner_cubit.dart';
import 'package:food_user_app/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:food_user_app/features/profile/presentation/bloc/profile_event.dart';
import 'package:food_user_app/features/profile/presentation/controllers/saved_addresses_scope.dart';
import 'package:food_user_app/features/restaurant/presentation/cubit/favorite_cubit.dart';

class MainLayout extends StatefulWidget {
  static final GlobalKey<MainLayoutState> globalKey = GlobalKey();

  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => MainLayoutState();
}

class MainLayoutState extends State<MainLayout> {
  void changeIndex(int index) {
    if (mounted) setState(() => _selectedIndex = index);
  }

  int _selectedIndex = 0;

  Locale? _previousLocale;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = context.read<AuthBloc>().state;
      if (auth is Authenticated) {
        context.read<CartCubit>().loadCart();
        context.read<FavoriteCubit>().loadFavorites();
        context.read<ProfileBloc>().add(const GetProfileEvent());
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentLocale = AppLocaleScope.of(context).locale;
    if (_previousLocale != null && _previousLocale != currentLocale) {
      context.read<BannerCubit>().getActiveBanners();
      context.read<SectionsCubit>().fetchSections();
      context.read<SpotlightsCubit>().fetchSpotlights();
      final auth = context.read<AuthBloc>().state;
      if (auth is Authenticated) {
        context.read<CartCubit>().loadCart();
      }
    }
    _previousLocale = currentLocale;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          (current is Unauthenticated && previous is LogoutInProgress) ||
          (current is Authenticated && previous is! Authenticated),
      listener: (context, state) {
        if (state is Unauthenticated) {
          context.read<ProfileBloc>().add(const ClearProfileEvent());
          context.read<CartCubit>().clearLocalCart();
          SavedAddressesScope.of(context).clear();
          context.go(RouteNames.authEntry);
        } else if (state is Authenticated) {
          context.read<CartCubit>().loadCart();
          context.read<FavoriteCubit>().loadFavorites();
          context.read<ProfileBloc>().add(const GetProfileEvent());
        }
      },
      builder: (context, state) {
        final isGuest = state is AuthGuest;
        if (isGuest) {
          return const HomeScreen();
        }

        final tabs = _tabs;
        final body = IndexedStack(
          index: _selectedIndex,
          children: tabs.map((tab) => tab.child).toList(),
        );

        return Scaffold(
          body: SafeArea(
            top: _selectedIndex != 0 && _selectedIndex != 3,
            bottom: false,
            child: body,
          ),
          bottomNavigationBar: _BottomTabBar(
            selectedIndex: _selectedIndex,
            tabs: tabs,
            onSelected: (index) => setState(() => _selectedIndex = index),
          ),
        );
      },
    );
  }

  List<_MainTab> get _tabs {
    return [
      const _MainTab(
        labelKey: _MainTabLabel.home,
        iconAsset: AppAssets.mainHome,
        child: HomeScreen(),
      ),
      _MainTab(
        labelKey: _MainTabLabel.cart,
        iconAsset: AppAssets.mainCart,
        child: CartScreen(isActive: _selectedIndex == 1),
      ),
      const _MainTab(
        labelKey: _MainTabLabel.orders,
        iconAsset: AppAssets.mainOrders,
        child: OrderHistoryScreen(),
      ),
      const _MainTab(
        labelKey: _MainTabLabel.account,
        iconAsset: AppAssets.mainProfile,
        child: AccountTabPage(),
      ),
    ];
  }
}

class _MainTab {
  const _MainTab({
    required this.labelKey,
    required this.iconAsset,
    required this.child,
  });

  final _MainTabLabel labelKey;
  final String iconAsset;
  final Widget child;
}

enum _MainTabLabel { home, orders, cart, account }

class _BottomTabBar extends StatelessWidget {
  const _BottomTabBar({
    required this.selectedIndex,
    required this.tabs,
    required this.onSelected,
  });

  final int selectedIndex;
  final List<_MainTab> tabs;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard(context),
        border: Border(
          top: BorderSide(color: AppColors.border(context), width: 0.5),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 18),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final tab = tabs[index];
          final selected = selectedIndex == index;
          return Expanded(
            child: _BottomTabButton(
              label: _localizedTabLabel(l10n, tab.labelKey),
              iconAsset: tab.iconAsset,
              selected: selected,
              showCartBadge: tab.labelKey == _MainTabLabel.cart,
              onPressed: () => onSelected(index),
            ),
          );
        }),
      ),
    );
  }

  String _localizedTabLabel(AppLocalizations l10n, _MainTabLabel label) {
    return switch (label) {
      _MainTabLabel.home => l10n.mainTabHome,
      _MainTabLabel.orders => l10n.mainTabOrders,
      _MainTabLabel.cart => l10n.mainTabCart,
      _MainTabLabel.account => l10n.mainTabAccount,
    };
  }
}

class _BottomTabButton extends StatelessWidget {
  const _BottomTabButton({
    required this.label,
    required this.iconAsset,
    required this.selected,
    required this.showCartBadge,
    required this.onPressed,
  });

  final String label;
  final String iconAsset;
  final bool selected;
  final bool showCartBadge;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.paragraph(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPressed,
      child: SizedBox(
        height: 52,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              showCartBadge
                  ? _CartTabIcon(iconAsset: iconAsset, color: color)
                  : SvgPicture.asset(
                      iconAsset,
                      width: 24,
                      height: 24,
                      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                    ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption(context).copyWith(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                  height: 1.3,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartTabIcon extends StatelessWidget {
  const _CartTabIcon({required this.iconAsset, required this.color});

  final String iconAsset;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartCubit, CartState>(
      builder: (context, state) {
        final cart = state.maybeWhen(
          loaded: (cart, _, _) => cart,
          conflict: (cart, _, _, _, _, _, _, _) => cart,
          error: (cart, _, _) => cart,
          orElse: () => null,
        );
        final count = cart?.items.fold<int>(
              0,
              (sum, item) => sum + item.quantity,
            ) ??
            0;

        return SizedBox(
          width: 24,
          height: 24,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              SvgPicture.asset(
                iconAsset,
                width: 24,
                height: 24,
                colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
              ),
              if (count > 0)
                PositionedDirectional(
                  top: -6,
                  end: -8,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.surfaceCard(context),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption(context).copyWith(
                        color: AppColors.text,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        height: 1.1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
