import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/colors.dart';
import '../../models/ride_type.dart';
import '../../models/trip_model.dart';
import '../../provider/trip_provider.dart';
import '../../utils/csv_export.dart';
import 'add_trip_screen.dart';
import 'trip_tile.dart';

enum _StatusFilter { all, active, completed, cancelled }

enum _SortOrder { newest, highestFare, lowestFare }

class TripListScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBookRide;
  const TripListScreen({super.key, this.onBookRide});

  @override
  ConsumerState<TripListScreen> createState() => _TripListScreenState();
}

class _TripListScreenState extends ConsumerState<TripListScreen> {
  final _searchCtrl = TextEditingController();
  _StatusFilter _statusFilter = _StatusFilter.all;
  RideType? _rideTypeFilter;
  _SortOrder _sortOrder = _SortOrder.newest;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Trip> _filterAndSort(List<Trip> trips) {
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = trips.where((t) {
      if (_statusFilter == _StatusFilter.active && !t.status.isActive) {
        return false;
      }
      if (_statusFilter == _StatusFilter.completed &&
          t.status != RideStatus.completed) {
        return false;
      }
      if (_statusFilter == _StatusFilter.cancelled &&
          t.status != RideStatus.cancelled) {
        return false;
      }
      if (_rideTypeFilter != null && t.rideType != _rideTypeFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final matches = t.pickup.toLowerCase().contains(query) ||
            t.drop.toLowerCase().contains(query) ||
            (t.driver?.name.toLowerCase().contains(query) ?? false) ||
            t.rideType.label.toLowerCase().contains(query);
        if (!matches) return false;
      }
      return true;
    }).toList();

    switch (_sortOrder) {
      case _SortOrder.newest:
        filtered.sort((a, b) => b.dateTime.compareTo(a.dateTime));
      case _SortOrder.highestFare:
        filtered.sort((a, b) => b.fare.compareTo(a.fare));
      case _SortOrder.lowestFare:
        filtered.sort((a, b) => a.fare.compareTo(b.fare));
    }
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final allTrips = ref.watch(tripProvider);
    final trips = _filterAndSort(allTrips);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ride History'),
        actions: [
          PopupMenuButton<_SortOrder>(
            tooltip: 'Sort rides',
            icon: const Icon(Icons.sort_rounded),
            initialValue: _sortOrder,
            onSelected: (v) => setState(() => _sortOrder = v),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: _SortOrder.newest,
                child: Text('Newest first'),
              ),
              PopupMenuItem(
                value: _SortOrder.highestFare,
                child: Text('Highest fare'),
              ),
              PopupMenuItem(
                value: _SortOrder.lowestFare,
                child: Text('Lowest fare'),
              ),
            ],
          ),
          IconButton(
            tooltip: 'Export CSV',
            icon: const Icon(Icons.file_download_outlined),
            onPressed: () => exportTrips(context, trips),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search pickup, drop, or driver...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                ..._StatusFilter.values.map((f) {
                  final label = switch (f) {
                    _StatusFilter.all => 'All',
                    _StatusFilter.active => 'Active',
                    _StatusFilter.completed => 'Completed',
                    _StatusFilter.cancelled => 'Cancelled',
                  };
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: _statusFilter == f,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(() => _statusFilter = f),
                    ),
                  );
                }),
                const SizedBox(width: 4),
                ...RideType.values.map((type) {
                  final selected = _rideTypeFilter == type;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      avatar: Icon(type.icon, size: 14, color: type.color),
                      label: Text(type.label),
                      selected: selected,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) {
                        setState(() {
                          _rideTypeFilter = selected ? null : type;
                        });
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: trips.isEmpty
                ? _emptyState(context, allTrips.isEmpty, isDark)
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: trips.length,
                    itemBuilder: (context, index) {
                      final trip = trips[index];
                      return TripTile(
                        trip: trip,
                        index: index,
                        onRebook: (t) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AddTripScreen(
                                initialPickup: t.pickup,
                                initialDrop: t.drop,
                                initialRideType: t.rideType,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(BuildContext context, bool trulyEmpty, bool isDark) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                trulyEmpty
                    ? Icons.directions_car_outlined
                    : Icons.filter_list_off_rounded,
                size: 40,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              trulyEmpty ? 'No rides recorded yet' : 'No matching rides',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              trulyEmpty
                  ? 'Book your first ride or load sample data from the Home tab.'
                  : 'Try adjusting your search query or filters.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            if (trulyEmpty && widget.onBookRide != null)
              ElevatedButton.icon(
                onPressed: widget.onBookRide,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Book a Ride'),
              )
            else if (!trulyEmpty)
              OutlinedButton(
                onPressed: () {
                  _searchCtrl.clear();
                  setState(() {
                    _statusFilter = _StatusFilter.all;
                    _rideTypeFilter = null;
                  });
                },
                child: const Text('Clear Filters'),
              ),
          ],
        ),
      ),
    );
  }
}
