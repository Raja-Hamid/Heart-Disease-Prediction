/// One input of the prediction form.
///
/// [key] and the limits must match `HeartData` in the backend's main.py, and
/// the option codes must match heart.csv.
class HeartField {
  const HeartField.number(
    this.key,
    this.label,
    this.question, {
    required this.min,
    required this.max,
    this.unit,
    this.isDecimal = false,
    this.hint,
  }) : options = null,
       details = const {};

  const HeartField.choice(
    this.key,
    this.label,
    this.question,
    Map<int, String> this.options, {
    this.hint,
    this.details = const {},
  }) : min = 0,
       max = 0,
       unit = null,
       isDecimal = false;

  final String key;
  final String label;
  final String question;
  final int min;
  final int max;
  final String? unit;
  final bool isDecimal;

  /// Code to description, or null for a typed number.
  final Map<int, String>? options;

  /// What the field means, in plain words.
  final String? hint;

  /// What an option means, for those that need it.
  final Map<int, String> details;

  /// A value as a person would read it.
  String describe(num value) => options?[value] ?? '$value $unit';

  static final _whole = RegExp(r'^\d+$');
  static final _decimal = RegExp(r'^(\d+\.?\d*|\.\d+)$');

  /// The typed number, or null if it is not a valid number in range.
  num? parse(String? text) {
    final value = (text ?? '').trim().replaceAll(',', '.');
    if (!(isDecimal ? _decimal : _whole).hasMatch(value)) return null;
    final number = isDecimal ? double.parse(value) : int.tryParse(value);
    if (number == null || number < min || number > max) return null;
    return number;
  }

  String? validate(String? text) {
    if (text == null || text.trim().isEmpty) return 'Enter a value';
    if (parse(text) != null) return null;
    return isDecimal
        ? 'Enter a number from $min to $max'
        : 'Enter a whole number from $min to $max';
  }
}

const _noYes = {0: 'No', 1: 'Yes'};

/// A part of the form, with the results that come from the same place.
class HeartSection {
  const HeartSection(this.title, this.source, this.fields);

  final String title;
  final String source;
  final List<HeartField> fields;
}

const heartSections = [
  HeartSection('About you', 'Your age, sex and any chest pain', [
    HeartField.number(
      'age',
      'Age',
      'How old are you?',
      min: 18,
      max: 100,
      unit: 'years',
    ),
    HeartField.choice('sex', 'Sex', 'What is your sex?', {
      0: 'Female',
      1: 'Male',
    }),
    HeartField.choice(
      'cp',
      'Chest pain',
      'What kind of chest pain do you get?',
      {
        0: 'Typical angina',
        1: 'Atypical angina',
        2: 'Non-anginal pain',
        3: 'No chest pain',
      },
      details: {
        0: 'All three signs: pressure behind the breastbone, brought on by effort, eased by rest',
        1: 'Two of those three signs',
        2: 'One or none of those three signs',
      },
    ),
  ]),
  HeartSection('Check-up', 'Blood pressure, a blood test and a resting ECG', [
    HeartField.number(
      'trestbps',
      'Resting blood pressure',
      'What is your resting blood pressure?',
      min: 70,
      max: 250,
      unit: 'mm Hg',
      hint: 'The upper (systolic) number',
    ),
    HeartField.number(
      'chol',
      'Cholesterol',
      'What is your cholesterol level?',
      min: 100,
      max: 600,
      unit: 'mg/dl',
      hint: 'Total cholesterol in the blood',
    ),
    HeartField.choice(
      'fbs',
      'High fasting sugar',
      'Is your fasting blood sugar over 120 mg/dl?',
      _noYes,
    ),
    HeartField.choice(
      'restecg',
      'Resting ECG',
      'What did your resting ECG show?',
      {
        0: 'Normal',
        1: 'ST-T wave abnormality',
        2: 'Left ventricular hypertrophy',
      },
      hint: 'The heart’s electrical activity at rest',
    ),
  ]),
  HeartSection('Exercise test', 'An ECG recorded while you exercise', [
    HeartField.number(
      'thalach',
      'Maximum heart rate',
      'What was your highest heart rate?',
      min: 60,
      max: 220,
      unit: 'bpm',
      hint: 'The peak during your exercise test',
    ),
    HeartField.choice(
      'exang',
      'Exercise angina',
      'Did exercise bring on chest pain?',
      _noYes,
    ),
    HeartField.number(
      'oldpeak',
      'ST depression',
      'How far did your ST segment drop?',
      min: 0,
      max: 10,
      unit: 'mm',
      isDecimal: true,
      hint: 'ST depression: how much lower it was on exercise than at rest',
    ),
    HeartField.choice(
      'slope',
      'ST segment slope',
      'Which way did your ST segment slope?',
      {0: 'Upsloping', 1: 'Flat', 2: 'Downsloping'},
      hint: 'At peak exercise. It is the thick part of each drawing.',
    ),
  ]),
  HeartSection('Heart scans', 'Fluoroscopy and a thallium scan', [
    HeartField.choice(
      'ca',
      'Major vessels',
      'How many major vessels were coloured?',
      {0: '0', 1: '1', 2: '2', 3: '3'},
      hint:
          'On fluoroscopy, a moving X-ray of the heart. Use the number in your report.',
    ),
    HeartField.choice(
      'thal',
      'Thallium stress test',
      'What did your thallium scan show?',
      {0: 'Normal', 1: 'Fixed defect', 2: 'Reversible defect'},
      hint: 'Blood flow to the heart muscle',
      details: {
        1: 'Reduced flow both at rest and on exercise',
        2: 'Reduced flow on exercise only',
      },
    ),
  ]),
];

/// All 13 inputs, in the order of the form.
final heartFields = [for (final section in heartSections) ...section.fields];

const lowRiskSample = <String, num>{
  'age': 45,
  'sex': 0,
  'cp': 0,
  'trestbps': 120,
  'chol': 200,
  'fbs': 0,
  'restecg': 0,
  'thalach': 170,
  'exang': 0,
  'oldpeak': 0.5,
  'slope': 0,
  'ca': 0,
  'thal': 0,
};

const highRiskSample = <String, num>{
  'age': 68,
  'sex': 1,
  'cp': 3,
  'trestbps': 160,
  'chol': 280,
  'fbs': 1,
  'restecg': 2,
  'thalach': 110,
  'exang': 1,
  'oldpeak': 3.5,
  'slope': 1,
  'ca': 2,
  'thal': 2,
};
