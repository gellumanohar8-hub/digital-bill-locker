import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/category_model.dart';

class CategoryService {
  final SupabaseClient _client = SupabaseConfig.client;

  /// Fetches default categories AND current user's custom categories
  Future<List<CategoryModel>> getCategories() async {
    final response = await _client
        .from('categories')
        .select()
        .order('name', ascending: true);

    return (response as List).map((json) => CategoryModel.fromJson(json)).toList();
  }

  /// Adds a custom category for the authenticated user
  Future<CategoryModel> addCategory(String name, String userId) async {
    final response = await _client
        .from('categories')
        .insert({
          'name': name.trim(),
          'user_id': userId,
          'is_default': false,
        })
        .select()
        .single();

    return CategoryModel.fromJson(response);
  }

  /// Updates a custom category
  Future<void> updateCategory(String id, String newName) async {
    await _client.from('categories').update({
      'name': newName.trim(),
    }).eq('id', id);
  }

  /// Safely deletes a custom category (sets category_id of associated bills to null first)
  Future<void> deleteCategory(String id) async {
    // Unlink bills from this category first to protect bills
    await _client.from('bills').update({
      'category_id': null,
    }).eq('category_id', id);

    // Then delete category
    await _client.from('categories').delete().eq('id', id);
  }

  /// Count number of bills per category
  Future<int> getBillCountForCategory(String categoryId) async {
    final count = await _client
        .from('bills')
        .count(CountOption.exact)
        .eq('category_id', categoryId);
    return count;
  }
}
