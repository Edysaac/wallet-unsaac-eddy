import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'app_routes.dart';

class RouteErrorPage extends StatelessWidget {
  const RouteErrorPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ruta no encontrada')),
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('La página solicitada no existe.'),
          FilledButton(
            onPressed: () => context.goNamed(AppRoutes.homeName),
            child: const Text('Ir al inicio'),
          ),
          TextButton(
            onPressed: () => context.goNamed(AppRoutes.loginName),
            child: const Text('Ir al acceso'),
          ),
        ],
      ),
    ),
  );
}
