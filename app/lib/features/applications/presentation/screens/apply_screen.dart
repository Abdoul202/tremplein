import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/failure.dart';
import '../../../offers/domain/entities/offer.dart';
import '../cubit/apply_cubit.dart';
import '../validation/application_form_validators.dart';

class ApplyScreen extends StatefulWidget {
  const ApplyScreen({required this.offerId, this.offer, super.key});

  final String offerId;
  final Offer? offer;

  @override
  State<ApplyScreen> createState() => _ApplyScreenState();
}

class _ApplyScreenState extends State<ApplyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cvUrlController = TextEditingController();
  final _coverLetterController = TextEditingController();
  String? _cvUrlServerError;
  String? _coverLetterServerError;

  @override
  void dispose() {
    _cvUrlController.dispose();
    _coverLetterController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _cvUrlServerError = null;
      _coverLetterServerError = null;
    });
    context.read<ApplyCubit>().submit(
      offerId: widget.offerId,
      cvUrl: _cvUrlController.text.trim(),
      coverLetter: _coverLetterController.text.trim().isEmpty
          ? null
          : _coverLetterController.text.trim(),
    );
  }

  void _showValidationErrors(ValidationFailure failure) {
    setState(() {
      _cvUrlServerError = failure.fieldErrors['cvUrl'];
      _coverLetterServerError = failure.fieldErrors['coverLetter'];
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _formKey.currentState?.validate();
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ApplyCubit, ApplyState>(
      listener: (context, state) {
        final failure = state.failure;
        if (state.status == ApplyStatus.failure && failure != null) {
          if (failure is ValidationFailure) {
            _showValidationErrors(failure);
            return;
          }
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(failure.message)));
        }
        if (state.status == ApplyStatus.success) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Candidature envoyée.')));
          context.go('/applications');
        }
      },
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              widget.offer?.title ?? 'Nouvelle candidature',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            if (widget.offer != null) Text(widget.offer!.companyName),
            const SizedBox(height: 24),
            TextFormField(
              controller: _cvUrlController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Lien du CV',
                hintText: 'https://…',
                prefixIcon: Icon(Icons.link),
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  _cvUrlServerError ?? ApplicationFormValidators.cvUrl(value),
              onChanged: (_) {
                if (_cvUrlServerError != null) {
                  setState(() => _cvUrlServerError = null);
                }
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _coverLetterController,
              maxLines: 6,
              maxLength: ApplicationFormValidators.maxCoverLetterLength,
              decoration: const InputDecoration(
                labelText: 'Lettre de motivation (facultatif)',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              validator: (value) =>
                  _coverLetterServerError ??
                  ApplicationFormValidators.coverLetter(value),
              onChanged: (_) {
                if (_coverLetterServerError != null) {
                  setState(() => _coverLetterServerError = null);
                }
              },
            ),
            const SizedBox(height: 24),
            BlocBuilder<ApplyCubit, ApplyState>(
              builder: (context, state) {
                return FilledButton(
                  onPressed: state.status == ApplyStatus.submitting
                      ? null
                      : _submit,
                  child: state.status == ApplyStatus.submitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Envoyer ma candidature'),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
