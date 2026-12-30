import 'dart:io';

import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/di/injection_container.dart';
import 'package:fix_connect_mobile/core/errors/result.dart';
import 'package:fix_connect_mobile/core/utils/build_context_ext.dart';
import 'package:fix_connect_mobile/core/widgets/button_primary.dart';
import 'package:fix_connect_mobile/core/widgets/photo_options_sheet.dart';
import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:fix_connect_mobile/features/home/domain/repositories/artisans_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

class ArtisanVerificationPage extends StatefulWidget {
  const ArtisanVerificationPage({super.key});

  @override
  State<ArtisanVerificationPage> createState() =>
      _ArtisanVerificationPageState();
}

class _ArtisanVerificationPageState extends State<ArtisanVerificationPage> {
  static const _idTypes = [
    'NIN Slip / Card',
    "Voter's Card",
    "Driver's License",
    'International Passport',
  ];

  final _picker = ImagePicker();
  String _selectedIdType = _idTypes.first;
  File? _idPhoto;
  File? _selfiePhoto;
  bool _isSubmitted = false;
  bool _isVerified = false;
  String? _rejectionReason;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadSavedStatus();
  }

  Future<void> _loadSavedStatus() async {
    // Sync live KYC status from GET /artisans/me
    final result = await sl<ArtisansRepository>().getMyProfile();
    if (!mounted) return;
    if (result is Ok<ArtisanModel>) {
      final kycStatus = result.value.kycStatus?.toUpperCase();
      final idType = result.value.kycIdType;
      setState(() {
        if (kycStatus == 'VERIFIED' || result.value.isVerified) {
          _isVerified = true;
          _isSubmitted = false;
        } else if (kycStatus == 'PENDING') {
          _isSubmitted = true;
        } else if (kycStatus == 'REJECTED') {
          _isSubmitted = false;
          _rejectionReason = result.value.kycRejectionReason;
        } else {
          _isSubmitted = false;
          _isVerified = false;
        }
        if (idType != null && _idTypes.contains(idType)) {
          _selectedIdType = idType;
        }
      });
    }
  }

  Future<void> _pickPhoto({required bool isSelfie}) async {
    final result = await showPhotoOptionsSheet(
      context,
      isDark: context.isDark,
      primary: context.primary,
      title: isSelfie ? 'Take a Selfie' : 'Upload ID Photo',
      showRemove: false,
    );
    if (result == null) return;

    final source = result == PhotoOptionResult.camera
        ? ImageSource.camera
        : ImageSource.gallery;
    final picked = await _picker.pickImage(source: source, imageQuality: 80);
    if (picked == null || !mounted) return;

    setState(() {
      if (isSelfie) {
        _selfiePhoto = File(picked.path);
      } else {
        _idPhoto = File(picked.path);
      }
    });
  }

  Future<void> _submit() async {
    if (_idPhoto == null || _selfiePhoto == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add both your ID photo and a selfie.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final res = await sl<ArtisansRepository>().submitKyc(
      idType: _selectedIdType,
      idPhotoPath: _idPhoto!.path,
      selfiePhotoPath: _selfiePhoto!.path,
    );

    if (!mounted) return;
    if (res is Err<Map<String, dynamic>>) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.failure.message),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = false;
      _isSubmitted = true;
      _rejectionReason = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'ID submitted! We will review it within 24 hours.',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: AppColors.cyprus,
      ),
    );
  }

  void _skip() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final bgColor = context.bgColor;
    final textColor = context.textColor;
    final surfaceColor = context.surfaceColor;
    final primary = context.primary;
    final accent = isDark ? AppColors.sand : primary;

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
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'Verify Your ID',
            style: AppTextStyles.header4Bold(color: textColor),
          ),
          centerTitle: true,
          actions: [
            if (!_isVerified)
              TextButton(
                onPressed: _isSubmitting ? null : _skip,
                child: Text(
                  'Skip',
                  style: AppTextStyles.bodyMediumSemibold(color: accent),
                ),
              ),
          ],
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.custom16,
            AppSpacing.custom16,
            AppSpacing.custom16,
            MediaQuery.of(context).padding.bottom + 24,
          ),
          children: [
            // ── Status Banner ──────────────────────────────────────────────
            Container(
              padding: EdgeInsets.all(AppSpacing.custom16),
              decoration: BoxDecoration(
                color: (_isVerified || _isSubmitted)
                    ? AppColors.success.withValues(alpha: 0.12)
                    : _rejectionReason != null
                    ? AppColors.error.withValues(alpha: 0.12)
                    : AppColors.cyprus,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: (_isVerified || _isSubmitted)
                          ? AppColors.success.withValues(alpha: 0.2)
                          : _rejectionReason != null
                          ? AppColors.error.withValues(alpha: 0.2)
                          : AppColors.sand.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      (_isVerified || _isSubmitted)
                          ? Icons.verified_user_rounded
                          : _rejectionReason != null
                          ? Icons.error_outline_rounded
                          : Icons.badge_outlined,
                      color: (_isVerified || _isSubmitted)
                          ? AppColors.success
                          : _rejectionReason != null
                          ? AppColors.error
                          : AppColors.sand,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isVerified
                              ? 'ID Verified ✓'
                              : _isSubmitted
                              ? 'Under Review'
                              : _rejectionReason != null
                              ? 'Verification Needs Attention'
                              : 'Get the Verified Badge',
                          style: AppTextStyles.bodyLargeBold(
                            color: (_isVerified ||
                                    _isSubmitted ||
                                    _rejectionReason != null)
                                ? textColor
                                : Colors.white,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _isVerified
                              ? 'Your $_selectedIdType has been verified.'
                              : _isSubmitted
                              ? 'You submitted your $_selectedIdType. We will notify you once approved.'
                              : _rejectionReason != null
                              ? _rejectionReason!
                              : 'Upload a clear photo of your ID so customers trust and book you faster.',
                          style: AppTextStyles.bodySmallRegular(
                            color: (_isVerified ||
                                    _isSubmitted ||
                                    _rejectionReason != null)
                                ? textColor.withValues(alpha: 0.7)
                                : AppColors.sand.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            AppGaps.h24,

            // ── Step 1: ID Type ────────────────────────────────────────────
            Text(
              '1. Choose your ID card',
              style: AppTextStyles.bodyLargeBold(color: textColor),
            ),
            AppGaps.h10,
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _idTypes.map((type) {
                final selected = _selectedIdType == type;
                return GestureDetector(
                  onTap: () => setState(() => _selectedIdType = type),
                  child: Container(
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
                            : textColor.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Text(
                      type,
                      style: AppTextStyles.bodySmallSemibold(
                        color: selected ? Colors.white : textColor,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            AppGaps.h24,

            // ── Step 2: ID Photo ───────────────────────────────────────────
            Text(
              '2. Photo of your ID',
              style: AppTextStyles.bodyLargeBold(color: textColor),
            ),
            AppGaps.h4,
            Text(
              'Make sure your name and face are clear.',
              style: AppTextStyles.bodySmallRegular(
                color: textColor.withValues(alpha: 0.6),
              ),
            ),
            AppGaps.h10,
            _PhotoUploadCard(
              file: _idPhoto,
              icon: Icons.credit_card_rounded,
              label: 'Tap to take or upload ID photo',
              surfaceColor: surfaceColor,
              textColor: textColor,
              accent: accent,
              onTap: () => _pickPhoto(isSelfie: false),
            ),
            AppGaps.h24,

            // ── Step 3: Selfie ─────────────────────────────────────────────
            Text(
              '3. Take a quick selfie',
              style: AppTextStyles.bodyLargeBold(color: textColor),
            ),
            AppGaps.h4,
            Text(
              'Look straight at the camera in good light.',
              style: AppTextStyles.bodySmallRegular(
                color: textColor.withValues(alpha: 0.6),
              ),
            ),
            AppGaps.h10,
            _PhotoUploadCard(
              file: _selfiePhoto,
              icon: Icons.face_retouching_natural_rounded,
              label: 'Tap to take a selfie',
              surfaceColor: surfaceColor,
              textColor: textColor,
              accent: accent,
              onTap: () => _pickPhoto(isSelfie: true),
            ),
            AppGaps.h32,

            ButtonPrimary(
              text: _isSubmitted ? 'Resubmit ID' : 'Submit for Verification',
              bgColor: primary,
              isLoading: _isSubmitting,
              enabled: !_isSubmitting,
              onTap: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoUploadCard extends StatelessWidget {
  final File? file;
  final IconData icon;
  final String label;
  final Color surfaceColor;
  final Color textColor;
  final Color accent;
  final VoidCallback onTap;

  const _PhotoUploadCard({
    required this.file,
    required this.icon,
    required this.label,
    required this.surfaceColor,
    required this.textColor,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 150,
        width: double.infinity,
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: accent.withValues(alpha: 0.25),
            width: 1.2,
          ),
        ),
        child: file != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Image.file(file!, fit: BoxFit.cover),
                  ),
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.cyprus,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Change',
                        style: AppTextStyles.bodySmallBold(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: accent, size: 26),
                  ),
                  AppGaps.h10,
                  Text(
                    label,
                    style: AppTextStyles.bodyMediumSemibold(color: textColor),
                  ),
                ],
              ),
      ),
    );
  }
}
