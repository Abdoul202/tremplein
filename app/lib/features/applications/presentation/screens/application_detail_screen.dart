import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:open_filex/open_filex.dart';

import '../../../../core/ui/state_widgets.dart';
import '../../../auth/domain/entities/auth_user.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../recruiter/presentation/cubit/interview_cubit.dart';
import '../../../recruiter/presentation/validation/interview_form_validators.dart';
import '../../domain/entities/application.dart';
import '../../domain/entities/interview.dart';
import '../bloc/application_detail_bloc.dart';
import '../widgets/application_status_chip.dart';

class ApplicationDetailScreen extends StatefulWidget {
  const ApplicationDetailScreen({required this.applicationId, super.key});

  final String applicationId;

  @override
  State<ApplicationDetailScreen> createState() =>
      _ApplicationDetailScreenState();
}

class _ApplicationDetailScreenState extends State<ApplicationDetailScreen> {
  @override
  void initState() {
    super.initState();
    context.read<ApplicationDetailBloc>().add(
      ApplicationDetailStarted(widget.applicationId),
    );
    context.read<InterviewCubit>().load(widget.applicationId);
  }

  void _retry() {
    context.read<ApplicationDetailBloc>().add(
      ApplicationDetailRefreshed(widget.applicationId),
    );
    context.read<InterviewCubit>().load(widget.applicationId);
  }

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthBloc, UserRole?>(
      (bloc) => bloc.state.user?.role,
    );

    return MultiBlocListener(
      listeners: [
        BlocListener<ApplicationDetailBloc, ApplicationDetailState>(
          listener: (context, state) {
            if (state.failure != null && !state.isUpdating) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(state.failure!.message)));
            }
            final cvMessage = state.cvMessage;
            if (cvMessage != null) {
              OpenFilex.open(cvMessage);
            }
          },
        ),
        BlocListener<InterviewCubit, InterviewState>(
          listener: (context, state) {
            if (state.failure != null && !state.isMutating) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(state.failure!.message)));
            }
          },
        ),
      ],
      child: BlocBuilder<ApplicationDetailBloc, ApplicationDetailState>(
        builder: (context, state) {
          switch (state.status) {
            case ApplicationDetailStatus.initial:
            case ApplicationDetailStatus.loading:
              if (state.application != null) {
                return _content(context, state, role);
              }
              return const Center(child: CircularProgressIndicator());
            case ApplicationDetailStatus.error:
              return StateView(
                icon: Icons.error_outline,
                title: 'Chargement impossible',
                message: state.failure?.message,
                onRetry: _retry,
              );
            case ApplicationDetailStatus.content:
              final application = state.application;
              if (application == null) {
                return const StateView(
                  icon: Icons.description_outlined,
                  title: 'Candidature indisponible',
                );
              }
              return _content(context, state, role);
          }
        },
      ),
    );
  }

  Widget _content(
    BuildContext context,
    ApplicationDetailState state,
    UserRole? role,
  ) {
    final application = state.application!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Text(
          application.offerTitle.isNotEmpty
              ? application.offerTitle
              : 'Candidature ${application.id.substring(0, 8)}',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ApplicationStatusChip(status: application.status),
            if (application.companyName.isNotEmpty)
              Chip(label: Text(application.companyName)),
            if (application.studentFullName.isNotEmpty)
              Chip(label: Text('Étudiant ${application.studentFullName}')),
          ],
        ),
        if (state.failure != null) ...[
          const SizedBox(height: 12),
          InlineError(message: state.failure!.message, onRetry: _retry),
        ],
        const SizedBox(height: 24),
        Text('Pièces', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        ListTile(
          leading: state.isDownloadingCv
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.description_outlined),
          title: const Text('CV'),
          subtitle: Text(application.cvUrl),
          trailing: application.cvKey == null
              ? const Icon(Icons.link, size: 18)
              : const Icon(Icons.open_in_new, size: 18),
          onTap: application.cvKey == null || state.isDownloadingCv
              ? null
              : () => context.read<ApplicationDetailBloc>().add(
                  ApplicationCvDownloadRequested(application),
                ),
        ),
        if (application.coverLetter != null) ...[
          const SizedBox(height: 12),
          Text(
            'Lettre de motivation',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(application.coverLetter!),
        ],
        if (role == UserRole.recruiter) ...[
          const SizedBox(height: 24),
          Text(
            'Changer le statut',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          _statusActions(context, application, state.isUpdating),
        ],
        const SizedBox(height: 32),
        Text('Entretiens', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        _interviews(context, role),
      ],
    );
  }

  Widget _statusActions(
    BuildContext context,
    Application application,
    bool isUpdating,
  ) {
    final transitions = application.status.allowedTransitions;
    if (transitions.isEmpty) {
      return const Text('Ce statut est final.');
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final status in transitions)
          OutlinedButton(
            onPressed: isUpdating
                ? null
                : () {
                    context.read<ApplicationDetailBloc>().add(
                      ApplicationStatusChangeRequested(
                        id: application.id,
                        status: status,
                      ),
                    );
                  },
            child: Text(status.actionLabel),
          ),
      ],
    );
  }

  Widget _interviews(BuildContext context, UserRole? role) {
    return BlocBuilder<InterviewCubit, InterviewState>(
      builder: (context, state) {
        switch (state.status) {
          case InterviewViewStatus.initial:
          case InterviewViewStatus.loading:
            if (state.interviews.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            return _interviewList(context, state, role);
          case InterviewViewStatus.error:
            return StateView(
              icon: Icons.event_busy_outlined,
              title: 'Entretiens indisponibles',
              message: state.failure?.message,
              compact: true,
              onRetry: () =>
                  context.read<InterviewCubit>().load(widget.applicationId),
            );
          case InterviewViewStatus.content:
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.interviews.isEmpty)
                  const StateView(
                    icon: Icons.event_outlined,
                    title: 'Aucun entretien',
                    message: 'Les entretiens proposés apparaîtront ici.',
                    compact: true,
                  )
                else
                  _interviewList(context, state, role),
                if (role == UserRole.recruiter) ...[
                  const SizedBox(height: 16),
                  _InterviewProposeForm(applicationId: widget.applicationId),
                ],
              ],
            );
        }
      },
    );
  }

  Widget _interviewList(
    BuildContext context,
    InterviewState state,
    UserRole? role,
  ) {
    return Column(
      children: [
        for (final interview in state.interviews)
          _interviewCard(context, interview, role, state.isMutating),
      ],
    );
  }

  Widget _interviewCard(
    BuildContext context,
    Interview interview,
    UserRole? role,
    bool isMutating,
  ) {
    final studentActions =
        role == UserRole.student &&
        interview.status == InterviewStatus.proposed;
    final recruiterActions =
        role == UserRole.recruiter &&
        (interview.status == InterviewStatus.proposed ||
            interview.status == InterviewStatus.confirmed);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _formatDateTime(interview.scheduledAt),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              '${interview.mode.label} · ${interview.status.label}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (interview.location != null) Text(interview.location!),
            if (interview.note != null) Text(interview.note!),
            if (studentActions || recruiterActions) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  if (studentActions) ...[
                    OutlinedButton(
                      onPressed: isMutating
                          ? null
                          : () => _updateInterview(
                              context,
                              interview,
                              InterviewAction.confirmed,
                            ),
                      child: const Text('Confirmer'),
                    ),
                    OutlinedButton(
                      onPressed: isMutating
                          ? null
                          : () => _updateInterview(
                              context,
                              interview,
                              InterviewAction.declined,
                            ),
                      child: const Text('Refuser'),
                    ),
                  ],
                  if (recruiterActions)
                    OutlinedButton(
                      onPressed: isMutating
                          ? null
                          : () => _updateInterview(
                              context,
                              interview,
                              InterviewAction.cancelled,
                            ),
                      child: const Text('Annuler'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  static const List<String> _months = <String>[
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];

  static String _formatDateTime(DateTime value) {
    final local = value.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.day} ${_months[local.month - 1]} ${local.year} à $hour:$minute';
  }

  void _updateInterview(
    BuildContext context,
    Interview interview,
    InterviewAction action,
  ) {
    context.read<InterviewCubit>().update(id: interview.id, action: action);
  }
}

class _InterviewProposeForm extends StatefulWidget {
  const _InterviewProposeForm({required this.applicationId});

  final String applicationId;

  @override
  State<_InterviewProposeForm> createState() => _InterviewProposeFormState();
}

class _InterviewProposeFormState extends State<_InterviewProposeForm> {
  final _formKey = GlobalKey<FormState>();
  final _scheduledAtController = TextEditingController(
    text: DateTime.now()
        .add(const Duration(days: 1))
        .toIso8601String()
        .substring(0, 16),
  );
  final _locationController = TextEditingController();
  final _noteController = TextEditingController();
  InterviewMode _mode = InterviewMode.remote;

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) {
      return;
    }
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
    );
    if (time == null || !mounted) {
      return;
    }
    final value = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(
      () => _scheduledAtController.text = value.toIso8601String().substring(
        0,
        16,
      ),
    );
  }

  @override
  void dispose() {
    _scheduledAtController.dispose();
    _locationController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final scheduledAt = DateTime.tryParse(_scheduledAtController.text.trim());
    if (scheduledAt == null) {
      return;
    }
    context.read<InterviewCubit>().propose(
      applicationId: widget.applicationId,
      scheduledAt: scheduledAt,
      mode: _mode,
      location: _locationController.text.trim().isEmpty
          ? null
          : _locationController.text.trim(),
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
    );
    _formKey.currentState!.reset();
    setState(() => _mode = InterviewMode.remote);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Proposer un entretien',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _scheduledAtController,
                readOnly: true,
                onTap: _pickDateTime,
                decoration: InputDecoration(
                  labelText: 'Date et heure',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.event_outlined),
                    tooltip: 'Choisir la date et l’heure',
                    onPressed: _pickDateTime,
                  ),
                ),
                validator: InterviewFormValidators.scheduledAt,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<InterviewMode>(
                initialValue: _mode,
                decoration: const InputDecoration(
                  labelText: 'Mode',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final mode in InterviewMode.values)
                    DropdownMenuItem(value: mode, child: Text(mode.label)),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _mode = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Lieu (facultatif)',
                  border: OutlineInputBorder(),
                ),
                validator: InterviewFormValidators.location,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Note (facultatif)',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                validator: InterviewFormValidators.note,
              ),
              const SizedBox(height: 12),
              BlocBuilder<InterviewCubit, InterviewState>(
                builder: (context, state) {
                  return FilledButton(
                    onPressed: state.isMutating ? null : _submit,
                    child: const Text('Proposer'),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
