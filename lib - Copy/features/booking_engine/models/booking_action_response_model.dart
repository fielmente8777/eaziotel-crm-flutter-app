// ============================================================
// BOOKING ACTION RESPONSE (add / delete / save calls)
//
// The server is not consistent about capital letters:
//   POST /room/create/<token>   -> { "message": "Success", "status": true }
//   POST /room/create/<token>   -> { "message": "Room already exist with the
//                                    provided Room Type", "status": false }
//   POST /room/delete/<id>      -> { "message": "Room Deleted", "status": true }
//   others                      -> { "Message": "...", "Status": true }
// Image upload (POST /upload/file/image) also returns { "Image": "https://..." }
// ============================================================

class BookingActionResponseModel {
  final bool? status; // status / Status
  final String? message; // message / Message
  final String? image; // Image (upload only)

  BookingActionResponseModel({this.status, this.message, this.image});

  factory BookingActionResponseModel.fromJson(Map<String, dynamic> json) {
    final status = json['status'] ?? json['Status'];
    return BookingActionResponseModel(
      status: status is bool ? status : status?.toString() == 'true',
      message: (json['message'] ?? json['Message'])?.toString(),
      image: json['Image']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'status': status,
    'message': message,
    'Image': image,
  };

  bool get isSuccess => status != false;
}
