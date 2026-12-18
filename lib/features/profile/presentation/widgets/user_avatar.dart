import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/profile_providers.dart';

class UserAvatar extends ConsumerWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.path,
    this.preview,
    this.size = 64,
  });

  final String name;
  final String? path;
  final Uint8List? preview;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final photo =
        preview ??
        (path == null ? null : ref.watch(avatarProvider(path!)).value);
    final letters = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first.toUpperCase())
        .join();
    final fallback = letters.isEmpty
        ? Icon(Icons.person_outline_rounded, size: size * .49)
        : Text(
            letters,
            style: TextStyle(fontSize: size * .33, fontWeight: FontWeight.w800),
          );
    return SizedBox.square(
      dimension: size,
      child: ClipOval(
        child: ColoredBox(
          color: colors.primaryContainer,
          child: photo == null
              ? Center(
                  child: DefaultTextStyle(
                    style: TextStyle(color: colors.onPrimaryContainer),
                    child: IconTheme(
                      data: IconThemeData(color: colors.onPrimaryContainer),
                      child: fallback,
                    ),
                  ),
                )
              : Image.memory(
                  photo,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (context, error, stack) =>
                      Center(child: fallback),
                ),
        ),
      ),
    );
  }
}
