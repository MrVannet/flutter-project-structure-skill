import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/extensions/context_extension.dart';
import '../viewmodel/splash_view_model_cubit.dart';
import '../viewmodel/splash_view_model_state.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - 48).clamp(0.0, double.infinity).toDouble(),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: BlocBuilder<SplashViewModelCubit, SplashViewModelState>(
                    builder: (context, state) {
                      final failed = state == SplashViewModelState.failure;
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            failed ? Icons.error_outline : Icons.flutter_dash,
                            size: 72,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(height: 24),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              context.tr(failed ? 'startup_failed' : 'starting_app'),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          const SizedBox(height: 20),
                          if (failed)
                            FilledButton(
                              onPressed: () => context.read<SplashViewModelCubit>().start(),
                              child: Text(context.tr('retry')),
                            )
                          else
                            CircularProgressIndicator(
                              semanticsLabel: context.tr('loading'),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
