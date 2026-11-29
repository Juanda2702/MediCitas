import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/admin_record.dart';
import '../repositories/admin_repository.dart';
import '../viewmodels/admin_viewmodel.dart';
import '../viewmodels/session_viewmodel.dart';
import '../widgets/patient_components.dart';
import '../widgets/app_status.dart';

class RoleHomeScreen extends StatelessWidget {
  const RoleHomeScreen({super.key});
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (ctx) => AdminViewModel(ctx.read<AdminRepository>()),
    child: const _Panel(),
  );
}

class _Panel extends StatefulWidget {
  const _Panel();
  @override
  State<_Panel> createState() => _PanelState();
}

class _PanelState extends State<_Panel> {
  static const titles = [
    'Panel de administración',
    'Gestión de médicos',
    'Gestión de horarios',
    'Gestión de citas',
    'Gestión de usuarios',
  ];
  int page = 0;
  String query = '', status = 'Todos';
  String? doctorFilter;
  DateTime? date;
  AdminRecord? editing;
  bool doctorForm = false;
  void navigate(int index) => setState(() {
    page = index;
    query = '';
    doctorForm = false;
    editing = null;
  });
  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminViewModel>();
    final session = context.watch<SessionViewModel>();
    final doctors = vm.data[AdminCollection.medicos] ?? [];
    final visits = vm.data[AdminCollection.citas] ?? [];
    final patients = vm.data[AdminCollection.usuarios] ?? [];
    final sources = switch (page) {
      0 => [
        AdminCollection.medicos,
        AdminCollection.citas,
        AdminCollection.usuarios,
      ],
      1 => [AdminCollection.medicos],
      2 => [
        AdminCollection.medicos,
        if (vm.doctor != null) AdminCollection.horarios,
      ],
      3 => [AdminCollection.citas, AdminCollection.medicos],
      _ => [AdminCollection.usuarios],
    };
    final missing = sources.where((c) => !vm.data.containsKey(c)).firstOrNull;
    return PopScope(
      canPop: page == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !vm.busy) navigate(0);
      },
      child: Scaffold(
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                key: ValueKey(page),
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      if (page != 0)
                        BackButton(
                          onPressed: vm.busy ? () {} : () => navigate(0),
                        ),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            titles[page],
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (vm.busy) const LinearProgressIndicator(),
                  if (vm.message != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: AppMessage(
                        message: vm.message!,
                        isError: vm.messageIsError,
                      ),
                    ),
                  if (missing != null && vm.errors.containsKey(missing))
                    TextButton(
                      onPressed: () => setState(() => vm.observe(missing)),
                      child: Text('${vm.errors[missing]} Reintentar'),
                    )
                  else if (missing != null)
                    const LinearProgressIndicator()
                  else if (page == 0) ...[
                    PatientCard(
                      child: Column(
                        children: [
                          for (final metric in [
                            ('Médicos', doctors.length),
                            ('Pacientes', patients.length),
                            for (final state in [
                              'reservada',
                              'cancelada',
                              'finalizada',
                            ])
                              (
                                'Citas ${state}s',
                                visits
                                    .where((a) => a.label('estado') == state)
                                    .length,
                              ),
                          ])
                            ListTile(
                              title: Text(metric.$1),
                              trailing: Text(
                                '${metric.$2}',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                        ],
                      ),
                    ),
                    for (var i = 1; i < titles.length; i++)
                      ListTile(
                        title: Text(titles[i]),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => navigate(i),
                      ),
                    if (session.noticeIsError) Text(session.notice ?? ''),
                    OutlinedButton.icon(
                      onPressed: session.busy ? null : session.signOut,
                      icon: const Icon(Icons.logout),
                      label: const Text('Cerrar sesión'),
                    ),
                  ] else if (page == 1) ...[
                    if (doctorForm)
                      _DoctorForm(
                        key: ValueKey(editing?.id),
                        original: editing,
                        onClose: () => setState(() => doctorForm = false),
                      )
                    else ...[
                      const Text('Buscar médico o especialidad'),
                      const SizedBox(height: 4),
                      TextField(
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                        ),
                        onChanged: (v) =>
                            setState(() => query = v.toLowerCase()),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => setState(() {
                          editing = null;
                          doctorForm = true;
                        }),
                        icon: const Icon(Icons.add),
                        label: const Text('Registrar médico'),
                      ),
                      if (doctors.isEmpty)
                        const Text('Aún no hay médicos registrados.'),
                      for (final d in doctors.where(
                        (r) => '${r.label('nombre')} ${r.label('especialidad')}'
                            .toLowerCase()
                            .contains(query),
                      ))
                        ListTile(
                          title: Text(d.label('nombre')),
                          subtitle: Text(
                            "${d.label('especialidad')} · ${d.fields['activo'] == true ? 'Activo' : 'Inactivo'}",
                          ),
                          trailing: const Icon(Icons.edit_outlined),
                          onTap: () => setState(() {
                            editing = d;
                            doctorForm = true;
                          }),
                        ),
                    ],
                  ] else if (page == 2) ...[
                    _doctorPicker(doctors, vm.doctor, (id) {
                      if (id != null) vm.selectDoctor(id);
                    }),
                    const SizedBox(height: 12),
                    if (vm.doctor != null) _Slots(key: ValueKey(vm.doctor)),
                  ] else if (page == 3) ...[
                    _doctorPicker(
                      doctors,
                      doctorFilter,
                      (id) => setState(() => doctorFilter = id),
                      all: true,
                    ),
                    const SizedBox(height: 12),
                    _AdminFilter(
                      label: 'Estado',
                      value: status,
                      options: {
                        for (final s in [
                          'Todos',
                          'reservada',
                          'cancelada',
                          'finalizada',
                        ])
                          s: s,
                      },
                      onSelected: (v) => setState(() => status = v),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      children: [
                        TextButton.icon(
                          icon: const Icon(Icons.today),
                          label: Text(
                            date == null ? 'Filtrar fecha' : patientDate(date!),
                          ),
                          onPressed: () async {
                            final d = await showDatePicker(
                              context: context,
                              initialDate: date ?? DateTime.now(),
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2200),
                            );
                            if (mounted && d != null) setState(() => date = d);
                          },
                        ),
                        if (date != null)
                          TextButton(
                            child: const Text('Todas las fechas'),
                            onPressed: () => setState(() => date = null),
                          ),
                      ],
                    ),
                    ..._visits(vm, visits),
                  ] else ...[
                    if (patients.isEmpty)
                      const Text('Aún no hay pacientes registrados.'),
                    for (final p in patients)
                      SwitchListTile(
                        title: Text(p.label('nombre')),
                        subtitle: Text(
                          "${p.label('correo')} · ${p.fields['activo'] == true ? 'Activo' : 'Inactivo'}",
                        ),
                        value: p.fields['activo'] == true,
                        onChanged: vm.busy
                            ? null
                            : (v) => vm.run(
                                () => vm.repository.setActive(p.id, v),
                              ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _doctorPicker(
    List<AdminRecord> doctors,
    String? value,
    ValueChanged<String?> select, {
    bool all = false,
  }) => _AdminFilter(
    label: 'Seleccionar médico',
    value: value ?? (all ? '' : null),
    options: {
      if (all) '': 'Todos los médicos',
      for (final d in doctors) d.id: d.label('nombre'),
    },
    onSelected: (v) => select(v == '' ? null : v),
  );
  List<Widget> _visits(AdminViewModel vm, List<AdminRecord> visits) {
    final matches =
        visits
            .where(
              (a) =>
                  (doctorFilter == null ||
                      doctorFilter == a.label('medicoId')) &&
                  (status == 'Todos' || status == a.label('estado')) &&
                  (date == null || DateUtils.isSameDay(date, a.date('fecha'))),
            )
            .toList()
          ..sort((a, b) => b.date('fecha').compareTo(a.date('fecha')));
    if (matches.isEmpty) {
      return [const Text('No hay citas para esta selección.')];
    }
    return [
      for (final a in matches)
        ExpansionTile(
          key: ValueKey(a.id),
          title: Text(a.label('pacienteNombre')),
          subtitle: Text("${a.label('medicoNombre')} · ${a.label('estado')}"),
          children: [
            Text(
              "${a.label('especialidad')} · ${patientDate(a.date('fecha'))} · ${patientHour(a.date('fecha'))}–${patientHour(a.date('fin'))}",
            ),
            if (a.label('estado') == 'reservada' &&
                a.date('fecha').isAfter(DateTime.now()))
              TextButton(
                onPressed: vm.busy
                    ? null
                    : () async {
                        if (await _confirm(
                              context,
                              '¿Cancelar esta cita y liberar su horario?',
                            ) &&
                            mounted) {
                          await vm.run(
                            () => vm.repository.transition(a.id, true),
                          );
                        }
                      },
                child: const Text('Cancelar cita'),
              ),
            if (a.label('estado') == 'reservada' &&
                !a.date('fin').isAfter(DateTime.now()))
              TextButton(
                onPressed: vm.busy
                    ? null
                    : () => vm.run(() => vm.repository.transition(a.id, false)),
                child: const Text('Marcar como finalizada'),
              ),
          ],
        ),
    ];
  }
}

Future<bool> _confirm(BuildContext context, String title) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    ) ??
    false;

class _DoctorForm extends StatefulWidget {
  const _DoctorForm({super.key, this.original, required this.onClose});
  final AdminRecord? original;
  final VoidCallback onClose;
  @override
  State<_DoctorForm> createState() => _DoctorFormState();
}

class _DoctorFormState extends State<_DoctorForm> {
  final form = GlobalKey<FormState>();
  late final fields = <String, dynamic>{
    'activo': true,
    'destacado': false,
    ...?widget.original?.fields,
  };
  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminViewModel>();
    return PatientCard(
      child: Form(
        key: form,
        child: Column(
          children: [
            for (final (key, label, max) in [
              ('nombre', 'Nombre', 120),
              ('especialidad', 'Especialidad', 120),
              ('descripcion', 'Descripción', 2000),
              ('experiencia', 'Experiencia', 1000),
              ('valoracion', 'Valoración (1–5, opcional)', 8),
            ]) ...[
              Align(alignment: Alignment.centerLeft, child: Text(label)),
              const SizedBox(height: 4),
              TextFormField(
                initialValue: fields[key]?.toString(),
                decoration: const InputDecoration(errorMaxLines: 3),
                maxLength: max,
                validator: (v) {
                  final s = v?.trim() ?? '';
                  if ((key == 'nombre' || key == 'especialidad') && s.isEmpty) {
                    return 'Campo obligatorio.';
                  }
                  if (key == 'valoracion' && s.isNotEmpty) {
                    final n = double.tryParse(s.replaceAll(',', '.'));
                    if (n == null || !n.isFinite || n < 1 || n > 5) {
                      return 'Usa un valor entre 1 y 5.';
                    }
                  }
                  return null;
                },
                onSaved: (v) => fields[key] = key == 'valoracion'
                    ? double.tryParse((v ?? '').replaceAll(',', '.'))
                    : (v ?? '').trim(),
              ),
              const SizedBox(height: 8),
            ],
            for (final (key, label) in [
              ('activo', 'Activo'),
              ('destacado', 'Destacado'),
            ])
              SwitchListTile(
                title: Text(label),
                value: fields[key] == true,
                onChanged: (v) => setState(() => fields[key] = v),
              ),
            FilledButton(
              onPressed: vm.busy
                  ? null
                  : () async {
                      if (!form.currentState!.validate()) return;
                      form.currentState!.save();
                      final saved = await vm.run(
                        () => vm.repository.saveDoctor(widget.original?.id, {
                          for (final k in [
                            'nombre',
                            'especialidad',
                            'descripcion',
                            'experiencia',
                            'activo',
                            'destacado',
                            'valoracion',
                          ])
                            k: fields[k],
                        }),
                      );
                      if (mounted && saved) widget.onClose();
                    },
              child: const Text('Guardar médico'),
            ),
            TextButton(
              onPressed: vm.busy ? null : widget.onClose,
              child: const Text('Volver'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Slots extends StatefulWidget {
  const _Slots({super.key});
  @override
  State<_Slots> createState() => _SlotsState();
}

class _SlotsState extends State<_Slots> {
  DateTime? start, end;
  AdminRecord? editing;
  Future<void> pick(bool first) async {
    final initial = (first ? start : end) ?? start ?? DateTime.now();
    final today = DateUtils.dateOnly(DateTime.now());
    final day = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(today) ? today : initial,
      firstDate: today,
      lastDate: DateTime(2200),
    );
    if (!mounted || day == null) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (!mounted || time == null) return;
    final value = DateTime(
      day.year,
      day.month,
      day.day,
      time.hour,
      time.minute,
    );
    setState(() {
      if (first) {
        start = value;
        if (end == null || !end!.isAfter(value)) {
          end = value.add(const Duration(minutes: 30));
        }
      } else {
        end = value;
      }
    });
  }

  void reset() {
    setState(() {
      start = null;
      end = null;
      editing = null;
    });
  }

  String stamp(DateTime d) => '${patientDate(d)} · ${patientHour(d)}';
  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminViewModel>();
    final rows = [...?vm.data[AdminCollection.horarios]]
      ..sort((a, b) => a.date('fecha').compareTo(b.date('fecha')));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextButton(
          onPressed: () => pick(true),
          child: Text(start == null ? 'Seleccionar inicio' : stamp(start!)),
        ),
        TextButton(
          onPressed: () => pick(false),
          child: Text(end == null ? 'Seleccionar fin' : stamp(end!)),
        ),
        FilledButton(
          onPressed: vm.busy || start == null || end == null
              ? null
              : () async {
                  final ok = await vm.run(
                    () => vm.repository.changeSlot(
                      vm.doctor!,
                      editing,
                      start,
                      end,
                    ),
                  );
                  if (mounted && ok) reset();
                },
          child: Text(editing == null ? 'Crear horario' : 'Guardar horario'),
        ),
        if (editing != null)
          TextButton(onPressed: reset, child: const Text('Descartar edición')),
        if (rows.isEmpty) const Text('Sin horarios registrados.'),
        for (final s in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${stamp(s.date('fecha'))} – ${patientHour(s.date('fin'))}',
                ),
                Text(s.fields['citaId'] == null ? 'Disponible' : 'Ocupado'),
                if (s.fields['citaId'] == null)
                  Wrap(
                    children: [
                      IconButton(
                        tooltip: 'Editar horario',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: vm.busy
                            ? null
                            : () => setState(() {
                                editing = s;
                                start = s.date('fecha');
                                end = s.date('fin');
                              }),
                      ),
                      IconButton(
                        tooltip: 'Eliminar horario',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: vm.busy
                            ? null
                            : () async {
                                if (await _confirm(
                                      context,
                                      '¿Eliminar este horario disponible?',
                                    ) &&
                                    mounted) {
                                  await vm.run(
                                    () => vm.repository.changeSlot(
                                      vm.doctor!,
                                      s,
                                      null,
                                      null,
                                    ),
                                  );
                                }
                              },
                      ),
                    ],
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _AdminFilter extends StatelessWidget {
  const _AdminFilter({
    required this.label,
    required this.value,
    required this.options,
    required this.onSelected,
  });
  final String label;
  final String? value;
  final Map<String, String> options;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 4),
      PopupMenuButton<String>(
        tooltip: label,
        enabled: options.isNotEmpty,
        position: PopupMenuPosition.under,
        onSelected: onSelected,
        itemBuilder: (_) => [
          for (final item in options.entries)
            PopupMenuItem(
              value: item.key,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(item.value),
              ),
            ),
        ],
        child: InputDecorator(
          decoration: const InputDecoration(),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  options[value] ??
                      (options.isEmpty
                          ? 'Sin médicos disponibles'
                          : 'Elegir médico'),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_drop_down),
            ],
          ),
        ),
      ),
    ],
  );
}
