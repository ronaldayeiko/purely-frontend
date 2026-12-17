import 'package:flutter/material.dart';

/// Rounded search box used on Home and Search.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    this.controller,
    this.hint = 'Search Marketplace',
    this.readOnly = false,
    this.autofocus = false,
    this.onTap,
    this.onSubmitted,
  });

  final TextEditingController? controller;
  final String hint;
  final bool readOnly;
  final bool autofocus;
  final VoidCallback? onTap;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: TextField(
        controller: controller,
        readOnly: readOnly,
        autofocus: autofocus,
        onTap: onTap,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        style: const TextStyle(fontSize: 17),
        decoration: InputDecoration(hintText: hint),
      ),
    );
  }
}
