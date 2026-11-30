// ============================================================
// CMS ACTION RESPONSE (every POST /cms/... save)
//
// The server uses either { "Status": true, "Message": "..." } or
// { "status": true, "message": "..." }. Image upload
// (POST /upload/file/image) answers { "Image": "https://...", "Status": true }
// or { "Image": "No Image", "Status": false } when it fails.
// ============================================================

class CmsActionResponseModel {
  final bool? status; // Status / status
  final String? message; // Message / message
  final String? image; // Image (upload only)

  CmsActionResponseModel({this.status, this.message, this.image});

  factory CmsActionResponseModel.fromJson(Map<String, dynamic> json) {
    final status = json['Status'] ?? json['status'] ?? json['success'];
    return CmsActionResponseModel(
      status: status is bool ? status : status?.toString() == 'true',
      message: (json['Message'] ?? json['message'] ?? json['Details'])
          ?.toString(),
      image: json['Image']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'Status': status,
    'Message': message,
    'Image': image,
  };

  bool get isSuccess => status != false;
}
