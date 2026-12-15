import 'package:flutter_test/flutter_test.dart';
import 'package:booking/services/auth_service.dart';

void main() {
  group('AuthService disconnected placeholder state', () {
    test('reports no active session when disconnected', () {
      expect(AuthService.instance.isLoggedIn, isFalse);
      expect(AuthService.instance.currentUserId, isNull);
      expect(AuthService.instance.cachedProfile, isNull);
    });

    test('login throws AuthDisconnectedException', () async {
      await expectLater(
        AuthService.instance.login('user@example.com', 'password123'),
        throwsA(isA<AuthDisconnectedException>()),
      );
    });

    test('registerUser throws AuthDisconnectedException', () async {
      await expectLater(
        AuthService.instance.registerUser(
          name: 'Test User',
          email: 'user@example.com',
          phoneNumber: '9876543210',
          password: 'password123',
        ),
        throwsA(isA<AuthDisconnectedException>()),
      );
    });

    test('sendPasswordReset throws AuthDisconnectedException', () async {
      await expectLater(
        AuthService.instance.sendPasswordReset('user@example.com'),
        throwsA(isA<AuthDisconnectedException>()),
      );
    });
  });
}
