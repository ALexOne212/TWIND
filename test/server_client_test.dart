import 'package:flutter_test/flutter_test.dart';
import 'package:rideon/core/services/server_client.dart';

void main() {
  test('missing or insecure configuration never initialises the SDK', () async {
    var called = false;
    Future<void> init(String _, String _) async => called = true;
    expect(await ServerClient.initialise(url: '', anonKey: '', initialiseSdk: init), isFalse);
    expect(await ServerClient.initialise(url: 'http://example.org', anonKey: 'key', initialiseSdk: init), isFalse);
    expect(await ServerClient.initialise(url: 'https://user@example.org', anonKey: 'key', initialiseSdk: init), isFalse);
    expect(called, isFalse);
  });

  test('SDK success and failure are returned without breaking offline mode', () async {
    expect(await ServerClient.initialise(url: 'https://example.org', anonKey: 'key', initialiseSdk: (_, _) async {}), isTrue);
    expect(await ServerClient.initialise(url: 'https://example.org', anonKey: 'key', initialiseSdk: (_, _) async => throw StateError('offline')), isFalse);
  });
}
