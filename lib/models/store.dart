import 'package:flutter/material.dart';

class Store {
  final String id;
  final String ownerId;
  final String name;
  final String? category;
  final String? logoUrl;
  final String? coverUrl;
  final String storeCode;
  final String primaryColor;
  final double pointsPerEuro;
  final DateTime createdAt;

  Store({
    required this.id,
    required this.ownerId,
    required this.name,
    this.category,
    this.logoUrl,
    this.coverUrl,
    required this.storeCode,
    this.primaryColor = '#8B5CF6',
    this.pointsPerEuro = 1.0,
    required this.createdAt,
  });

  Color get color => Color(int.parse(primaryColor.replaceFirst('#', '0xFF')));

  factory Store.fromJson(Map<String, dynamic> json) {
    return Store(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String,
      name: json['name'] as String,
      category: json['category'] as String?,
      logoUrl: json['logo_url'] as String?,
      coverUrl: json['cover_url'] as String?,
      storeCode: json['store_code'] as String,
      primaryColor: json['primary_color'] as String? ?? '#8B5CF6',
      pointsPerEuro: (json['points_per_euro'] as num?)?.toDouble() ?? 1.0,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'owner_id': ownerId,
      'name': name,
      'category': category,
      'logo_url': logoUrl,
      'cover_url': coverUrl,
      'store_code': storeCode,
      'primary_color': primaryColor,
      'points_per_euro': pointsPerEuro,
    };
  }
}
