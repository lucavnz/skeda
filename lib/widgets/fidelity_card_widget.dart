import 'package:flutter/material.dart';

import '../models/fidelity_member.dart';

class FidelityCardWidget extends StatelessWidget {
  final FidelityMember member;
  final VoidCallback? onTap;

  const FidelityCardWidget({super.key, required this.member, this.onTap});

  @override
  Widget build(BuildContext context) {
    final store = member.store;
    if (store == null) return const SizedBox.shrink();

    return GestureDetector(
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: 1.4, // Taller card aspect ratio
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                store.color.withValues(alpha: 0.4),
                store.color.withValues(alpha: 0.8),
              ],
            ),
          ),
          clipBehavior: Clip.hardEdge,
          child: Stack(
            children: [
              // Card content
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Store name
                    Text(
                      store.name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),

                    const Spacer(),

                    // Points at bottom left
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PUNTI',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.7),
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${member.pointsBalance}',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Spotify-style rotated logo peeking from right
              Positioned(
                right: -24,
                bottom: 45,
                child: Transform.rotate(
                  angle: 0.2, // ~12 degrees rotation
                  child: Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.white.withValues(alpha: 0.2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: store.coverUrl != null
                          ? Image.network(store.coverUrl!, fit: BoxFit.cover)
                          : const Icon(
                              Icons.store_rounded,
                              color: Colors.white,
                              size: 50,
                            ),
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
