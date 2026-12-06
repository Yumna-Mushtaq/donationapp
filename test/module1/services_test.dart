import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:donationapp/module1_auth/repositories/auth_repository.dart';
import 'package:donationapp/module1_auth/repositories/ngo_repository.dart';
import 'package:donationapp/module1_auth/services/auth_service.dart';
import 'package:donationapp/module1_auth/services/ngo_service.dart';
class _Auth extends Mock implements AuthRepository {}
class _Ngo extends Mock implements NgoRepository {}
void main() {
  test('auth service forwards login and registration', () async {
    final repo = _Auth();
    when(() => repo.signIn('person@example.com', 'secret')).thenAnswer((_) async => {'role': 'donor'});
    when(() => repo.register(any(), 'secret')).thenAnswer((_) async {});
    final service = AuthService(repo);
    expect((await service.login('person@example.com', 'secret'))['role'], 'donor');
    await service.register({'role': 'donor'}, 'secret');
    verify(() => repo.signIn('person@example.com', 'secret')).called(1);
    verify(() => repo.register(any(), 'secret')).called(1);
  });
  test('NGO service decides approval and validates causes', () async {
    final repo = _Ngo();
    when(() => repo.setApproval('ngo-1', 'approved')).thenAnswer((_) async {});
    when(() => repo.addCause('Health')).thenAnswer((_) async {});
    final service = NgoService(repo);
    await service.decide('ngo-1', true);
    await service.addCause(' Health ');
    verify(() => repo.setApproval('ngo-1', 'approved')).called(1);
    verify(() => repo.addCause('Health')).called(1);
    await expectLater(service.addCause(' '), throwsA(isA<Exception>()));
  });
}
