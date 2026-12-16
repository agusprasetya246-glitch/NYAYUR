import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';

import 'providers/cart_provider.dart';
import 'providers/checkout_provider.dart';
import 'providers/order_detail_provider.dart';
import 'providers/order_list_provider.dart';
import 'repositories/cart_repository.dart';
import 'repositories/order_repository.dart';

/// Provider Modul 4, digabung di `MultiProvider` (`lib/main.dart`).
final ordersProviders = <SingleChildWidget>[
  ChangeNotifierProxyProvider<AuthProvider, CartProvider>(
    create: (_) => CartProvider(
      CartRepository(Supabase.instance.client),
      const LocationService(),
    ),
    update: (_, auth, cart) {
      final provider =
          cart ??
          CartProvider(
            CartRepository(Supabase.instance.client),
            const LocationService(),
          );
      provider.syncAuth(auth.isSignedIn ? auth.profile?.id : null);
      return provider;
    },
  ),
  ChangeNotifierProvider<CheckoutProvider>(
    create: (context) => CheckoutProvider(
      OrderRepository(Supabase.instance.client),
      context.read<CartProvider>(),
    ),
  ),
  ChangeNotifierProvider<OrderListProvider>(
    create: (_) => OrderListProvider(
      OrderRepository(Supabase.instance.client),
    ),
  ),
  ChangeNotifierProvider<OrderDetailProvider>(
    create: (_) => OrderDetailProvider(
      OrderRepository(Supabase.instance.client),
      const LocationService(),
    ),
  ),
];
