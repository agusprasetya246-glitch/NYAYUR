import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:nyayur/core/data/category_repository.dart';
import 'package:nyayur/core/services/location_service.dart';

import 'providers/my_products_provider.dart';
import 'providers/pickup_location_provider.dart';
import 'providers/product_form_provider.dart';
import 'repositories/farmer_product_repository.dart';
import 'repositories/pickup_location_repository.dart';

/// Provider Modul 2, digabung di `MultiProvider` (`lib/main.dart`).
final farmerProductsProviders = <SingleChildWidget>[
  ChangeNotifierProvider(
    create: (_) {
      final client = Supabase.instance.client;
      return ProductFormProvider(
        CategoryRepository(client),
        FarmerProductRepository(client),
      );
    },
  ),
  ChangeNotifierProvider(
    create: (_) =>
        MyProductsProvider(FarmerProductRepository(Supabase.instance.client)),
  ),
  ChangeNotifierProvider(
    create: (_) => PickupLocationProvider(
      PickupLocationRepository(Supabase.instance.client),
      const LocationService(),
    ),
  ),
];
