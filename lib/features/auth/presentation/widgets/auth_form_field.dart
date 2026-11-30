import 'package:flutter/material.dart';

class AuthFormField extends StatefulWidget {
  const AuthFormField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    required this.validator,
    this.isPassword = false,
    this.enabled = true,
    this.textInputAction = TextInputAction.next,
    this.onFieldSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final String? Function(String?) validator;
  final bool isPassword;
  final bool enabled;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  State<AuthFormField> createState() => _AuthFormFieldState();
}

class _AuthFormFieldState extends State<AuthFormField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    validator: widget.validator,
    enabled: widget.enabled,
    obscureText: widget.isPassword && _obscure,
    autocorrect: false,
    enableSuggestions: !widget.isPassword,
    keyboardType: widget.isPassword
        ? TextInputType.visiblePassword
        : TextInputType.emailAddress,
    textInputAction: widget.textInputAction,
    onFieldSubmitted: widget.onFieldSubmitted,
    decoration: InputDecoration(
      labelText: widget.label,
      prefixIcon: Icon(widget.icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      suffixIcon: widget.isPassword
          ? IconButton(
              tooltip: _obscure
                  ? 'Mostrar ${widget.label.toLowerCase()}'
                  : 'Ocultar ${widget.label.toLowerCase()}',
              onPressed: widget.enabled
                  ? () => setState(() => _obscure = !_obscure)
                  : null,
              icon: Icon(
                _obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            )
          : null,
    ),
  );
}
