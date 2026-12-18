import 'dart:convert';
import 'package:material_ui/material_ui.dart';

// Main Class => global var (lang)
import 'package:animap_tracker/main.dart';

// For Language Anglais / Français
import 'package:animap_tracker/localization.dart';
import 'package:animap_tracker/config.dart';

import 'package:http/http.dart' as http;

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  String _errorMessage = ''; // clé de traduction

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Retire la page de connexion : le bouton retour n'y ramène plus
  void _openApp() {
    Navigator.pushAndRemoveUntil(context,
      MaterialPageRoute(builder: (context) => MyHomePage()),
      (route) => false,
    );
  }

  Future<void> _register() async {
    if (_nameController.text.trim().isEmpty ||
        _emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      setState(() {
        _errorMessage = "_errorEmpty";
      });
      return;
    }

    if (demoMode) {
      _openApp();
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    final url = Uri.parse("$apiUrl/api/register/");
    final body = jsonEncode({
      "name": _nameController.text,
      "email": _emailController.text,
      "password": _passwordController.text,
    });

    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: body,
      ).timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (response.statusCode == 201) {
        _openApp();
      } else {
        setState(() {
          _errorMessage = "_errorRegister";
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = "_errorNetwork";
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

    @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(
        AppLocalization(lang: lang).translation("_account"),
      )),
      // Défile quand le clavier réduit la hauteur disponible
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock, size: 80, color: const Color.fromARGB(255, 66, 150, 101)),

              SizedBox(height: 20),

              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: AppLocalization(lang: lang).translation("_user"),
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.person, size: 20, color: const Color.fromARGB(255, 66, 150, 101)),
                ),
              ),

              SizedBox(height: 10),

              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: AppLocalization(lang: lang).translation("_mail"),
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.mail, size: 20, color: const Color.fromARGB(255, 66, 150, 101)),
                ),
              ),

              SizedBox(height: 10),

              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: AppLocalization(lang: lang).translation("_pass"),
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.lock, size: 20, color: const Color.fromARGB(255, 66, 150, 101)),
                ),
              ),

              SizedBox(height: 20),

              if (_errorMessage.isNotEmpty)
                Text(
                  AppLocalization(lang: lang).translation(_errorMessage),
                  style: TextStyle(color: Colors.red),
                ),
              SizedBox(height: 10),

              ElevatedButton(
                onPressed: _isLoading ? null : _register,
                child: Text(
                  AppLocalization(lang: lang).translation("_account"),
              )),
            ],
          ),
        ),
      ),
    );
  }
}
