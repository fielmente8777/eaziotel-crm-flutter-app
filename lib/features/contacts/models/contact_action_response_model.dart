// ============================================================
// CONTACT ACTION RESPONSE
// (POST /contact, PUT /contact/<id>, DELETE /contact/<id>)
//
// { "Status": true, "Message": "Contact added successfully" }
// ============================================================

class ContactActionResponseModel {
  final bool? status; // Status
  final String? message; // Message

  ContactActionResponseModel({this.status, this.message});

  factory ContactActionResponseModel.fromJson(Map<String, dynamic> json) {
    return ContactActionResponseModel(
      status: json['Status'] as bool?,
      message: json['Message']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {'Status': status, 'Message': message};
}
