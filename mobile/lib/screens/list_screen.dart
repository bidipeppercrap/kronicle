import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../nav.dart';
import '../state/chat_context.dart';
import '../theme/theme.dart';
import '../widgets/async_view.dart';
import '../widgets/entity_tile.dart';

/// Entity list with type tabs, status filter, and inline search (DESIGN.md).
class ListScreen extends StatefulWidget {
  final String? initialStatus;
  const ListScreen({super.key, this.initialStatus});
  @override
  State<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends State<ListScreen> {
  String? _type;
  String? _status;
  String _search = '';
  final _query = TextEditingController();
  Timer? _debounce;
  late Future<EntityPage> _future;

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
    _future = _load();
    RefreshBus.instance.addListener(_reload);
  }

  @override
  void dispose() {
    RefreshBus.instance.removeListener(_reload);
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  Future<EntityPage> _load({int offset = 0}) => ApiClient.instance.listEntities(
        type: _type,
        status: _status,
        search: _search.isEmpty ? null : _search,
        limit: 100,
        offset: offset,
      );

  void _reload() => setState(() => _future = _load());

  void _onSearch(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _search = v.trim();
      _reload();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = KronicleColors.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Entities'),
        actions: [
          IconButton(
            tooltip: 'New entity',
            icon: const Icon(Icons.add),
            onPressed: () async {
              if (await openNewEntity(type: _type) == true) {
                RefreshBus.instance.bump();
              }
            },
          ),
          PopupMenuButton<String>(
            tooltip: 'Filter by status',
            initialValue: _status ?? '',
            icon: Icon(
              Icons.filter_list,
              color: _status == null ? null : colors.accentInk,
            ),
            onSelected: (v) {
              // Flutter reserves a null menu result for dismissal.
              _status = v.isEmpty ? null : v;
              _reload();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: '', child: Text('All statuses')),
              ...statuses.map(
                (s) => PopupMenuItem(
                  value: s,
                  child: Row(
                    children: [
                      Icon(Icons.circle, size: 8, color: colors.status(s)),
                      const SizedBox(width: 10),
                      Text(statusLabels[s]!),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _query,
              onChanged: _onSearch,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search entities',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _search.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _debounce?.cancel();
                          _query.clear();
                          _search = '';
                          _reload();
                        },
                      ),
                isDense: true,
              ),
              style: const TextStyle(fontFamily: KronicleTheme.ui),
            ),
          ),
          _TypeTabs(
            selected: _type,
            onSelect: (t) {
              _type = t;
              _reload();
            },
          ),
          if (_status != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: InputChip(
                  label: Text(statusLabels[_status]!),
                  avatar: Icon(Icons.circle, size: 8, color: colors.status(_status!)),
                  deleteButtonTooltipMessage: 'Clear status filter',
                  onDeleted: () {
                    _status = null;
                    _reload();
                  },
                ),
              ),
            ),
          Expanded(
            child: AsyncView<EntityPage>(
              future: _future,
              onRetry: _reload,
              isEmpty: (p) => p.items.isEmpty,
              emptyMessage: 'No entities match these filters.',
              builder: (page) => RefreshIndicator(
                onRefresh: () async {
                  ApiClient.instance.clearCache();
                  _reload();
                },
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  // Full-bleed rows (no side padding) so each tile's tap splash
                  // runs the full width of the screen; EntityTile keeps its own
                  // inner padding for the text.
                  padding: const EdgeInsets.fromLTRB(0, 8, 0, 96),
                  itemCount: page.items.length + (page.total > page.limit ? 1 : 0),
                  separatorBuilder: (_, _) => Divider(height: 1, color: colors.line),
                  itemBuilder: (_, i) {
                    if (i >= page.items.length) {
                      final end = page.offset + page.items.length;
                      void showPage(int offset) {
                        setState(() => _future = _load(offset: offset));
                      }
                      return Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        children: [
                          IconButton(
                            onPressed: page.offset == 0
                                ? null
                                : () => showPage(page.offset - page.limit),
                            icon: const Icon(Icons.chevron_left),
                            tooltip: 'Previous page',
                          ),
                          Text('${page.offset + 1}–$end of ${page.total}'),
                          IconButton(
                            onPressed: end < page.total ? () => showPage(end) : null,
                            icon: const Icon(Icons.chevron_right),
                            tooltip: 'Next page',
                          ),
                        ],
                      );
                    }
                    return EntityTile.fromEntity(page.items[i]);
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeTabs extends StatelessWidget {
  final String? selected;
  final ValueChanged<String?> onSelect;
  const _TypeTabs({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final entries = <(String?, String)>[
      (null, 'All'),
      ...entityTypes.map((t) => (t, typePlurals[t]!)),
    ];
    return SizedBox(
      height: 32 + MediaQuery.textScalerOf(context).scale(16),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: entries.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final (value, label) = entries[i];
          final sel = value == selected;
          return ChoiceChip(
            label: Text(label),
            selected: sel,
            showCheckmark: false,
            onSelected: (_) => onSelect(value),
          );
        },
      ),
    );
  }
}
