// ============================================================
// BOOKING ENGINE CONSTANTS  (web: pages/BookingEngine/constants.js)
// ============================================================

class BookingConstants {
  BookingConstants._();

  /// Position in this list (starting at 1) is the room type id the server
  /// stores. The order must not change; new types go at the end.
  static const List<String> roomTypes = [
    'Deluxe',
    'Super Deluxe',
    'Suite',
    'Premium',
    'Premiere Retreat',
    'Elite Suite',
    'Grand Deluxe',
    'Imperial Suite',
    'Supreme Retreat',
    'Royal Deluxe',
    'Prestige Suite',
    'Exclusive Retreat',
  ];

  /// "Royal Deluxe" -> "10"
  static String roomTypeId(String name) => '${roomTypes.indexOf(name) + 1}';

  /// "10" -> "Royal Deluxe" ("Room type 0" when unknown)
  static String roomTypeName(String id) {
    final index = (int.tryParse(id) ?? 0) - 1;
    return index >= 0 && index < roomTypes.length
        ? roomTypes[index]
        : 'Room type $id';
  }

  /// Room amenities, grouped. The strings are what the server stores.
  static const Map<String, List<String>> facilityGroups = {
    'In the room': [
      'Wi-Fi',
      'Air Conditioning',
      'Heater',
      'TV',
      'Refrigerator',
      'Mini Bar',
      'Safety Box',
      'Iron',
      'Hair Dryer',
      'Fireplace',
      'Balcony',
      'Terrace',
      'Private Entrance',
    ],
    'Bathroom': [
      'Towels',
      'Linens',
      'Toiletries',
      'Shampoo',
      'Conditioner',
      'Soap',
      'Toilet Paper',
      'Bathtub',
      'Shower',
      'Hot Tub',
    ],
    'Kitchen & laundry': [
      'Microwave',
      'Coffee Maker',
      'Toaster',
      'Stove',
      'Oven',
      'Dishwasher',
      'Washer',
      'Dryer',
    ],
    'Views': [
      'Garden View',
      'Sea View',
      'Mountain View',
      'City View',
      'Lake View',
    ],
    'Food & drink': [
      'Restaurant',
      'Bar',
      'Café',
      'Room Service',
      'Breakfast Included',
      'All-Inclusive',
      'BBQ Grill',
    ],
    'Services': [
      '24-Hour Front Desk',
      'Concierge Service',
      'Daily Housekeeping',
      'Laundry Service',
      'Dry Cleaning',
      'Airport Shuttle',
      'Car Rental',
      'Bicycle Rental',
      'Business Center',
      'Meeting Room',
      'Banquet Hall',
      'Elevator',
      'Parking',
      'Garage',
    ],
    'Leisure & sports': [
      'Swimming Pool',
      'Sauna',
      'Gym',
      'Game Room',
      'Library',
      'Playground',
      'Outdoor Furniture',
      'Outdoor Dining Area',
      'Golf Course',
      'Tennis Court',
      'Basketball Court',
      'Volleyball Court',
      'Soccer Field',
      'Cricket Ground',
    ],
    'Outdoors & activities': [
      'Beach Access',
      'Boat Rental',
      'Kayak Rental',
      'Surfboard Rental',
      'Scuba Diving',
      'Snorkeling',
      'Fishing',
      'Hiking Trails',
      'Cycling Trails',
      'Horse Riding',
      'Ski-In/Ski-Out',
      'Farm Stay',
      'Petting Zoo',
    ],
    'Safety & access': [
      'Smoke Detector',
      'Carbon Monoxide Detector',
      'First Aid Kit',
      'Fire Extinguisher',
      'Wheelchair Accessible',
    ],
    'Guests & policies': [
      'Family Friendly',
      'Kid-Friendly',
      'Adult Only',
      'Pet Friendly',
      'Non-Smoking',
      'Smoking Area',
    ],
    'Sustainability': [
      'Eco-Friendly',
      'Solar Power',
      'Rainwater Harvesting',
      'Recycling',
      'Compost Bin',
      'Organic Garden',
    ],
  };

  /// One-tap picks shown above the full list
  static const List<String> popularFacilities = [
    'Wi-Fi',
    'Air Conditioning',
    'TV',
    'Towels',
    'Toiletries',
    'Daily Housekeeping',
    'Room Service',
    'Breakfast Included',
    'Parking',
  ];

  static const int maxPackageImages = 5;
}
