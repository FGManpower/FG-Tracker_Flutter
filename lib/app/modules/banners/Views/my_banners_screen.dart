import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/Data/Repositories/banner_Repo.dart';
import 'package:fgtracker/app/Model/paid_banner_models.dart';
import 'package:fgtracker/app/config/themes_data.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/banners/Views/banner_plans_screen.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:skeletonizer/skeletonizer.dart';

class MyBannersScreen extends StatefulWidget {
  const MyBannersScreen({super.key});

  @override
  State<MyBannersScreen> createState() => _MyBannersScreenState();
}

class _MyBannersScreenState extends State<MyBannersScreen> {
  // Design tokens
  static const Color _bgColor = Color(0xFFF6F4FF);
  static const Color _textPrimary = Color(0xFF1C1733);
  static const Color _textMuted = Color(0xFF6E6889);
  static const Color _borderColor = Color(0xFFE3DEFA);
  static const Color _primaryColor = Color(0xFF4A1FE0);
  static const Color _progressTrack = Color(0xFFECE7FF);

  static const List<String> _filters = [
    'all',
    'pending_payment',
    'pending_review',
    'active',
    'rejected',
    'expired',
    'refunded',
  ];

  String _selectedFilter = 'all';
  bool _loading = true;
  List<UserBannerAdModel> _allAds = [];

  @override
  void initState() {
    super.initState();
    _loadAds();
  }

  Future<void> _loadAds() async {
    setState(() => _loading = true);
    try {
      final list = await BannerRepo.getMyBanners(status: 'all');
      if (mounted) {
        setState(() {
          _allAds = list;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        Fluttertoast.showToast(msg: 'Unable to load banners: $e');
      }
    }
  }

  List<UserBannerAdModel> get _filteredAds {
    if (_selectedFilter == 'all') return _allAds;
    return _allAds.where((ad) => ad.status == _selectedFilter).toList();
  }

  int _countForFilter(String filter) {
    if (filter == 'all') return _allAds.length;
    return _allAds.where((ad) => ad.status == filter).length;
  }

  String _filterLabel(String filter) {
    switch (filter) {
      case 'all':
        return 'All';
      case 'pending_payment':
        return 'Payment due';
      case 'pending_review':
        return 'In review';
      case 'active':
        return 'Live';
      case 'rejected':
        return 'Rejected';
      case 'expired':
        return 'Expired';
      case 'refunded':
        return 'Refunded';
      default:
        return filter;
    }
  }

  Future<void> _confirmRefund(UserBannerAdModel ad) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text(
          'Claim Refund?',
          style: TextStyle(
            fontSize: 17,
            fontFamily: FontFamily.interBold,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
          ),
        ),
        content: const Text(
          'This will issue a Razorpay refund for your rejected banner and release the booked slot.',
          style: TextStyle(
            fontSize: 13.5,
            fontFamily: FontFamily.interRegular,
            color: _textMuted,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(
                fontFamily: FontFamily.interSemiBold,
                color: _textMuted,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.darkRed,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Confirm Refund',
              style: TextStyle(fontFamily: FontFamily.interSemiBold),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await BannerRepo.requestRefund(ad.id);
      Fluttertoast.showToast(msg: 'Refund initiated successfully');
      _loadAds();
    } catch (e) {
      Fluttertoast.showToast(msg: 'Refund failed: $e');
    }
  }

  Future<void> _openResubmitSheet(UserBannerAdModel ad) async {
    final titleCtrl = TextEditingController(text: ad.title);
    final urlCtrl = TextEditingController(text: ad.targetUrl ?? '');
    File? newImage;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 12,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: _borderColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Edit & Resubmit (Free)',
                    style: TextStyle(
                      fontSize: 17,
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                      color: _textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: titleCtrl,
                    decoration: _sheetInputDecoration(
                      label: 'Title',
                      icon: Icons.title_rounded,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: urlCtrl,
                    decoration: _sheetInputDecoration(
                      label: 'Target URL (Optional)',
                      icon: Icons.link_rounded,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _primaryColor,
                        side: const BorderSide(color: _borderColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        final picked = await ImagePicker()
                            .pickImage(source: ImageSource.gallery);
                        if (picked != null) {
                          setModalState(() => newImage = File(picked.path));
                        }
                      },
                      icon: const Icon(Icons.image_outlined),
                      label: Text(
                        newImage != null
                            ? 'New Image Selected'
                            : 'Choose New Image (Optional)',
                        style: const TextStyle(
                          fontSize: 13,
                          fontFamily: FontFamily.interSemiBold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        try {
                          await BannerRepo.resubmitRejectedBanner(
                            bannerId: ad.id,
                            title: titleCtrl.text,
                            targetUrl: urlCtrl.text,
                            imageFile: newImage,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          Fluttertoast.showToast(
                            msg: 'Resubmitted for Admin approval',
                          );
                          _loadAds();
                        } catch (e) {
                          Fluttertoast.showToast(msg: 'Resubmit failed: $e');
                        }
                      },
                      child: const Text(
                        'Submit for Approval',
                        style: TextStyle(
                          fontSize: 14,
                          fontFamily: FontFamily.interSemiBold,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _handleBack() {
    if (Navigator.of(context).canPop()) {
      Get.back();
    } else {
      Get.offAllNamed(Routes.Home_Screen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibleAds = _filteredAds;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: _bgColor,
        appBar: _buildAppBar(),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Column(
                      children: [
                        _buildFilterChips(),
                        Expanded(
                          child: _loading
                              ? _buildSkeleton()
                              : visibleAds.isEmpty
                                  ? _buildEmptyState()
                                  : RefreshIndicator(
                                      color: _primaryColor,
                                      onRefresh: _loadAds,
                                      child: ListView.separated(
                                        physics:
                                            const AlwaysScrollableScrollPhysics(
                                          parent: BouncingScrollPhysics(),
                                        ),
                                        padding: const EdgeInsets.fromLTRB(
                                          20,
                                          14,
                                          20,
                                          20,
                                        ),
                                        itemCount: visibleAds.length,
                                        separatorBuilder: (_, __) =>
                                            const SizedBox(height: 14),
                                        itemBuilder: (context, index) =>
                                            _buildAdCard(visibleAds[index]),
                                      ),
                                    ),
                        ),
                      ],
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

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: ToggleThemeData.darkPurple,
      elevation: 4,
      centerTitle: false,
      scrolledUnderElevation: 4,
      surfaceTintColor: AppBarStyle.surfaceTintColor,
      toolbarHeight: 64.h.clamp(58.0, 72.0),
      automaticallyImplyLeading: false,
      leadingWidth: AppBarStyle.leadingWidth,
      leading: AppBarStyle.leading(onTap: _handleBack),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'My banner ads',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18.sp,
              fontFamily: FontFamily.interBold,
              fontWeight: FontWeight.w700,
              color: AppColors.white,
            ),
          ),
          SizedBox(height: 1.h),
          Text(
            'Status, views and clicks',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.sp,
              fontFamily: FontFamily.interRegular,
              color: AppColors.white.withValues(alpha: 0.80),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    // Keep expired/refunded chips visible only when selected or non-zero
    final visibleFilters = _filters.where((f) {
      if (f == 'expired' || f == 'refunded') {
        return _selectedFilter == f || _countForFilter(f) > 0;
      }
      return true;
    }).toList();

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SizedBox(
        height: 44,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: visibleFilters.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final f = visibleFilters[index];
            final selected = _selectedFilter == f;
            final count = _countForFilter(f);
            final text = '${_filterLabel(f)} $count';

            return Center(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _selectedFilter = f),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  alignment: Alignment.center,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? _primaryColor : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: selected
                          ? null
                          : Border.all(color: _borderColor, width: 1),
                    ),
                    child: Text(
                      text,
                      style: TextStyle(
                        fontSize: 13,
                        fontFamily: FontFamily.interSemiBold,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : _textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildAdCard(UserBannerAdModel ad) {
    final statusStyle = _statusBadgeStyle(ad.status);
    final startFmt = _formatShortDate(ad.startsAt);
    final endFmt = _formatShortDate(ad.expiresAt);
    final days = _computeTotalDays(ad);

    final String metaLine = _buildMetaLine(
      ad: ad,
      days: days,
      startFmt: startFmt,
      endFmt: endFmt,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildThumbnail(ad.resolvedImageUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ad.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontFamily: FontFamily.interSemiBold,
                        fontWeight: FontWeight.w600,
                        color: _textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusStyle.bg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        statusStyle.label,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontFamily: FontFamily.interSemiBold,
                          fontWeight: FontWeight.w600,
                          color: statusStyle.fg,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (ad.status != 'active' && metaLine.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              metaLine,
              style: const TextStyle(
                fontSize: 12.5,
                fontFamily: FontFamily.interRegular,
                color: _textMuted,
                height: 1.4,
              ),
            ),
          ],
          if (ad.status == 'active') ...[
            const SizedBox(height: 12),
            Row(
              children: [
                _statTile(value: '${ad.impressionsCount}', label: 'Views'),
                const SizedBox(width: 8),
                _statTile(value: '${ad.clicksCount}', label: 'Clicks'),
                const SizedBox(width: 8),
                _statTile(value: '${ad.ctaClicksCount}', label: 'Taps'),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: _computeProgress(ad),
                minHeight: 6,
                backgroundColor: _progressTrack,
                valueColor: const AlwaysStoppedAnimation<Color>(_primaryColor),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              endFmt.isNotEmpty
                  ? 'Slide ${ad.slotNumber}, ends $endFmt'
                  : 'Slide ${ad.slotNumber}',
              style: const TextStyle(
                fontSize: 12.5,
                fontFamily: FontFamily.interRegular,
                color: _textMuted,
              ),
            ),
          ],
          if (ad.status == 'rejected') ...[
            if (ad.rejectionReason != null &&
                ad.rejectionReason!.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDF4F4),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  ad.rejectionReason!.trim(),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontFamily: FontFamily.interRegular,
                    color: Color(0xFFA61B1B),
                    height: 1.4,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: _primaryColor,
                  side: const BorderSide(color: _borderColor, width: 1.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => _openResubmitSheet(ad),
                child: const Text(
                  'Edit and resubmit',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontFamily: FontFamily.interSemiBold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.darkRed,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => _confirmRefund(ad),
                child: const Text(
                  'Claim refund',
                  style: TextStyle(
                    fontSize: 13,
                    fontFamily: FontFamily.interSemiBold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
          if (ad.status == 'expired' || ad.status == 'refunded') ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: _primaryColor,
                  side: const BorderSide(color: _borderColor, width: 1.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Get.to(
                  () => BannerPlansScreen(renewBanner: ad),
                ),
                child: const Text(
                  'Renew ad',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontFamily: FontFamily.interSemiBold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildThumbnail(String imageUrl) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 96,
        height: 48,
        child: imageUrl.isEmpty
            ? Container(
                color: _progressTrack,
                child: const Icon(
                  Icons.image_outlined,
                  size: 20,
                  color: _primaryColor,
                ),
              )
            : CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  color: _progressTrack,
                  child: const Icon(
                    Icons.image_outlined,
                    size: 20,
                    color: _primaryColor,
                  ),
                ),
                errorWidget: (_, __, ___) => Container(
                  color: _bgColor,
                  child: const Icon(
                    Icons.broken_image_outlined,
                    size: 20,
                    color: _textMuted,
                  ),
                ),
              ),
      ),
    );
  }

  Widget _statTile({required String value, required String label}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: _bgColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontFamily: FontFamily.interBold,
                fontWeight: FontWeight.w700,
                color: _textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontFamily: FontFamily.interRegular,
                color: _textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: _progressTrack,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.campaign_outlined,
                size: 28,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'No ads here yet',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontFamily: FontFamily.interSemiBold,
                fontWeight: FontWeight.w600,
                color: _textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    return Skeletonizer(
      enabled: true,
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        itemCount: 3,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (_, __) => Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 96,
                height: 48,
                decoration: BoxDecoration(
                  color: _progressTrack,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sponsored Banner Title',
                        style: TextStyle(fontSize: 15)),
                    SizedBox(height: 6),
                    Text('In review', style: TextStyle(fontSize: 11.5)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatShortDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final dt = DateTime.tryParse(raw.trim());
    if (dt == null) return raw.split('T').first;
    return DateFormat('d MMM').format(dt.toLocal());
  }

  int? _computeTotalDays(UserBannerAdModel ad) {
    if (ad.planDurationDays != null && ad.planDurationDays! > 0) {
      return ad.planDurationDays;
    }
    if (ad.startsAt != null && ad.expiresAt != null) {
      final s = DateTime.tryParse(ad.startsAt!);
      final e = DateTime.tryParse(ad.expiresAt!);
      if (s != null && e != null) {
        final diff = e.difference(s).inDays;
        if (diff > 0) return diff;
      }
    }
    return null;
  }

  double _computeProgress(UserBannerAdModel ad) {
    final total = _computeTotalDays(ad);
    if (total == null || total <= 0 || ad.startsAt == null) return 0;
    final start = DateTime.tryParse(ad.startsAt!);
    if (start == null) return 0;
    final elapsed = DateTime.now().difference(start).inDays.clamp(0, total);
    return elapsed / total;
  }

  String _buildMetaLine({
    required UserBannerAdModel ad,
    required int? days,
    required String startFmt,
    required String endFmt,
  }) {
    final parts = <String>['Slide ${ad.slotNumber}'];
    if (days != null) parts.add('$days days');
    if (ad.status == 'pending_review') {
      if (startFmt.isNotEmpty) {
        parts.add('starts $startFmt');
      }
      return '${parts.join(', ')}. Paid. We check banners before they go live.';
    }
    if (startFmt.isNotEmpty && endFmt.isNotEmpty) {
      parts.add('$startFmt to $endFmt');
    } else if (startFmt.isNotEmpty) {
      parts.add('starts $startFmt');
    }
    return parts.join(', ');
  }

  _StatusBadgeStyle _statusBadgeStyle(String status) {
    switch (status) {
      case 'pending_payment':
        return const _StatusBadgeStyle(
          label: 'Payment due',
          bg: Color(0xFFFFF1D6),
          fg: Color(0xFF7A4A00),
        );
      case 'pending_review':
        return const _StatusBadgeStyle(
          label: 'In review',
          bg: Color(0xFFE8E4FF),
          fg: Color(0xFF3A1AB0),
        );
      case 'active':
        return const _StatusBadgeStyle(
          label: 'Live',
          bg: Color(0xFFE2F4EA),
          fg: Color(0xFF0B6B37),
        );
      case 'rejected':
        return const _StatusBadgeStyle(
          label: 'Rejected',
          bg: Color(0xFFFDECEC),
          fg: Color(0xFFA61B1B),
        );
      case 'expired':
        return const _StatusBadgeStyle(
          label: 'Expired',
          bg: _bgColor,
          fg: _textMuted,
        );
      case 'refunded':
        return const _StatusBadgeStyle(
          label: 'Refunded',
          bg: Color(0xFFE8E4FF),
          fg: Color(0xFF3A1AB0),
        );
      default:
        return _StatusBadgeStyle(
          label: status.replaceAll('_', ' '),
          bg: _bgColor,
          fg: _textMuted,
        );
    }
  }

  InputDecoration _sheetInputDecoration({
    required String label,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 19, color: _primaryColor),
      filled: true,
      fillColor: _bgColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _primaryColor, width: 1.5),
      ),
    );
  }
}

class _StatusBadgeStyle {
  final String label;
  final Color bg;
  final Color fg;

  const _StatusBadgeStyle({
    required this.label,
    required this.bg,
    required this.fg,
  });
}
