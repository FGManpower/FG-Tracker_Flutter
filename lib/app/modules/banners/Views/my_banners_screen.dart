import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/Data/Repositories/banner_Repo.dart';
import 'package:fgtracker/app/Model/paid_banner_models.dart';
import 'package:fgtracker/app/config/themes_data.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/banners/Views/banner_plans_screen.dart';
import 'package:fgtracker/app/modules/banners/Widgets/banner_status_dialog.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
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
        BannerStatusDialog.showError(
          context,
          title: context.l10n.banner_unableToLoadBanners,
          message: e,
        );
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
        return context.l10n.banner_filterAll;
      case 'pending_payment':
        return context.l10n.banner_statusPaymentDue;
      case 'pending_review':
        return context.l10n.banner_statusInReview;
      case 'active':
        return context.l10n.banner_statusLive;
      case 'rejected':
        return context.l10n.banner_statusRejected;
      case 'expired':
        return context.l10n.banner_statusExpired;
      case 'refunded':
        return context.l10n.banner_statusRefunded;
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
        title: Text(
          ctx.l10n.banner_claimRefundTitle,
          style: const TextStyle(
            fontSize: 17,
            fontFamily: FontFamily.interBold,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
          ),
        ),
        content: Text(
          ctx.l10n.banner_claimRefundMessage,
          style: const TextStyle(
            fontSize: 13.5,
            fontFamily: FontFamily.interRegular,
            color: _textMuted,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              ctx.l10n.common_cancel,
              style: const TextStyle(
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
            child: Text(
              ctx.l10n.banner_confirmRefund,
              style: const TextStyle(fontFamily: FontFamily.interSemiBold),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await BannerRepo.requestRefund(ad.id);
      if (mounted) {
        await BannerStatusDialog.showSuccess(
          context,
          title: context.l10n.banner_refundInitiatedTitle,
          message: context.l10n.banner_refundInitiatedMessage,
        );
      }
      _loadAds();
    } catch (e) {
      if (mounted) {
        await BannerStatusDialog.showError(
          context,
          title: context.l10n.banner_refundFailedTitle,
          message: e,
        );
      }
    }
  }

  Future<void> _confirmDeleteDraft(UserBannerAdModel ad) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          ctx.l10n.banner_cancelDraftTitle,
          style: const TextStyle(
            fontSize: 17,
            fontFamily: FontFamily.interBold,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
          ),
        ),
        content: Text(
          ctx.l10n.banner_cancelDraftMessage(ad.title, ad.slotNumber),
          style: const TextStyle(
            fontSize: 13.5,
            fontFamily: FontFamily.interRegular,
            color: _textMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.l10n.banner_keep),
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
            child: Text(ctx.l10n.banner_cancelDraft),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await BannerRepo.deleteDraft(ad.id);
      if (mounted) {
        await BannerStatusDialog.showSuccess(
          context,
          title: context.l10n.banner_draftCancelledTitle,
          message: context.l10n.banner_draftCancelledMessage,
        );
      }
      _loadAds();
    } catch (e) {
      if (mounted) {
        await BannerStatusDialog.showError(
          context,
          title: context.l10n.banner_cancelDraftFailedTitle,
          message: e,
        );
      }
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
                  Text(
                    ctx.l10n.banner_editResubmitFree,
                    style: const TextStyle(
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
                      label: ctx.l10n.banner_titleLabel,
                      icon: Icons.title_rounded,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: urlCtrl,
                    decoration: _sheetInputDecoration(
                      label: ctx.l10n.banner_targetUrlOptional,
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
                            ? ctx.l10n.banner_newImageSelected
                            : ctx.l10n.banner_chooseNewImageOptional,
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
                          if (mounted) {
                            await BannerStatusDialog.showSuccess(
                              context,
                              title: context.l10n.banner_resubmittedTitle,
                              message: context.l10n.banner_resubmittedMessage,
                            );
                          }
                          _loadAds();
                        } catch (e) {
                          if (ctx.mounted) {
                            await BannerStatusDialog.showError(
                              ctx,
                              title: ctx.l10n.banner_resubmitFailedTitle,
                              message: e,
                            );
                          }
                        }
                      },
                      child: Text(
                        ctx.l10n.banner_submitForApproval,
                        style: const TextStyle(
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
          child: SizedBox(
            width: double.infinity,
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
                                physics: const AlwaysScrollableScrollPhysics(
                                  parent: BouncingScrollPhysics(),
                                ),
                                padding: EdgeInsets.fromLTRB(
                                  16.w.clamp(12.0, 22.0),
                                  12.h.clamp(10.0, 16.0),
                                  16.w.clamp(12.0, 22.0),
                                  20.h.clamp(16.0, 26.0),
                                ),
                                itemCount: visibleAds.length,
                                separatorBuilder: (_, __) =>
                                    SizedBox(height: 12.h.clamp(10.0, 16.0)),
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
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: ToggleThemeData.darkPurple,
      flexibleSpace: Container(
        decoration: const BoxDecoration(
          gradient: ToggleThemeData.joinGroupGradient,
        ),
      ),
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
            context.l10n.banner_myBannerAds,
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
            context.l10n.banner_statusViewsClicks,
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
      padding: EdgeInsets.only(top: 10.h.clamp(8.0, 14.0)),
      child: SizedBox(
        height: 44.h.clamp(40.0, 48.0),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 16.w.clamp(12.0, 22.0)),
          itemCount: visibleFilters.length,
          separatorBuilder: (_, __) => SizedBox(width: 8.w.clamp(6.0, 10.0)),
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
                  constraints:
                      BoxConstraints(minHeight: 40.h.clamp(38.0, 46.0)),
                  alignment: Alignment.center,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    height: 34.h.clamp(32.0, 38.0),
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w.clamp(12.0, 18.0),
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? _primaryColor : Colors.white,
                      borderRadius: BorderRadius.circular(18.r),
                      border: selected
                          ? null
                          : Border.all(color: _borderColor, width: 1),
                    ),
                    child: Text(
                      text,
                      style: TextStyle(
                        fontSize: 12.5.sp.clamp(11.5, 13.5),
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
      width: double.infinity,
      padding: EdgeInsets.all(14.w.clamp(12.0, 16.0)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: _borderColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildThumbnail(ad.resolvedImageUrl),
              SizedBox(width: 12.w.clamp(10.0, 14.0)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ad.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5.sp.clamp(13.5, 16.0),
                        fontFamily: FontFamily.interSemiBold,
                        fontWeight: FontWeight.w600,
                        color: _textPrimary,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: statusStyle.bg,
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: Text(
                        statusStyle.label,
                        style: TextStyle(
                          fontSize: 11.sp.clamp(10.5, 12.0),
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
            SizedBox(height: 10.h),
            Text(
              metaLine,
              style: TextStyle(
                fontSize: 12.sp.clamp(11.0, 13.0),
                fontFamily: FontFamily.interRegular,
                color: _textMuted,
                height: 1.4,
              ),
            ),
          ],
          if (ad.status == 'active') ...[
            SizedBox(height: 12.h),
            Row(
              children: [
                _statTile(
                  value: '${ad.impressionsCount}',
                  label: context.l10n.banner_statViews,
                ),
                SizedBox(width: 8.w),
                _statTile(
                  value: '${ad.clicksCount}',
                  label: context.l10n.banner_statClicks,
                ),
                SizedBox(width: 8.w),
                _statTile(
                  value: '${ad.ctaClicksCount}',
                  label: context.l10n.banner_statTaps,
                ),
              ],
            ),
            SizedBox(height: 12.h),
            ClipRRect(
              borderRadius: BorderRadius.circular(3.r),
              child: LinearProgressIndicator(
                value: _computeProgress(ad),
                minHeight: 6.h.clamp(5.0, 7.0),
                backgroundColor: _progressTrack,
                valueColor: const AlwaysStoppedAnimation<Color>(_primaryColor),
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              endFmt.isNotEmpty
                  ? context.l10n.banner_slideEnds(ad.slotNumber, endFmt)
                  : context.l10n.banner_slideOnly(ad.slotNumber),
              style: TextStyle(
                fontSize: 12.sp.clamp(11.0, 13.0),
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
                child: Text(
                  context.l10n.banner_editAndResubmit,
                  style: const TextStyle(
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
                child: Text(
                  context.l10n.banner_claimRefund,
                  style: const TextStyle(
                    fontSize: 13,
                    fontFamily: FontFamily.interSemiBold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
          if (ad.status == 'pending_payment') ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.darkRed,
                  side: BorderSide(color: AppColors.darkRed.withValues(alpha: 0.5)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => _confirmDeleteDraft(ad),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: Text(
                  context.l10n.banner_cancelUnpaidDraft,
                  style: const TextStyle(
                    fontSize: 13.5,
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
                child: Text(
                  context.l10n.banner_renewAd,
                  style: const TextStyle(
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
      borderRadius: BorderRadius.circular(10.r),
      child: SizedBox(
        width: 90.w.clamp(78.0, 108.0),
        height: 46.h.clamp(40.0, 54.0),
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
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: _bgColor,
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15.sp.clamp(13.5, 17.0),
                fontFamily: FontFamily.interBold,
                fontWeight: FontWeight.w700,
                color: _textPrimary,
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.sp.clamp(10.5, 12.0),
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
            Text(
              context.l10n.banner_noAdsYet,
              textAlign: TextAlign.center,
              style: const TextStyle(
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
    final parts = <String>[context.l10n.banner_slideOnly(ad.slotNumber)];
    if (days != null) parts.add(context.l10n.banner_daysCount(days));
    if (ad.status == 'pending_review') {
      if (startFmt.isNotEmpty) {
        parts.add(context.l10n.banner_startsOn(startFmt));
      }
      return context.l10n.banner_metaPaidInReview(parts.join(', '));
    }
    if (startFmt.isNotEmpty && endFmt.isNotEmpty) {
      parts.add(context.l10n.banner_dateRange(startFmt, endFmt));
    } else if (startFmt.isNotEmpty) {
      parts.add(context.l10n.banner_startsOn(startFmt));
    }
    return parts.join(', ');
  }

  _StatusBadgeStyle _statusBadgeStyle(String status) {
    switch (status) {
      case 'pending_payment':
        return _StatusBadgeStyle(
          label: context.l10n.banner_statusPaymentDue,
          bg: const Color(0xFFFFF1D6),
          fg: const Color(0xFF7A4A00),
        );
      case 'pending_review':
        return _StatusBadgeStyle(
          label: context.l10n.banner_statusInReview,
          bg: const Color(0xFFE8E4FF),
          fg: const Color(0xFF3A1AB0),
        );
      case 'active':
        return _StatusBadgeStyle(
          label: context.l10n.banner_statusLive,
          bg: const Color(0xFFE2F4EA),
          fg: const Color(0xFF0B6B37),
        );
      case 'rejected':
        return _StatusBadgeStyle(
          label: context.l10n.banner_statusRejected,
          bg: const Color(0xFFFDECEC),
          fg: const Color(0xFFA61B1B),
        );
      case 'expired':
        return _StatusBadgeStyle(
          label: context.l10n.banner_statusExpired,
          bg: _bgColor,
          fg: _textMuted,
        );
      case 'refunded':
        return _StatusBadgeStyle(
          label: context.l10n.banner_statusRefunded,
          bg: const Color(0xFFE8E4FF),
          fg: const Color(0xFF3A1AB0),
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
