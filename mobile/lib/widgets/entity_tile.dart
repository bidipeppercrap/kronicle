import 'package:flutter/material.dart';

import '../api/models.dart';
import '../nav.dart';
import '../theme/theme.dart';
import 'status_chip.dart';

/// A flat list row (no shadow, hairline-separated by the surrounding list).
/// Used across Home, List, Search, backlinks, and relationships.
class EntityTile extends StatelessWidget {
  final String idOrSlug;
  final String name;
  final String type;
  final String status;
  final String summary;

  /// Optional edge label shown above the name ("born in", "child of", …).
  final String? relationLabel;
  final VoidCallback? onTap;

  const EntityTile({
    super.key,
    required this.idOrSlug,
    required this.name,
    required this.type,
    required this.status,
    required this.summary,
    this.relationLabel,
    this.onTap,
  });

  factory EntityTile.fromEntity(Entity e, {String? relationLabel}) => EntityTile(
        idOrSlug: e.slug,
        name: e.name,
        type: e.type,
        status: e.status,
        summary: e.summary,
        relationLabel: relationLabel,
      );

  factory EntityTile.fromRef(EntityRef e, {String? relationLabel}) => EntityTile(
        idOrSlug: e.slug,
        name: e.name,
        type: e.type,
        status: e.status,
        summary: e.summary,
        relationLabel: relationLabel,
      );

  static const _icons = {
    'character': Icons.person,
    'creature': Icons.pets,
    'location': Icons.place,
    'faction': Icons.shield,
    'lore': Icons.history_edu,
    'story': Icons.auto_stories,
    'chapter': Icons.article,
    'event': Icons.event,
    'ability': Icons.auto_awesome,
  };

  @override
  Widget build(BuildContext context) {
    final colors = KronicleColors.of(context);
    final kind = typeLabels[type] ?? type;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 22;
    return InkWell(
      onTap: onTap ?? () => openEntity(idOrSlug),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 3),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colors.accentSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                _icons[type] ?? Icons.book,
                size: 18,
                color: colors.accentInk,
                semanticLabel: summary.isNotEmpty ? kind : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (relationLabel != null)
                    Text(
                      relationLabel!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.accentInk,
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: KronicleTheme.prose,
                            fontSize: 16,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (!largeText) ...[
                        const SizedBox(width: 8),
                        StatusChip(status, dense: true),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    summary.isNotEmpty ? summary : kind,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: colors.inkMuted,
                    ),
                  ),
                  if (largeText) ...[
                    const SizedBox(height: 6),
                    StatusChip(status, dense: true),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
