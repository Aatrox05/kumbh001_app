import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kumbh_app/l10n/app_localizations.dart';
import 'package:kumbh_app/app/providers.dart';
import 'package:kumbh_app/core/permissions/permissions_service.dart';
import 'package:kumbh_app/core/sync/sync_service.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/announcement_model.dart';

class AnnouncementsScreen extends ConsumerStatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  ConsumerState<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends ConsumerState<AnnouncementsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _notificationPermissionGranted = true;

  @override
  void initState() {
    super.initState();
    _checkNotificationPermission();
  }

  Future<void> _checkNotificationPermission() async {
    final granted = await PermissionsService.checkNotificationPermission();
    if (mounted) {
      setState(() {
        _notificationPermissionGranted = granted;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final announcementsAsync = ref.watch(announcementsListProvider);
    final selectedCategory = ref.watch(announcementsCategoryProvider);
    final syncState = ref.watch(syncServiceProvider);

    final categories = ['All', 'Official', 'News', 'Safety', 'Traffic', 'Events', 'Emergency'];
    final categoryLabels = {
      'All': l10n.categoryAll,
      'Official': l10n.categoryOfficial,
      'News': l10n.categoryNews,
      'Safety': l10n.categorySafety,
      'Traffic': l10n.categoryTraffic,
      'Events': l10n.categoryEvents,
      'Emergency': l10n.categoryEmergency,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.kumbhUpdatesNotices),
        backgroundColor: const Color(0xFFD32F2F),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.sync_rounded),
            tooltip: l10n.triggerSync,
            onPressed: () {
              ref.read(syncServiceProvider.notifier).triggerIncrementalSync(ref);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSyncStatusBar(context, syncState),

          if (!_notificationPermissionGranted)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.shade300),
              ),
              child: Row(
                children: [
                  Icon(Icons.notifications_active_rounded,
                      color: Colors.amber.shade900, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.enableNotifications,
                      style: TextStyle(
                          fontSize: 12, color: Colors.amber.shade900),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await PermissionsService.requestNotificationPermission();
                      final updated =
                          await PermissionsService.checkNotificationPermission();
                      if (mounted) {
                        setState(() => _notificationPermissionGranted = updated);
                      }
                    },
                    child: Text(l10n.enable,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ],
              ),
            ),

          // Search Field
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: l10n.searchNotices,
                prefixIcon: const Icon(Icons.search, size: 20, color: Colors.grey),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (val) {
                setState(() => _searchQuery = val.trim().toLowerCase());
              },
            ),
          ),

          // Category Chips
          Container(
            height: 50,
            color: Colors.grey.shade50,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = categories[index];
                final isSelected = cat == selectedCategory;
                return ChoiceChip(
                  label: Text(categoryLabels[cat] ?? cat),
                  selected: isSelected,
                  selectedColor: const Color(0xFFD32F2F),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : Colors.black87,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  onSelected: (selected) {
                    if (selected) {
                      ref.read(announcementsCategoryProvider.notifier).state = cat;
                    }
                  },
                );
              },
            ),
          ),

          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await ref.read(syncServiceProvider.notifier).triggerIncrementalSync(ref);
              },
              child: announcementsAsync.when(
                data: (announcements) {
                  // Apply client-side search filter
                  final filtered = announcements.where((item) {
                    if (_searchQuery.isEmpty) return true;
                    final title = item.title.toLowerCase();
                    final content = item.content.toLowerCase();
                    final source = item.sourceName.toLowerCase();
                    return title.contains(_searchQuery) ||
                        content.contains(_searchQuery) ||
                        source.contains(_searchQuery);
                  }).toList();

                  if (filtered.isEmpty) {
                    return Center(
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.campaign_outlined, size: 64, color: Colors.grey),
                            const SizedBox(height: 12),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? '${l10n.noNoticesMatching} "$_searchQuery"'
                                  : l10n.infoUnavailable,
                              style: const TextStyle(color: Colors.grey, fontSize: 16),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return _AnnouncementCard(item: item);
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, stack) => Center(
                  child: Text('Error loading announcements: $err'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncStatusBar(BuildContext context, SyncState syncState) {
    if (syncState.status == SyncStatus.upToDate) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context)!;
    String text = l10n.updatedJustNow;
    Color bgColor = Colors.green.shade700;
    IconData icon = Icons.check_circle_outline_rounded;

    if (syncState.status == SyncStatus.syncing) {
      text = l10n.syncingLatest;
      bgColor = Colors.blue.shade700;
      icon = Icons.sync_rounded;
    } else if (syncState.status == SyncStatus.offline) {
      text = l10n.offlineCached;
      bgColor = Colors.orange.shade800;
      icon = Icons.wifi_off_rounded;
    } else if (syncState.status == SyncStatus.error) {
      text = l10n.syncFailedRetrying;
      bgColor = Colors.red.shade800;
      icon = Icons.warning_amber_rounded;
    }

    return Container(
      width: double.infinity,
      color: bgColor,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 16),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _AnnouncementCard extends ConsumerWidget {
  final AnnouncementModel item;

  const _AnnouncementCard({required this.item});

  Future<void> _openUrl(BuildContext context, String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not open link: $url')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error opening link: $e')),
        );
      }
    }
  }

  void _showDetailDialog(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    ref.read(announcementRepositoryProvider).markAsRead(item.id);
    ref.invalidate(announcementsListProvider);

    final bool isOfficial = item.sourceType.toUpperCase() == 'OFFICIAL_GOVERNMENT';

    Color priorityColor = Colors.blue.shade700;
    IconData priorityIcon = Icons.info_outline;

    if (item.priority == 'CRITICAL') {
      priorityColor = Colors.red.shade700;
      priorityIcon = Icons.warning_amber_rounded;
    } else if (item.priority == 'IMPORTANT' || item.priority == 'HIGH') {
      priorityColor = Colors.orange.shade800;
      priorityIcon = Icons.priority_high_rounded;
    }

    final formattedTime = _formatIstTime(item.publishedAt);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.all(0),
        content: SizedBox(
          width: MediaQuery.of(ctx).size.width * 0.9,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Dialog Header
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: priorityColor.withValues(alpha: 0.08),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          // Trust Classification Badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isOfficial ? const Color(0xFF1B5E20) : const Color(0xFFE65100),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isOfficial ? Icons.verified_user_rounded : Icons.public_rounded,
                                  color: Colors.white,
                                  size: 13,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isOfficial ? l10n.officialNotice : l10n.newsAndUpdates,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          // Priority Badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: priorityColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(priorityIcon, color: Colors.white, size: 13),
                                const SizedBox(width: 3),
                                Text(
                                  item.priority.toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          // Category Chip
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              item.category.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.black87,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () => Navigator.pop(ctx),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Dialog Content Body
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.schedule_rounded, size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(
                            formattedTime,
                            style: const TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l10n.detailsLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.content,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.black87,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Divider(),
                      const SizedBox(height: 8),

                      // Source Attribution Card
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              isOfficial ? Icons.verified_rounded : Icons.info_outline_rounded,
                              size: 18,
                              color: isOfficial ? Colors.blue.shade700 : Colors.orange.shade800,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${l10n.sourceLabel}: ${item.sourceName}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  if (!isOfficial)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 2),
                                      child: Text(
                                        'Independent Informational Publisher · Not a government agency',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.black54,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Action Button: Download/View PDF Circular if available
                      if (item.documentUrl != null && item.documentUrl!.isNotEmpty) ...[
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1B5E20),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                            label: const Text('View Official Order / Document (PDF)'),
                            onPressed: () => _openUrl(context, item.documentUrl!),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],

                      // Action Button: View Original Web Article if available
                      if (item.sourceUrl != null && item.sourceUrl!.isNotEmpty) ...[
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFD32F2F),
                              side: const BorderSide(color: Color(0xFFD32F2F)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: const Icon(Icons.open_in_browser_rounded, size: 18),
                            label: const Text('View Original Source Article'),
                            onPressed: () => _openUrl(context, item.sourceUrl!),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey.shade700,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () => Navigator.pop(ctx),
                          child: Text(l10n.close),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isOfficial = item.sourceType.toUpperCase() == 'OFFICIAL_GOVERNMENT';

    Color cardBorderColor = Colors.grey.shade300;
    Color priorityColor = Colors.blue.shade700;
    IconData priorityIcon = Icons.info_outline;

    if (item.priority == 'CRITICAL') {
      cardBorderColor = Colors.red.shade700;
      priorityColor = Colors.red.shade700;
      priorityIcon = Icons.warning_amber_rounded;
    } else if (item.priority == 'IMPORTANT' || item.priority == 'HIGH') {
      cardBorderColor = Colors.orange.shade700;
      priorityColor = Colors.orange.shade800;
      priorityIcon = Icons.priority_high_rounded;
    }

    final formattedTime = _formatIstTime(item.publishedAt);
    final isUnread = !item.isRead;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: isOfficial ? Colors.blue.shade300 : cardBorderColor,
          width: isOfficial ? 1.5 : 1.0,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      elevation: item.priority == 'CRITICAL' ? 3 : 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showDetailDialog(context, ref),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Keep the source and urgency easy to scan without repeating the
              // selected category or unread state as extra badges.
              Row(
                children: [
                  // Trust Category Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: isOfficial ? const Color(0xFF1B5E20) : const Color(0xFFE65100),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isOfficial ? Icons.verified_user_rounded : Icons.public_rounded,
                          color: Colors.white,
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isOfficial ? 'OFFICIAL' : 'NEWS & INFO',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    formattedTime,
                    style: const TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ],
              ),
              if (item.priority == 'CRITICAL' ||
                  item.priority == 'IMPORTANT' ||
                  item.priority == 'HIGH') ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(priorityIcon, color: priorityColor, size: 15),
                    const SizedBox(width: 4),
                    Text(
                      item.priority == 'CRITICAL' ? 'Urgent' : 'Important',
                      style: TextStyle(
                        color: priorityColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),

              // Title
              Text(
                item.title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isUnread ? FontWeight.bold : FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),

              // Excerpt
              Text(
                item.content,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: Colors.black87, height: 1.4),
              ),
              const SizedBox(height: 10),

              // Source Attribution & Document Indicator
              Row(
                children: [
                  Icon(
                    isOfficial ? Icons.verified_rounded : Icons.info_outline_rounded,
                    size: 14,
                    color: isOfficial ? Colors.blue.shade700 : Colors.orange.shade800,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Source: ${item.sourceName}',
                      style: const TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (item.documentUrl != null && item.documentUrl!.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        border: Border.all(color: Colors.green.shade400),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.picture_as_pdf_rounded, size: 12, color: Colors.green.shade800),
                          const SizedBox(width: 2),
                          Text(
                            'PDF',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.green.shade900),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatIstTime(String isoString) {
    try {
      final dt = DateTime.parse(isoString).toLocal();
      final diff = DateTime.now().difference(dt);

      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';

      return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} IST';
    } catch (e) {
      return 'Recent';
    }
  }
}
