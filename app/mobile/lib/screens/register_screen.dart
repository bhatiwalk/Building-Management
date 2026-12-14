import 'package:material_ui/material_ui.dart';

import '../core/api_exception.dart';
import '../core/app_session.dart';
import '../core/app_theme.dart';
import '../widgets/primary_button.dart';

/// New flat member registration. The admin approves the request.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _members = TextEditingController();
  final TextEditingController _emergency = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  List<String> _flats = const <String>[];
  String? _flat;
  bool _busy = false;
  bool _done = false;
  String _doneText = '';
  String? _formError;
  Map<String, String> _fieldErrors = const <String, String>{};

  @override
  void initState() {
    super.initState();
    _loadFlats();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _members.dispose();
    _emergency.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _loadFlats() async {
    try {
      final data = await AppSession.api.get('/api/public/flats');
      final flats = ((data['flats'] as List?) ?? const <dynamic>[])
          .whereType<Map>()
          .map((row) => '${row['flatNumber']}')
          .toList();
      if (!mounted) return;
      setState(() => _flats = flats);
    } on ApiException {
      if (!mounted) return;
      setState(() => _formError = 'Cannot load the flat list. Check the server.');
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final errors = <String, String>{};
    if (_name.text.trim().isEmpty) errors['fullName'] = 'Write your full name';
    if (_email.text.trim().isEmpty) {
      errors['email'] = 'Email is required';
    } else if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_email.text.trim())) {
      errors['email'] = 'Enter a valid email';
    }
    if (_phone.text.trim().isEmpty) errors['phone'] = 'Phone number is required';
    if (_flat == null) errors['flatNumber'] = 'Choose your flat';
    if (_password.text.length < 8) errors['password'] = 'Use at least 8 characters';
    if (_confirm.text != _password.text) errors['confirm'] = 'Passwords do not match';

    if (errors.isNotEmpty) {
      setState(() {
        _fieldErrors = errors;
        _formError = null;
      });
      return;
    }

    setState(() {
      _busy = true;
      _fieldErrors = const <String, String>{};
      _formError = null;
    });

    try {
      final result = await AppSession.api.post(
        '/api/auth/register',
        body: <String, dynamic>{
          'fullName': _name.text.trim(),
          'email': _email.text.trim(),
          'phone': _phone.text.trim(),
          'flatNumber': _flat,
          'members': _members.text.trim(),
          'emergencyContact': _emergency.text.trim(),
          'password': _password.text,
        },
      );

      if (!mounted) return;
      setState(() {
        _busy = false;
        _done = true;
        _doneText = '${result['message'] ?? 'Your request is sent. The building owner will approve it soon.'}';
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _fieldErrors = error.fieldErrors;
        if (error.fieldErrors.isEmpty) _formError = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Create account', style: TextStyle(fontSize: 16)),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: _done ? _doneView() : _formView(),
        ),
      ),
    );
  }

  Widget _doneView() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const Icon(Icons.check_circle_rounded, size: 56, color: AppColors.greenInk),
          const SizedBox(height: 14),
          const Text('Request sent', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(
            _doneText,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.muted, height: 1.5),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Back to login',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _formView() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        const Text(
          'New flat member registration',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'The building owner checks your request. You can log in after approval.',
          style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.5),
        ),
        const SizedBox(height: 16),
        _field('Full name', _name, error: _fieldErrors['fullName']),
        _field('Email', _email, error: _fieldErrors['email'], keyboard: TextInputType.emailAddress),
        _field('Phone number', _phone, error: _fieldErrors['phone'], keyboard: TextInputType.phone),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: DropdownButtonFormField<String>(
            initialValue: _flat,
            decoration: InputDecoration(
              labelText: 'Your flat',
              errorText: _fieldErrors['flatNumber'],
            ),
            items: _flats
                .map((flat) => DropdownMenuItem<String>(value: flat, child: Text('Flat $flat')))
                .toList(),
            onChanged: (value) => setState(() => _flat = value),
          ),
        ),
        Row(
          children: <Widget>[
            Expanded(child: _field('Family members', _members, keyboard: TextInputType.number)),
            const SizedBox(width: 10),
            Expanded(child: _field('Emergency contact', _emergency, keyboard: TextInputType.phone)),
          ],
        ),
        _field('Password', _password, error: _fieldErrors['password'], obscure: true),
        _field('Repeat password', _confirm, error: _fieldErrors['confirm'], obscure: true),
        if (_formError != null) ...<Widget>[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.roseBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _formError!,
              style: const TextStyle(fontSize: 12.5, color: AppColors.roseInk),
            ),
          ),
          const SizedBox(height: 12),
        ],
        PrimaryButton(
          label: 'Create account',
          busy: _busy,
          busyLabel: 'Sending…',
          onPressed: _submit,
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('I already have a login'),
          ),
        ),
      ],
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    String? error,
    bool obscure = false,
    TextInputType? keyboard,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboard,
        decoration: InputDecoration(labelText: label, errorText: error),
      ),
    );
  }
}
