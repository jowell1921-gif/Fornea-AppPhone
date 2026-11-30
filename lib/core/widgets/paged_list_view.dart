import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/core/network/error_messages.dart';
import 'package:fornea/core/network/paged_list.dart';
import 'package:fornea/core/theme/app_spacing.dart';
import 'package:fornea/core/widgets/error_view.dart';
import 'package:fornea/core/widgets/loading_view.dart';
import 'package:material_ui/material_ui.dart';

/// Lista que pide la siguiente página al acercarse al final, con «deslizar para recargar» y
/// estados de carga, error y vacío.
class PagedListView<T> extends StatelessWidget {
  const PagedListView({
    required this.value,
    required this.itemBuilder,
    required this.onLoadMore,
    required this.onRefresh,
    required this.onRetry,
    required this.empty,
    super.key,
  });

  final AsyncValue<PagedList<T>> value;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Future<void> Function() onLoadMore;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;
  final Widget empty;

  @override
  Widget build(BuildContext context) => switch (value) {
    AsyncData(value: final list) when list.items.isEmpty => empty,
    AsyncData(value: final list) => RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: list.items.length + (list.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index < list.items.length) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: itemBuilder(context, list.items[index]),
            );
          }
          // Último elemento: aún quedan más en el servidor.
          return _LoadMore(onLoadMore: onLoadMore);
        },
      ),
    ),
    AsyncError(:final error) => ErrorView(
      message: loadErrorMessage(error),
      onRetry: onRetry,
    ),
    _ => const LoadingView(),
  };
}

/// Al aparecer en pantalla pide la siguiente página. Si falla, ofrece reintentar.
class _LoadMore extends StatefulWidget {
  const _LoadMore({required this.onLoadMore});

  final Future<void> Function() onLoadMore;

  @override
  State<_LoadMore> createState() => _LoadMoreState();
}

class _LoadMoreState extends State<_LoadMore> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    if (_failed) setState(() => _failed = false);
    try {
      await widget.onLoadMore();
    } on Exception {
      // La lista ya cargada se mantiene; se ofrece reintentar.
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.md),
    child: Center(
      child: _failed
          ? TextButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('No se pudieron cargar más. Reintentar'),
            )
          : const CircularProgressIndicator(semanticsLabel: 'Cargando más'),
    ),
  );
}
