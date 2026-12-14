/// English and Marathi text for the tenant app.
class AppStrings {
  const AppStrings(this.language);

  final String language; // 'en' or 'mr'

  static const List<String> supported = <String>['en', 'mr'];

  bool get isMarathi => language == 'mr';

  static const Map<String, Map<String, String>> _all = <String, Map<String, String>>{
    'en': <String, String>{
      'appName': 'Sadguru Building Management',
      'tagline': 'One app for rent, flats, staff and repairs',
      'roleTag': 'FLAT MEMBER LOGIN',
      'email': 'Email / Username',
      'emailHint': 'name@example.com',
      'password': 'Password',
      'remember': 'Remember me',
      'forgot': 'Forgot password?',
      'forgotMessage': 'Ask the building owner to reset your password. Your email is your username.',
      'login': 'Login',
      'loggingIn': 'Checking…',
      'noLogin': 'No login yet? Ask your building owner to add you.',
      'footer': 'Secure login · Developed by Microkernel IT Services',
      'emailRequired': 'Email is required',
      'emailInvalid': 'Enter a valid email',
      'passwordRequired': 'Password is required',
      'showPassword': 'Show password',
      'hidePassword': 'Hide password',
      'hello': 'Hello',
      'rentThisMonth': 'Rent this month',
      'dueBy': 'Due by the 5th of this month',
      'paidOn': 'Paid on',
      'notices': 'Notices',
      'myComplaints': 'My complaints',
      'logout': 'Logout',
      'homeNext': 'Login works. The full home screen comes next.',
      'retry': 'Try again',
      'language': 'Language',
    },
    'mr': <String, String>{
      'appName': 'सद्गुरू बिल्डिंग मॅनेजमेंट',
      'tagline': 'भाडे, फ्लॅट, कर्मचारी आणि दुरुस्तीसाठी एकच ॲप',
      'roleTag': 'फ्लॅट सदस्य लॉगिन',
      'email': 'ईमेल / वापरकर्तानाव',
      'emailHint': 'name@example.com',
      'password': 'पासवर्ड',
      'remember': 'मला लक्षात ठेवा',
      'forgot': 'पासवर्ड विसरलात?',
      'forgotMessage': 'पासवर्ड बदलण्यासाठी इमारतीच्या मालकाला सांगा. तुमचा ईमेल हेच वापरकर्तानाव आहे.',
      'login': 'लॉगिन',
      'loggingIn': 'तपासत आहे…',
      'noLogin': 'लॉगिन नाही? इमारतीच्या मालकाला सांगा.',
      'footer': 'सुरक्षित लॉगिन · Microkernel IT Services',
      'emailRequired': 'ईमेल आवश्यक आहे',
      'emailInvalid': 'योग्य ईमेल टाका',
      'passwordRequired': 'पासवर्ड आवश्यक आहे',
      'showPassword': 'पासवर्ड दाखवा',
      'hidePassword': 'पासवर्ड लपवा',
      'hello': 'नमस्कार',
      'rentThisMonth': 'या महिन्याचे भाडे',
      'dueBy': 'या महिन्याच्या ५ तारखेपर्यंत भरा',
      'paidOn': 'भरले',
      'notices': 'सूचना',
      'myComplaints': 'माझ्या तक्रारी',
      'logout': 'लॉगआउट',
      'homeNext': 'लॉगिन चालते. पुढील पूर्ण मुख्य पृष्ठ येईल.',
      'retry': 'पुन्हा प्रयत्न करा',
      'language': 'भाषा',
    },
  };

  String get(String key) => _all[language]?[key] ?? _all['en']![key] ?? key;
}
