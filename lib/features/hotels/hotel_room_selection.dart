class HotelRoomSelection {
  final int roomTypeId;
  final String roomType;
  final double nightlyPrice;

  const HotelRoomSelection({
    required this.roomTypeId,
    required this.roomType,
    required this.nightlyPrice,
  });

  Map<String, dynamic> toMap() {
    return {
      'roomTypeId': roomTypeId,
      'roomType': roomType,
      'nightlyPrice': nightlyPrice,
    };
  }

  factory HotelRoomSelection.fromMap(Map<String, dynamic> map) {
    return HotelRoomSelection(
      roomTypeId: (map['roomTypeId'] as num?)?.toInt() ?? 0,
      roomType: map['roomType']?.toString() ?? '',
      nightlyPrice: (map['nightlyPrice'] as num?)?.toDouble() ?? 0.0,
    );
  }
}