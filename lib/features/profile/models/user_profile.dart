import 'package:equatable/equatable.dart';

class UserProfile extends Equatable {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.dateOfBirth,
    this.email,
  });

  final String id;
  final String fullName;
  final DateTime dateOfBirth;
  final String? email;

  /// "Mohit Sharma" -> "Mohit" (used in the greeting)
  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  int get age => ageOf(dateOfBirth);

  static int ageOf(DateTime dob, [DateTime? now]) {
    final today = now ?? DateTime.now();
    var age = today.year - dob.year;
    if (today.month < dob.month ||
        (today.month == dob.month && today.day < dob.day)) {
      age--;
    }
    return age;
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    id: json['id'] as String,
    fullName: json['full_name'] as String,
    dateOfBirth: DateTime.parse(json['date_of_birth'] as String),
    email: json['email'] as String?,
  );

  @override
  List<Object?> get props => [id, fullName, dateOfBirth, email];
}