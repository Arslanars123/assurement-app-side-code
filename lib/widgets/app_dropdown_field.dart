import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppDropdownField<T> extends StatelessWidget {
  final String label;
  final T? value;
  final List<T> options;
  final ValueChanged<T?>? onChanged;
  final String Function(T)? itemToString;
  final bool enabled;

  const AppDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.itemToString,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;
    final scale = media.textScaleFactor > 1.4 ? 1.0 : media.textScaleFactor; // clamp if too high

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: DropdownButtonFormField<T>(
        isDense: true,
        value: value,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.lato(
            fontSize: isTablet ? 22 : 15,
            color: Colors.grey[800],
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        ),
        items: options.map((option) {
          return DropdownMenuItem<T>(
            value: option,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SizedBox(
              width: MediaQuery.of(context).size.width/2,
                  child: Text(
                    itemToString?.call(option) ?? option.toString(),
                    style: GoogleFonts.lato(
                      fontSize: isTablet ? 20 : 15,
                      color: Colors.black,
                    ),
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                    maxLines: 1,
                    textScaleFactor: scale,
                  ),
                );
              },
            ),
          );
        }).toList(),
        onChanged: enabled ? onChanged : null,
        icon: Icon(Icons.arrow_drop_down, size: isTablet ? 28 : 22),
        style: GoogleFonts.lato(fontSize: isTablet ? 22 : 15),
      ),
    );
  }
}
