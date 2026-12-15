import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tp3_frontend/auth/auth_api.dart';

void main() {
  test(
    'updates the authenticated profile and parses its saved details',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.path, '/api/auth/profile');
        expect(request.headers['authorization'], 'Bearer test-token');
        expect(jsonDecode(request.body), {
          'name': 'Taylor Updated',
          'address': 'Paris',
          'latitude': 48.8566,
          'longitude': 2.3522,
          'password': 'new-password-123',
        });
        return http.Response(
          jsonEncode({
            'user': {
              'id': 'user-id',
              'name': 'Taylor Updated',
              'role': 'client',
              'address': 'Paris',
              'latitude': 48.8566,
              'longitude': 2.3522,
              'profileImageUrl': null,
            },
          }),
          200,
        );
      });
      final api = AuthApi(baseUrl: 'http://localhost/api', client: client);

      final user = await api.updateProfile(
        token: 'test-token',
        name: 'Taylor Updated',
        password: 'new-password-123',
        address: 'Paris',
        latitude: 48.8566,
        longitude: 2.3522,
      );

      expect(user.name, 'Taylor Updated');
      expect(user.address, 'Paris');
      expect(user.latitude, 48.8566);
      expect(user.longitude, 2.3522);
      expect(user.token, 'test-token');
      client.close();
    },
  );

  test(
    'uploads a profile image as an authenticated multipart request',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'PUT');
        expect(request.url.path, '/api/auth/profile/photo');
        expect(request.headers['authorization'], 'Bearer test-token');
        expect(
          request.headers['content-type'],
          startsWith('multipart/form-data; boundary='),
        );
        final body = latin1.decode(request.bodyBytes);
        expect(body, contains('name="photo"'));
        expect(body, contains('filename="avatar.png"'));
        return http.Response(
          jsonEncode({
            'user': {
              'id': 'user-id',
              'name': 'Taylor',
              'role': 'client',
              'address': '',
              'profileImageUrl': '/uploads/profile-pictures/avatar.png',
            },
          }),
          200,
        );
      });
      final api = AuthApi(baseUrl: 'http://localhost/api', client: client);

      final user = await api.uploadProfilePicture(
        token: 'test-token',
        filename: 'avatar.png',
        bytes: Uint8List.fromList([0x89, 0x50, 0x4e, 0x47]),
      );

      expect(user.profileImageUrl, '/uploads/profile-pictures/avatar.png');
      expect(
        api.profileImageUri(user.profileImageUrl!).toString(),
        'http://localhost/uploads/profile-pictures/avatar.png',
      );
      client.close();
    },
  );

  test('loads the current user with the existing bearer token', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/auth/me');
      expect(request.headers['authorization'], 'Bearer session-token');
      return http.Response(
        jsonEncode({
          'user': {'id': 'user-1', 'name': 'Client', 'role': 'client'},
        }),
        200,
      );
    });
    final api = AuthApi(
      baseUrl: 'https://pharmacy.example/api',
      client: client,
    );

    final user = await api.currentUser(token: 'session-token');

    expect(user.id, 'user-1');
    expect(user.name, 'Client');
    expect(user.role, 'client');
    expect(user.token, 'session-token');
    client.close();
  });

  test(
    'logout sends the bearer token and accepts a no-content response',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/auth/logout');
        expect(request.headers['authorization'], 'Bearer session-token');
        return http.Response('', 204);
      });
      final api = AuthApi(
        baseUrl: 'https://pharmacy.example/api',
        client: client,
      );

      await expectLater(api.logout(token: 'session-token'), completes);
      client.close();
    },
  );

  test(
    'logout reports a server failure instead of treating it as success',
    () async {
      final client = MockClient(
        (_) async => http.Response('{"error":"Session not found"}', 401),
      );
      final api = AuthApi(
        baseUrl: 'https://pharmacy.example/api',
        client: client,
      );

      await expectLater(
        api.logout(token: 'session-token'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.message,
            'message',
            'Session not found',
          ),
        ),
      );
      client.close();
    },
  );

  test('reports TLS handshake failures as an API error', () async {
    final client = MockClient(
      (_) async => throw const HandshakeException('untrusted local CA'),
    );
    final api = AuthApi(
      baseUrl: 'https://pharmacy.example/api',
      client: client,
    );

    await expectLater(
      api.login(email: 'client@example.com', password: 'password123'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          contains('server certificate could not be verified'),
        ),
      ),
    );
    client.close();
  });
}
