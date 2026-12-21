class MessageRequestUserModel {
  final int id;
  final String username;
  final String name;
  final String phone;
  final String? image;
  final String? fullImage;

  const MessageRequestUserModel({
    required this.id,
    required this.username,
    required this.name,
    required this.phone,
    required this.image,
    required this.fullImage,
  });

  factory MessageRequestUserModel.fromJson(Map<String, dynamic> json) {
    return MessageRequestUserModel(
      id: json['id'] ?? 0,
      username: json['username'] ?? '',
      name: json['name'] ?? '',
      phone: json['phone'] ?? '',
      image: json['image'],
      fullImage: json['full_image'],
    );
  }
}

class MessageRequestModel {
  final int id;
  final int sender;
  final MessageRequestUserModel senderData;
  final int receiver;
  final MessageRequestUserModel receiverData;
  final String chatRoomUuid;
  final String status;
  final DateTime createdAt;

  const MessageRequestModel({
    required this.id,
    required this.sender,
    required this.senderData,
    required this.receiver,
    required this.receiverData,
    required this.chatRoomUuid,
    required this.status,
    required this.createdAt,
  });

  factory MessageRequestModel.fromJson(Map<String, dynamic> json) {
    return MessageRequestModel(
      id: json['id'] ?? 0,
      sender: json['sender'] ?? 0,
      senderData: MessageRequestUserModel.fromJson(json['sender_data'] ?? {}),
      receiver: json['receiver'] ?? 0,
      receiverData: MessageRequestUserModel.fromJson(json['receiver_data'] ?? {}),
      chatRoomUuid: json['chat_room_uuid'] ?? '',
      status: json['status'] ?? '',
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    );
  }
}