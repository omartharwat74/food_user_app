import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:food_user_app/features/cart/domain/entities/cart.dart';
import 'package:food_user_app/features/cart/domain/repositories/cart_repository.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';

class GetCartParams extends Equatable {
  /// Address the delivery fee is priced for. When null the server uses the
  /// user's default address (422 `cart_address_required` if there is none).
  final int? addressId;

  const GetCartParams({this.addressId});

  @override
  List<Object?> get props => [addressId];
}

class GetCartUseCase extends UseCase<Cart, GetCartParams> {
  final CartRepository repository;

  GetCartUseCase({required this.repository});

  @override
  Future<Either<Failure, Cart>> call(GetCartParams params) async {
    return await repository.getCart(addressId: params.addressId);
  }
}
