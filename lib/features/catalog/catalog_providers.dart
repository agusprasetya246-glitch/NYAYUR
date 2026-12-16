import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:nyayur/core/data/category_repository.dart';
import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/features/catalog/providers/catalog_provider.dart';
import 'package:nyayur/features/catalog/repositories/catalog_repository.dart';

/// Titik sambung daftar provider modul katalog untuk `MultiProvider` di `main.dart`.
final List<SingleChildWidget> catalogProviders = [
  ChangeNotifierProvider<CatalogProvider>(
    create: (_) {
      final client = Supabase.instance.client;
      return CatalogProvider(
        catalogRepository: CatalogRepository(client),
        categoryRepository: CategoryRepository(client),
        locationService: const LocationService(),
      );
    },
  ),
];
