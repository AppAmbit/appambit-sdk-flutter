/// Access the cloud SQLite database linked to your AppAmbit app.
///
/// Link a database to the app in the AppAmbit dashboard, start the SDK with
/// `AppAmbitSdk.start`, then use [AppAmbitDb] in one of three ways:
///
/// * Raw SQL with [AppAmbitDb.execute].
/// * Several statements at once with [AppAmbitDb.batch] or, all or nothing,
///   [AppAmbitDb.batchInTransaction].
/// * A fluent query builder with [AppAmbitDb.from] or
///   [AppAmbitDb.fromMapped].
///
/// ```dart
/// import 'package:appambit_sdk_flutter/appambit_sdk_flutter.dart';
///
/// // Raw SQL, with `?` placeholders.
/// final result = await AppAmbitDb.execute(
///   'SELECT * FROM users WHERE age > ?',
///   [18],
/// );
/// if (result.succeeded) print(result.toMaps());
///
/// // Query builder.
/// final adults = await AppAmbitDb.from('users')
///     .whereOp('age', '>', 18)
///     .orderBy('name')
///     .limit(50)
///     .get();
/// ```
///
/// See [docs.appambit.com](https://docs.appambit.com) for the full guide.
library;

import 'appambit_sdk_flutter_method_channel.dart' as impl;
import 'appambit_sdk_flutter_platform_interface.dart';

/// One SQL statement and its parameters, for [AppAmbitDb.batch] and
/// [AppAmbitDb.batchInTransaction].
///
/// ```dart
/// final statements = [
///   DbStatement.of('INSERT INTO tags (name) VALUES (?)', ['flutter']),
///   DbStatement.of('DELETE FROM tags WHERE name = ?', ['old']),
/// ];
/// ```
class DbStatement {
  /// The SQL text. Use `?` for each parameter.
  final String sql;

  /// The values bound to the `?` placeholders in [sql], in order, or `null`
  /// when the statement has none.
  final List<Object?>? params;

  const DbStatement._(this.sql, this.params);

  /// Creates a statement from [sql] and optional positional [params].
  ///
  /// An empty [params] list is treated as no parameters.
  static DbStatement of(String sql, [List<Object?>? params]) =>
      DbStatement._(sql, params?.isNotEmpty == true ? params : null);

  /// The statement in the form sent to the native SDK.
  Map<String, dynamic> toMap() => <String, dynamic>{
    'sql': sql,
    if (params != null) 'params': params,
  };
}

/// The result of running one SQL statement.
///
/// A failed statement does not throw: check [hasError] or [succeeded] and
/// read [error]. Rows are kept as positional lists. Use [toMaps] to get
/// them keyed by column name.
class DbResult {
  /// The column names, in the same order as the values in each row.
  final List<String> columns;

  /// The returned rows. Each row lists its values in [columns] order.
  ///
  /// Empty for statements that return no rows, such as `INSERT`.
  final List<List<dynamic>> rows;

  /// How many rows the database read to run the statement.
  final int rowsRead;

  /// How many rows the statement inserted, updated or deleted.
  final int rowsWritten;

  /// The error message, or `null` when the statement succeeded.
  final String? error;

  /// Whether the statement failed. See [error] for the reason.
  bool get hasError => error != null;

  /// Whether the statement ran without error.
  bool get succeeded => error == null;

  /// Creates a result. Results normally come from [AppAmbitDb], so this is
  /// mainly useful in tests.
  const DbResult({
    required this.columns,
    required this.rows,
    required this.rowsRead,
    required this.rowsWritten,
    this.error,
  });

  /// Builds a result from the map returned by the native SDK.
  ///
  /// Missing keys fall back to empty lists and zero counts.
  factory DbResult.fromMap(Map<dynamic, dynamic> map) {
    return DbResult(
      columns: (map['columns'] as List?)?.cast<String>() ?? const [],
      rows:
          (map['rows'] as List?)
              ?.map((r) => (r as List).cast<dynamic>())
              .toList() ??
          const [],
      rowsRead: (map['rowsRead'] as int?) ?? 0,
      rowsWritten: (map['rowsWritten'] as int?) ?? 0,
      error: map['error'] as String?,
    );
  }

  /// Returns each row as a map from column name to value.
  ///
  /// ```dart
  /// final result = await AppAmbitDb.execute('SELECT id, name FROM users');
  /// for (final user in result.toMaps()) {
  ///   print('${user['id']}: ${user['name']}');
  /// }
  /// ```
  List<Map<String, dynamic>> toMaps() {
    return rows.map((row) {
      final map = <String, dynamic>{};
      for (int i = 0; i < columns.length && i < row.length; i++) {
        map[columns[i]] = row[i];
      }
      return map;
    }).toList();
  }
}

/// A fluent builder for queries on a single table.
///
/// Create one with [AppAmbitDb.from] (rows as maps) or
/// [AppAmbitDb.fromMapped] (rows converted to [T]). Chain [select], the
/// `where` methods, ordering and paging, then finish with one terminal call:
/// [get], [first], [count], [insert], [update] or [delete].
///
/// Values are always sent as bound parameters and identifiers are quoted, so
/// user input is never spliced into the SQL. Several `where` conditions are
/// combined with `AND`.
///
/// A builder runs only once: a second terminal call throws a [StateError].
/// Start a new builder for each query.
///
/// ```dart
/// final user = await AppAmbitDb.fromMapped('users', fromRow: User.fromRow)
///     .where('email', 'ada@example.com')
///     .first();
///
/// await AppAmbitDb.from('users').where('id', 7).update({'name': 'Ada'});
/// ```
class DbQueryBuilder<T> {
  static const _allowedOps = <String>{
    '=',
    '!=',
    '<>',
    '>',
    '>=',
    '<',
    '<=',
    'LIKE',
    'NOT LIKE',
    'IS',
    'IS NOT',
  };

  final String _table;
  final T Function(Map<String, dynamic>)? _fromRow;
  final List<String> _selected = [];
  final List<String> _whereClauses = [];
  final List<Object?> _whereParams = [];
  String? _orderByCol;
  bool _orderByDesc = false;
  int _limitVal = -1;
  int _offsetVal = -1;
  bool _consumed = false;

  DbQueryBuilder._(this._table, {T Function(Map<String, dynamic>)? fromRow})
    : _fromRow = fromRow;

  /// Limits the returned columns to [columns]. Without it, all columns are
  /// returned.
  ///
  /// Can be called more than once. Duplicate names are ignored.
  DbQueryBuilder<T> select(List<String> columns) {
    for (final c in columns) {
      if (!_selected.contains(c)) _selected.add(c);
    }
    return this;
  }

  /// Keeps rows whose [column] equals [value].
  ///
  /// A `null` [value] matches rows where [column] `IS NULL`.
  DbQueryBuilder<T> where(String column, Object? value) {
    if (value == null) {
      _whereClauses.add('${_quoteId(column)} IS NULL');
    } else {
      _whereClauses.add('${_quoteId(column)} = ?');
      _whereParams.add(value);
    }
    return this;
  }

  /// Keeps rows where [column] compared with [value] by [op] is true.
  ///
  /// [op] is one of `=`, `!=`, `<>`, `>`, `>=`, `<`, `<=`, `LIKE`,
  /// `NOT LIKE`, `IS` and `IS NOT` (case is ignored). With a `null` [value],
  /// only `=`, `IS`, `!=`, `<>` and `IS NOT` are allowed, and they become
  /// `IS NULL` or `IS NOT NULL`.
  ///
  /// Throws an [ArgumentError] for any other operator, or for an operator
  /// that cannot be used with `null`.
  ///
  /// ```dart
  /// AppAmbitDb.from('users').whereOp('name', 'LIKE', 'A%');
  /// ```
  DbQueryBuilder<T> whereOp(String column, String op, Object? value) {
    final upper = op.toUpperCase();
    if (!_allowedOps.contains(upper)) {
      throw ArgumentError('Operator not allowed: $op');
    }
    if (value == null) {
      final rewritten = (upper == '=' || upper == 'IS')
          ? 'IS NULL'
          : (upper == '!=' || upper == '<>' || upper == 'IS NOT')
          ? 'IS NOT NULL'
          : throw ArgumentError("Operator '$op' cannot be used with null");
      _whereClauses.add('${_quoteId(column)} $rewritten');
    } else {
      _whereClauses.add('${_quoteId(column)} $upper ?');
      _whereParams.add(value);
    }
    return this;
  }

  /// Keeps rows whose [column] is one of [values].
  ///
  /// An empty [values] list matches no rows.
  DbQueryBuilder<T> whereIn(String column, List<Object?> values) {
    if (values.isEmpty) {
      _whereClauses.add('1 = 0');
      return this;
    }
    final placeholders = values.map((_) => '?').join(', ');
    _whereClauses.add('${_quoteId(column)} IN ($placeholders)');
    _whereParams.addAll(values);
    return this;
  }

  /// Sorts results by [column], smallest first.
  ///
  /// Replaces any earlier ordering.
  DbQueryBuilder<T> orderBy(String column) {
    _orderByCol = column;
    _orderByDesc = false;
    return this;
  }

  /// Sorts results by [column], largest first.
  ///
  /// Replaces any earlier ordering.
  DbQueryBuilder<T> orderByDesc(String column) {
    _orderByCol = column;
    _orderByDesc = true;
    return this;
  }

  /// Returns at most [n] rows.
  DbQueryBuilder<T> limit(int n) {
    _limitVal = n;
    return this;
  }

  /// Skips the first [n] rows. Usually combined with [limit] for paging.
  DbQueryBuilder<T> offset(int n) {
    _offsetVal = n;
    return this;
  }

  /// Runs the query and returns every matching row.
  ///
  /// Throws a [StateError] if the database returns an error, or if this
  /// builder has already run.
  Future<List<T>> get() async {
    _ensureNotConsumed();
    final sql = _buildSelectSql();
    final raw = await AppAmbitSdkFlutterPlatform.instance.dbExecute(
      sql,
      _whereParams.isEmpty ? null : List.of(_whereParams),
    );
    final result = DbResult.fromMap(raw);
    if (result.hasError) throw StateError(result.error!);
    final maps = result.toMaps();
    if (_fromRow != null) return maps.map(_fromRow).toList();
    return maps as List<T>;
  }

  /// Runs the query and returns the first matching row, or `null` when
  /// there is none.
  ///
  /// Overrides any [limit] with 1. Throws a [StateError] if the database
  /// returns an error, or if this builder has already run.
  Future<T?> first() async {
    _ensureNotConsumed();
    final sql = _buildSelectSql(overrideLimit: 1);
    final raw = await AppAmbitSdkFlutterPlatform.instance.dbExecute(
      sql,
      _whereParams.isEmpty ? null : List.of(_whereParams),
    );
    final result = DbResult.fromMap(raw);
    if (result.hasError) throw StateError(result.error!);
    final maps = result.toMaps();
    if (maps.isEmpty) return null;
    if (_fromRow != null) return _fromRow(maps.first);
    return maps.first as T?;
  }

  /// Returns how many rows match the `where` conditions.
  ///
  /// Ignores [select], ordering, [limit] and [offset]. Throws a
  /// [StateError] if the database returns an error, or if this builder has
  /// already run.
  Future<int> count() async {
    _ensureNotConsumed();
    final sb = StringBuffer('SELECT COUNT(*) FROM ${_quoteId(_table)}');
    if (_whereClauses.isNotEmpty) sb.write(' WHERE ${_joinConditions()}');
    final raw = await AppAmbitSdkFlutterPlatform.instance.dbExecute(
      sb.toString(),
      _whereParams.isEmpty ? null : List.of(_whereParams),
    );
    final result = DbResult.fromMap(raw);
    if (result.hasError) throw StateError(result.error!);
    if (result.rows.isEmpty) return 0;
    final val = result.rows.first.firstOrNull;
    if (val == null) return 0;
    if (val is int) return val;
    return int.tryParse(val.toString()) ?? 0;
  }

  /// Inserts one row into the table, with [data] mapping column names to
  /// values.
  ///
  /// Database errors are returned in the [DbResult], not thrown. Throws an
  /// [ArgumentError] if [data] is empty, and a [StateError] if this builder
  /// has already run.
  ///
  /// ```dart
  /// await AppAmbitDb.from('users').insert({'name': 'Ada', 'age': 36});
  /// ```
  Future<DbResult> insert(Map<String, Object?> data) async {
    _ensureNotConsumed();
    if (data.isEmpty) throw ArgumentError('data cannot be empty');
    final cols = data.keys.toList();
    final colList = cols.map(_quoteId).join(', ');
    final placeholders = cols.map((_) => '?').join(', ');
    final sql =
        'INSERT INTO ${_quoteId(_table)} ($colList) VALUES ($placeholders)';
    final raw = await AppAmbitSdkFlutterPlatform.instance.dbExecute(
      sql,
      cols.map((c) => data[c]).toList(),
    );
    return DbResult.fromMap(raw);
  }

  /// Sets the columns in [data] to their new values on every row that
  /// matches the `where` conditions.
  ///
  /// At least one `where` condition is required, so a forgotten filter
  /// cannot change the whole table: without one this throws a [StateError].
  /// To update every row on purpose, use [AppAmbitDb.execute]. Database
  /// errors are returned in the [DbResult], not thrown.
  Future<DbResult> update(Map<String, Object?> data) async {
    _ensureNotConsumed();
    if (_whereClauses.isEmpty) {
      throw StateError(
        'update() without where() would affect all rows. Use AppAmbitDb.execute() for intentional full-table updates.',
      );
    }
    final cols = data.keys.toList();
    final setClauses = cols.map((c) => '${_quoteId(c)} = ?').join(', ');
    final sql =
        'UPDATE ${_quoteId(_table)} SET $setClauses WHERE ${_joinConditions()}';
    final params = [...cols.map((c) => data[c]), ..._whereParams];
    final raw = await AppAmbitSdkFlutterPlatform.instance.dbExecute(
      sql,
      params,
    );
    return DbResult.fromMap(raw);
  }

  /// Deletes every row that matches the `where` conditions.
  ///
  /// At least one `where` condition is required, so a forgotten filter
  /// cannot empty the table: without one this throws a [StateError]. To
  /// delete every row on purpose, use [AppAmbitDb.execute]. Database errors
  /// are returned in the [DbResult], not thrown.
  Future<DbResult> delete() async {
    _ensureNotConsumed();
    if (_whereClauses.isEmpty) {
      throw StateError(
        'delete() without where() would delete all rows. Use AppAmbitDb.execute() for intentional full-table deletes.',
      );
    }
    final sql = 'DELETE FROM ${_quoteId(_table)} WHERE ${_joinConditions()}';
    final raw = await AppAmbitSdkFlutterPlatform.instance.dbExecute(
      sql,
      _whereParams.isEmpty ? null : List.of(_whereParams),
    );
    return DbResult.fromMap(raw);
  }

  String _buildSelectSql({int overrideLimit = -1}) {
    final cols = _selected.isEmpty ? '*' : _selected.map(_quoteId).join(', ');
    final sb = StringBuffer('SELECT $cols FROM ${_quoteId(_table)}');
    if (_whereClauses.isNotEmpty) sb.write(' WHERE ${_joinConditions()}');
    if (_orderByCol != null) {
      sb.write(' ORDER BY ${_quoteId(_orderByCol!)}');
      if (_orderByDesc) sb.write(' DESC');
    }
    final effLimit = overrideLimit > 0 ? overrideLimit : _limitVal;
    if (effLimit >= 0) sb.write(' LIMIT $effLimit');
    if (_offsetVal >= 0) sb.write(' OFFSET $_offsetVal');
    return sb.toString();
  }

  String _joinConditions() => _whereClauses.join(' AND ');

  void _ensureNotConsumed() {
    if (_consumed) {
      throw StateError(
        'DbQueryBuilder already executed. Create a new builder via AppAmbitDb.from().',
      );
    }
    _consumed = true;
  }

  static String _quoteId(String name) {
    if (name.isEmpty) throw ArgumentError('Identifier cannot be empty');
    return '"${name.replaceAll('"', '""')}"';
  }
}

/// Entry point for the cloud database linked to your AppAmbit app.
///
/// See the library overview for examples.
class AppAmbitDb {
  AppAmbitDb._();

  static void _ensureRegistered() {
    impl.registerMethodChannelImplementation();
  }

  /// Runs one SQL statement, with `?` placeholders bound to [params] in
  /// order.
  ///
  /// Use it for anything the query builder does not cover, such as joins,
  /// DDL, or updating every row of a table. Database errors are returned in
  /// the [DbResult], not thrown.
  ///
  /// ```dart
  /// final result = await AppAmbitDb.execute(
  ///   'UPDATE users SET active = ? WHERE last_seen < ?',
  ///   [0, '2025-01-01'],
  /// );
  /// if (result.hasError) print(result.error);
  /// ```
  static Future<DbResult> execute(String sql, [List<Object?>? params]) async {
    _ensureRegistered();
    final raw = await AppAmbitSdkFlutterPlatform.instance.dbExecute(
      sql,
      params,
    );
    return DbResult.fromMap(raw);
  }

  /// Runs several statements in one round trip, without a transaction.
  ///
  /// Usually returns one [DbResult] per statement, in order. If the whole
  /// call fails, for example when the device is offline, it returns a single
  /// [DbResult] with the error instead. Check the length before reading
  /// results by index.
  ///
  /// Statements are independent, so one failing does not undo the others.
  /// Use [batchInTransaction] when they must succeed or fail together.
  static Future<List<DbResult>> batch(List<DbStatement> statements) async {
    _ensureRegistered();
    final maps = await AppAmbitSdkFlutterPlatform.instance.dbBatch(
      statements.map((s) => s.toMap()).toList(),
      inTransaction: false,
    );
    return maps.map(DbResult.fromMap).toList();
  }

  /// Runs several statements in one round trip, inside a single
  /// transaction, so either all of them take effect or none do.
  ///
  /// Usually returns one [DbResult] per statement, in order. If the whole
  /// call fails, for example when the device is offline, it returns a single
  /// [DbResult] with the error instead. Check the length before reading
  /// results by index.
  ///
  /// ```dart
  /// await AppAmbitDb.batchInTransaction([
  ///   DbStatement.of('UPDATE accounts SET balance = balance - ? WHERE id = ?', [50, 1]),
  ///   DbStatement.of('UPDATE accounts SET balance = balance + ? WHERE id = ?', [50, 2]),
  /// ]);
  /// ```
  static Future<List<DbResult>> batchInTransaction(
    List<DbStatement> statements,
  ) async {
    _ensureRegistered();
    final maps = await AppAmbitSdkFlutterPlatform.instance.dbBatch(
      statements.map((s) => s.toMap()).toList(),
      inTransaction: true,
    );
    return maps.map(DbResult.fromMap).toList();
  }

  /// Starts a [DbQueryBuilder] on [table] that returns rows as maps from
  /// column name to value.
  static DbQueryBuilder<Map<String, dynamic>> from(String table) {
    _ensureRegistered();
    return DbQueryBuilder<Map<String, dynamic>>._(table);
  }

  /// Starts a [DbQueryBuilder] on [table] that converts each row to a [T]
  /// with [fromRow].
  ///
  /// ```dart
  /// final users = await AppAmbitDb.fromMapped(
  ///   'users',
  ///   fromRow: (row) => User(id: row['id'] as int, name: row['name'] as String),
  /// ).get();
  /// ```
  static DbQueryBuilder<T> fromMapped<T>(
    String table, {
    required T Function(Map<String, dynamic>) fromRow,
  }) {
    _ensureRegistered();
    return DbQueryBuilder<T>._(table, fromRow: fromRow);
  }
}
