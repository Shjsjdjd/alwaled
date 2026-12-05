class HotelRoomSelection {
  final String roomType;
  final double nightlyPrice;

  const HotelRoomSelection({
    required this.roomType,
    required this.nightlyPrice,
  });

  Map<String, dynamic> toMap() {
    return {
      'roomType': roomType,
      'nightlyPrice': nightlyPrice,
    };
  }

  factory HotelRoomSelection.fromMap(Map<String, dynamic> map) {
    return HotelRoomSelection(
      roomType: map['roomType']?.toString() ?? '',
      nightlyPrice: (map['nightlyPrice'] as num?)?.toDouble() ?? 0.0,
    );
  }
}