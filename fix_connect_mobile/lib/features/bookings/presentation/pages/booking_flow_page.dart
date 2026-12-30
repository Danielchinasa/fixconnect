import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/utils/build_context_ext.dart';
import 'package:fix_connect_mobile/core/widgets/button_primary.dart';
import 'package:fix_connect_mobile/core/widgets/city_area_picker_sheet.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/cubit/booking_cubit.dart';
import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:fix_connect_mobile/features/home/data/models/service_category_model.dart';
import 'package:fix_connect_mobile/features/home/utils/artisan_location_helper.dart';
import 'package:fix_connect_mobile/features/profile/data/models/saved_address.dart';
import 'package:fix_connect_mobile/features/profile/presentation/cubit/address_cubit.dart';
import 'package:flutter/material.dart';
import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:fix_connect_mobile/core/widgets/photo_options_sheet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:fix_connect_mobile/app/router/route_names.dart';

class BookingFlowPage extends StatefulWidget {
  final ArtisanModel artisan;

  const BookingFlowPage({super.key, required this.artisan});

  @override
  State<BookingFlowPage> createState() => _BookingFlowPageState();
}

class _BookingFlowPageState extends State<BookingFlowPage> {
  final _pageController = PageController();
  int _step = 0;

  // Step 0
  DateTime? _selectedDate;
  String? _selectedSlot;

  // Step 1
  String? _selectedCategoryId;
  final _notesCtrl = TextEditingController();
  SavedAddress? _selectedAddress;

  @override
  void initState() {
    super.initState();
    if (widget.artisan.categories.length == 1) {
      _selectedCategoryId = widget.artisan.categories.first.id;
    }
    _notesCtrl.addListener(() => setState(() {}));
  }

  ServiceCategoryModel? get _selectedCategory {
    if (_selectedCategoryId == null) return null;
    for (final cat in widget.artisan.categories) {
      if (cat.id == _selectedCategoryId) return cat;
    }
    return null;
  }

  final List<XFile?> _images = [null, null, null];

  static const _timeSlots = [
    '7:00 AM',
    '8:00 AM',
    '9:00 AM',
    '10:00 AM',
    '11:00 AM',
    '12:00 PM',
    '1:00 PM',
    '2:00 PM',
    '3:00 PM',
    '4:00 PM',
    '5:00 PM',
    '6:00 PM',
  ];

  List<DateTime> get _dates =>
      List.generate(14, (i) => DateTime.now().add(Duration(days: i)));

  bool get _canProceed {
    if (_step == 0) return _selectedDate != null && _selectedSlot != null;
    if (_step == 1) {
      final hasService =
          widget.artisan.categories.length <= 1 || _selectedCategoryId != null;
      return hasService &&
          _notesCtrl.text.trim().isNotEmpty &&
          _selectedAddress != null;
    }
    return true;
  }

  void _next() {
    if (_step < 2) {
      setState(() => _step++);
      _pageController.animateToPage(
        _step,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _submitBooking();
    }
  }

  void _submitBooking() {
    final artisan = widget.artisan;
    final categoryId =
        _selectedCategoryId ??
        (artisan.categories.isNotEmpty ? artisan.categories.first.id : '');
    final addr = _selectedAddress!;
    final parts = [
      if (addr.address.trim().isNotEmpty) addr.address.trim(),
      if (addr.city.trim().isNotEmpty) addr.city.trim(),
      if (addr.state.trim().isNotEmpty &&
          addr.state.trim().toLowerCase() != addr.city.trim().toLowerCase())
        addr.state.trim(),
    ];
    final imagePaths = _images
        .whereType<XFile>()
        .map((f) => f.path)
        .toList();
    context.read<BookingCubit>().create(
      artisanProfileId: artisan.id,
      categoryId: categoryId,
      serviceDescription: _notesCtrl.text.trim(),
      scheduledDate: DateFormat('yyyy-MM-dd').format(_selectedDate!),
      timeSlot: _selectedSlot!,
      address: parts.join(', '),
      imagePaths: imagePaths,
    );
  }

  void _back() {
    if (_step > 0) {
      setState(() => _step--);
      _pageController.animateToPage(
        _step,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _cancelBooking() async {
    if (_step == 0) {
      Navigator.pop(context);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final textColor = ctx.textColor;
        final bgColor = ctx.bgColor;
        final primary = ctx.primary;
        return AlertDialog(
          backgroundColor: bgColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Cancel booking?',
            style: AppTextStyles.header4Bold(color: textColor),
          ),
          content: Text(
            'Your progress will be lost. Are you sure you want to cancel?',
            style: AppTextStyles.bodyMediumRegular(
              color: textColor.withValues(alpha: 0.65),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                'Keep editing',
                style: AppTextStyles.bodyMediumMedium(color: primary),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                'Yes, cancel',
                style: AppTextStyles.bodyMediumMedium(color: AppColors.error),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed == true && mounted) Navigator.pop(context);
  }

  void _showConfirmSheet() {
    final primary = context.primary;
    final textColor = context.textColor;
    final bgColor = context.bgColor;

    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: bgColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PopScope(
        canPop: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.secondary,
                  size: 32,
                ),
              ),
              AppGaps.h16,
              Text(
                'Request Sent!',
                style: AppTextStyles.header4Bold(color: textColor),
              ),
              AppGaps.h8,
              Text(
                '${widget.artisan.name.split(' ').first} will review your request and send you a price quote. You\'ll be notified as soon as they respond.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMediumRegular(
                  color: textColor.withValues(alpha: 0.65),
                ),
              ),
              if (widget.artisan.phone.trim().isNotEmpty) ...[
                AppGaps.h16,
                GestureDetector(
                  onTap: () {
                    final phone = widget.artisan.phone.trim();
                    Clipboard.setData(ClipboardData(text: phone));
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            'Phone copied: $phone',
                            style: const TextStyle(color: Colors.white),
                          ),
                          backgroundColor: primary,
                        ),
                      );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.phone_rounded, size: 16, color: primary),
                        const SizedBox(width: 8),
                        Text(
                          widget.artisan.phone.trim(),
                          style: AppTextStyles.bodyMediumSemibold(
                            color: primary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.copy_rounded,
                          size: 14,
                          color: primary.withValues(alpha: 0.7),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 28),
              ButtonPrimary(
                text: 'Go to My Bookings',
                bgColor: primary,
                onTap: () {
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    AppRoutes.home,
                    (r) => false,
                    arguments: 2,
                  );
                },
              ),
              AppGaps.h10,
              ButtonPrimary(
                text: 'Go to Home',
                bgColor: context.surfaceColor,
                textColor: primary,
                onTap: () {
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    AppRoutes.home,
                    (r) => false,
                    arguments: 0,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImageFromSource(int index, ImageSource source) async {
    try {
      final picker = ImagePicker();
      final img = await picker.pickImage(source: source, imageQuality: 80);
      if (img != null) setState(() => _images[index] = img);
    } catch (e) {
      // ignore errors for now
    }
  }

  Future<void> _showImageOptions(int index) async {
    final res = await showPhotoOptionsSheet(
      context,
      isDark: context.isDark,
      primary: context.primary,
      title: 'Add image',
      showRemove: true,
    );
    if (res == null) return;
    if (res == PhotoOptionResult.camera) {
      await _pickImageFromSource(index, ImageSource.camera);
    } else if (res == PhotoOptionResult.gallery) {
      await _pickImageFromSource(index, ImageSource.gallery);
    } else if (res == PhotoOptionResult.remove) {
      _removeImage(index);
    }
  }

  void _removeImage(int index) => setState(() => _images[index] = null);

  @override
  void dispose() {
    _pageController.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final textColor = context.textColor;
    final bgColor = context.bgColor;
    final surfaceColor = context.surfaceColor;
    final primary = context.primary;

    const stepTitles = ['Date & Time', 'Service Details', 'Review & Send'];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          backgroundColor: bgColor,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_rounded,
              size: 20,
              color: textColor,
            ),
            onPressed: _back,
          ),
          actions: [
            IconButton(
              icon: Icon(
                Icons.close_rounded,
                color: textColor.withValues(alpha: 0.6),
              ),
              tooltip: 'Cancel booking',
              onPressed: _cancelBooking,
            ),
          ],
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Book ${widget.artisan.name.split(' ').first}',
                style: AppTextStyles.header4Bold(color: textColor),
              ),
              Text(
                'Step ${_step + 1} of 3 · ${stepTitles[_step]}',
                style: AppTextStyles.bodySmallRegular(
                  color: textColor.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            LinearProgressIndicator(
              value: (_step + 1) / 3,
              backgroundColor: surfaceColor,
              valueColor: AlwaysStoppedAnimation<Color>(primary),
              minHeight: 3,
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _DateTimeStep(
                    dates: _dates,
                    selectedDate: _selectedDate,
                    selectedSlot: _selectedSlot,
                    timeSlots: _timeSlots,
                    textColor: textColor,
                    surfaceColor: surfaceColor,
                    primary: primary,
                    onDateSelected: (d) => setState(() => _selectedDate = d),
                    onSlotSelected: (s) => setState(() => _selectedSlot = s),
                  ),
                  _DetailsStep(
                    categories: widget.artisan.categories,
                    selectedCategoryId: _selectedCategoryId,
                    onCategorySelected: (id) =>
                        setState(() => _selectedCategoryId = id),
                    notesCtrl: _notesCtrl,
                    selectedAddress: _selectedAddress,
                    images: _images,
                    textColor: textColor,
                    surfaceColor: surfaceColor,
                    primary: primary,
                    isDark: isDark,
                    onAddressSelected: (a) =>
                        setState(() => _selectedAddress = a),
                    onPickImage: _showImageOptions,
                    onRemoveImage: _removeImage,
                  ),
                  _SummaryStep(
                    artisan: widget.artisan,
                    selectedServiceName: _selectedCategory?.name,
                    selectedDate: _selectedDate,
                    selectedSlot: _selectedSlot ?? '–',
                    selectedAddress: _selectedAddress != null
                        ? '${_selectedAddress!.address}, ${_selectedAddress!.city}'
                        : null,
                    notes: _notesCtrl.text,
                    textColor: textColor,
                    surfaceColor: surfaceColor,
                    primary: primary,
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.custom16,
                AppSpacing.custom12,
                AppSpacing.custom16,
                MediaQuery.of(context).padding.bottom + AppSpacing.custom12,
              ),
              decoration: BoxDecoration(
                color: bgColor,
                border: Border(
                  top: BorderSide(color: textColor.withValues(alpha: 0.08)),
                ),
              ),
              child: BlocConsumer<BookingCubit, BookingState>(
                listener: (context, state) {
                  if (state is BookingSuccess) {
                    _showConfirmSheet();
                  } else if (state is BookingError) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          state.message,
                          style: const TextStyle(color: Colors.white),
                        ),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  }
                },
                builder: (context, state) {
                  final isLoading = state is BookingLoading;
                  return ButtonPrimary(
                    text: _step == 2 ? 'Send Request' : 'Continue',
                    bgColor: primary,
                    enabled: _canProceed && !isLoading,
                    isLoading: isLoading,
                    onTap: _next,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Step 0: Date & Time ───────────────────────────────────────────────────────
class _DateTimeStep extends StatelessWidget {
  final List<DateTime> dates;
  final DateTime? selectedDate;
  final String? selectedSlot;
  final List<String> timeSlots;
  final Color textColor, surfaceColor, primary;
  final ValueChanged<DateTime> onDateSelected;
  final ValueChanged<String> onSlotSelected;

  const _DateTimeStep({
    required this.dates,
    required this.selectedDate,
    required this.selectedSlot,
    required this.timeSlots,
    required this.textColor,
    required this.surfaceColor,
    required this.primary,
    required this.onDateSelected,
    required this.onSlotSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppSpacing.custom16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppGaps.h8,
          Text(
            'Select a date',
            style: AppTextStyles.bodyLargeBold(color: textColor),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 80,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              separatorBuilder: (_, __) => AppGaps.w8,
              itemCount: dates.length,
              itemBuilder: (_, i) {
                final d = dates[i];
                final sel =
                    selectedDate != null &&
                    selectedDate!.day == d.day &&
                    selectedDate!.month == d.month;
                return GestureDetector(
                  onTap: () => onDateSelected(d),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 56,
                    decoration: BoxDecoration(
                      color: sel ? primary : surfaceColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          DateFormat('E').format(d),
                          style: AppTextStyles.bodySmallMedium(
                            color: sel
                                ? Colors.white
                                : textColor.withValues(alpha: 0.5),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${d.day}',
                          style: AppTextStyles.bodyMediumBold(
                            color: sel ? Colors.white : textColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          AppGaps.h24,
          Text(
            'Select a time',
            style: AppTextStyles.bodyLargeBold(color: textColor),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: timeSlots.map((slot) {
              final sel = selectedSlot == slot;
              return GestureDetector(
                onTap: () => onSlotSelected(slot),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: sel ? primary : surfaceColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: sel ? primary : textColor.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Text(
                    slot,
                    style: AppTextStyles.bodySmallSemibold(
                      color: sel ? Colors.white : textColor,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ── Step 1: Service Details ───────────────────────────────────────────────────
class _DetailsStep extends StatelessWidget {
  final List<ServiceCategoryModel> categories;
  final String? selectedCategoryId;
  final ValueChanged<String> onCategorySelected;
  final TextEditingController notesCtrl;
  final SavedAddress? selectedAddress;
  final List<XFile?>? images;
  final Color textColor, surfaceColor, primary;
  final bool isDark;
  final ValueChanged<SavedAddress> onAddressSelected;
  final Future<void> Function(int)? onPickImage;
  final void Function(int)? onRemoveImage;

  const _DetailsStep({
    required this.categories,
    required this.selectedCategoryId,
    required this.onCategorySelected,
    required this.notesCtrl,
    required this.selectedAddress,
    required this.textColor,
    required this.surfaceColor,
    required this.primary,
    required this.isDark,
    required this.onAddressSelected,
    this.images,
    this.onPickImage,
    this.onRemoveImage,
  });

  static const _quickIssues = [
    'It stopped working',
    'Something is leaking',
    'Needs repair or fixing',
    'New installation needed',
    'Come and check what is wrong',
    'Part needs to be replaced',
  ];

  void _tapIssue(String issue) {
    final current = notesCtrl.text.trim();
    if (current.isEmpty) {
      notesCtrl.text = issue;
    } else if (!current.toLowerCase().contains(issue.toLowerCase())) {
      notesCtrl.text = '$current, $issue';
    }
    notesCtrl.selection = TextSelection.fromPosition(
      TextPosition(offset: notesCtrl.text.length),
    );
  }

  Future<void> _showInlineAddAddress(BuildContext context) async {
    final addressCubit = context.read<AddressCubit>();
    final labelCtrl = TextEditingController(text: 'Home');
    final streetCtrl = TextEditingController();
    final customerLoc = ArtisanLocationHelper.resolveCustomerLocation(context);
    final lockedCity = ArtisanLocationHelper.resolveCustomerCity(context);
    final areaCtrl = TextEditingController(text: customerLoc ?? '');
    final parsedInitial = ArtisanLocationHelper.parseAreaAndCity(customerLoc);
    String pickedCity = parsedInitial.area.isNotEmpty
        ? (customerLoc?.split(',').first.trim() ?? '')
        : (customerLoc ?? '');
    String pickedState = lockedCity ?? pickedCity;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.bgColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            20,
            24,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add Service Address',
                  style: AppTextStyles.header4Bold(color: textColor),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: labelCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Label (e.g. Home, Office)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () async {
                    final picked = await showCityAreaPickerSheet(
                      ctx,
                      currentLocation: areaCtrl.text,
                      lockedCity: lockedCity,
                      allowOther: true,
                      title: 'Select City Area',
                      subtitle: lockedCity != null
                          ? 'Pick the neighborhood in $lockedCity'
                          : 'Pick the neighborhood for this address',
                    );
                    if (picked != null) {
                      setSheetState(() {
                        areaCtrl.text = picked.displayLabel;
                        pickedCity = picked.area;
                        pickedState = picked.city.isNotEmpty
                            ? picked.city
                            : picked.area;
                      });
                    }
                  },
                  child: AbsorbPointer(
                    child: TextField(
                      controller: areaCtrl,
                      decoration: const InputDecoration(
                        labelText: 'City & Area (e.g. Lugbe, Abuja)',
                        suffixIcon: Icon(Icons.keyboard_arrow_down_rounded),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: streetCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Street Address / Landmark',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                ButtonPrimary(
                  text: 'Save Address',
                  bgColor: primary,
                  onTap: () async {
                    if (streetCtrl.text.trim().isEmpty ||
                        areaCtrl.text.trim().isEmpty) {
                      return;
                    }
                    final cityVal = pickedCity.trim().isNotEmpty
                        ? pickedCity.trim()
                        : areaCtrl.text.trim();
                    final stateVal = pickedState.trim().isNotEmpty
                        ? pickedState.trim()
                        : cityVal;
                    Navigator.pop(ctx);
                    await addressCubit.create(
                      label: labelCtrl.text.trim().isEmpty
                          ? 'Home'
                          : labelCtrl.text.trim(),
                      address: streetCtrl.text.trim(),
                      city: cityVal,
                      province: stateVal,
                      isDefault: true,
                    );
                    final s = addressCubit.state;
                    if (s is AddressLoaded && s.addresses.isNotEmpty) {
                      onAddressSelected(s.addresses.last);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppSpacing.custom16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppGaps.h8,
          if (categories.length > 1) ...[
            Row(
              children: [
                Flexible(
                  child: Text(
                    'Which service do you need?',
                    style: AppTextStyles.bodyLargeBold(color: textColor),
                  ),
                ),
                const SizedBox(width: 4),
                Text('*', style: AppTextStyles.bodyLargeBold(color: primary)),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Choose the service you would like to book.',
              style: AppTextStyles.bodySmallRegular(
                color: textColor.withValues(alpha: 0.55),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories.map((cat) {
                final selected = selectedCategoryId == cat.id;
                return GestureDetector(
                  onTap: () => onCategorySelected(cat.id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? primary : surfaceColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? primary
                            : textColor.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (selected)
                          const Padding(
                            padding: EdgeInsets.only(right: 6),
                            child: Icon(
                              Icons.check_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        Text(
                          cat.name,
                          style: AppTextStyles.bodySmallSemibold(
                            color: selected ? Colors.white : textColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            AppGaps.h24,
          ],
          Row(
            children: [
              Flexible(
                child: Text(
                  'What do you need fixed?',
                  style: AppTextStyles.bodyLargeBold(color: textColor),
                ),
              ),
              const SizedBox(width: 4),
              Text('*', style: AppTextStyles.bodyLargeBold(color: primary)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Tap a quick option below or type what is wrong.',
            // ignore: lines_longer_than_80_chars
            style: AppTextStyles.bodySmallRegular(
              color: textColor.withValues(alpha: 0.55),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _quickIssues.map((issue) {
              final selected = notesCtrl.text
                  .toLowerCase()
                  .contains(issue.toLowerCase());
              return GestureDetector(
                onTap: () => _tapIssue(issue),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? primary
                        : surfaceColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected
                          ? primary
                          : textColor.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Text(
                    issue,
                    style: AppTextStyles.bodySmallMedium(
                      color: selected ? Colors.white : textColor,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: TextField(
              controller: notesCtrl,
              maxLines: 4,
              style: AppTextStyles.bodyMediumRegular(color: textColor),
              cursorColor: primary,
              decoration: InputDecoration(
                hintText: 'e.g. Kitchen sink has been leaking for 2 days...',
                hintStyle: AppTextStyles.bodyMediumRegular(
                  color: textColor.withValues(alpha: 0.35),
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(16),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Upload images (optional)',
            style: AppTextStyles.bodySmallRegular(
              color: textColor.withValues(alpha: 0.65),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(3, (i) {
              final img = images != null ? images![i] : null;
              return Padding(
                padding: EdgeInsets.only(
                  right: i == 2 ? 0 : AppSpacing.custom12,
                ),
                child: Stack(
                  children: [
                    GestureDetector(
                      onTap: () async {
                        if (onPickImage != null) await onPickImage!(i);
                      },
                      child: Container(
                        width: 86,
                        height: 86,
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: textColor.withValues(alpha: 0.08),
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: img != null
                              ? Image.file(File(img.path), fit: BoxFit.cover)
                              : Center(
                                  child: Icon(
                                    Icons.add_a_photo_rounded,
                                    color: textColor.withValues(alpha: 0.45),
                                  ),
                                ),
                        ),
                      ),
                    ),
                    if (img != null && onRemoveImage != null)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: GestureDetector(
                          onTap: () => onRemoveImage!(i),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.6),
                              shape: BoxShape.circle,
                            ),
                            padding: const EdgeInsets.all(4),
                            child: const Icon(
                              Icons.close,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ),
          AppGaps.h24,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Service location',
                  style: AppTextStyles.bodyLargeBold(color: textColor),
                ),
              ),
              TextButton.icon(
                onPressed: () => _showInlineAddAddress(context),
                icon: Icon(Icons.add_rounded, size: 18, color: primary),
                label: Text(
                  'Add new',
                  style: AppTextStyles.bodySmallSemibold(color: primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          BlocBuilder<AddressCubit, AddressState>(
            builder: (context, state) {
              if (state is AddressLoading) {
                return const Center(child: CircularProgressIndicator());
              }
              final addresses = state is AddressLoaded
                  ? state.addresses
                  : <SavedAddress>[];
              if (addresses.isEmpty) {
                return GestureDetector(
                  onTap: () => _showInlineAddAddress(context),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(AppSpacing.custom16),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: primary.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.add_location_alt_rounded,
                          color: primary,
                          size: 24,
                        ),
                        SizedBox(width: AppSpacing.custom12),
                        Expanded(
                          child: Text(
                            'Tap here to add your address',
                            style: AppTextStyles.bodyMediumSemibold(
                              color: primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return Column(
                children: addresses.map((addr) {
                  final sel = selectedAddress?.id == addr.id;
                  return GestureDetector(
                    onTap: () => onAddressSelected(addr),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: EdgeInsets.all(AppSpacing.custom14),
                      decoration: BoxDecoration(
                        color: sel
                            ? primary.withValues(alpha: 0.08)
                            : surfaceColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: sel
                              ? primary
                              : textColor.withValues(alpha: 0.1),
                          width: sel ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            addr.isDefault
                                ? Icons.home_rounded
                                : Icons.location_on_outlined,
                            color: sel
                                ? primary
                                : textColor.withValues(alpha: 0.5),
                            size: 22,
                          ),
                          SizedBox(width: AppSpacing.custom12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  addr.label,
                                  style: AppTextStyles.bodyMediumBold(
                                    color: sel ? primary : textColor,
                                  ),
                                ),
                                Text(
                                  '${addr.address}, ${addr.city}',
                                  style: AppTextStyles.bodySmallRegular(
                                    color: textColor.withValues(alpha: 0.55),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (sel)
                            Icon(
                              Icons.check_circle_rounded,
                              color: primary,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ── Step 2: Review & Send ─────────────────────────────────────────────────────
class _SummaryStep extends StatelessWidget {
  final ArtisanModel artisan;
  final String? selectedServiceName;
  final DateTime? selectedDate;
  final String selectedSlot, notes;
  final String? selectedAddress;
  final Color textColor, surfaceColor, primary;

  const _SummaryStep({
    required this.artisan,
    this.selectedServiceName,
    required this.selectedDate,
    required this.selectedSlot,
    required this.selectedAddress,
    required this.notes,
    required this.textColor,
    required this.surfaceColor,
    required this.primary,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr = selectedDate != null
        ? DateFormat('EEE, d MMM yyyy').format(selectedDate!)
        : '–';

    return SingleChildScrollView(
      padding: EdgeInsets.all(AppSpacing.custom16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppGaps.h8,
          Text(
            'Review your request',
            style: AppTextStyles.bodyLargeBold(color: textColor),
          ),
          AppGaps.h16,
          // Artisan card
          Container(
            padding: EdgeInsets.all(AppSpacing.custom14),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: artisan.badgeColor.withValues(alpha: 0.15),
                  child: Text(
                    artisan.initials,
                    style: AppTextStyles.bodySmallBold(
                      color: artisan.badgeColor,
                    ),
                  ),
                ),
                SizedBox(width: AppSpacing.custom12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            artisan.name,
                            style: AppTextStyles.bodyMediumBold(
                              color: textColor,
                            ),
                          ),
                          if (artisan.isVerified) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.verified_rounded,
                              color: primary,
                              size: 14,
                            ),
                          ],
                        ],
                      ),
                      Text(
                        artisan.servicesSummary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmallRegular(
                          color: textColor.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: Color(0xFFFFB800),
                      size: 14,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      artisan.rating.toStringAsFixed(1),
                      style: AppTextStyles.bodySmallBold(color: textColor),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Booking details
          Container(
            padding: EdgeInsets.all(AppSpacing.custom14),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                if (selectedServiceName != null &&
                    selectedServiceName!.isNotEmpty) ...[
                  _SummaryRow(
                    Icons.handyman_rounded,
                    'Service',
                    selectedServiceName!,
                    textColor,
                    primary,
                  ),
                  _Divider(textColor),
                ],
                _SummaryRow(
                  Icons.calendar_today_rounded,
                  'Date',
                  dateStr,
                  textColor,
                  primary,
                ),
                _Divider(textColor),
                _SummaryRow(
                  Icons.access_time_rounded,
                  'Time',
                  selectedSlot,
                  textColor,
                  primary,
                ),
                _Divider(textColor),
                _SummaryRow(
                  Icons.location_on_rounded,
                  'Location',
                  selectedAddress ?? '–',
                  textColor,
                  primary,
                ),
                if (notes.trim().isNotEmpty) ...[
                  _Divider(textColor),
                  _SummaryRow(
                    Icons.notes_rounded,
                    'Notes',
                    notes.trim(),
                    textColor,
                    primary,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Quote-flow info banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: primary.withValues(alpha: 0.2)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, color: primary, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No payment yet',
                        style: AppTextStyles.bodySmallBold(color: primary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Your request will be sent to ${artisan.name.split(' ').first}. '
                        'They will review your details and send you a price quote. '
                        'You only pay after you accept their quote.',
                        style: AppTextStyles.bodySmallRegular(
                          color: textColor.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          AppGaps.h16,
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color textColor, primary;

  const _SummaryRow(
    this.icon,
    this.label,
    this.value,
    this.textColor,
    this.primary,
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: primary, size: 16),
          const SizedBox(width: 10),
          Text(
            label,
            style: AppTextStyles.bodySmallMedium(
              color: textColor.withValues(alpha: 0.5),
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              style: AppTextStyles.bodySmallSemibold(color: textColor),
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  final Color textColor;

  const _Divider(this.textColor);

  @override
  Widget build(BuildContext context) =>
      Divider(height: 1, color: textColor.withValues(alpha: 0.08));
}
