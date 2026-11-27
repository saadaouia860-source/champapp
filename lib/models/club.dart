class Club {
  final int? id;
  final String libelle;

  const Club({this.id, required this.libelle});

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'Id': id,
      'Libelle': libelle,
    };
  }

  factory Club.fromMap(Map<String, dynamic> map) {
    return Club(
      id: map['Id'] as int?,
      libelle: (map['Libelle'] as String?) ?? '',
    );
  }
}