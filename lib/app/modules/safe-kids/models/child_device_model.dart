
class ChildDeviceModel {
  final String id;
  final String name;
  final String status;
  final int batteryPercentage;
  final String profileImage;

  const ChildDeviceModel({
    required this.id,
    required this.name,
    required this.status,
    required this.batteryPercentage,
    this.profileImage = '',
  });

  factory ChildDeviceModel.fromJson(Map<String, dynamic> json) {
    return ChildDeviceModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      status: json['status'] ?? 'Offline',
      batteryPercentage: json['battery_percentage'] ?? 0,
      profileImage: json['profile_image'] ?? '',
    );
  }
}
