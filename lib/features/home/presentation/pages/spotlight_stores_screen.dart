import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:food_user_app/core/di/injection_container.dart';
import 'package:food_user_app/core/pagination/paged_list_cubit.dart';
import 'package:food_user_app/core/pagination/paged_list_view.dart';
import 'package:food_user_app/core/theme/app_colors.dart';
import 'package:food_user_app/core/widgets/app_back_header.dart';
import 'package:food_user_app/core/widgets/shared_store_list_tile.dart';
import 'package:food_user_app/features/home/domain/entities/store.dart';
import 'package:food_user_app/features/home/domain/usecases/home_usecases.dart';
import 'package:food_user_app/features/service_listing/presentation/models/service_listing_config.dart';

/// "See all" for one home spotlight (C11):
/// `GET /api/v1/spotlights/stores?id=&per_page=&page=`.
class SpotlightStoresScreen extends StatelessWidget {
  const SpotlightStoresScreen({
    required this.spotlightId,
    required this.title,
    super.key,
  });

  final int spotlightId;
  final String title;

  static PageFetcher<Store> fetcher(
    GetSpotlightStoresUseCase useCase,
    int spotlightId,
  ) {
    return (page) async {
      final result = await useCase(
        GetSpotlightStoresParams(spotlightId: spotlightId, page: page),
      );
      return result.map(
        (list) => PageResult<Store>(
          items: list.items,
          currentPage: list.meta.currentPage,
          lastPage: list.meta.lastPage,
        ),
      );
    };
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PagedListCubit<Store>>(
      create: (_) => PagedListCubit<Store>(
        fetcher(sl<GetSpotlightStoresUseCase>(), spotlightId),
      )..refresh(),
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBackground(context),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              AppBackHeader(title: title),
              Expanded(
                child: PagedListView<Store>(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  separator: Divider(
                    height: 24,
                    thickness: 0.5,
                    color: AppColors.border(context),
                  ),
                  itemBuilder: (context, store) => SharedStoreListTile(
                    item: ServicePlaceData.store(
                      id: store.id.toString(),
                      name: store.name,
                      time: '${store.prepTimeFrom ?? 0}-${store.prepTimeTo ?? 0}',
                      imageAsset: store.cover ?? store.logo ?? '',
                      rating: store.ratingAvg?.toStringAsFixed(1) ?? '0.0',
                      hasOffer: store.hasOffer,
                      topRated: false,
                      isMajor: store.isMajor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
