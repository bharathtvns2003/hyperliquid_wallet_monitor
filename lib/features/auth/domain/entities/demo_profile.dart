import 'package:equatable/equatable.dart';

import 'package:wallet_monitor/features/auth/config/demo_profiles.dart';

// No password. Picking a name is the sign-in.
class DemoProfile extends Equatable {
  const DemoProfile(this.id, this.name);
  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

DemoProfile? profileById(String? id) {
  for (final p in kDemoProfiles) {
    if (p.id == id) return p;
  }
  return null;
}
