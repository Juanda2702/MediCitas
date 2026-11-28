import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_failure.dart';
import '../core/form_validators.dart';
import '../models/appointment.dart';
import '../models/doctor.dart';
import '../models/schedule.dart';
import '../repositories/patient_repository.dart';
import '../usecases/manage_appointment.dart';

class PatientViewModel extends ChangeNotifier {
  PatientViewModel(this._repository, this.patientId, {this.now = DateTime.now})
    : _manage = ManageAppointment(_repository, now: now) {
    reload();
    _clock = Timer.periodic(const Duration(minutes: 1), (_) => _publish());
  }

  final PatientRepository _repository;
  final ManageAppointment _manage;
  final String patientId;
  final DateTime Function() now;
  late final Timer _clock;
  StreamSubscription<List<Doctor>>? _doctorsSubscription;
  StreamSubscription<List<Appointment>>? _appointmentsSubscription;
  StreamSubscription<List<Schedule>>? _schedulesSubscription;
  bool _disposed = false;

  int tab = 0;
  bool history = false;
  bool busy = false;
  String query = '';
  String? specialty;
  Doctor? doctor;
  DateTime? day;
  Schedule? selection;
  String? confirmation;
  String? message;
  bool messageIsError = false;
  List<Doctor>? doctors;
  List<Appointment>? appointments;
  List<Schedule>? schedules;
  String? doctorsError;
  String? appointmentsError;
  String? schedulesError;

  List<String> get specialties =>
      (doctors ?? []).map((item) => item.specialty).toSet().toList()..sort();

  List<Doctor> get filteredDoctors {
    final needle = _normalize(query.trim());
    return (doctors ?? [])
        .where(
          (item) =>
              (specialty == null || item.specialty == specialty) &&
              (_normalize(item.name).contains(needle) ||
                  _normalize(item.specialty).contains(needle)),
        )
        .toList();
  }

  String _normalize(String value) => value
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ü', 'u');

  List<Appointment> get upcoming {
    final current = now();
    return (appointments ?? [])
        .where((item) => item.isUpcoming(current))
        .toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  }

  List<Appointment> get past {
    final current = now();
    return (appointments ?? [])
        .where((item) => !item.isUpcoming(current))
        .toList()
      ..sort((a, b) => b.startsAt.compareTo(a.startsAt));
  }

  List<Schedule> get available {
    final current = now();
    return (schedules ?? [])
        .where(
          (slot) =>
              slot.appointmentId == null && slot.startsAt.isAfter(current),
        )
        .toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  }

  DateTime dayOf(DateTime time) {
    final local = time.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  List<DateTime> get days =>
      available.map((item) => dayOf(item.startsAt)).toSet().toList();

  List<Schedule> get slotsForDay =>
      available.where((item) => dayOf(item.startsAt) == day).toList();

  bool get canReserve => slotsForDay.any((slot) => slot.id == selection?.id);

  void reload() {
    doctorsError = null;
    appointmentsError = null;
    doctors = null;
    appointments = null;
    unawaited(_doctorsSubscription?.cancel());
    unawaited(_appointmentsSubscription?.cancel());
    _doctorsSubscription = _repository.watchDoctors().listen(
      (value) {
        doctors = [...value]..sort((a, b) => a.name.compareTo(b.name));
        doctorsError = null;
        if (!specialties.contains(specialty)) specialty = null;
        _publish();
      },
      onError: (Object _) {
        doctorsError = 'No pudimos cargar el directorio.';
        _publish();
      },
    );
    _appointmentsSubscription = _repository
        .watchAppointments(patientId)
        .listen(
          (value) {
            appointments = value;
            appointmentsError = null;
            _publish();
          },
          onError: (Object _) {
            appointmentsError = 'No pudimos cargar tus citas.';
            _publish();
          },
        );
    _publish();
  }

  void setQuery(String value) {
    query = value;
    _publish();
  }

  void filter(String? value) {
    specialty = value;
    _publish();
  }

  void navigate(int index, {bool showHistory = false}) {
    if (busy) return;
    _leaveDoctor();
    _navigate(index, showHistory: showHistory);
    _publish();
  }

  void _navigate(int index, {bool showHistory = false}) {
    tab = index;
    history = showHistory;
    confirmation = null;
    message = null;
  }

  void openDoctor(Doctor item) {
    if (busy) return;
    _leaveDoctor();
    _navigate(1);
    doctor = item;
    loadSchedules();
  }

  void loadSchedules() {
    final current = doctor;
    if (current == null) return;
    unawaited(_schedulesSubscription?.cancel());
    schedulesError = null;
    schedules = null;
    _schedulesSubscription = _repository
        .watchSchedules(current.id, now())
        .listen(
          (value) {
            schedules = value;
            schedulesError = null;
            if (!days.contains(day)) day = days.firstOrNull;
            _publish();
          },
          onError: (Object _) {
            schedulesError = 'No pudimos consultar los horarios.';
            _publish();
          },
        );
    _publish();
  }

  void _leaveDoctor() {
    unawaited(_schedulesSubscription?.cancel());
    _schedulesSubscription = null;
    doctor = null;
    selection = null;
    day = null;
  }

  void chooseDay(DateTime value) {
    if (busy) return;
    day = value;
    selection = null;
    confirmation = null;
    message = null;
    _publish();
  }

  void chooseSlot(Schedule value) {
    if (busy) return;
    selection = value;
    confirmation = null;
    message = null;
    _publish();
  }

  void ask(String? id) {
    if (busy) return;
    confirmation = id;
    message = null;
    _publish();
  }

  Future<bool> reserve() => _run(() async {
    final selectedDoctor = doctor;
    final slot = selection;
    if (selectedDoctor == null || slot == null || !canReserve) {
      throw const AppFailure('Selecciona un horario disponible.');
    }
    await _manage.reserve(patientId, selectedDoctor, slot);
    _leaveDoctor();
    _navigate(2);
    return 'Tu cita quedó reservada.';
  });

  Future<bool> cancel(Appointment appointment) => _run(() async {
    await _manage.cancel(patientId, appointment);
    confirmation = null;
    return 'Tu cita fue cancelada.';
  });

  Future<bool> saveProfile(String name, String phone) => _run(() async {
    final nameError = FormValidators.name(name);
    if (nameError != null) throw AppFailure(nameError);
    if (!validPhone(phone.trim())) {
      throw const AppFailure('Escribe un teléfono válido.');
    }
    await _repository.updateProfile(patientId, name.trim(), phone.trim());
    return 'Tus datos se actualizaron.';
  });

  static bool validPhone(String phone) =>
      phone.length <= 30 && RegExp(r'^[0-9+(). -]*$').hasMatch(phone);

  Future<bool> _run(Future<String> Function() operation) async {
    if (busy) return false;
    busy = true;
    message = null;
    messageIsError = false;
    _publish();
    try {
      message = await operation();
      return true;
    } on Exception catch (error) {
      message = error is AppFailure
          ? error.message
          : 'No pudimos completar la solicitud.';
      messageIsError = true;
      return false;
    } finally {
      busy = false;
      _publish();
    }
  }

  void _publish() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _clock.cancel();
    unawaited(_doctorsSubscription?.cancel());
    unawaited(_appointmentsSubscription?.cancel());
    unawaited(_schedulesSubscription?.cancel());
    super.dispose();
  }
}
