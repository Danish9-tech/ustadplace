import 'package:flutter/material.dart';
import '../config/admin_config.dart';
import '../services/admin_supabase_service.dart';
import '../theme/admin_theme.dart';

class AdminCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const AdminCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AdminPalette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminPalette.hairline, width: 1),
        boxShadow: AdminPalette.isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x090F172A),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
      ),
      child: child,
    );
  }
}

class AdminStatusPill extends StatelessWidget {
  final String label;
  final Color textColor;
  final Color bgColor;
  final Color? borderColor;

  const AdminStatusPill({
    super.key,
    required this.label,
    required this.textColor,
    required this.bgColor,
    this.borderColor,
  });

  factory AdminStatusPill.emerald(String label) => AdminStatusPill(
        label: label,
        textColor: AdminPalette.emerald,
        bgColor: AdminPalette.emeraldSoft,
        borderColor: AdminPalette.emeraldBorder,
      );

  factory AdminStatusPill.amber(String label) => AdminStatusPill(
        label: label,
        textColor: AdminPalette.amber,
        bgColor: AdminPalette.amberSoft,
        borderColor: AdminPalette.amberBorder,
      );

  factory AdminStatusPill.sky(String label) => AdminStatusPill(
        label: label,
        textColor: AdminPalette.sky,
        bgColor: AdminPalette.skySoft,
        borderColor: AdminPalette.skyBorder,
      );

  factory AdminStatusPill.rose(String label) => AdminStatusPill(
        label: label,
        textColor: AdminPalette.rose,
        bgColor: AdminPalette.roseSoft,
        borderColor: AdminPalette.roseBorder,
      );

  factory AdminStatusPill.neutral(String label) => AdminStatusPill(
        label: label,
        textColor: AdminPalette.mutedInk,
        bgColor: AdminPalette.subtleSurface,
        borderColor: AdminPalette.hairlineStrong,
      );

  factory AdminStatusPill.orange(String label) => AdminStatusPill(
        label: label,
        textColor: AdminPalette.orange,
        bgColor: AdminPalette.orangeSoft,
        borderColor: AdminPalette.orangeBorder,
      );

  factory AdminStatusPill.teal(String label) => AdminStatusPill(
        label: label,
        textColor: AdminPalette.teal,
        bgColor: AdminPalette.tealSoft,
        borderColor: AdminPalette.tealBorder,
      );

  factory AdminStatusPill.indigo(String label) => AdminStatusPill(
        label: label,
        textColor: AdminPalette.indigo,
        bgColor: AdminPalette.indigoSoft,
        borderColor: AdminPalette.indigoBorder,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: borderColor != null ? Border.all(color: borderColor!, width: 1) : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}

class AdminOnOffRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final bool busy;
  final ValueChanged<bool> onChanged;

  const AdminOnOffRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AdminPalette.obsidian,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminPalette.hairline),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AdminPalette.subtleSurface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AdminPalette.hairlineStrong),
            ),
            child: Icon(icon, size: 17, color: AdminPalette.mutedInk),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AdminPalette.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11, color: AdminPalette.mutedInk),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: busy ? null : () => onChanged(!value),
            borderRadius: BorderRadius.circular(10),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: value ? AdminPalette.emeraldSoft : AdminPalette.subtleSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: value ? AdminPalette.emeraldBorder : AdminPalette.hairlineStrong,
                ),
              ),
              child: Text(
                value ? 'On' : 'Off',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: value ? AdminPalette.emerald : AdminPalette.mutedInk,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AdminConfirmResult {
  final bool confirmed;
  final String reason;
  const AdminConfirmResult({required this.confirmed, this.reason = ''});
}

Future<AdminConfirmResult?> showAdminConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  bool destructive = false,
  bool showReasonField = false,
  bool requireReason = false,
  String reasonLabel = 'Reason (audit log)',
  String initialReason = '',
}) {
  final ctrl = TextEditingController(text: initialReason);
  final showProdWarn =
      !AdminSupabaseService.instance.isDemoMode && AdminConfig.isProduction;
  String? validationError;

  return showDialog<AdminConfirmResult>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) => AlertDialog(
        backgroundColor: AdminPalette.card,
        title: Text(
          title,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AdminPalette.ink,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showProdWarn) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: AdminPalette.roseSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AdminPalette.roseBorder),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.warning_amber_rounded,
                          size: 16, color: AdminPalette.rose),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'PRODUCTION: You are modifying live data.',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AdminPalette.rose,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Text(
                message,
                style: TextStyle(fontSize: 13, color: AdminPalette.mutedInk),
              ),
              if (showReasonField || requireReason) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: requireReason ? '$reasonLabel *' : reasonLabel,
                    errorText: validationError,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final text = ctrl.text.trim();
              if (requireReason && text.isEmpty) {
                setModalState(() => validationError = 'Reason is required.');
                return;
              }
              Navigator.of(ctx).pop(AdminConfirmResult(confirmed: true, reason: text));
            },
            style: destructive
                ? ElevatedButton.styleFrom(backgroundColor: AdminPalette.rose)
                : null,
            child: Text(confirmLabel),
          ),
        ],
      ),
    ),
  );
}

List<Widget> buildSectionErrorBanners(
  AdminSupabaseService svc,
  Map<String, String> watchedTables,
) {
  return svc.sectionErrors.entries
      .where((e) => watchedTables.containsKey(e.key))
      .map(
        (e) => Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AdminPalette.roseSoft,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AdminPalette.roseBorder),
          ),
          child: Row(
            children: [
              const Icon(Icons.error_outline, color: AdminPalette.rose, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${watchedTables[e.key]} failed: ${e.value}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AdminPalette.rose,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: svc.isLoading ? null : () => svc.refreshSnapshot(),
                child: svc.isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Retry',
                        style: TextStyle(
                          color: AdminPalette.rose,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ],
          ),
        ),
      )
      .toList();
}

class StoragePhotoTile extends StatefulWidget {
  final String label;
  final String? rawUrl;
  final String defaultBucket;
  final VoidCallback? onOpened;

  const StoragePhotoTile({
    super.key,
    required this.label,
    required this.rawUrl,
    this.defaultBucket = 'kyc-documents',
    this.onOpened,
  });

  @override
  State<StoragePhotoTile> createState() => _StoragePhotoTileState();
}

class _StoragePhotoTileState extends State<StoragePhotoTile> {
  String? _resolved;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant StoragePhotoTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rawUrl != widget.rawUrl ||
        oldWidget.defaultBucket != widget.defaultBucket) {
      _load();
    }
  }

  Future<void> _load() async {
    final raw = widget.rawUrl;
    if (raw == null || raw.isEmpty) {
      setState(() => _resolved = null);
      return;
    }
    setState(() => _loading = true);
    final url = await AdminSupabaseService.instance.resolveStorageUrl(
      raw,
      defaultBucket: widget.defaultBucket,
    );
    if (!mounted) return;
    setState(() {
      _resolved = url;
      _loading = false;
    });
  }

  void _openPreview(BuildContext context) {
    if (_resolved == null) return;
    widget.onOpened?.call();
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: AdminPalette.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AdminPalette.ink,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 420),
                  child: Image.network(
                    _resolved!,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Unable to render image'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _resolved != null ? () => _openPreview(context) : null,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 86,
        decoration: BoxDecoration(
          color: AdminPalette.obsidian,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AdminPalette.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_loading)
              const Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else if (_resolved != null)
              Image.network(
                _resolved!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Center(
                  child: Icon(Icons.broken_image_outlined, size: 22, color: AdminPalette.mutedInk),
                ),
              )
            else
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.photo_camera_outlined, size: 18, color: AdminPalette.mutedInk),
                    const SizedBox(height: 4),
                    Text(
                      widget.rawUrl != null && widget.rawUrl!.isNotEmpty ? 'Uploaded' : 'None',
                      style: TextStyle(fontSize: 10, color: AdminPalette.mutedInk),
                    ),
                  ],
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                color: Colors.black54,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void showAdminFeedback(BuildContext context, AdminActionResult result) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor:
          result.ok ? AdminPalette.subtleSurface : AdminPalette.roseSoft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: result.ok ? AdminPalette.emeraldBorder : AdminPalette.roseBorder,
        ),
      ),
      content: Text(
        result.ok
            ? (result.message ?? 'Updated successfully.')
            : (result.error ?? 'Operation failed.'),
        style: TextStyle(
          color: result.ok ? AdminPalette.ink : AdminPalette.rose,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    ),
  );
}
