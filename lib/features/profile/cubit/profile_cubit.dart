import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/profile_repository.dart';
import '../models/user_profile.dart';

enum ProfileStatus { initial, loading, missing, ready, saving, failure }

class ProfileState extends Equatable {
  const ProfileState({
    this.status = ProfileStatus.initial,
    this.profile,
    this.errorMessage,
  });

  final ProfileStatus status;
  final UserProfile? profile;
  final String? errorMessage;

  ProfileState copyWith({
    ProfileStatus? status,
    UserProfile? profile,
    String? errorMessage, // intentionally not preserved
  }) =>
      ProfileState(
        status: status ?? this.status,
        profile: profile ?? this.profile,
        errorMessage: errorMessage,
      );

  @override
  List<Object?> get props => [status, profile, errorMessage];
}

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(this._repo) : super(const ProfileState());

  final ProfileRepository _repo;

  Future<void> load() async {
    emit(const ProfileState(status: ProfileStatus.loading));
    try {
      final profile = await _repo.fetch();
      emit(profile == null
          ? const ProfileState(status: ProfileStatus.missing)
          : ProfileState(status: ProfileStatus.ready, profile: profile));
    } on ProfileFailure catch (e) {
      emit(ProfileState(status: ProfileStatus.failure, errorMessage: e.message));
    }
  }

  Future<void> save({
    required String fullName,
    required DateTime dateOfBirth,
    String? email,
  }) async {
    final hadProfile = state.profile != null;
    emit(state.copyWith(status: ProfileStatus.saving));
    try {
      final saved = await _repo.save(
        fullName: fullName,
        dateOfBirth: dateOfBirth,
        email: email,
      );
      emit(ProfileState(status: ProfileStatus.ready, profile: saved));
    } on ProfileFailure catch (e) {
      emit(state.copyWith(
        status: hadProfile ? ProfileStatus.ready : ProfileStatus.missing,
        errorMessage: e.message,
      ));
    }
  }

  /// Called on logout so the next user never sees the previous user's name
  void reset() => emit(const ProfileState());
}