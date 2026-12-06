import 'package:flutter/material.dart';
import 'exceptions.dart';

/// Shared palette and reusable UI for the app.
const teal = Color(0xFF087F70);
/// Dark teal accent.
const darkTeal = Color(0xFF055C51);
/// Main scaffold background.
const pageBg = Color(0xFFF5F7F7);
/// Success status color.
const green = Color(0xFF1E8E5A);
/// Pending status color.
const amber = Color(0xFFD97706);
/// Rejected status color.
const red = Color(0xFFDC2626);
/// Informational status color.
const blue = Color(0xFF2563EB);

/// Material 3 application theme.
final appTheme = ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: pageBg,
  colorScheme: ColorScheme.fromSeed(seedColor: teal).copyWith(primary: teal),
  appBarTheme: const AppBarTheme(backgroundColor: pageBg, foregroundColor: Colors.black),
  cardTheme: CardThemeData(
    color: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: Color(0xFFE2E8E8)),
      borderRadius: BorderRadius.circular(14),
    ),
  ),
  inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
);

/// Shows an app exception message or a safe generic error.
void showError(BuildContext context, Object error) {
  final text = error is AppException ? error.message : 'Something went wrong. Please try again.';
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

/// Shared loading, empty, and retryable error states for lists.
class LoadState<T> extends StatelessWidget {
  /// Creates a state widget for a future-backed list.
  const LoadState({super.key, required this.future, required this.builder,
    required this.retry, this.isEmpty, this.emptyMessage = 'Nothing here yet.'});
  /// Future that loads the screen data.
  final Future<T> future;
  /// Builds the loaded state.
  final Widget Function(T data) builder;
  /// Retry callback shown after errors.
  final VoidCallback retry;
  /// Optional empty-state predicate.
  final bool Function(T data)? isEmpty;
  /// Message shown for empty data.
  final String emptyMessage;
  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        final error = snapshot.error;
        final message = error is AppException ? error.message : 'Could not load data.';
        return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(message), TextButton(onPressed: retry, child: const Text('Retry')),
        ]));
      }
      final data = snapshot.data as T;
      if (isEmpty?.call(data) ?? (data is List && data.isEmpty)) {
        return Center(child: Text(emptyMessage));
      }
      return builder(data);
    },
  );
}

/// Formats amounts as Pakistani rupees with grouping separators.
String formatPkr(num amount) {
  final digits = amount.round().toString();
  final grouped = digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return 'PKR $grouped';
}
