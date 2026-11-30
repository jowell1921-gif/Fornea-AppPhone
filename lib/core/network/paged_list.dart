import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fornea/features/auth/data/auth_providers.dart';

/// Lo cargado de una lista paginada de la API (`{data, meta: {total}}`).
class PagedList<T> {
  const PagedList({required this.items, required this.total});

  static PagedList<T> empty<T>() => PagedList<T>(items: const [], total: 0);

  final List<T> items;

  /// Cuántos hay en total en el servidor.
  final int total;

  bool get hasMore => items.length < total;
}

/// Lista paginada del cliente con sesión: carga la primera página y, con [loadMore], las
/// siguientes (al llegar al final de la pantalla). Sin sesión está vacía. Se reinicia al cambiar
/// de usuario.
abstract class PagedListController<T> extends AsyncNotifier<PagedList<T>> {
  /// Por página; la API admite hasta 50.
  static const int pageSize = 20;

  bool _loadingMore = false;

  /// Una página de la API: elementos y total.
  Future<({List<T> items, int total})> fetchPage(int page);

  @override
  Future<PagedList<T>> build() async {
    if (ref.watch(currentUserIdProvider) == null) return PagedList.empty<T>();
    final first = await fetchPage(1);
    return PagedList(items: first.items, total: first.total);
  }

  /// Añade la siguiente página. Si falla, la lista se queda como estaba y se puede reintentar.
  Future<void> loadMore() async {
    final current = state.value;
    if (_loadingMore || current == null || !current.hasMore) return;
    _loadingMore = true;
    try {
      final page = current.items.length ~/ pageSize + 1;
      final next = await fetchPage(page);
      // Si mientras tanto se recargó la lista, se descarta esta página.
      if (!identical(state.value, current)) return;
      state = AsyncData(
        PagedList(items: [...current.items, ...next.items], total: next.total),
      );
    } finally {
      _loadingMore = false;
    }
  }
}
