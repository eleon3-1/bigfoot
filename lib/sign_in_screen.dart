import 'package:flutter/material.dart';

void main() {
  runApp(
    MaterialApp(
      title: 'Bigfoot',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.blueGrey),
      home: const SignInScreen(),
    ),
  );
}

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void handleTap(String action, {bool needsPassword = true}) {
    String message = '$action selected.';

    if (emailController.text.trim().isEmpty) {
      message = 'Enter your email address';
    } else if (needsPassword && passwordController.text.isEmpty) {
      message = 'Enter your password';
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign In'), centerTitle: true),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 24),
              Text(
                'Welcome to Bigfoot',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 24),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passwordController,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 40),

              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(250, 55)),
                onPressed: () => handleTap('Sign In'),
                child: const Text('Sign In'),
              ),

              const SizedBox(height: 20),

              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(250, 55),
                ),
                onPressed: () => handleTap('Create Account'),
                child: const Text('Create Account'),
              ),

              const SizedBox(height: 20),

              TextButton(
                onPressed: () =>
                    handleTap('Password reset', needsPassword: false),
                child: const Text('Forgot password?'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
