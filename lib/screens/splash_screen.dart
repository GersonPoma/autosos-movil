import 'package:flutter/material.dart';
import 'package:auto_sos/services/cuentas/storage_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _verificarSesion();
  }

  Future<void> _verificarSesion() async {
    final tokenValido = await StorageService().isTokenValid();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(
      tokenValido ? '/home_cliente' : '/login',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue.shade700,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.car_crash,
                size: 72,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'AutoSOS',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Sistema de Emergencias Vehiculares',
              style: TextStyle(fontSize: 14, color: Colors.white70),
            ),
            const SizedBox(height: 56),
            const CircularProgressIndicator(
              color: Colors.white,
              strokeWidth: 2.5,
            ),
          ],
        ),
      ),
    );
  }
}
