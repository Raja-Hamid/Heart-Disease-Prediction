/// One input of the prediction form.
///
/// [key] and the limits must match `HeartData` in the backend's main.py, and
/// the option codes must match heart.csv.
class HeartField {
  const HeartField.number(
    this.key,
    this.label, {
    required this.min,
    required this.max,
    this.unit,
    this.isDecimal = false,
  }) : options = null,
       hint = null;

  const HeartField.choice(
    this.key,
    this.label,
    Map<int, String> this.options, {
    this.hint,
  }) : min = 0,
       max = 0,
       unit = null,
       isDecimal = false;

  final String key;
  final String label;
  final int min;
  final int max;
  final String? unit;
  final bool isDecimal;

  /// Code to description, or null for a typed number.
  final Map<int, String>? options;

  /// Detail shown under a choice, where long text can wrap.
  final String? hint;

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

const heartFields = [
  HeartField.number('age', 'Age', min: 18, max: 100, unit: 'years'),
  HeartField.choice('sex', 'Sex', {0: 'Female', 1: 'Male'}),
  HeartField.choice('cp', 'Chest pain', {
    0: 'Typical angina',
    1: 'Atypical angina',
    2: 'Non-anginal pain',
    3: 'No chest pain',
  }),
  HeartField.number(
    'trestbps',
    'Resting blood pressure',
    min: 70,
    max: 250,
    unit: 'mm Hg',
  ),
  HeartField.number('chol', 'Cholesterol', min: 100, max: 600, unit: 'mg/dl'),
  HeartField.choice(
    'fbs',
    'High fasting sugar',
    _noYes,
    hint: 'Fasting blood sugar over 120 mg/dl',
  ),
  HeartField.choice('restecg', 'Resting ECG', {
    0: 'Normal',
    1: 'ST-T wave abnormality',
    2: 'Left ventricular hypertrophy',
  }),
  HeartField.number(
    'thalach',
    'Maximum heart rate',
    min: 60,
    max: 220,
    unit: 'bpm',
  ),
  HeartField.choice(
    'exang',
    'Exercise angina',
    _noYes,
    hint: 'Chest pain brought on by exercise',
  ),
  HeartField.number(
    'oldpeak',
    'ST depression',
    min: 0,
    max: 10,
    unit: 'mm',
    isDecimal: true,
  ),
  HeartField.choice('slope', 'ST segment slope', {
    0: 'Upsloping',
    1: 'Flat',
    2: 'Downsloping',
  }, hint: 'At peak exercise'),
  HeartField.choice('ca', 'Major vessels', {
    0: '0',
    1: '1',
    2: '2',
    3: '3',
  }, hint: 'Number seen on fluoroscopy'),
  HeartField.choice('thal', 'Thallium stress test', {
    0: 'Normal',
    1: 'Fixed defect',
    2: 'Reversible defect',
  }),
];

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
