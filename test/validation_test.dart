import 'package:cookmate/validation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, String> errorsFor(
    Map<String, String> values, {
    List<FieldSpec> fields = recipeFormFields,
    Map<String, String> extra = const {},
    Map<String, String> serverErrors = const {},
  }) => validateFields(
    values: values,
    fields: fields,
    extra: extra,
    serverErrors: serverErrors,
  );

  Map<String, String> validRecipe() => {
    'title': 'Mango Lassi',
    'category': 'Dessert',
    'time': '10',
    'servings': '2',
    'difficulty': 'Easy',
    'ingredients': '1 cup yogurt\n1 mango',
    'steps': 'Blend everything.',
    'photo': '',
  };

  test('valid recipe has no errors', () {
    expect(errorsFor(validRecipe()), isEmpty);
  });

  test('required recipe messages match the site', () {
    final errors = errorsFor({});
    expect(errors['title'], 'Enter your recipe title.');
    expect(errors['category'], 'Select your category.');
    expect(errors['time'], 'Enter your cooking time.');
    expect(errors['servings'], 'Enter your number of servings.');
    expect(errors['difficulty'], 'Select your difficulty.');
    expect(errors['ingredients'], 'Enter the ingredients.');
    expect(errors['steps'], 'Enter the cooking instructions.');
    expect(errors.containsKey('photo'), isFalse);
  });

  test('number, length and email rules', () {
    final values = validRecipe()
      ..['time'] = '601'
      ..['servings'] = '12.5'
      ..['title'] = 'x' * 81
      ..['ingredients'] = 'y' * 3001;
    final errors = errorsFor(values);
    expect(errors['time'], 'Enter a whole number from 1 to 600.');
    expect(errors['servings'], 'Enter a whole number from 1 to 30.');
    expect(errors['title'], 'Use no more than 80 characters.');
    expect(errors['ingredients'], 'Use no more than 3000 characters.');

    final login = errorsFor({
      'email': 'not-an-email',
      'password': '12345',
    }, fields: loginFields);
    expect(
      login['email'],
      'Enter a valid email address, such as name@example.com.',
    );
    expect(login['password'], 'Use at least 6 characters.');

    final signup = errorsFor({
      'name': '',
      'email': '',
      'password': '',
      'repeat': '',
    }, fields: signUpFields);
    expect(signup['name'], 'Enter your name.');
    expect(signup['email'], 'Enter your email address.');
    expect(signup['password'], 'Enter your password.');
    expect(signup['repeat'], 'Enter your password confirmation.');
  });

  test(
    'extra and server errors are kept unless the field itself is invalid',
    () {
      final values = validRecipe()..['title'] = '';
      final errors = errorsFor(
        values,
        extra: {
          'photo': 'Choose a JPEG, PNG or WebP image no larger than 1 MB.',
          'repeat': 'Passwords do not match. Re-enter the same password.',
        },
        serverErrors: {
          'email': 'This email already has an account on this browser.',
        },
      );
      expect(
        errors['photo'],
        'Choose a JPEG, PNG or WebP image no larger than 1 MB.',
      );
      expect(
        errors['repeat'],
        'Passwords do not match. Re-enter the same password.',
      );
      expect(
        errors['email'],
        'This email already has an account on this browser.',
      );
      expect(errors['title'], 'Enter your recipe title.');
    },
  );

  test('whole numbers in scientific or decimal form pass like JS Number', () {
    expect(
      fieldMessage(
        const FieldSpec(
          id: 'time',
          name: 'cooking time',
          required: true,
          numberMin: 1,
          numberMax: 600,
        ),
        '5.0',
      ),
      isNull,
    );
    expect(
      fieldMessage(
        const FieldSpec(
          id: 'time',
          name: 'cooking time',
          required: true,
          numberMin: 1,
          numberMax: 600,
        ),
        '0',
      ),
      'Enter a whole number from 1 to 600.',
    );
    expect(
      fieldMessage(
        const FieldSpec(
          id: 'time',
          name: 'cooking time',
          required: true,
          numberMin: 1,
          numberMax: 600,
        ),
        'abc',
      ),
      'Enter a whole number from 1 to 600.',
    );
  });
}
