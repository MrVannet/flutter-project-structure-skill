import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/extensions/context_extension.dart';
import '../viewmodel/home_view_model_cubit.dart';
import '../viewmodel/home_view_model_state.dart';

/// A reusable local landing screen, not an invented business dashboard.
/// Route composition provides the existing auth logout action.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onLogout});

  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('home'))),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: EdgeInsets.all(constraints.maxWidth < 600 ? 16 : 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      context.tr('welcome'),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      context.tr('app_language'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    BlocBuilder<HomeViewModelCubit, HomeViewModelState>(
                      builder: (context, state) {
                        final current = Localizations.localeOf(context).languageCode;
                        final busy = state == HomeViewModelState.changingLanguage;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ChoiceChip(
                                  label: const Text('English'),
                                  selected: current == 'en',
                                  onSelected: busy ? null : (selected) {
                                    if (selected) {
                                      context.read<HomeViewModelCubit>().changeLanguage('en');
                                    }
                                  },
                                ),
                                ChoiceChip(
                                  label: const Text('ភាសាខ្មែរ'),
                                  selected: current == 'km',
                                  onSelected: busy ? null : (selected) {
                                    if (selected) {
                                      context.read<HomeViewModelCubit>().changeLanguage('km');
                                    }
                                  },
                                ),
                              ],
                            ),
                            if (busy) const LinearProgressIndicator(),
                            if (state == HomeViewModelState.failure)
                              Semantics(
                                liveRegion: true,
                                child: Text(context.tr('language_change_failed')),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 32),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: onLogout,
                        icon: const Icon(Icons.logout),
                        label: Text(context.tr('logout')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
