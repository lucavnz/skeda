import 'store.dart';

class FidelityMember {
  final String id;
  final String userId;
  final String storeId;
  final int pointsBalance;
  final String barcodeString;
  final DateTime joinedAt;
  final Store? store;

  FidelityMember({
    required this.id,
    required this.userId,
    required this.storeId,
    this.pointsBalance = 0,
    required this.barcodeString,
    required this.joinedAt,
    this.store,
  });

  factory FidelityMember.fromJson(Map<String, dynamic> json) {
    return FidelityMember(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      storeId: json['store_id'] as String,
      pointsBalance: json['points_balance'] as int? ?? 0,
      barcodeString: json['barcode_string'] as String,
      joinedAt: DateTime.parse(json['joined_at'] as String),
      store: json['stores'] != null
          ? Store.fromJson(json['stores'] as Map<String, dynamic>)
          : null,
    );
  }

  FidelityMember copyWith({int? pointsBalance}) {
    return FidelityMember(
      id: id,
      userId: userId,
      storeId: storeId,
      pointsBalance: pointsBalance ?? this.pointsBalance,
      barcodeString: barcodeString,
      joinedAt: joinedAt,
      store: store,
    );
  }
}
