import 'package:riverpod/misc.dart';
import 'package:riverpod/riverpod.dart';

/// A testing utility which creates a [ProviderContainer] and automatically
/// disposes it at the end of the test.
///
/// Automatic retries of failing providers are turned off, so a failing
/// provider fails the test right away, just like it fails the CLI.
ProviderContainer createContainer({
  ProviderContainer? parent,
  List<Override> overrides = const [],
  List<ProviderObserver>? observers,
}) {
  return ProviderContainer.test(
    parent: parent,
    overrides: overrides,
    observers: observers,
    retry: (_, _) => null,
  );
}
