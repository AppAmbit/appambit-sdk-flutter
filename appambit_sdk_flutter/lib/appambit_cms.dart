/// Read content from the AppAmbit headless CMS.
///
/// Start a query with [AppAmbitCms.content], chain filters, ordering and
/// paging on the returned [AppAmbitCmsQuery], then call
/// [AppAmbitCmsQuery.getList]:
///
/// ```dart
/// import 'package:appambit_sdk_flutter/appambit_sdk_flutter.dart';
///
/// final articles = await AppAmbitCms.content(
///   'articles',
///   fromJson: Article.fromJson,
/// )
///     .equals('category', 'news')
///     .orderByDescending('published_at')
///     .getPerPage(20)
///     .getList();
/// ```
///
/// Content types and entries are defined in the AppAmbit dashboard. See
/// [docs.appambit.com](https://docs.appambit.com) for the full guide.
library;

import 'package:appambit_sdk_flutter/appambit_sdk_flutter_platform_interface.dart';

/// A fluent query over the entries of one CMS content type.
///
/// Create one with [AppAmbitCms.content]. Every filter method adds a
/// condition and returns the same query, so calls can be chained. All
/// conditions are combined. Nothing is sent until [getList] is called.
///
/// Each entry is converted to [T] with the `fromJson` function given when
/// the query was created.
class AppAmbitCmsQuery<T> {
  final String _contentType;
  final T Function(Map<String, dynamic>) _fromJson;
  final List<Map<String, dynamic>> _nativeFilters = [];
  int? _page;
  int? _perPage;
  String? _orderBy;
  String? _orderDir;

  /// Creates a query over [_contentType] whose entries are converted with
  /// [fromJson].
  ///
  /// Prefer [AppAmbitCms.content], which does the same.
  AppAmbitCmsQuery(
    this._contentType, {
    required T Function(Map<String, dynamic>) fromJson,
  }) : _fromJson = fromJson;

  /// Keeps entries that match the free-text [query].
  AppAmbitCmsQuery<T> search(String query) {
    _nativeFilters.add({'type': 'search', 'query': query});
    return this;
  }

  /// Keeps entries whose [field] equals [value].
  AppAmbitCmsQuery<T> equals(String field, String value) {
    _nativeFilters.add({'type': 'equals', 'field': field, 'value': value});
    return this;
  }

  /// Keeps entries whose [field] is different from [value].
  AppAmbitCmsQuery<T> notEquals(String field, String value) {
    _nativeFilters.add({'type': 'notEquals', 'field': field, 'value': value});
    return this;
  }

  /// Keeps entries whose [field] contains [value].
  AppAmbitCmsQuery<T> contains(String field, String value) {
    _nativeFilters.add({'type': 'contains', 'field': field, 'value': value});
    return this;
  }

  /// Keeps entries whose [field] starts with [value].
  AppAmbitCmsQuery<T> startsWith(String field, String value) {
    _nativeFilters.add({'type': 'startsWith', 'field': field, 'value': value});
    return this;
  }

  /// Keeps entries whose numeric [field] is greater than [value].
  AppAmbitCmsQuery<T> greaterThan(String field, num value) {
    _nativeFilters.add({'type': 'greaterThan', 'field': field, 'value': value});
    return this;
  }

  /// Keeps entries whose numeric [field] is greater than or equal to [value].
  AppAmbitCmsQuery<T> greaterThanOrEqual(String field, num value) {
    _nativeFilters.add({
      'type': 'greaterThanOrEqual',
      'field': field,
      'value': value,
    });
    return this;
  }

  /// Keeps entries whose numeric [field] is less than [value].
  AppAmbitCmsQuery<T> lessThan(String field, num value) {
    _nativeFilters.add({'type': 'lessThan', 'field': field, 'value': value});
    return this;
  }

  /// Keeps entries whose numeric [field] is less than or equal to [value].
  AppAmbitCmsQuery<T> lessThanOrEqual(String field, num value) {
    _nativeFilters.add({
      'type': 'lessThanOrEqual',
      'field': field,
      'value': value,
    });
    return this;
  }

  /// Keeps entries whose [field] is one of [values].
  AppAmbitCmsQuery<T> inList(String field, List<String> values) {
    _nativeFilters.add({'type': 'inList', 'field': field, 'value': values});
    return this;
  }

  /// Keeps entries whose [field] is none of [values].
  AppAmbitCmsQuery<T> notInList(String field, List<String> values) {
    _nativeFilters.add({'type': 'notInList', 'field': field, 'value': values});
    return this;
  }

  /// Sorts results by [field], smallest first.
  ///
  /// Replaces any earlier ordering.
  AppAmbitCmsQuery<T> orderByAscending(String field) {
    _orderBy = field;
    _orderDir = 'asc';
    return this;
  }

  /// Sorts results by [field], largest first.
  ///
  /// Replaces any earlier ordering.
  AppAmbitCmsQuery<T> orderByDescending(String field) {
    _orderBy = field;
    _orderDir = 'desc';
    return this;
  }

  /// Requests the given [page] of results. Use with [getPerPage].
  AppAmbitCmsQuery<T> getPage(int page) {
    _page = page;
    return this;
  }

  /// Sets how many entries each page holds. Use with [getPage].
  AppAmbitCmsQuery<T> getPerPage(int perPage) {
    _perPage = perPage;
    return this;
  }

  /// Runs the query and returns the matching entries, converted to [T].
  ///
  /// Returns an empty list when nothing matches.
  Future<List<T>> getList() async {
    final rawList = await AppAmbitSdkFlutterPlatform.instance.getCmsList(
      contentType: _contentType,
      filters: _nativeFilters,
      page: _page,
      perPage: _perPage,
      orderBy: _orderBy,
      orderDir: _orderDir,
    );

    return rawList.map(_fromJson).toList();
  }
}

/// Entry point for reading AppAmbit CMS content.
class AppAmbitCms {
  /// Starts a query over the entries of [contentType].
  ///
  /// [contentType] is the content type's identifier in the AppAmbit
  /// dashboard. [fromJson] turns each entry's fields into a [T].
  ///
  /// ```dart
  /// final products = await AppAmbitCms.content(
  ///   'products',
  ///   fromJson: Product.fromJson,
  /// ).greaterThan('price', 10).getList();
  /// ```
  static AppAmbitCmsQuery<T> content<T>(
    String contentType, {
    required T Function(Map<String, dynamic>) fromJson,
  }) {
    return AppAmbitCmsQuery<T>(contentType, fromJson: fromJson);
  }
}
