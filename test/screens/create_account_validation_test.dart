import 'package:flutter_test/flutter_test.dart';
import 'package:project/helper/utils/generalImports.dart';

void main() {
  group('Create Account Email Validation Logic', () {
    bool canRegister({
      required String name,
      required String phone,
      required String email,
      required bool emailRequired,
      required bool phoneRequired,
      required bool passwordShown,
      String password = '',
      String confirmPassword = '',
    }) {
      final bool nameOk = name.trim().isNotEmpty;
      final bool phoneOk = !phoneRequired || phone.trim().isNotEmpty;
      final String emailText = email.trim();
      final bool emailOk = emailRequired
          ? emailValidation(emailText) == null
          : optionalEmailValidation(emailText) == null;
      final bool passwordOk = !passwordShown ||
          (password.isNotEmpty && confirmPassword.isNotEmpty);

      return nameOk && phoneOk && emailOk && passwordOk;
    }

    test('mobile registration with empty optional email allows submission', () {
      expect(
        canRegister(
          name: 'John Doe',
          phone: '9876543210',
          email: '',
          emailRequired: false,
          phoneRequired: true,
          passwordShown: false,
        ),
        isTrue,
      );
    });

    test('mobile registration with invalid optional email disables submission', () {
      expect(
        canRegister(
          name: 'John Doe',
          phone: '9876543210',
          email: 'invalid-email',
          emailRequired: false,
          phoneRequired: true,
          passwordShown: false,
        ),
        isFalse,
      );

      expect(
        canRegister(
          name: 'John Doe',
          phone: '9876543210',
          email: 'user@',
          emailRequired: false,
          phoneRequired: true,
          passwordShown: false,
        ),
        isFalse,
      );
    });

    test('mobile registration with valid optional email allows submission', () {
      expect(
        canRegister(
          name: 'John Doe',
          phone: '9876543210',
          email: 'john@example.com',
          emailRequired: false,
          phoneRequired: true,
          passwordShown: false,
        ),
        isTrue,
      );
    });

    test('email registration requires valid email', () {
      expect(
        canRegister(
          name: 'John Doe',
          phone: '',
          email: '',
          emailRequired: true,
          phoneRequired: false,
          passwordShown: false,
        ),
        isFalse,
      );

      expect(
        canRegister(
          name: 'John Doe',
          phone: '',
          email: 'john@example.com',
          emailRequired: true,
          phoneRequired: false,
          passwordShown: false,
        ),
        isTrue,
      );
    });
  });
}
