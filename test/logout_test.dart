import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentflow_tenant/core/api/api_client.dart';
import 'package:rentflow_tenant/core/auth/auth_repository.dart';

import 'auth_interceptor_test.dart'
    show InMemoryTokenStore, ScriptedAdapter, jsonResponse;

void main() {
  (AuthRepository, InMemoryTokenStore, ScriptedAdapter) build(
    int status, {
    String? refreshToken = 'refresh-1',
  }) {
    final store = InMemoryTokenStore(
      accessToken: 'access-1',
      refreshToken: refreshToken,
    );
    final adapter = ScriptedAdapter(
      (_) async => jsonResponse(status, {'ok': status == 200}),
    );
    final Dio dio = buildDio(tokenStore: store, baseUrl: 'http://gateway.test')
      ..httpClientAdapter = adapter;
    return (AuthRepository(dio: dio, tokenStore: store), store, adapter);
  }

  test('signing out names the session to end and forgets the tokens', () async {
    final (repository, store, adapter) = build(200);

    await repository.logout();

    expect(adapter.requests.single.uri.path, '/auth/logout');
    expect(adapter.requests.single.data, {'refresh_token': 'refresh-1'});
    expect(await store.readRefreshToken(), isNull);
  });

  test(
    'the tokens are forgotten when the server refuses, or there are none',
    () async {
      final (repository, store, _) = build(500);
      await repository.logout();
      expect(await store.readAccessToken(), isNull);

      final (signedOut, _, adapter) = build(200, refreshToken: null);
      await signedOut.logout();
      expect(adapter.requests.single.data, isEmpty);
    },
  );
}
