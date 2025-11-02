import 'package:agriconnect1/screens/signin_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';

import '../theme/theme.dart';
import '../user_auth/api_auth_implementation/auth_service.dart';
import '../widgets/custom_scaffold.dart';
import 'home_screen.dart';
import 'localization_provider.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formSignupKey = GlobalKey<FormState>();
  final AuthService _auth = AuthService();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool agreePersonalData = true;
  bool isSigningUp = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String t(String key) {
    return Provider.of<LocalizationProvider>(context, listen: false).translate(key);
  }

  InputDecoration _inputDecoration(String key) {
    return InputDecoration(
      labelText: t(key),
      hintText: '${t('enter')} ${t(key).toLowerCase()}',
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.black12),
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }

  Future<void> _signUp() async {
    if (!_formSignupKey.currentState!.validate() || !agreePersonalData) {
      if (!agreePersonalData) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t('agree_processing_personal_data'))),
        );
      }
      return;
    }

    setState(() => isSigningUp = true);

    final success = await _auth.signUp(
      _emailController.text.trim(),
      _passwordController.text.trim(),
      _usernameController.text.trim(),
    );

    setState(() => isSigningUp = false);

    if (success) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t('registration_failed'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      child: Column(
        children: [
          const Expanded(flex: 1, child: SizedBox(height: 10)),
          Expanded(
            flex: 7,
            child: Container(
              padding: const EdgeInsets.fromLTRB(25, 50, 25, 20),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(40),
                  topRight: Radius.circular(40),
                ),
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: _formSignupKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        t('get_started'),
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 40),

                      TextFormField(
                        controller: _usernameController,
                        validator: (value) =>
                        (value == null || value.isEmpty) ? t('enter_username') : null,
                        decoration: _inputDecoration('username'),
                      ),
                      const SizedBox(height: 25),

                      TextFormField(
                        controller: _emailController,
                        validator: (value) =>
                        (value == null || value.isEmpty) ? t('enter_email') : null,
                        decoration: _inputDecoration('email'),
                      ),
                      const SizedBox(height: 25),

                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        validator: (value) =>
                        (value == null || value.isEmpty) ? t('enter_password') : null,
                        decoration: _inputDecoration('password').copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword ? Icons.visibility_off : Icons.visibility,
                              color: Colors.grey,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 25),

                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Checkbox(
                            value: agreePersonalData,
                            onChanged: (value) => setState(() {
                              agreePersonalData = value!;
                            }),
                            activeColor: lightColorScheme.primary,
                          ),
                          Expanded(
                            child: Wrap(
                              children: [
                                Text(t('i_agree_to_the_processing_of') + ' '),
                                GestureDetector(
                                  onTap: () {
                                    // Ouvrir la politique de confidentialité
                                  },
                                  child: Text(
                                    t('personal_data'),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: lightColorScheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 25),

                      SizedBox(
                        width: double.infinity,
                        child: isSigningUp
                            ? const Center(child: CircularProgressIndicator())
                            : ElevatedButton(
                          onPressed: _signUp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                          ),
                          child: Text(t('sign_up')),
                        ),
                      ),
                      const SizedBox(height: 30),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            t('already_have_account'),
                            style: const TextStyle(color: Colors.black45),
                          ),
                          const SizedBox(width: 5),
                          GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const SignInScreen()),
                            ),
                            child: Text(
                              t('sign_in'),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: lightColorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
