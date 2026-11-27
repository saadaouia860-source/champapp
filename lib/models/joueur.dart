class Joueur {
  final int? id;
  final String nom;
  final String prenom;
  final String dateNaiss;
  final String tel;
  final String photo;
  final String role;
  final int? clubId;
  final String? clubLibelle;

  const Joueur({
    this.id,
    required this.nom,
    required this.prenom,
    required this.dateNaiss,
    required this.tel,
    required this.photo,
    required this.role,
    this.clubId,
    this.clubLibelle,
  });

  bool get isFreeAgent => clubId == null;

  String get fullName => '$prenom$nom'.trim();

  String get clubDisplayName =>
      clubId == null ? 'Free Agent' : (clubLibelle ?? 'Unknown Club');

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'Id': id,
      'Nom': nom,
      'Prenom': prenom,
      'DateNaiss': dateNaiss,
      'Tel': tel,
      'Photo': photo,
      'Role': role,
      'ClubId': clubId,
    };
  }

  factory Joueur.fromMap(Map<String, dynamic> map) {
    return Joueur(
      id: map['Id'] as int?,
      nom: (map['Nom'] as String?) ?? '',
      prenom: (map['Prenom'] as String?) ?? '',
      dateNaiss: (map['DateNaiss'] as String?) ?? '',
      tel: (map['Tel'] as String?) ?? '',
      photo: (map['Photo'] as String?) ?? '',
      role: (map['Role'] as String?) ?? 'Midfielder',
      clubId: map['ClubId'] as int?,
      clubLibelle: map['ClubLibelle'] as String?,
    );
  }
}