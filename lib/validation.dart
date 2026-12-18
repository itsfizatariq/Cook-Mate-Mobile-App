class FieldSpec {
  const FieldSpec({
    required this.id,
    required this.name,
    this.required = false,
    this.isSelect = false,
    this.isEmail = false,
    this.isPassword = false,
    this.minLength = 0,
    this.maxLength = 0,
    this.numberMin,
    this.numberMax,
  });

  final String id;
  final String name;
  final bool required;
  final bool isSelect;
  final bool isEmail;
  final bool isPassword;
  final int minLength;
  final int maxLength;
  final int? numberMin;
  final int? numberMax;
}

final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

String? fieldMessage(FieldSpec f, String value) {
  final text = f.isPassword ? value : value.trim();
  if (f.required && text.isEmpty) {
    final verb = f.isSelect ? 'Select' : 'Enter';
    final article =
        (f.name == 'ingredients' || f.name == 'cooking instructions')
        ? 'the'
        : 'your';
    return '$verb $article ${f.name}.';
  }
  if (f.isEmail && text.isNotEmpty && !_emailPattern.hasMatch(text)) {
    return 'Enter a valid email address, such as name@example.com.';
  }
  if (f.numberMin != null && f.numberMax != null) {
    final n = double.tryParse(text);
    if (n == null ||
        n != n.truncateToDouble() ||
        n < f.numberMin! ||
        n > f.numberMax!) {
      return 'Enter a whole number from ${f.numberMin} to ${f.numberMax}.';
    }
  }
  if (f.minLength > 0 && value.length < f.minLength) {
    return 'Use at least ${f.minLength} characters.';
  }
  if (f.maxLength > 0 && value.length > f.maxLength) {
    return 'Use no more than ${f.maxLength} characters.';
  }
  return null;
}

Map<String, String> validateFields({
  required Map<String, String> values,
  required List<FieldSpec> fields,
  Map<String, String> extra = const {},
  Map<String, String> serverErrors = const {},
}) {
  final errors = <String, String>{...extra, ...serverErrors};
  for (final f in fields) {
    final message = fieldMessage(f, values[f.id] ?? '');
    if (message != null) errors[f.id] = message;
  }
  return errors;
}

const List<FieldSpec> recipeFormFields = [
  FieldSpec(id: 'title', name: 'recipe title', required: true, maxLength: 80),
  FieldSpec(id: 'category', name: 'category', required: true, isSelect: true),
  FieldSpec(
    id: 'time',
    name: 'cooking time',
    required: true,
    numberMin: 1,
    numberMax: 600,
  ),
  FieldSpec(
    id: 'servings',
    name: 'number of servings',
    required: true,
    numberMin: 1,
    numberMax: 30,
  ),
  FieldSpec(
    id: 'difficulty',
    name: 'difficulty',
    required: true,
    isSelect: true,
  ),
  FieldSpec(
    id: 'ingredients',
    name: 'ingredients',
    required: true,
    maxLength: 3000,
  ),
  FieldSpec(
    id: 'steps',
    name: 'cooking instructions',
    required: true,
    maxLength: 6000,
  ),
  FieldSpec(id: 'photo', name: 'recipe photo'),
];

const List<FieldSpec> signUpFields = [
  FieldSpec(id: 'name', name: 'name', required: true, maxLength: 80),
  FieldSpec(id: 'email', name: 'email address', required: true, isEmail: true),
  FieldSpec(
    id: 'password',
    name: 'password',
    required: true,
    isPassword: true,
    minLength: 6,
  ),
  FieldSpec(
    id: 'repeat',
    name: 'password confirmation',
    required: true,
    isPassword: true,
  ),
];

const List<FieldSpec> loginFields = [
  FieldSpec(id: 'email', name: 'email address', required: true, isEmail: true),
  FieldSpec(
    id: 'password',
    name: 'password',
    required: true,
    isPassword: true,
    minLength: 6,
  ),
];

const FieldSpec profileNameField = FieldSpec(
  id: 'name',
  name: 'name',
  required: true,
  maxLength: 80,
);
