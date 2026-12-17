import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../state/chat_context.dart';
import '../theme/theme.dart';
import '../widgets/async_view.dart';
import '../widgets/entity_tile.dart';
import 'quick_capture.dart';
import 'settings_screen.dart';

class _HomeData {
  final List<Entity> stubs;
  final List<Entity> recent;
  final int total, stubCount, draftCount, canonCount;
  _HomeData({
    required this.stubs,
    required this.recent,
    required this.total,
    required this.stubCount,
    required this.draftCount,
    required this.canonCount,
  });
}

/// Dashboard — quick capture, stubs awaiting triage, recent, stats (DESIGN.md).
class HomeScreen extends StatefulWidget {
  final ValueChanged<String?> onBrowse;
  const HomeScreen({super.key, required this.onBrowse});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<_HomeData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
    RefreshBus.instance.addListener(_reload);
  }

  @override
  void dispose() {
    RefreshBus.instance.removeListener(_reload);
    super.dispose();
  }

  void _reload() => setState(() => _future = _load());

  Future<_HomeData> _load() async {
    final api = ApiClient.instance;
    final results = await Future.wait([
      api.listEntities(status: 'stub', limit: 8),
      api.listEntities(limit: 8),
      api.listEntities(status: 'draft', limit: 1),
      api.listEntities(status: 'canon', limit: 1),
    ]);
    return _HomeData(
      stubs: results[0].items,
      total: results[1].total,
      recent: results[1].items,
      stubCount: results[0].total,
      draftCount: results[2].total,
      canonCount: results[3].total,
    );
  }

  void _refresh() {
    ApiClient.instance.clearCache();
    _reload();
  }

  Future<void> _capture() async {
    if (await showQuickCapture(context) && mounted) {
      RefreshBus.instance.bump();
    }
  }

  Future<void> _openSettings() async {
    await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const SettingsScreen()));
    // Server/token may have changed — the cache was cleared on save, so reload.
    if (mounted) RefreshBus.instance.bump();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kronicle'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: _openSettings,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _capture,
        icon: const Icon(Icons.add),
        label: const Text('Capture'),
      ),
      body: AsyncView<_HomeData>(
        future: _future,
        onRetry: _refresh,
        builder: (data) {
          final stubs = data.stubs.take(3);
          final shown = stubs.map((e) => e.id).toSet();
          final recent = data.recent.where((e) => !shown.contains(e.id));
          return RefreshIndicator(
            onRefresh: () async => _refresh(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                _CaptureCard(onTap: _capture),
                const SizedBox(height: 16),
                _Stats(data: data, onBrowse: widget.onBrowse),
                const SizedBox(height: 24),
                if (data.total == 0)
                  FlatCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 40,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.auto_stories_outlined,
                          color: KronicleColors.of(context).accentInk,
                          size: 36,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Start your vault',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: KronicleTheme.prose,
                            fontWeight: FontWeight.w600,
                            fontSize: 21,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Tap Capture to save your first idea. '
                          'A name is enough to get started.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: KronicleColors.of(context).inkMuted,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (stubs.isNotEmpty) ...[
                  SectionLabel(
                    'Stubs to review',
                    trailing: data.stubCount > stubs.length
                        ? TextButton(
                            onPressed: () => widget.onBrowse('stub'),
                            child: Text('All ${data.stubCount}'),
                          )
                        : null,
                  ),
                  TileCard(tiles: stubs.map(EntityTile.fromEntity).toList()),
                  const SizedBox(height: 24),
                ],
                if (recent.isNotEmpty) ...[
                  SectionLabel(
                    'Recently updated',
                    trailing: TextButton(
                      onPressed: () => widget.onBrowse(null),
                      child: const Text('View all'),
                    ),
                  ),
                  TileCard(tiles: recent.map(EntityTile.fromEntity).toList()),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CaptureCard extends StatelessWidget {
  final VoidCallback onTap;
  const _CaptureCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: theme.brightness == Brightness.light
          ? const Color(0xFFFFF2D8)
          : scheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: CustomPaint(
          painter: _MountainContours(scheme.primary),
          child: Container(
            constraints: const BoxConstraints(minHeight: 112),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.all(18),
            child: FractionallySizedBox(
              widthFactor: .66,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'What just struck you?',
                    style: TextStyle(
                      fontFamily: KronicleTheme.prose,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                      fontSize: 21,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Quick capture →',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MountainContours extends CustomPainter {
  final Color color;
  const _MountainContours(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round
      ..shader = LinearGradient(
        colors: [color.withValues(alpha: 0), color.withValues(alpha: .55)],
        stops: const [.64, 1],
      ).createShader(Offset.zero & size);
    final ridges = Path()
      ..moveTo(.64 * w, .82 * h)
      ..lineTo(.79 * w, .40 * h)
      ..lineTo(.84 * w, .55 * h)
      ..lineTo(.89 * w, .44 * h)
      ..lineTo(.96 * w, .56 * h)
      ..moveTo(.64 * w, h)
      ..quadraticBezierTo(.76 * w, .70 * h, .84 * w, .72 * h)
      ..quadraticBezierTo(.92 * w, .74 * h, w, .42 * h)
      ..moveTo(.77 * w, h)
      ..quadraticBezierTo(.88 * w, .77 * h, w, .82 * h);
    canvas.drawPath(ridges, ink);
    canvas.drawCircle(Offset(.88 * w, .24 * h), 9, ink);
  }

  @override
  bool shouldRepaint(_MountainContours oldDelegate) => color != oldDelegate.color;
}

/// Tap a count to browse it. Wrap to two columns for larger system type.
class _Stats extends StatelessWidget {
  final _HomeData data;
  final ValueChanged<String?> onBrowse;
  const _Stats({required this.data, required this.onBrowse});

  @override
  Widget build(BuildContext context) {
    final colors = KronicleColors.of(context);
    final stats = [
      (null, 'Total', data.total, colors.accentInk),
      ('stub', 'Stubs', data.stubCount, colors.stub),
      ('draft', 'Drafts', data.draftCount, colors.draft),
      ('canon', 'Canon', data.canonCount, colors.canon),
    ];
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colors.line),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final labelWidth = MediaQuery.textScalerOf(context).scale(12) * 5.5;
          final width = constraints.maxWidth;
          final columns = width >= labelWidth * 4
              ? 4
              : width >= labelWidth * 2
              ? 2
              : 1;
          return Wrap(
            children: [
              for (final (status, label, count, color) in stats)
                SizedBox(
                  width: width / columns,
                  child: InkWell(
                    onTap: () => onBrowse(status),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 14,
                      ),
                      child: Column(
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '$count',
                              style: TextStyle(
                                fontFamily: KronicleTheme.prose,
                                fontSize: 25,
                                height: 1.25,
                                fontWeight: FontWeight.w600,
                                color: color,
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: colors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
