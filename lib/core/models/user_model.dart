import 'package:flutter/material.dart';
import '../theme/vs_colors.dart';

class UserModel {
  final int id;
  final String name;
  final String firstName;
  final String lastName;
  final String email;
  final String username;
  final int userType;
  final String roleLabel;
  final String avatar;
  final String initials;
  final String? designation;
  final String? designationLabel;
  final int? classId;
  final int? sectionId;
  final String? admissionNumber;
  final String? mobileNumber;
  final int status;
  final String? schoolName;

  const UserModel({
    required this.id,
    required this.name,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.username,
    required this.userType,
    required this.roleLabel,
    required this.avatar,
    required this.initials,
    this.designation,
    this.designationLabel,
    this.classId,
    this.sectionId,
    this.admissionNumber,
    this.mobileNumber,
    required this.status,
    this.schoolName,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id:               json['id'] as int,
      name:             json['name'] as String? ?? '',
      firstName:        json['first_name'] as String? ?? '',
      lastName:         json['last_name'] as String? ?? '',
      email:            json['email'] as String? ?? '',
      username:         json['username'] as String? ?? '',
      userType:         (json['user_type'] as num).toInt(),
      roleLabel:        json['role_label'] as String? ?? '',
      avatar:           json['avatar'] as String? ?? '',
      initials:         json['initials'] as String? ?? '',
      designation:      json['designation'] as String?,
      designationLabel: json['designation_label'] as String?,
      classId:          (json['class_id'] as num?)?.toInt(),
      sectionId:        (json['section_id'] as num?)?.toInt(),
      admissionNumber:  json['admission_number'] as String?,
      mobileNumber:     json['mobile_number'] as String?,
      status:           (json['status'] as num?)?.toInt() ?? 1,
      schoolName:       json['school_name'] as String?,
    );
  }

  /// Which tab role key to use for bottom nav
  String get tabRole {
    switch (userType) {
      case 1: return 'admin';
      case 2: return _employeeTabRole;
      case 3: return 'student';
      case 4: return 'parent';
      default: return 'student';
    }
  }

  String get _employeeTabRole {
    switch (designation) {
      case 'principal':
      case 'vice_principal': return 'principal';
      case 'librarian':      return 'librarian';
      case 'accountant':     return 'accountant';
      case 'receptionist':   return 'receptionist';
      case 'cooking_staff':
      case 'other_staff':    return 'general_staff';
      default:               return 'teacher';
    }
  }

  Color get accentColor {
    switch (userType) {
      case 1: return VSColors.red;
      case 2: return roleAccent(designation ?? 'other_staff');
      case 3: return VSColors.teal;
      case 4: return VSColors.green;
      default: return VSColors.teal;
    }
  }
}
