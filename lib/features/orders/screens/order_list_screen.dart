import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/theme/app_spacing.dart';
import 'package:nyayur/core/utils/formatters.dart';
import 'package:nyayur/core/widgets/empty_view.dart';
import 'package:nyayur/core/widgets/error_view.dart';
import 'package:nyayur/core/widgets/price_text.dart';
import 'package:nyayur/core/widgets/skeleton_list.dart';
import 'package:nyayur/core/widgets/status_badge.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';

import '../providers/order_list_provider.dart';
import '../repositories/order_repository.dart';

/// S15 Daftar Pesanan untuk pembeli dan petani (AK-05, PS-03, PS-10, PS-12).
class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    Future.microtask(() {
      if (!mounted) return;
      _loadTab(activeOnly: true);
    });
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    _loadTab(activeOnly: _tabController.index == 0);
  }

  void _loadTab({required bool activeOnly}) {
    final role = context.read<AuthProvider>().role;
    if (role == null) return;
    context.read<OrderListProvider>().load(role: role, activeOnly: activeOnly);
  }

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthProvider>().role;
    final provider = context.watch<OrderListProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesanan'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Aktif'),
            Tab(text: 'Riwayat'),
          ],
        ),
      ),
      body: role == null
          ? const SkeletonList()
          : TabBarView(
              controller: _tabController,
              children: [
                _OrderTabView(
                  role: role,
                  activeOnly: true,
                  provider: provider,
                ),
                _OrderTabView(
                  role: role,
                  activeOnly: false,
                  provider: provider,
                ),
              ],
            ),
    );
  }
}

class _OrderTabView extends StatelessWidget {
  const _OrderTabView({
    required this.role,
    required this.activeOnly,
    required this.provider,
  });

  final UserRole role;
  final bool activeOnly;
  final OrderListProvider provider;

  @override
  Widget build(BuildContext context) {
    final orders = provider.ordersFor(activeOnly);
    final loading = provider.isLoading(activeOnly);
    final error = provider.errorFor(activeOnly);

    if (loading && orders.isEmpty) {
      return const SkeletonList();
    }

    if (error != null && orders.isEmpty) {
      return ErrorView(
        error: error,
        onRetry: () => provider.load(role: role, activeOnly: activeOnly),
      );
    }

    if (orders.isEmpty) {
      final isBuyer = role == UserRole.buyer;
      return EmptyView(
        icon: Icons.receipt_long_outlined,
        message: activeOnly
            ? 'Belum ada pesanan aktif'
            : 'Belum ada riwayat pesanan',
        actionLabel: isBuyer ? 'Mulai belanja' : null,
        onAction: isBuyer ? () => context.go(AppRoutes.catalog) : null,
      );
    }

    final loadingMore = provider.isLoadingMore(activeOnly);

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.pixels >=
            notification.metrics.maxScrollExtent - 200) {
          provider.loadMore(role: role, activeOnly: activeOnly);
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: () => provider.refresh(role: role, activeOnly: activeOnly),
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.sm),
          itemCount: orders.length + (loadingMore ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
          itemBuilder: (context, index) {
            if (index >= orders.length) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              );
            }
            final order = orders[index];
            return _OrderCard(
              order: order,
              onTap: () async {
                final path = AppRoutes.orderDetail.replaceFirst(
                  ':id',
                  order.id,
                );
                await context.push(path);
                if (context.mounted) {
                  provider.refresh(role: role, activeOnly: activeOnly);
                }
              },
            );
          },
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});

  final OrderSummary order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.code,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colorScheme.primary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  StatusBadge(order.status),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                order.otherPartyName,
                style: theme.textTheme.bodyMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${order.itemCount} item • ${formatDateTime(order.createdAt)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  PriceText(order.total),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
