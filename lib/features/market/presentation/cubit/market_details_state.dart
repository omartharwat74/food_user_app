import 'package:equatable/equatable.dart';
import '../../domain/entities/market.dart';
import '../../domain/entities/market_category.dart';

abstract class MarketDetailsState extends Equatable {
  const MarketDetailsState();

  @override
  List<Object?> get props => [];
}

class MarketDetailsInitial extends MarketDetailsState {
  const MarketDetailsInitial();
}

class MarketDetailsLoading extends MarketDetailsState {
  const MarketDetailsLoading();
}

class MarketDetailsLoaded extends MarketDetailsState {
  final Market market;
  final List<MarketCategory> categories;
  // LEGACY (C15): `final List<MarketOffer> offers;` removed — offers
  // endpoint is dead. See the note at the end of market_details_cubit.dart.

  const MarketDetailsLoaded({
    required this.market,
    required this.categories,
  });

  MarketDetailsLoaded copyWith({
    Market? market,
    List<MarketCategory>? categories,
  }) {
    return MarketDetailsLoaded(
      market: market ?? this.market,
      categories: categories ?? this.categories,
    );
  }

  @override
  List<Object?> get props => [market, categories];
}

class MarketDetailsNotFound extends MarketDetailsState {
  final String message;

  const MarketDetailsNotFound([this.message = 'Market no longer available']);

  @override
  List<Object?> get props => [message];
}

class MarketDetailsError extends MarketDetailsState {
  final String message;

  const MarketDetailsError(this.message);

  @override
  List<Object?> get props => [message];
}
