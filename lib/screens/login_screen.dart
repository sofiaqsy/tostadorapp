import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import '../services/tostador_service.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final prefs = await SharedPreferences.getInstance();
    final pid   = prefs.getString('profile_id');
    final name  = prefs.getString('full_name');
    if (pid != null && name != null && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => HomeScreen(profileId: pid, fullName: name)),
      );
    }
  }

  Future<void> _login() async {
    final phone = _phoneCtrl.text.trim();
    if (phone.length < 9) {
      setState(() => _error = 'Ingresa tu número completo');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final data = await TostadorService.login(phone);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('profile_id', data['profile_id'] as String);
      await prefs.setString('full_name',  data['full_name']  as String);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => HomeScreen(
            profileId: data['profile_id'] as String,
            fullName:  data['full_name']  as String,
          ),
        ),
      );
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                const Spacer(flex: 2),

                // Logo
                Container(
                  width: 88, height: 88,
                  decoration: BoxDecoration(
                    color: TColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: TColors.orange, width: 2),
                  ),
                  child: const Icon(Icons.local_fire_department_rounded,
                      size: 44, color: TColors.orange),
                ),
                const SizedBox(height: 20),

                Text('TOSTADOR',
                    style: TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w900,
                      color: TColors.cream, letterSpacing: 4,
                    )),
                const SizedBox(height: 6),
                Text('FINCA ROSAL',
                    style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w600,
                      color: TColors.muted, letterSpacing: 3,
                    )),

                const Spacer(flex: 2),

                // Phone label
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('TU NUMERO DE TELEFONO',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                          color: TColors.muted, letterSpacing: 1.5)),
                ),
                const SizedBox(height: 10),

                // Phone field
                Container(
                  decoration: BoxDecoration(
                    color: TColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _error != null ? Colors.red.shade400 : TColors.border,
                      width: _error != null ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Country prefix
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
                        decoration: BoxDecoration(
                          color: TColors.card,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(13),
                            bottomLeft: Radius.circular(13),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 22, height: 15,
                              decoration: BoxDecoration(
                                color: Colors.red.shade700,
                                borderRadius: BorderRadius.circular(2),
                              ),
                              child: const Center(
                                child: Text('PE', style: TextStyle(
                                    fontSize: 8, fontWeight: FontWeight.bold,
                                    color: Colors.white)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text('+51',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: TColors.cream, fontSize: 15)),
                          ],
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(9),
                          ],
                          style: TextStyle(
                              fontSize: 18, color: TColors.cream,
                              letterSpacing: 1.5, fontWeight: FontWeight.w500),
                          decoration: InputDecoration(
                            hintText: '999 888 777',
                            hintStyle: TextStyle(color: TColors.muted, fontSize: 16),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 18),
                            filled: false,
                          ),
                          onSubmitted: (_) => _login(),
                        ),
                      ),
                    ],
                  ),
                ),

                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.red.shade800),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: Colors.redAccent, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_error!,
                              style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity, height: 54,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _login,
                    child: _loading
                        ? const SizedBox(
                            width: 22, height: 22,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2.5))
                        : const Text('Ingresar',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ),

                const Spacer(),

                Text('Acceso exclusivo para tostadores autorizados',
                    style: TextStyle(color: TColors.muted, fontSize: 12),
                    textAlign: TextAlign.center),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }
}
