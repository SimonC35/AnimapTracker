import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:animap_tracker/app_state.dart';

import 'package:animap_tracker/main.dart';
import 'package:animap_tracker/account_page.dart';

import 'package:animap_tracker/localization.dart';
import 'package:animap_tracker/repository.dart';
import 'package:animap_tracker/theme.dart';

class FirstPage extends StatefulWidget {
  const FirstPage({super.key});

  @override
  State<FirstPage> createState() => _FirstPageState();
}

class _FirstPageState extends State<FirstPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  String _errorMessage = ''; // clé de traduction

  @override
  void dispose() {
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

  Future<void> _login() async {
    if (_emailController.text.trim().isEmpty || _passwordController.text.isEmpty) {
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
      await context.read<AppState>().login(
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
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: context.tr("_user"),
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.person, size: 20, color: AppColors.greenIcon),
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
              _isLoading
                  ? CircularProgressIndicator()
                  : ElevatedButton(
                    onPressed: _login,
                    child: Text(
                      context.tr("_login"),
                    )),
              Divider(
                color: Colors.black,
                height: 50,
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(context,
                    MaterialPageRoute(builder: (context) => AccountPage()),
                  );
                },
                child: Text(
                  context.tr("_account"),
              )),
              ElevatedButton(
                onPressed: () {
                  final state = context.read<AppState>();
                  state.changeLang(AppLocalization.next(state.lang));
                },
                child: Text(
                  context.tr("changeLanguage"),
              )),
            ],
          ),
        ),
      ),
    );
  }
}
