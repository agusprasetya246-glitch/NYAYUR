import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:nyayur/core/data/order_status.dart';
import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/core/theme/app_spacing.dart';
import 'package:nyayur/core/utils/formatters.dart';
import 'package:nyayur/core/utils/validators.dart';
import 'package:nyayur/core/utils/whatsapp.dart';
import 'package:nyayur/core/widgets/confirm_dialog.dart';
import 'package:nyayur/core/widgets/distance_text.dart';
import 'package:nyayur/core/widgets/error_view.dart';
import 'package:nyayur/core/widgets/map_preview.dart';
import 'package:nyayur/core/widgets/price_text.dart';
import 'package:nyayur/core/widgets/skeleton_detail.dart';
import 'package:nyayur/core/widgets/status_badge.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';

import '../models/order.dart';
import '../providers/order_detail_provider.dart';
import '../repositories/order_repository.dart';

/// S16 Detail Pesanan untuk pembeli dan petani (AK-05, PR-07, PS-03 s.d. PS-11).
class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, this.orderId});

  final String? orderId;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final id = widget.orderId;
      if (id != null && id.isNotEmpty) {
        context.read<OrderDetailProvider>().load(id);
      }
    });
  }

  Future<void> _openWhatsApp(String phone, String code) async {
    if (phone.isEmpty) return;
    final uri = whatsAppOrderUri(phone, code);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka WhatsApp')),
      );
    }
  }

  Future<void> _handleAction(OrderAction action, String orderId) async {
    final provider = context.read<OrderDetailProvider>();
    String? reason;

    if (action.requiresReason) {
      reason = await _ReasonDialog.show(
        context,
        title: '${action.label} Pesanan',
        options: action.reasonOptions,
      );
      if (reason == null || !mounted) return;
    }

    final confirmed = await ConfirmDialog.show(
      context,
      title: '${action.label} pesanan?',
      message: action.requiresReason
          ? 'Alasan: $reason'
          : 'Pastikan status pesanan sudah sesuai.',
      confirmLabel: action.label,
    );
    if (!confirmed || !mounted) return;

    final ok = await provider.changeStatus(
      orderId: orderId,
      newStatus: action.targetStatus,
      reason: reason,
    );
    if (!mounted) return;

    final message = provider.actionMessage;
    if (!ok && message != null) {
      provider.clearActionMessage();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrderDetailProvider>();
    final role = context.watch<AuthProvider>().role;
    final detail = provider.detail;
    final orderId = widget.orderId;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pesanan')),
      body: _buildBody(context, provider, role, detail, orderId),
    );
  }

  Widget _buildBody(
    BuildContext context,
    OrderDetailProvider provider,
    UserRole? role,
    OrderDetail? detail,
    String? orderId,
  ) {
    if (orderId == null || orderId.isEmpty) {
      return ErrorView(
        error: Exception('Pesanan tidak ditemukan'),
        onRetry: () {},
      );
    }

    if (provider.loading && detail == null) {
      return const SkeletonDetail();
    }

    if (provider.error != null && detail == null) {
      return ErrorView(
        error: provider.error!,
        onRetry: () => provider.load(orderId),
      );
    }

    if (detail == null) {
      return const SkeletonDetail();
    }

    final order = detail.order;
    final isBuyer = role == UserRole.buyer;
    final otherName = isBuyer ? detail.farmerName : detail.buyerName;
    final otherPhone = isBuyer ? detail.farmerPhone : detail.buyerPhone;
    final actions = role == null
        ? const <OrderAction>[]
        : OrderDetailProvider.availableActions(role, order.status);

    return RefreshIndicator(
      onRefresh: () => provider.refresh(orderId),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.sm),
        children: [
          _HeaderCard(order: order),
          const SizedBox(height: AppSpacing.sm),
          _TimelineCard(order: order),
          const SizedBox(height: AppSpacing.sm),
          _OtherPartyCard(
            label: isBuyer ? 'Petani' : 'Pembeli',
            name: otherName,
            hasPhone: otherPhone.isNotEmpty,
            onWhatsApp: () => _openWhatsApp(otherPhone, order.code),
          ),
          const SizedBox(height: AppSpacing.sm),
          _PickupLocationCard(
            detail: detail,
            distanceKm: provider.distanceKm,
          ),
          const SizedBox(height: AppSpacing.sm),
          _ItemsCard(order: order),
          if (order.note != null && order.note!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            _TextInfoCard(
              title: 'Catatan Pembeli',
              body: order.note!,
              icon: Icons.sticky_note_2_outlined,
            ),
          ],
          if (order.reason != null && order.reason!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            _TextInfoCard(
              title: order.status == OrderStatus.rejected
                  ? 'Alasan Penolakan'
                  : 'Alasan Pembatalan',
              body: order.reason!,
              icon: Icons.info_outline,
            ),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.xs),
              _ActionButton(
                action: actions[i],
                submitting: provider.submitting,
                onPressed: () => _handleAction(actions[i], order.id),
              ),
            ],
          ],
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final showDeadline =
        order.status == OrderStatus.ready && order.readyAt != null;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kode Pesanan',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              order.code,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            StatusBadge(order.status),
            if (showDeadline) ...[
              const SizedBox(height: AppSpacing.xs + 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.xs + 4),
                decoration: BoxDecoration(
                  color: colorScheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Ambil paling lambat '
                  '${formatDateTime(order.readyAt!.add(const Duration(hours: 24)))}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onTertiaryContainer,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final entries = <(String, DateTime)>[
      ('Dibuat', order.createdAt),
      if (order.acceptedAt != null) ('Diterima', order.acceptedAt!),
      if (order.readyAt != null) ('Siap diambil', order.readyAt!),
      if (order.completedAt != null) ('Selesai', order.completedAt!),
      if (order.cancelledAt != null)
        (
          order.status == OrderStatus.rejected ? 'Ditolak' : 'Dibatalkan',
          order.cancelledAt!,
        ),
    ];

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Linimasa Status', style: theme.textTheme.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            for (var i = 0; i < entries.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(
                      i == entries.length - 1
                          ? Icons.check_circle
                          : Icons.check_circle_outline,
                      size: 16,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        entries[i].$1,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    Text(
                      formatDateTime(entries[i].$2),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _OtherPartyCard extends StatelessWidget {
  const _OtherPartyCard({
    required this.label,
    required this.name,
    required this.hasPhone,
    required this.onWhatsApp,
  });

  final String label;
  final String name;
  final bool hasPhone;
  final VoidCallback onWhatsApp;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              name,
              style: theme.textTheme.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.xs + 4),
            OutlinedButton.icon(
              onPressed: hasPhone ? onWhatsApp : null,
              icon: const Icon(Icons.chat_outlined, size: 18),
              label: const Text('Hubungi via WhatsApp'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickupLocationCard extends StatelessWidget {
  const _PickupLocationCard({
    required this.detail,
    required this.distanceKm,
  });

  final OrderDetail detail;
  final double? distanceKm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasCoords = detail.pickupLat != null && detail.pickupLng != null;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Lokasi Pengambilan', style: theme.textTheme.titleSmall),
                const Spacer(),
                if (distanceKm != null) DistanceText(distanceKm),
              ],
            ),
            if (detail.pickupLandmark != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(detail.pickupLandmark!, style: theme.textTheme.bodyMedium),
            ],
            if (detail.pickupOpeningHours != null) ...[
              const SizedBox(height: 2),
              Text(
                'Jam operasional: ${detail.pickupOpeningHours!}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (hasCoords) ...[
              const SizedBox(height: AppSpacing.xs + 4),
              MapPreview(
                position: LatLng(detail.pickupLat!, detail.pickupLng!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ItemsCard extends StatelessWidget {
  const _ItemsCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Item Pesanan', style: theme.textTheme.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            for (final item in order.items)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.productName,
                            style: theme.textTheme.bodyMedium,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${item.quantity} × ${formatRupiah(item.price)}/${item.unit.label}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    PriceText(item.subtotal),
                  ],
                ),
              ),
            const Divider(height: AppSpacing.sm),
            Row(
              children: [
                Text('Total', style: theme.textTheme.titleMedium),
                const Spacer(),
                PriceText(order.total),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Bayar tunai ${formatRupiah(order.total)} saat mengambil',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TextInfoCard extends StatelessWidget {
  const _TextInfoCard({
    required this.title,
    required this.body,
    required this.icon,
  });

  final String title;
  final String body;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(body, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.action,
    required this.submitting,
    required this.onPressed,
  });

  final OrderAction action;
  final bool submitting;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final child = submitting
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: action.requiresReason
                  ? colorScheme.error
                  : colorScheme.onPrimary,
            ),
          )
        : Text(action.label);

    if (action.requiresReason) {
      return OutlinedButton(
        onPressed: submitting ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.error,
          side: BorderSide(color: colorScheme.error),
        ),
        child: child,
      );
    }

    return FilledButton(
      onPressed: submitting ? null : onPressed,
      child: child,
    );
  }
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({required this.title, required this.options});

  final String title;
  final List<String> options;

  static Future<String?> show(
    BuildContext context, {
    required String title,
    required List<String> options,
  }) => showDialog<String>(
    context: context,
    builder: (_) => _ReasonDialog(title: title, options: options),
  );

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  String? _selected;
  final _otherController = TextEditingController();
  String? _otherError;

  @override
  void dispose() {
    _otherController.dispose();
    super.dispose();
  }

  void _submit() {
    final selected = _selected;
    if (selected == null) return;

    if (selected == 'Lainnya') {
      final error = validateOtherReason(_otherController.text);
      if (error != null) {
        setState(() => _otherError = error);
        return;
      }
      Navigator.pop(context, _otherController.text.trim());
      return;
    }

    Navigator.pop(context, selected);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isOther = _selected == 'Lainnya';

    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final option in widget.options)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() {
                _selected = option;
                _otherError = null;
              }),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: Row(
                  children: [
                    Icon(
                      _selected == option
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      size: 20,
                      color: _selected == option
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(child: Text(option)),
                  ],
                ),
              ),
            ),
          if (isOther) ...[
            const SizedBox(height: AppSpacing.xs),
            TextFormField(
              controller: _otherController,
              maxLines: 3,
              minLines: 2,
              decoration: InputDecoration(
                labelText: 'Tulis alasan',
                hintText: '5–200 karakter',
                errorText: _otherError,
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() {
                _otherError = validateOtherReason(value);
              }),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _selected == null ? null : _submit,
          child: const Text('Lanjutkan'),
        ),
      ],
    );
  }
}
