class LabLoan {
  final int id;
  final String equipmentName;
  final String borrowerName;
  final bool isReturned;
  final double latitude;
  final double longitude;

  const LabLoan({
    required this.id,
    required this.equipmentName,
    required this.borrowerName,
    required this.isReturned,
    required this.latitude,
    required this.longitude,
  });

  factory LabLoan.fromJson(Map<String, dynamic> json) {
    final id = json['id'] is int
        ? json['id'] as int
        : int.tryParse(json['id'].toString()) ?? 0;
    return LabLoan(
      id: id,
      equipmentName:
          json['title']?.toString() ?? json['equipmentName']?.toString() ?? '',
      borrowerName:
          json['borrowerName']?.toString() ??
          'Mahasiswa Lab ${json['userId'] ?? 1}',
      isReturned: json['isReturned'] == true,
      latitude: json['latitude'] is num
          ? (json['latitude'] as num).toDouble()
          : 0.0,
      longitude: json['longitude'] is num
          ? (json['longitude'] as num).toDouble()
          : 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'equipmentName': equipmentName,
    'borrowerName': borrowerName,
    'isReturned': isReturned,
    'latitude': latitude,
    'longitude': longitude,
  };

  LabLoan copyWith({
    String? equipmentName,
    String? borrowerName,
    bool? isReturned,
    double? latitude,
    double? longitude,
  }) {
    return LabLoan(
      id: id,
      equipmentName: equipmentName ?? this.equipmentName,
      borrowerName: borrowerName ?? this.borrowerName,
      isReturned: isReturned ?? this.isReturned,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }
}

int countBorrowed(List<LabLoan> loans) =>
    loans.where((loan) => !loan.isReturned).length;

int countReturned(List<LabLoan> loans) =>
    loans.where((loan) => loan.isReturned).length;

Sudah hampir semua fitur aplikasi selesai.

Yang tersisa:
- Unduh/instal NDK Android `28.2.13676358`
- Jalankan `flutter build apk --release`
- Tambahkan screenshot 5 halaman dan hasil `flutter test` ke README
- Unggah APK ke GitHub Releases atau folder `release/`