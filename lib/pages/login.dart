import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/supabase_keys.dart';
import 'home_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: SupabaseKeys.url,
    anonKey: SupabaseKeys.anonKey,
  );

  runApp(const TuonApp());
}

class TuonApp extends StatelessWidget {
  const TuonApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tuon',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF32576b),
          primary: const Color(0xFF32576b),
          primaryContainer: const Color(0xFF32576b),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: Color(0xFF32576b),
              width: 2,
            ),
          ),
          labelStyle: TextStyle(color: Color(0xFF32576b)),
          floatingLabelStyle: TextStyle(color: Color(0xFF32576b)),
        ),
      ),
      home: const LoginPage(),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({Key? key}) : super(key: key);

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _supabase = Supabase.instance.client;

  // Controllers
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // State variables
  bool _isSignUp = false;
  bool _showLoginForm = false;
  bool _showPassword = false;
  bool _showConfirmPassword = false;
  bool _rememberMe = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // ----------------- LOGIN -----------------
  Future<void> _handleLogin() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      String? loginEmail;

      // Trim input and lowercase for consistency
      final emailInput = _emailController.text.trim().toLowerCase();
      final usernameInput = _usernameController.text.trim().toLowerCase();

      // 1️⃣ Use email if provided
      if (emailInput.isNotEmpty) {
        loginEmail = emailInput;
      }
      // 2️⃣ Otherwise, lookup username in users table
      else if (usernameInput.isNotEmpty) {
        try {
          // Use service_role or anon key - need to make query public
          final userRecord = await _supabase
              .from('users')
              .select('email')
              .eq('username', usernameInput)
              .maybeSingle();

          if (userRecord == null) {
            throw Exception('Username not found. Please check your username or use email instead.');
          }
          loginEmail = (userRecord['email'] as String).trim().toLowerCase();
        } catch (e) {
          print('Error looking up username: $e');
          throw Exception('Could not find username. Try logging in with email instead.');
        }
      }

      // 3️⃣ If neither provided
      if (loginEmail == null || loginEmail.isEmpty) {
        throw Exception('Please enter email or username');
      }

      print('Attempting login with email: $loginEmail');

      // 4️⃣ Attempt login with Supabase Auth
      final response = await _supabase.auth.signInWithPassword(
        email: loginEmail,
        password: _passwordController.text,
      );

      if (response.user != null) {
        print('Login successful for user id: ${response.user!.id}');
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomePage()),
          );
        }
      } else {
        throw Exception('Login failed. Check credentials.');
      }
    } on AuthException catch (e) {
      print('Auth error: ${e.message}');
      setState(() {
        _errorMessage = 'Login failed: ${e.message}';
      });
    } catch (e) {
      print('Login error: $e');
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }



  // ----------------- SIGN UP -----------------
  Future<void> _handleSignUp() async {
    if (_passwordController.text != _confirmPasswordController.text) {
      setState(() {
        _errorMessage = 'Passwords do not match';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _supabase.auth.signUp(
        email: _emailController.text,
        password: _passwordController.text,
        data: {
          'full_name': _fullNameController.text,
          'username': _usernameController.text,
        },
      );

      final user = response.user;

      if (user != null) {
        // Insert into custom users table
        await _supabase.from('users').insert({
          'id': user.id,
          'full_name': _fullNameController.text,
          'username': _usernameController.text,
          'email': _emailController.text,
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content:
              Text('Sign up successful! Check your email for verification.'),
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _clearForms() {
    _fullNameController.clear();
    _emailController.clear();
    _usernameController.clear();
    _passwordController.clear();
    _confirmPasswordController.clear();
    setState(() {
      _errorMessage = null;
      _showPassword = false;
      _showConfirmPassword = false;
    });
  }

  // ----------------- BUILD -----------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF95bfd4),
      body: Stack(
        children: [
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'tuon',
                    style: TextStyle(
                      color: Color(0xFF32576b),
                      fontSize: 64,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 32),
                  if (_isSignUp)
                    _buildForms()
                  else if (_usernameController.text.isNotEmpty ||
                      _passwordController.text.isNotEmpty ||
                      _showLoginForm)
                    _buildForms()
                  else
                    _buildButtons(),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 2,
            right: 16,
            child: Image.asset(
              'assets/images/owl.png',
              width: 500,
              height: 500,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.image_not_supported),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ----------------- BUTTONS -----------------
  Widget _buildButtons() {
    return Column(
      children: [
        ElevatedButton(
          onPressed: () {
            setState(() {
              _isSignUp = false;
              _showLoginForm = true;
              _clearForms();
            });
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF32576b),
            foregroundColor: Colors.white,
            minimumSize: const Size(200, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text(
            'Login',
            style: TextStyle(fontSize: 16),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: () {
            setState(() {
              _isSignUp = true;
              _showLoginForm = false;
              _clearForms();
            });
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF32576b),
            side: const BorderSide(color: Color(0xFF32576b)),
            minimumSize: const Size(200, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text(
            'Sign Up',
            style: TextStyle(fontSize: 16),
          ),
        ),
      ],
    );
  }

  // ----------------- FORMS -----------------
  Widget _buildForms() {
    return Container(
      constraints: const BoxConstraints(maxWidth: 400),
      child: Column(
        children: [
          if (_errorMessage != null)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red[300]!),
              ),
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          if (_isSignUp) ...[
            _buildTextField(
                controller: _fullNameController,
                label: 'Full Name',
                icon: Icons.person),
            const SizedBox(height: 16),
            _buildTextField(
                controller: _emailController,
                label: 'Email',
                icon: Icons.email,
                keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 16),
          ],
          _buildTextField(
              controller: _usernameController,
              label: 'Username',
              icon: Icons.account_circle),
          const SizedBox(height: 16),
          _buildTextField(
              controller: _passwordController,
              label: 'Password',
              icon: Icons.lock,
              obscureText: !_showPassword,
              suffixIcon: IconButton(
                icon: Icon(
                    _showPassword ? Icons.visibility : Icons.visibility_off),
                onPressed: () {
                  setState(() {
                    _showPassword = !_showPassword;
                  });
                },
              )),
          const SizedBox(height: 16),
          if (_isSignUp)
            _buildTextField(
                controller: _confirmPasswordController,
                label: 'Confirm Password',
                icon: Icons.lock_outline,
                obscureText: !_showConfirmPassword,
                suffixIcon: IconButton(
                  icon: Icon(_showConfirmPassword
                      ? Icons.visibility
                      : Icons.visibility_off),
                  onPressed: () {
                    setState(() {
                      _showConfirmPassword = !_showConfirmPassword;
                    });
                  },
                )),
          if (_isSignUp) const SizedBox(height: 16),
          if (!_isSignUp)
            Row(
              children: [
                Checkbox(
                  value: _rememberMe,
                  onChanged: (value) {
                    setState(() {
                      _rememberMe = value ?? false;
                    });
                  },
                ),
                const Text('Remember me'),
              ],
            ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed:
              _isLoading ? null : (_isSignUp ? _handleSignUp : _handleLogin),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF32576b),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : Text(
                _isSignUp ? 'Sign Up' : 'Login',
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () {
              setState(() {
                _isSignUp = !_isSignUp;
                _clearForms();
              });
            },
            child: Text(
              _isSignUp
                  ? 'Already have an account? Login'
                  : 'Don\'t have an account? Sign Up',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: suffixIcon,
        border: const OutlineInputBorder(),
        focusedBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: Color(0xFF32576b), width: 2),
        ),
        floatingLabelStyle: const TextStyle(color: Color(0xFF32576b)),
      ),
    );
  }
}

// ----------------- PLACEHOLDER DASHBOARD -----------------
class DashboardPage extends StatelessWidget {
  const DashboardPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        backgroundColor: const Color(0xFF32576b),
      ),
      body: const Center(
        child: Text('Welcome to the dashboard!'),
      ),
    );
  }
}
