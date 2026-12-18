import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:animap_tracker/app_state.dart';

import 'package:animap_tracker/main.dart';

import 'package:animap_tracker/repository.dart';
import 'package:animap_tracker/theme.dart';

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

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      await context.read<AppState>().register(
        _nameController.text.trim(),
        _emailController.text.trim(),
        _passwordController.text,
      );
      if (mounted) _openApp();
    } on DataException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.messageKey;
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
        context.tr("_account"),
      )),
      // Défile quand le clavier réduit la hauteur disponible
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock, size: 80, color: AppColors.greenIcon),

              SizedBox(height: 20),

              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: context.tr("_user"),
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.person, size: 20, color: AppColors.greenIcon),
                ),
              ),

              SizedBox(height: 10),

              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: context.tr("_mail"),
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.mail, size: 20, color: AppColors.greenIcon),
                ),
              ),

              SizedBox(height: 10),

              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: context.tr("_pass"),
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.lock, size: 20, color: AppColors.greenIcon),
                ),
              ),

              SizedBox(height: 20),

              if (_errorMessage.isNotEmpty)
                Text(
                  context.tr(_errorMessage),
                  style: TextStyle(color: Colors.red),
                ),
              SizedBox(height: 10),

              ElevatedButton(
                onPressed: _isLoading ? null : _register,
                child: Text(
                  context.tr("_account"),
              )),
            ],
          ),
        ),
      ),
    );
  }
}
