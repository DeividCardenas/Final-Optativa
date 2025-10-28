import 'package:supabase_flutter/supabase_flutter.dart';

class UserApi {
  final SupabaseClient client;
  UserApi({required this.client});

  Future<List<Map<String, dynamic>>> getAllUsers() async {
    final response = await client.from('users').select();
    // `.select()` in the project's usage returns a dynamic that can be cast to List
    return List<Map<String, dynamic>>.from(response as List);
  }

  Future<Map<String, dynamic>> createUser({
    required String id,
    required String name,
    required String role,
    required String email,
    required String password,
    String? phone,
  }) async {
    final response = await client.from('users').insert({
      'id': id,
      'name': name,
      'role': role,
      'email': email,
      'password': password,
      'phone': phone,
      'created_at': DateTime.now().toIso8601String(),
    }).select().single();
    return Map<String, dynamic>.from(response);
  }

  Future<Map<String, dynamic>> updateUser({
    required String id,
    String? name,
    String? role,
    String? phone,
  }) async {
    final toUpdate = <String, dynamic>{};
    if (name != null) toUpdate['name'] = name;
    if (role != null) toUpdate['role'] = role;
    if (phone != null) toUpdate['phone'] = phone;

    final response = await client.from('users').update(toUpdate).eq('id', id).select().single();
    return Map<String, dynamic>.from(response);
  }

  Future<void> deleteUser(String id) async {
    await client.from('users').delete().eq('id', id);
  }
}
