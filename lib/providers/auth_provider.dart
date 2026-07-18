import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:employee_call_recorder/models/employee.dart';
import 'package:employee_call_recorder/database/database_helper.dart';
import 'package:employee_call_recorder/services/storage_service.dart';

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});

class AuthNotifier extends StateNotifier<AuthState> {
  final _db = DatabaseHelper();
  final _storage = storageService;

  AuthNotifier() : super(AuthState.initial());

  Future<void> login({
    required String employeeId,
    required String employeeName,
    required String email,
  }) async {
    try {
      state = state.copyWith(isLoading: true);

      // Create employee record
      final employee = Employee(
        id: employeeId,
        name: employeeName,
        email: email,
        createdAt: DateTime.now(),
      );

      await _db.insertEmployee(employee);
      await _storage.setString('employee_id', employeeId);
      await _storage.setString('employee_name', employeeName);
      await _storage.setBool('is_logged_in', true);

      state = state.copyWith(
        isLoading: false,
        currentEmployee: employee,
        isLoggedIn: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> logout() async {
    try {
      await _storage.setBool('is_logged_in', false);
      await _storage.remove('employee_id');
      await _storage.remove('employee_name');

      state = AuthState.initial();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> checkLoginStatus() async {
    try {
      final isLoggedIn = await _storage.getBool('is_logged_in');

      if (isLoggedIn) {
        final employeeId = await _storage.getString('employee_id');
        final employeeName = await _storage.getString('employee_name');

        if (employeeId != null) {
          final employee = await _db.getEmployee(employeeId);
          state = state.copyWith(
            isLoggedIn: true,
            currentEmployee: employee,
          );
        }
      }
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

class AuthState {
  final bool isLoading;
  final bool isLoggedIn;
  final Employee? currentEmployee;
  final String? error;

  AuthState({
    required this.isLoading,
    required this.isLoggedIn,
    this.currentEmployee,
    this.error,
  });

  factory AuthState.initial() {
    return AuthState(
      isLoading: false,
      isLoggedIn: false,
    );
  }

  AuthState copyWith({
    bool? isLoading,
    bool? isLoggedIn,
    Employee? currentEmployee,
    String? error,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      currentEmployee: currentEmployee ?? this.currentEmployee,
      error: error ?? this.error,
    );
  }
}
