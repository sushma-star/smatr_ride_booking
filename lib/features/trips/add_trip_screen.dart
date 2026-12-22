import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../core/colors.dart';
import '../../core/constant.dart';
import '../../models/promo_code.dart';
import '../../models/ride_type.dart';
import '../../models/saved_place.dart';
import '../../models/trip_model.dart';
import '../../provider/budget_provider.dart';
import '../../provider/places_provider.dart';
import '../../provider/trip_provider.dart';

class AddTripScreen extends ConsumerStatefulWidget {
  final Trip? editTrip;
  final RideType? initialRideType;
  final String? initialPickup;
  final String? initialDrop;
  final bool embeddedInTab;
  final ValueChanged<Trip>? onBooked;

  const AddTripScreen({
    super.key,
    this.editTrip,
    this.initialRideType,
    this.initialPickup,
    this.initialDrop,
    this.embeddedInTab = false,
    this.onBooked,
  });

  @override
  ConsumerState<AddTripScreen> createState() => _AddTripScreenState();
}

class _AddTripScreenState extends ConsumerState<AddTripScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _pickupCtrl;
  late final TextEditingController _dropCtrl;
  late final TextEditingController _customFareCtrl;

  RideType _rideType = RideType.mini;
  PaymentMethod _paymentMethod = PaymentMethod.upi;
  DateTime _selectedDateTime = DateTime.now();
  double _distanceKm = 8.5;
  bool _useCustomFare = false;
  bool _scheduleRide = false;
  PromoCode? _appliedPromo;

  @override
  void initState() {
    super.initState();
    final edit = widget.editTrip;
    _pickupCtrl = TextEditingController(
      text: edit?.pickup ?? widget.initialPickup ?? '',
    );
    _dropCtrl = TextEditingController(
      text: edit?.drop ?? widget.initialDrop ?? '',
    );
    _rideType = edit?.rideType ?? widget.initialRideType ?? RideType.mini;
    _paymentMethod = edit?.paymentMethod ?? PaymentMethod.upi;
    _selectedDateTime = edit?.dateTime ?? DateTime.now();
    _distanceKm = edit?.distanceKm ?? 8.5;
    _scheduleRide = edit?.isScheduled ?? false;

    if (edit != null) {
      _useCustomFare = true;
      _customFareCtrl = TextEditingController(
        text: (edit.originalFare ?? edit.fare).toStringAsFixed(0),
      );
      if (edit.promoCode != null) {
        _appliedPromo = AppConstants.promoCodes
            .where((p) => p.code == edit.promoCode)
            .firstOrNull;
      }
    } else {
      _customFareCtrl = TextEditingController(
        text: _rideType.estimateFare(_distanceKm).toStringAsFixed(0),
      );
    }
  }

  @override
  void dispose() {
    _pickupCtrl.dispose();
    _dropCtrl.dispose();
    _customFareCtrl.dispose();
    super.dispose();
  }

  double get _baseFare {
    if (_useCustomFare) {
      return double.tryParse(_customFareCtrl.text.trim()) ?? 0;
    }
    return _rideType.estimateFare(_distanceKm);
  }

  double get _discount =>
      _appliedPromo?.calculateDiscount(_baseFare, _rideType) ?? 0;

  double get _finalFare => (_baseFare - _discount).clamp(0, double.infinity);

  void _swapLocations() {
    final tmp = _pickupCtrl.text;
    _pickupCtrl.text = _dropCtrl.text;
    _dropCtrl.text = tmp;
    setState(() {});
  }

  void _openPromoSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Apply Promo Code',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                if (_appliedPromo != null)
                  TextButton(
                    onPressed: () {
                      setState(() => _appliedPromo = null);
                      Navigator.pop(ctx);
                    },
                    child: const Text('Remove'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            ...AppConstants.promoCodes.map((promo) {
              final eligible = promo.isEligible(_baseFare, _rideType);
              final selected = _appliedPromo?.code == promo.code;
              final savings = promo.calculateDiscount(_baseFare, _rideType);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.08)
                      : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected ? AppColors.primary : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: ListTile(
                  enabled: eligible,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: (eligible ? AppColors.success : Colors.grey)
                          .withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.local_offer_rounded,
                      color: eligible ? AppColors.success : Colors.grey,
                      size: 20,
                    ),
                  ),
                  title: Row(
                    children: [
                      Text(
                        promo.code,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (eligible)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.success.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Save ₹${savings.toInt()}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.success,
                            ),
                          ),
                        ),
                    ],
                  ),
                  subtitle: Text(promo.description),
                  trailing: eligible
                      ? Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.arrow_forward_ios_rounded,
                          size: selected ? 22 : 14,
                          color: selected ? AppColors.primary : null,
                        )
                      : null,
                  onTap: eligible
                      ? () {
                          setState(() => _appliedPromo = promo);
                          Navigator.pop(ctx);
                        }
                      : null,
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Future<void> _pickScheduleDateTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDate: _selectedDateTime.isBefore(now) ? now : _selectedDateTime,
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
    );
    if (time == null || !mounted) return;

    setState(() {
      _selectedDateTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      _scheduleRide = true;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_finalFare <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid fare amount')),
      );
      return;
    }

    final isEditing = widget.editTrip != null;
    final trip = Trip(
      id: widget.editTrip?.id ?? const Uuid().v4(),
      pickup: _pickupCtrl.text.trim(),
      drop: _dropCtrl.text.trim(),
      rideType: _rideType,
      fare: _finalFare,
      originalFare: _baseFare,
      discount: _discount,
      promoCode: _discount > 0 ? _appliedPromo?.code : null,
      distanceKm: _distanceKm,
      paymentMethod: _paymentMethod,
      status: widget.editTrip?.status ?? RideStatus.requested,
      dateTime: _scheduleRide ? _selectedDateTime : DateTime.now(),
      driver: widget.editTrip?.driver,
      rating: widget.editTrip?.rating,
      reviewNote: widget.editTrip?.reviewNote,
      isScheduled: _scheduleRide,
    );

    if (isEditing) {
      await ref.read(tripProvider.notifier).updateTrip(trip);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ride updated successfully')),
      );
      Navigator.pop(context);
      return;
    }

    await ref.read(tripProvider.notifier).addTrip(trip, simulate: !_scheduleRide);
    if (!mounted) return;

    if (widget.embeddedInTab) {
      _pickupCtrl.clear();
      _dropCtrl.clear();
      setState(() {
        _appliedPromo = null;
        _scheduleRide = false;
        _useCustomFare = false;
        _distanceKm = 8.5;
      });
      widget.onBooked?.call(trip);
    } else {
      Navigator.pop(context, trip);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final budget = ref.watch(budgetProvider);
    final places = ref.watch(savedPlacesProvider);
    final remaining = budget.remainingFor(_rideType) +
        (widget.editTrip?.rideType == _rideType
            ? (widget.editTrip?.fare ?? 0)
            : 0);
    final isOverLimit = _finalFare > remaining && budget.limitFor(_rideType) > 0;
    final isNearLimit = !isOverLimit &&
        budget.limitFor(_rideType) > 0 &&
        _finalFare > remaining * 0.75;

    final promoStillValid =
        _appliedPromo == null || _appliedPromo!.isEligible(_baseFare, _rideType);
    if (!promoStillValid) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _appliedPromo = null);
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.editTrip == null ? 'Book a Ride' : 'Edit Ride'),
        automaticallyImplyLeading: !widget.embeddedInTab,
        actions: [
          if (!widget.embeddedInTab && widget.editTrip != null)
            const SizedBox.shrink(),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: (isOverLimit
                          ? AppColors.danger
                          : isNearLimit
                              ? AppColors.warning
                              : AppColors.success)
                      .withValues(alpha: isDark ? 0.2 : 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Left: ₹${remaining.clamp(0, 999999).toInt()}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: isOverLimit
                        ? AppColors.danger
                        : isNearLimit
                            ? AppColors.warning
                            : AppColors.success,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
          children: [
            _routeCard(isDark, places),
            const SizedBox(height: 16),
            Text(
              'Choose Ride Type',
              style: theme.textTheme.titleMedium?.copyWith(fontSize: 16),
            ),
            const SizedBox(height: 10),
            _rideTypeGrid(isDark),
            const SizedBox(height: 16),
            _distanceAndFareCard(isDark, remaining, isOverLimit, isNearLimit),
            const SizedBox(height: 14),
            _promoCard(isDark),
            const SizedBox(height: 14),
            _paymentCard(isDark),
            const SizedBox(height: 14),
            _scheduleCard(isDark),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : Colors.white,
            border: Border(
              top: BorderSide(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
              ),
            ),
          ),
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _discount > 0 ? 'After ${_appliedPromo!.code}' : 'Estimated Fare',
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '₹${_finalFare.toInt()}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (_discount > 0) ...[
                        const SizedBox(width: 6),
                        Text(
                          '₹${_baseFare.toInt()}',
                          style: TextStyle(
                            fontSize: 13,
                            decoration: TextDecoration.lineThrough,
                            color: theme.textTheme.bodySmall?.color,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isOverLimit ? null : _submit,
                  icon: Icon(
                    widget.editTrip != null
                        ? Icons.save_rounded
                        : _scheduleRide
                            ? Icons.schedule_send_rounded
                            : Icons.bolt_rounded,
                    size: 19,
                  ),
                  label: Text(
                    isOverLimit
                        ? 'Over Budget'
                        : widget.editTrip != null
                            ? 'Save Changes'
                            : _scheduleRide
                                ? 'Schedule Ride'
                                : 'Confirm ${_rideType.label}',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _routeCard(bool isDark, List<SavedPlace> places) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Column(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.success.withValues(alpha: 0.35),
                          width: 3,
                        ),
                      ),
                    ),
                    Container(
                      width: 2,
                      height: 44,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: isDark
                          ? AppColors.borderDark
                          : AppColors.borderLight,
                    ),
                    const Icon(
                      Icons.location_on_rounded,
                      color: AppColors.danger,
                      size: 18,
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _pickupCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Pickup location',
                          labelText: 'Pickup',
                        ),
                        textInputAction: TextInputAction.next,
                        validator: (v) =>
                            v == null || v.trim().isEmpty
                                ? 'Enter pickup location'
                                : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _dropCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Where are you going?',
                          labelText: 'Drop-off',
                        ),
                        textInputAction: TextInputAction.done,
                        validator: (v) =>
                            v == null || v.trim().isEmpty
                                ? 'Enter drop location'
                                : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Swap pickup & drop',
                  onPressed: _swapLocations,
                  icon: const Icon(Icons.swap_vert_rounded),
                ),
              ],
            ),
            if (places.isNotEmpty) ...[
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: places.map((place) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        avatar: Icon(
                          place.iconType.icon,
                          size: 14,
                          color: AppColors.primary,
                        ),
                        label: Text(
                          place.label,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          if (_pickupCtrl.text.trim().isEmpty) {
                            _pickupCtrl.text = place.address;
                          } else {
                            _dropCtrl.text = place.address;
                          }
                          setState(() {});
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _rideTypeGrid(bool isDark) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.55,
      children: RideType.values.map((type) {
        final selected = _rideType == type;
        final estimate = type.estimateFare(_distanceKm).toInt();

        return Material(
          color: selected
              ? type.color.withValues(alpha: isDark ? 0.22 : 0.1)
              : (isDark ? AppColors.cardDark : Colors.white),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              setState(() {
                _rideType = type;
                if (!_useCustomFare) {
                  _customFareCtrl.text =
                      type.estimateFare(_distanceKm).toStringAsFixed(0);
                }
              });
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected
                      ? type.color
                      : (isDark
                          ? AppColors.borderDark
                          : AppColors.borderLight),
                  width: selected ? 2 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: type.color
                              .withValues(alpha: isDark ? 0.25 : 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(type.icon, color: type.color, size: 19),
                      ),
                      Text(
                        '₹$estimate',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: selected ? type.color : null,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        type.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '${type.etaMinutes} min • ${type.seats} seat${type.seats > 1 ? 's' : ''}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _distanceAndFareCard(
    bool isDark,
    double remaining,
    bool isOverLimit,
    bool isNearLimit,
  ) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Fare Estimator',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
                  ),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text(
                    'Custom Fare',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                  selected: _useCustomFare,
                  visualDensity: VisualDensity.compact,
                  onSelected: (v) {
                    setState(() {
                      _useCustomFare = v;
                      if (!v) {
                        _customFareCtrl.text = _rideType
                            .estimateFare(_distanceKm)
                            .toStringAsFixed(0);
                      }
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.route_rounded,
                    size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Distance: ${_distanceKm.toStringAsFixed(1)} km',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '₹${_rideType.baseFare.toInt()} + ₹${_rideType.perKmRate.toInt()}/km',
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
                ),
              ],
            ),
            Slider(
              value: _distanceKm,
              min: 1,
              max: 60,
              divisions: 59,
              label: '${_distanceKm.toStringAsFixed(0)} km',
              onChanged: (v) {
                setState(() {
                  _distanceKm = v;
                  if (!_useCustomFare) {
                    _customFareCtrl.text =
                        _rideType.estimateFare(_distanceKm).toStringAsFixed(0);
                  }
                });
              },
            ),
            if (_useCustomFare) ...[
              const SizedBox(height: 6),
              TextFormField(
                controller: _customFareCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Custom Fare (₹)',
                  prefixIcon: Icon(Icons.currency_rupee_rounded, size: 18),
                ),
                onChanged: (_) => setState(() {}),
                validator: (v) {
                  if (!_useCustomFare) return null;
                  final parsed = double.tryParse(v ?? '');
                  if (parsed == null || parsed <= 0) {
                    return 'Enter a valid fare amount';
                  }
                  return null;
                },
              ),
            ],
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: (isOverLimit
                        ? AppColors.danger
                        : isNearLimit
                            ? AppColors.warning
                            : AppColors.success)
                    .withValues(alpha: isDark ? 0.16 : 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    isOverLimit
                        ? Icons.error_rounded
                        : isNearLimit
                            ? Icons.warning_amber_rounded
                            : Icons.check_circle_rounded,
                    size: 18,
                    color: isOverLimit
                        ? AppColors.danger
                        : isNearLimit
                            ? AppColors.warning
                            : AppColors.success,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isOverLimit
                          ? 'Exceeds monthly ${_rideType.label} budget by ₹${(_finalFare - remaining).toInt()}'
                          : isNearLimit
                              ? 'Using over 75% of remaining ${_rideType.label} budget'
                              : 'Within monthly ${_rideType.label} budget (₹${remaining.toInt()} left)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isOverLimit
                            ? AppColors.danger
                            : isNearLimit
                                ? AppColors.warning
                                : AppColors.success,
                      ),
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

  Widget _promoCard(bool isDark) {
    final hasPromo = _appliedPromo != null && _discount > 0;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: (hasPromo ? AppColors.success : AppColors.accent)
                .withValues(alpha: isDark ? 0.2 : 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.local_offer_rounded,
            color: hasPromo ? AppColors.success : AppColors.accent,
            size: 20,
          ),
        ),
        title: Text(
          hasPromo ? '${_appliedPromo!.code} applied' : 'Apply Promo Code',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        ),
        subtitle: Text(
          hasPromo
              ? 'You save ₹${_discount.toInt()} on this ride!'
              : '${AppConstants.promoCodes.length} offers available',
          style: TextStyle(
            color: hasPromo ? AppColors.success : null,
            fontWeight: hasPromo ? FontWeight.w600 : null,
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: _openPromoSheet,
      ),
    );
  }

  Widget _paymentCard(bool isDark) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Payment Method',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 12),
            Row(
              children: PaymentMethod.values.map((method) {
                final selected = _paymentMethod == method;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: method == PaymentMethod.cash ? 0 : 8,
                    ),
                    child: Material(
                      color: selected
                          ? AppColors.primary
                              .withValues(alpha: isDark ? 0.25 : 0.1)
                          : (isDark
                              ? AppColors.surfaceDark
                              : AppColors.surfaceLight),
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setState(() => _paymentMethod = method),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                method.icon,
                                size: 20,
                                color: selected ? AppColors.primary : null,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                method.label,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: selected ? AppColors.primary : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scheduleCard(bool isDark) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: isDark ? 0.2 : 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.schedule_rounded,
                color: AppColors.secondary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _scheduleRide ? 'Scheduled Ride' : 'Ride Now',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    _scheduleRide
                        ? DateFormat('dd MMM yyyy • hh:mm a')
                            .format(_selectedDateTime)
                        : 'Instant live driver simulation',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            if (_scheduleRide)
              IconButton(
                tooltip: 'Switch to Ride Now',
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () => setState(() => _scheduleRide = false),
              ),
            TextButton(
              onPressed: _pickScheduleDateTime,
              child: Text(_scheduleRide ? 'Change' : 'Schedule'),
            ),
          ],
        ),
      ),
    );
  }
}
