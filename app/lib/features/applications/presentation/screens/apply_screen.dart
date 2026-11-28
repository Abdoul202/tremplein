import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/failure.dart';
import '../../../offers/domain/entities/offer.dart';
import '../../../upload/presentation/cubit/cv_upload_cubit.dart';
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
  String? _cvKeyServerError;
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
      _cvKeyServerError = null;
      _coverLetterServerError = null;
    });
    final upload = context.read<CvUploadCubit>().state;
    final useUpload = upload.hasCompletedUpload;
    context.read<ApplyCubit>().submit(
      offerId: widget.offerId,
      cvUrl: useUpload ? null : _cvUrlController.text.trim(),
      cvKey: useUpload ? upload.key : null,
      coverLetter: _coverLetterController.text.trim().isEmpty
          ? null
          : _coverLetterController.text.trim(),
    );
  }

  void _showValidationErrors(ValidationFailure failure) {
    setState(() {
      _cvUrlServerError = failure.fieldErrors['cvUrl'];
      _cvKeyServerError = failure.fieldErrors['cvKey'];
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
      child: BlocBuilder<CvUploadCubit, CvUploadState>(
        builder: (context, upload) {
          return Form(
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
                _uploadPanel(context, upload),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _cvUrlController,
                  keyboardType: TextInputType.url,
                  enabled: !upload.hasCompletedUpload,
                  decoration: InputDecoration(
                    labelText: upload.hasCompletedUpload
                        ? 'Lien du CV (non utilisé)'
                        : 'Lien du CV',
                    hintText: 'https://…',
                    prefixIcon: const Icon(Icons.link),
                    border: const OutlineInputBorder(),
                    helperText: upload.hasCompletedUpload
                        ? 'Un CV PDF a été téléversé — le lien est ignoré.'
                        : null,
                  ),
                  validator: (value) {
                    if (upload.hasCompletedUpload) {
                      return _cvUrlServerError;
                    }
                    return _cvUrlServerError ??
                        ApplicationFormValidators.cvUrl(value);
                  },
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
                    final disabled =
                        state.status == ApplyStatus.submitting || upload.isBusy;
                    return FilledButton(
                      onPressed: disabled ? null : _submit,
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
          );
        },
      ),
    );
  }

  Widget _uploadPanel(BuildContext context, CvUploadState upload) {
    final errorColor = Theme.of(context).colorScheme.error;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'CV PDF (5 Mo maximum)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: upload.isBusy
                  ? null
                  : () => context.read<CvUploadCubit>().pickAndUpload(),
              icon: const Icon(Icons.upload_file),
              label: const Text('Choisir et téléverser un PDF'),
            ),
            if (upload.fileName != null) ...[
              const SizedBox(height: 8),
              Text('Fichier : ${upload.fileName}'),
            ],
            if (upload.status == CvUploadStatus.picking) ...[
              const SizedBox(height: 8),
              const Text('Sélection du fichier…'),
            ],
            if (upload.status == CvUploadStatus.signing) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              const Text('Signature de l’URL…'),
            ],
            if (upload.status == CvUploadStatus.uploading) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(value: upload.progress),
              const SizedBox(height: 8),
              Text('Téléversement : ${(upload.progress * 100).round()} %'),
            ],
            if (upload.status == CvUploadStatus.done) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text('CV prêt : ${upload.key}')),
                  TextButton(
                    onPressed: () => context.read<CvUploadCubit>().reset(),
                    child: const Text('Réinitialiser'),
                  ),
                ],
              ),
            ],
            if (upload.status == CvUploadStatus.failure) ...[
              const SizedBox(height: 8),
              Text(
                upload.message ?? 'Le téléversement a échoué.',
                style: TextStyle(color: errorColor),
              ),
            ],
            if (_cvKeyServerError != null) ...[
              const SizedBox(height: 8),
              Text(_cvKeyServerError!, style: TextStyle(color: errorColor)),
            ],
          ],
        ),
      ),
    );
  }
}
