import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:nyayur/core/data/category_repository.dart';
import 'package:nyayur/core/services/location_service.dart';

import 'providers/catalog_provider.dart';
import 'providers/farmer_map_provider.dart';
import 'providers/farmer_store_provider.dart';
import 'providers/product_detail_provider.dart';
import 'repositories/catalog_repository.dart';

/// Provider Modul 3, digabung di `MultiProvider` (`lib/main.dart`).
final catalogProviders = <SingleChildWidget>[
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
  ChangeNotifierProvider<ProductDetailProvider>(
    create: (_) => ProductDetailProvider(
      catalogRepository: CatalogRepository(Supabase.instance.client),
      locationService: const LocationService(),
    ),
  ),
  ChangeNotifierProvider<FarmerStoreProvider>(
    create: (_) => FarmerStoreProvider(
      catalogRepository: CatalogRepository(Supabase.instance.client),
      locationService: const LocationService(),
    ),
  ),
  ChangeNotifierProvider<FarmerMapProvider>(
    create: (_) => FarmerMapProvider(
      catalogRepository: CatalogRepository(Supabase.instance.client),
      locationService: const LocationService(),
    ),
  ),
];
