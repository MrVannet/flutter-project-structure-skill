import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_color.dart';
import '../../../core/theme/app_font_size.dart';
import '../../../core/utils/extensions/context_extension.dart';
import '../../../core/utils/validators/form_validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_input_text.dart';
import '../../../core/widgets/app_label.dart';
import '../viewmodel/auth_view_model_bloc.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    context.hideKeyboard();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthViewModelBloc>().add(
      AuthLoginSubmitted(
        username: _usernameController.text.trim(),
        password: _passwordController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: BlocConsumer<AuthViewModelBloc, AuthViewModelState>(
          listener: (context, state) {
            switch (state) {
              case AuthViewModelFailure(:final error):
                context.showSnackBar(error.description);
              case AuthViewModelSuccess():
                TextInput.finishAutofillContext();
                // The tokens are saved: the router's redirect opens the
                // app, so do not navigate here.
                context.showSnackBar(context.tr('login_success'));
              case AuthViewModelInitial() || AuthViewModelLoading():
                break;
            }
          },
          builder: (context, state) {
            // AutofillGroup lets password managers fill and save both fields.
            return Form(
              key: _formKey,
              child: AutofillGroup(
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    const SizedBox(height: 48),
                    AppLabel(
                      text: context.tr('login'),
                      fontSize: AppFontSizes.titleLarge,
                      fontWeight: FontWeight.bold,
                    ),
                    const SizedBox(height: 24),
                    AppInputText(
                      controller: _usernameController,
                      hintText: context.tr('username'),
                      autofillHints: const [AutofillHints.username],
                      textInputAction: TextInputAction.next,
                      validator: FormValidators.loginUsername,
                    ),
                    const SizedBox(height: 16),
                    AppInputText(
                      controller: _passwordController,
                      hintText: context.tr('password'),
                      autofillHints: const [AutofillHints.password],
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      validator: FormValidators.loginPassword,
                    ),
                    const SizedBox(height: 24),
                    AppButton(
                      text: context.tr('login'),
                      isLoading: state is AuthViewModelLoading,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
