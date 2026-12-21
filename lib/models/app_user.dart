class AppUser {
  final String uid;
  final String nama;
  final String email;
  final String fotoProfil;
  final String role; // 'owner' | 'kasir'
  final String? updatedAt;

  const AppUser({
    required this.uid,
    required this.nama,
    required this.email,
    this.fotoProfil = '',
    this.role = 'kasir',
    this.updatedAt,
  });

  bool get isOwner => role.toLowerCase().trim() == 'owner';
  bool get isKasir => !isOwner;

  String get roleLabel => isOwner ? 'Owner' : 'Kasir';

  AppUser copyWith({
    String? uid,
    String? nama,
    String? email,
    String? fotoProfil,
    String? role,
    String? updatedAt,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      nama: nama ?? this.nama,
      email: email ?? this.email,
      fotoProfil: fotoProfil ?? this.fotoProfil,
      role: role ?? this.role,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'nama': nama,
    'email': email,
    'fotoProfil': fotoProfil,
    'role': isOwner ? 'owner' : 'kasir',
    'updatedAt': updatedAt ?? DateTime.now().toIso8601String(),
  };

  factory AppUser.fromMap(Map<String, dynamic> map, String docId) {
    final rawRole = (map['role'] ?? 'kasir').toString().toLowerCase().trim();
    return AppUser(
      uid: (map['uid'] ?? docId).toString(),
      nama: (map['nama'] ?? map['name'] ?? 'Pengguna').toString(),
      email: (map['email'] ?? '').toString(),
      fotoProfil: (map['fotoProfil'] ?? map['photoUrl'] ?? '').toString(),
      role: rawRole == 'owner' ? 'owner' : 'kasir',
      updatedAt: map['updatedAt']?.toString(),
    );
  }
}
