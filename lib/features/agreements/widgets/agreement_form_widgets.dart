import 'dart:io';

import 'package:flutter/material.dart';
import 'package:uac_app/core/theme/app_colors.dart';

class AgreementFilePickerCard extends StatelessWidget {
  const AgreementFilePickerCard({
    super.key,
    required this.file,
    required this.onTap,
    this.label = 'Choisir un fichier PDF',
  });

  final File? file;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final hasFile = file != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          border: Border.all(
            color: hasFile ? AppColors.success : AppColors.muted,
          ),
          borderRadius: BorderRadius.circular(12),
          color: hasFile
              ? AppColors.success.withAlpha(15)
              : Theme.of(context).colorScheme.surfaceContainerHighest,
        ),
        child: Column(
          children: [
            Icon(
              hasFile ? Icons.check_circle_outline : Icons.upload_file_outlined,
              size: 48,
              color: hasFile ? AppColors.success : AppColors.muted,
            ),
            const SizedBox(height: 10),
            Text(
              hasFile
                  ? file!.path.split(Platform.pathSeparator).last
                  : label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: hasFile ? AppColors.success : AppColors.muted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              hasFile
                  ? 'Appuyer pour changer'
                  : 'Formats acceptés : PDF • Max 50 MB',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class AgreementInkField extends StatelessWidget {
  const AgreementInkField({
    super.key,
    required this.label,
    required this.text,
    required this.icon,
    required this.onTap,
    this.isEmpty = false,
    this.suffix,
  });

  final String label;
  final String text;
  final IconData icon;
  final VoidCallback onTap;
  final bool isEmpty;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixIcon: suffix ?? const Icon(Icons.arrow_drop_down),
        ),
        child: Text(
          text,
          style: TextStyle(color: isEmpty ? AppColors.muted : null),
        ),
      ),
    );
  }
}
