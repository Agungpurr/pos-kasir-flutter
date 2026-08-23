import 'product_model.dart';

class CartItemModel {
  final ProductModel product;
  int quantity;
  double customPrice;
  double discount; // Nominal diskon per item

  CartItemModel({
    required this.product,
    this.quantity = 1,
    double? customPrice,
    this.discount = 0.0,
  }) : customPrice = customPrice ?? product.sellPrice;

  double get price => customPrice - discount;
  double get subtotal => price * quantity;
  double get buySubtotal => product.buyPrice * quantity;
  double get profit => (price - product.buyPrice) * quantity;

  CartItemModel copyWith({
    ProductModel? product,
    int? quantity,
    double? customPrice,
    double? discount,
  }) {
    return CartItemModel(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      customPrice: customPrice ?? this.customPrice,
      discount: discount ?? this.discount,
    );
  }
}
