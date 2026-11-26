import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

import 'widgets/hero_banner.dart';
import 'widgets/plan_my_visit_button.dart';
import 'widgets/home_header_and_search.dart';
import 'widgets/home_shortcut_grid.dart';
import 'widgets/latest_announcements_card.dart';
import 'widgets/place_to_explore_header.dart';
import 'widgets/place_horizontal_list.dart';
import 'widgets/todays_event_header.dart';
import 'widgets/todays_event_list.dart';
import 'widgets/spiritual_path_header.dart';
import 'widgets/spiritual_path_list.dart';
import 'widgets/bottom_nav_bar.dart';
import 'widgets/community_lost_found_section.dart';
import 'widgets/submitter_report_status_banner.dart';

import 'package:kumbh_app/features/explore/presentation/explore_screen.dart';
import 'package:kumbh_app/features/map/presentation/map_screen.dart';
import 'package:kumbh_app/features/emergency/presentation/emergency_screen.dart';
import 'package:kumbh_app/features/voice_assistant/presentation/voice_assistant_widget.dart';
import 'package:kumbh_app/features/voice_assistant/presentation/voice_assistant_modal.dart';
import 'package:kumbh_app/features/more/presentation/more_screen.dart';
import 'package:kumbh_app/features/more/presentation/lost_found_screen.dart';
import 'package:kumbh_app/core/sync/sync_service.dart';
import 'package:kumbh_app/app/providers.dart';
import 'package:kumbh_app/l10n/app_localizations.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;
  // Lazy tab initialization: only construct tabs when visited to guarantee instant startup
  final Set<int> _loadedTabs = {0};

  void _onSelectTab(int index) {
    setState(() {
      _loadedTabs.add(index);
      _currentIndex = index;
    });
  }

  Widget _buildTab(int index) {
    if (!_loadedTabs.contains(index)) {
      return const SizedBox.shrink();
    }
    switch (index) {
      case 0:
        return _HomeFeedView(onSelectTab: _onSelectTab);
      case 1:
        return const ExploreScreen();
      case 2:
        return const EmergencyScreen();
      case 3:
        return const MapScreen();
      case 4:
        return const MoreScreen();
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    const bgWarm = Color(0xFFFDFBF7);

    return Scaffold(
      backgroundColor: bgWarm,
      body: SafeArea(
        top: true,
        bottom: false,
        child: Stack(
          children: [
            IndexedStack(
              index: _currentIndex,
              children: [
                _buildTab(0),
                _buildTab(1),
                _buildTab(2),
                _buildTab(3),
                _buildTab(4),
              ],
            ),

            // Voice Assistant Modal FAB Overlay
            const Positioned(
              bottom: 80,
              right: 18,
              child: VoiceAssistantWidget(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNavBar(
        currentIndex: _currentIndex,
        onItemSelected: _onSelectTab,
      ),
    );
  }
}

class _CalendarSection extends ConsumerStatefulWidget {
  const _CalendarSection();

  @override
  ConsumerState<_CalendarSection> createState() => _CalendarSectionState();
}

class _CalendarSectionState extends ConsumerState<_CalendarSection> {
  CalendarFormat _calendarFormat = CalendarFormat.week;
  DateTime _focusedDay = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final selectedDay = ref.watch(eventsSelectedDateProvider);

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE8E2D6), width: 1.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TableCalendar<dynamic>(
                firstDay: DateTime.utc(2026, 1, 1),
                lastDay: DateTime.utc(2028, 12, 31),
                focusedDay: _focusedDay,
                calendarFormat: _calendarFormat,
                selectedDayPredicate: (day) => isSameDay(selectedDay, day),
                onDaySelected: (day, focusedDay) {
                  setState(() {
                    _focusedDay = focusedDay;
                  });
                  ref.read(eventsSelectedDateProvider.notifier).state = day;
                  ref.invalidate(eventsListProvider);
                },
                onFormatChanged: (format) {
                  if (_calendarFormat != format) {
                    setState(() {
                      _calendarFormat = format;
                    });
                  }
                },
                onPageChanged: (focusedDay) {
                  _focusedDay = focusedDay;
                },
                headerStyle: const HeaderStyle(
                  titleCentered: true,
                  formatButtonVisible: true,
                  formatButtonShowsNext: false,
                ),
                calendarStyle: const CalendarStyle(
                  todayDecoration: BoxDecoration(
                    color: Color(0xFFFFCC80),
                    shape: BoxShape.circle,
                  ),
                  todayTextStyle: TextStyle(
                    color: Colors.black87,
                    fontWeight: FontWeight.bold,
                  ),
                  selectedDecoration: BoxDecoration(
                    color: Color(0xFFEA580C),
                    shape: BoxShape.circle,
                  ),
                  selectedTextStyle: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  defaultDecoration: BoxDecoration(shape: BoxShape.circle),
                  weekendDecoration: BoxDecoration(shape: BoxShape.circle),
                  outsideDecoration: BoxDecoration(shape: BoxShape.circle),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Chip(
              avatar: const Icon(Icons.calendar_today,
                  size: 16, color: Color(0xFFEA580C)),
              label: Text(
                '${l10n.selected}: ${DateFormat('dd MMM yyyy').format(selectedDay)}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              backgroundColor: const Color(0xFFFFF3E0),
              side: const BorderSide(color: Color(0xFFEA580C), width: 0.5),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}

class _HomeFeedView extends ConsumerWidget {
  final ValueChanged<int> onSelectTab;

  const _HomeFeedView({required this.onSelectTab});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncServiceProvider);

    return RefreshIndicator(
      onRefresh: () async {
        await ref
            .read(syncServiceProvider.notifier)
            .triggerIncrementalSync(ref);
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          // 1. Live Sync Banner (unobtrusive status)
          SliverToBoxAdapter(
            child: _buildSyncBanner(context, syncState),
          ),

          // 2. Header and Search Bar (Welcome to Nashik, EN pill, Bell, Search, Mic)
          SliverToBoxAdapter(
            child: HomeHeaderAndSearch(
              onOpenLanguage: () => Navigator.pushNamed(context, '/language'),
              onOpenNotifications: () => Navigator.pushNamed(context, '/announcements'),
              onSearchTap: () => onSelectTab(1),
              onMicTap: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (context) => const VoiceAssistantModal(),
                );
              },
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),

          // 2b. Submitter's Private Report Status Banner (visible only to author on their device)
          const SliverToBoxAdapter(
            child: SubmitterReportStatusBanner(),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),

          // 3. Community Lost & Found Section (immediately below Search Bar, above Hero Banner)
          SliverToBoxAdapter(
            child: CommunityLostFoundSection(
              onViewAll: () => Navigator.pushNamed(context, '/all_reports'),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),

          // 4. Hero Image Banner (Sunset Ghat photo with round Kumbh emblem)
          const SliverToBoxAdapter(child: HeroBanner()),
          const SliverToBoxAdapter(child: SizedBox(height: 14)),

          // 4. Plan My Visit Card (Orange card: "Plan My Visit → / Get your plan ready today.")
          SliverToBoxAdapter(
            child: PlanMyVisitButton(
              onTap: () => Navigator.pushNamed(context, '/plan_my_visit'),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 16)),

          // 5. 2x3 Grid of Shortcuts (Place to visit, Events, Maps, SOS, Lost & Found, Best Delicacies)
          SliverToBoxAdapter(
            child: HomeShortcutGrid(
              onNavigateToPlaces: () {
                ref.read(placesSelectedCategoryProvider.notifier).state = 'All';
                onSelectTab(1);
              },
              onNavigateToEvents: () => Navigator.pushNamed(context, '/events'),
              onNavigateToMap: () => onSelectTab(3),
              onNavigateToSos: () => onSelectTab(2),
              onNavigateToLostFound: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LostFoundScreen()),
              ),
              onNavigateToDelicacies: () {
                ref.read(placesSelectedCategoryProvider.notifier).state = 'Restaurants';
                onSelectTab(1);
              },
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),

          // 6. Additional rich live components preserved for full operational fidelity
          const SliverToBoxAdapter(child: LatestAnnouncementsCard()),
          const SliverToBoxAdapter(child: PlaceToExploreHeader()),
          const SliverToBoxAdapter(child: PlaceHorizontalList()),
          const _CalendarSection(),
          const SliverToBoxAdapter(child: TodaysEventHeader()),
          const TodaysEventList(),
          const SliverToBoxAdapter(child: SpiritualPathHeader()),
          const SpiritualPathList(),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  Widget _buildSyncBanner(BuildContext context, SyncState syncState) {
    final l10n = AppLocalizations.of(context)!;
    if (syncState.status == SyncStatus.upToDate &&
        syncState.lastSyncTime != null) {
      return Container(
        color: Colors.green.shade700,
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 14),
            const SizedBox(width: 6),
            Text(l10n.liveSyncActive,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      );
    } else if (syncState.status == SyncStatus.syncing) {
      return Container(
        color: Colors.blue.shade700,
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white)),
            const SizedBox(width: 8),
            Text(l10n.syncingUpdates,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      );
    } else if (syncState.status == SyncStatus.offline) {
      return Container(
        color: Colors.orange.shade800,
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off, color: Colors.white, size: 14),
            const SizedBox(width: 6),
            Text(l10n.offlineMode,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }
}
