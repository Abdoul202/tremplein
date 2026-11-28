import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/failure.dart';
import '../cubit/offer_form_cubit.dart';

class OfferFormScreen extends StatefulWidget {
  const OfferFormScreen({super.key});

  @override
  State<OfferFormScreen> createState() => _OfferFormScreenState();
}

class _OfferFormScreenState extends State<OfferFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _fieldController = TextEditingController();
  final _cityController = TextEditingController();
  final _descriptionController = TextEditingController();
  int _durationMonths = 6;

  @override
  void dispose() {
    _titleController.dispose();
    _fieldController.dispose();
    _cityController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    context.read<OfferFormCubit>().submit(
      title: _titleController.text.trim(),
      field: _fieldController.text.trim(),
      city: _cityController.text.trim(),
      durationMonths: _durationMonths,
      description: _descriptionController.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<OfferFormCubit, OfferFormState>(
      listener: (context, state) {
        final failure = state.failure;
        if (state.status == OfferFormStatus.failure && failure != null) {
          if (failure is ValidationFailure) {
            _formKey.currentState?.validate();
            return;
          }
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(failure.message)));
        }
        if (state.status == OfferFormStatus.success) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Offre publiée.')));
          context.go('/recruiter/offers');
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Publier une offre')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _titleController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Titre du poste',
                    ),
                    validator: (value) =>
                        _fieldError('title', value) ?? _required(value),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _fieldController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Domaine',
                      hintText: 'Ex. Informatique',
                    ),
                    validator: (value) =>
                        _fieldError('field', value) ?? _required(value),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _cityController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Ville'),
                    validator: (value) =>
                        _fieldError('city', value) ?? _required(value),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    initialValue: _durationMonths,
                    decoration: const InputDecoration(labelText: 'Durée'),
                    items: [
                      for (final months in <int>[1, 2, 3, 4, 6, 9, 12, 24])
                        DropdownMenuItem<int>(
                          value: months,
                          child: Text('$months mois'),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _durationMonths = value);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      alignLabelWithHint: true,
                    ),
                    validator: (value) =>
                        _fieldError('description', value) ?? _required(value),
                  ),
                  const SizedBox(height: 24),
                  BlocBuilder<OfferFormCubit, OfferFormState>(
                    builder: (context, state) {
                      return FilledButton(
                        onPressed: state.status == OfferFormStatus.submitting
                            ? null
                            : _submit,
                        child: state.status == OfferFormStatus.submitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Publier l’offre'),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _fieldError(String field, String? value) {
    final failure = context.read<OfferFormCubit>().state.failure;
    if (failure is ValidationFailure) {
      return failure.fieldErrors[field];
    }
    return null;
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ce champ est obligatoire.';
    }
    return null;
  }
}
