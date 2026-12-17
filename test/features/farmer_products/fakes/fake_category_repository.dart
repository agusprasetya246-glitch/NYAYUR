import 'package:nyayur/core/data/category.dart';
import 'package:nyayur/core/data/category_repository.dart';

class FakeCategoryRepository implements CategoryRepository {
  FakeCategoryRepository([this.categories = const []]);

  List<Category> categories;
  Object? error;

  @override
  Future<List<Category>> fetchAll() async {
    if (error case final error?) throw error;
    return categories;
  }
}
