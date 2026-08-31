import 'package:cloud_firestore/cloud_firestore.dart';

class MessageModel {
  final String messageId;
  final String senderId;
  final String senderName;
  final String? senderPhotoUrl;
  final String? senderRole;
  final String text;
  final Timestamp timestamp;
  final String? fileName;
  final String? fileType;
  final String? fileUrl;
  final String? localFilePath;
  final bool isUploading;
  final String? repliedToMessageId;
  final String? repliedToText;
  final String? repliedToSender;
  final List<String> readBy;
  final Map<String, String> reactions;

  MessageModel({
    required this.messageId,
    required this.senderId,
    required this.senderName,
    this.senderPhotoUrl,
    this.senderRole,
    required this.text,
    required this.timestamp,
    this.fileName,
    this.fileType,
    this.fileUrl,
    this.localFilePath,
    this.isUploading = false,
    this.repliedToMessageId,
    this.repliedToText,
    this.repliedToSender,
    this.readBy = const [],
    this.reactions = const {},
  });

  factory MessageModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return MessageModel(
      messageId: doc.id,
      senderId: data['senderId'] ?? '',
      senderName: data['senderName'] ?? '',
      senderPhotoUrl: data['senderPhotoUrl'],
      senderRole: data['senderRole'],
      text: data['text'] ?? '',
      timestamp: data['timestamp'] is Timestamp
          ? data['timestamp'] as Timestamp
          : Timestamp.now(),
      fileName: data['fileName'],
      fileType: data['fileType'],
      fileUrl: data['fileUrl'],
      localFilePath: data['localFilePath'],
      isUploading: data['isUploading'] ?? false,
      repliedToMessageId: data['repliedToMessageId'],
      repliedToText: data['repliedToText'],
      repliedToSender: data['repliedToSender'],
      readBy: (data['readBy'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      reactions: Map<String, String>.from(data['reactions'] ?? {}),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'senderId': senderId,
      'senderName': senderName,
      if (senderPhotoUrl != null) 'senderPhotoUrl': senderPhotoUrl,
      if (senderRole != null) 'senderRole': senderRole,
      'text': text,
      'timestamp': timestamp,
      if (fileName != null) 'fileName': fileName,
      if (fileType != null) 'fileType': fileType,
      if (fileUrl != null) 'fileUrl': fileUrl,
      if (localFilePath != null) 'localFilePath': localFilePath,
      'isUploading': isUploading,
      if (repliedToMessageId != null) 'repliedToMessageId': repliedToMessageId,
      if (repliedToText != null) 'repliedToText': repliedToText,
      if (repliedToSender != null) 'repliedToSender': repliedToSender,
      'readBy': readBy,
      'reactions': reactions,
    };
  }
}

