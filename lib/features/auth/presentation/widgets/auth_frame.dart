import 'package:flutter/material.dart';

import '../../../../core/widgets/app_widgets.dart';

class AuthFrame extends StatelessWidget {
  const AuthFrame({super.key, required this.child, this.showHero = false});
  final Widget child;
  final bool showHero;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 800;
            final form = ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const BrandMark(size: 40),
                      const SizedBox(width: 11),
                      Text('Neighborly', style: theme.textTheme.titleLarge),
                    ],
                  ),
                  SizedBox(height: wide ? 30 : 22),
                  if (!wide && showHero) ...[
                    const SizedBox(
                      height: 188,
                      child: NeighborhoodHero(compact: true),
                    ),
                    const SizedBox(height: 26),
                  ],
                  child,
                ],
              ),
            );
            if (!wide) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 23, 24, 28),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Center(child: form),
              );
            }
            return Row(
              children: [
                Expanded(
                  flex: 10,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: NeighborhoodHero(compact: false),
                  ),
                ),
                Expanded(
                  flex: 11,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 36,
                    ),
                    child: Center(child: form),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class NeighborhoodHero extends StatelessWidget {
  const NeighborhoodHero({super.key, required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(compact ? 22 : 28),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xff272446)),
          Image.asset(
            'assets/neighbors.webp',
            fit: BoxFit.cover,
            alignment: const Alignment(0, -.48),
            excludeFromSemantics: true,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [.20, .56, 1],
                colors: [
                  Colors.transparent,
                  Color(0x180c0526),
                  Color(0xe612102c),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: EdgeInsets.all(compact ? 19 : 42),
              child: Text(
                compact
                    ? 'Good things happen nearby.'
                    : 'Good things\nhappen nearby.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 23 : 50,
                  fontWeight: FontWeight.w800,
                  letterSpacing: compact ? -.5 : -1.8,
                  height: 1.04,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
