import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Searchable bottom sheet picker (Personal Information style).
Future<T?> showSearchablePickerSheet<T>({
  required BuildContext context,
  required String title,
  required List<T> items,
  required String Function(T) labelOf,
  bool isLoading = false,
  String? searchHint,
  String? emptyText,
  Future<List<T>> Function(String query)? onSearch,
  /// When false, only the list is shown (no search field / keyboard).
  bool showSearch = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return _SearchablePickerSheet<T>(
        title: title,
        initialItems: items,
        labelOf: labelOf,
        isLoading: isLoading,
        searchHint: searchHint ?? 'search_ellipsis'.tr,
        emptyText: emptyText ?? 'no_results_found'.tr,
        onSearch: onSearch,
        showSearch: showSearch,
      );
    },
  ).whenComplete(() {
    FocusManager.instance.primaryFocus?.unfocus();
  });
}

class _SearchablePickerSheet<T> extends StatefulWidget {
  final String title;
  final List<T> initialItems;
  final String Function(T) labelOf;
  final bool isLoading;
  final String searchHint;
  final String emptyText;
  final Future<List<T>> Function(String query)? onSearch;
  final bool showSearch;

  const _SearchablePickerSheet({
    required this.title,
    required this.initialItems,
    required this.labelOf,
    required this.isLoading,
    required this.searchHint,
    required this.emptyText,
    this.onSearch,
    this.showSearch = true,
  });

  @override
  State<_SearchablePickerSheet<T>> createState() =>
      _SearchablePickerSheetState<T>();
}

class _SearchablePickerSheetState<T> extends State<_SearchablePickerSheet<T>> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  List<T> _displayItems = [];
  bool _searching = false;
  String _query = '';

  bool get _useApiSearch => widget.onSearch != null;

  @override
  void initState() {
    super.initState();
    _displayItems = List<T>.from(widget.initialItems);
    _searchCtrl.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.removeListener(_onSearchChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final q = _searchCtrl.text.trim();
    setState(() => _query = q.toLowerCase());

    if (_useApiSearch) {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 400), () {
        _runApiSearch(q);
      });
      return;
    }

    setState(() {});
  }

  Future<void> _runApiSearch(String query) async {
    if (!mounted || widget.onSearch == null) return;
    setState(() => _searching = true);
    try {
      final results = await widget.onSearch!(query);
      if (mounted) setState(() => _displayItems = results);
    } catch (_) {
      if (mounted) setState(() => _displayItems = []);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  List<T> get _filtered {
    if (_useApiSearch) return _displayItems;
    if (_query.isEmpty) return _displayItems;
    return _displayItems
        .where((e) => widget.labelOf(e).toLowerCase().contains(_query))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final showLoader = widget.isLoading || _searching;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      maxChildSize: 0.92,
      minChildSize: 0.4,
      expand: false,
      builder: (_, scrollCtrl) {
        return Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              child: Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (widget.showSearch)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextField(
                  controller: _searchCtrl,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: widget.searchHint,
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searching
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : (_searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  if (_useApiSearch) {
                                    _runApiSearch('');
                                  }
                                },
                              )
                            : null),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 12,
                    ),
                  ),
                ),
              )
            else
              const SizedBox(height: 4),
            Expanded(
              child: showLoader && _filtered.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : _buildList(scrollCtrl),
            ),
          ],
        );
      },
    );
  }

  Widget _buildList(ScrollController scrollCtrl) {
    final filtered = _filtered;
    if (filtered.isEmpty) {
      return Center(
        child: Text(
          widget.emptyText,
          style: const TextStyle(color: Colors.grey, fontSize: 14),
        ),
      );
    }
    return ListView.builder(
      controller: scrollCtrl,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: filtered.length,
      itemBuilder: (_, i) {
        final item = filtered[i];
        return ListTile(
          title: Text(widget.labelOf(item)),
          onTap: () => Navigator.pop(context, item),
        );
      },
    );
  }
}
