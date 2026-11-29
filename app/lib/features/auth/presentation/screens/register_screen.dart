import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/failure.dart';
import '../../domain/entities/auth_user.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../validation/auth_form_validators.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _companyNameController = TextEditingController();
  AccountType _accountType = AccountType.student;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _companyNameController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    context.read<AuthBloc>().add(
      AuthRegisterRequested(
        fullName: _fullNameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        accountType: _accountType,
        companyName: _accountType == AccountType.recruiter
            ? _companyNameController.text.trim()
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state.status == AppAuthStatus.failure && state.failure != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.failure!.message)));
        }
      },
      builder: (context, state) {
        final fieldErrors = switch (state.failure) {
          ValidationFailure(:final fieldErrors) => fieldErrors,
          _ => const <String, String>{},
        };
        final isLoading = state.status == AppAuthStatus.loading;

        return Scaffold(
          appBar: AppBar(title: const Text('Inscription')),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: AutofillGroup(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Créer un compte',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Trouvez votre prochain stage ou recrutez vos stagiaires.',
                          ),
                          const SizedBox(height: 20),
                          SegmentedButton<AccountType>(
                            segments: const [
                              ButtonSegment<AccountType>(
                                value: AccountType.student,
                                icon: Icon(Icons.school_outlined),
                                label: Text('Étudiant'),
                              ),
                              ButtonSegment<AccountType>(
                                value: AccountType.recruiter,
                                icon: Icon(Icons.business_outlined),
                                label: Text('Recruteur'),
                              ),
                            ],
                            selected: <AccountType>{_accountType},
                            onSelectionChanged: (selection) {
                              setState(() => _accountType = selection.first);
                            },
                          ),
                          const SizedBox(height: 20),
                          TextFormField(
                            controller: _fullNameController,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.name],
                            decoration: const InputDecoration(
                              labelText: 'Nom complet',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            validator: (value) =>
                                fieldErrors['fullName'] ??
                                AuthFormValidators.fullName(value),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              labelText: 'Adresse e-mail',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                            validator: (value) =>
                                fieldErrors['email'] ??
                                AuthFormValidators.email(value),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction:
                                _accountType == AccountType.recruiter
                                ? TextInputAction.next
                                : TextInputAction.done,
                            autofillHints: const [AutofillHints.newPassword],
                            decoration: InputDecoration(
                              labelText: 'Mot de passe',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                tooltip: _obscurePassword
                                    ? 'Afficher le mot de passe'
                                    : 'Masquer le mot de passe',
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                            ),
                            validator: (value) =>
                                fieldErrors['password'] ??
                                AuthFormValidators.password(
                                  value,
                                  registration: true,
                                ),
                          ),
                          if (_accountType == AccountType.recruiter) ...[
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _companyNameController,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              decoration: const InputDecoration(
                                labelText: 'Nom de votre entreprise',
                                helperText:
                                    'Une entreprise sera créée avec ce nom. Il doit être unique.',
                                prefixIcon: Icon(Icons.business_outlined),
                              ),
                              validator: (value) =>
                                  fieldErrors['companyName'] ??
                                  AuthFormValidators.companyName(value),
                            ),
                          ],
                          const SizedBox(height: 24),
                          if (isLoading)
                            const Center(child: CircularProgressIndicator())
                          else
                            FilledButton(
                              onPressed: _submit,
                              child: _accountType == AccountType.recruiter
                                  ? const Text('Créer le compte recruteur')
                                  : const Text('Créer le compte'),
                            ),
                          const SizedBox(height: 16),
                          TextButton(
                            onPressed: isLoading
                                ? null
                                : () => context.go('/login'),
                            child: const Text('Déjà inscrit ? Connectez-vous'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
