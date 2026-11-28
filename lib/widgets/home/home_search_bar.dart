import 'package:flutter/material.dart';

import 'home_style.dart';
import '../stitch/stitch_symbols.dart';

class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    this.hint = 'Cari motif batik, kemeja, bundling...',
    this.label = 'Cari produk batik',
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final String hint;
  final String label;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: controller,
    builder: (context, value, _) => Semantics(
      label: label,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        style: HomeStyle.text(13),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: hint,
          hintMaxLines: 1,
          hintStyle: HomeStyle.text(13, color: HomeStyle.muted),
          fillColor: HomeStyle.surface,
          filled: true,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(32)),
            borderSide: BorderSide.none,
          ),
          enabledBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(32)),
            borderSide: BorderSide.none,
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(32)),
            borderSide: BorderSide(color: HomeStyle.link),
          ),
          prefixIcon: const Icon(
            StitchSymbols.search,
            size: 20,
            color: HomeStyle.muted,
          ),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Hapus pencarian',
                  onPressed: () {
                    controller.clear();
                    onSubmitted('');
                  },
                  icon: const Icon(StitchSymbols.close),
                ),
        ),
      ),
    ),
  );
}
