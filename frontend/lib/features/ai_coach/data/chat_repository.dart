import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../core/network/endpoints.dart';

class ChatMessageModel {
  final int id;
  final String role; // 'user' or 'model'
  final String content;
  final DateTime createdAt;

  ChatMessageModel({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: json['id'] as int,
      role: json['role'] as String,
      content: json['content'] as String,
      createdAt: DateTime.parse(json['created_at'].toString()),
    );
  }
}

class ChatRepository {
  final ApiClient _apiClient;

  ChatRepository(this._apiClient);

  Future<List<ChatMessageModel>> getMessages() async {
    final response = await _apiClient.dio.get(Endpoints.aiCoach);
    if (response.statusCode == 200) {
      final list = response.data as List;
      return list.map((item) => ChatMessageModel.fromJson(item as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load chat history');
  }

  Future<String> sendMessage(String message) async {
    final response = await _apiClient.dio.post(
      Endpoints.aiCoach,
      data: {'message': message},
    );
    if (response.statusCode == 200) {
      return response.data['ai_response'] as String;
    }
    throw Exception('Failed to generate response');
  }
}

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository(ref.watch(apiClientProvider));
});

final chatHistoryProvider = FutureProvider.autoDispose<List<ChatMessageModel>>((ref) {
  return ref.watch(chatRepositoryProvider).getMessages();
});
