import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/Data/Repositories/banner_Repo.dart';
import 'package:fgtracker/app/Model/paid_banner_models.dart';
import 'package:fgtracker/app/config/themes_data.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/banners/Views/banner_plans_screen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:skeletonizer/skeletonizer.dart';

class MyBannersScreen extends StatefulWidget {
  const MyBannersScreen({super.key});

  @override
  State<MyBannersScreen> createState() => _MyBannersScreenState();
}

class _MyBannersScreenState extends State<MyBannersScreen> {
  final List<String> _filters = const [
    'all',
    'active',
    'pending',
    'rejected',
    'expired',
    'refunded',
  ];

  String _selectedFilter = 'all';
  bool _loading = true;
  List<UserBannerAdModel> _ads = [];

  @override
  void initState() {
    super.initState();
    _loadAds();
  }

  Future<void> _loadAds() async {
    setState(() => _loading = true);
    try {
      final list = await BannerRepo.getMyBanners(status: _selectedFilter);
      if (mounted) {
        setState(() {
          _ads = list;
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

  Future<void> _confirmRefund(UserBannerAdModel ad) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.primaryBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18.r),
        ),
        title: Text(
          'Claim Refund?',
          style: TextStyle(
            fontSize: 17.sp,
            fontFamily: FontFamily.interBold,
            fontWeight: FontWeight.w700,
            color: AppColors.authTextNavy,
          ),
        ),
        content: Text(
          'This will issue a Razorpay refund for your rejected banner and release the booked slot.',
          style: TextStyle(
            fontSize: 13.5.sp,
            fontFamily: FontFamily.interRegular,
            color: AppColors.primarySecondaryElementText,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: TextStyle(
                fontFamily: FontFamily.interSemiBold,
                color: AppColors.primarySecondaryElementText,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.darkRed,
              foregroundColor: AppColors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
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
      backgroundColor: AppColors.primaryBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16.w,
                right: 16.w,
                top: 12.h,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20.h,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: AppColors.textbordercolor,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                  ),
                  SizedBox(height: 14.h),
                  Text(
                    'Edit & Resubmit (Free)',
                    style: TextStyle(
                      fontSize: 17.sp,
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                      color: AppColors.authTextNavy,
                    ),
                  ),
                  SizedBox(height: 14.h),
                  TextField(
                    controller: titleCtrl,
                    decoration: _sheetInputDecoration(
                      label: 'Title',
                      icon: Icons.title_rounded,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  TextField(
                    controller: urlCtrl,
                    decoration: _sheetInputDecoration(
                      label: 'Target URL (Optional)',
                      icon: Icons.link_rounded,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  SizedBox(
                    width: double.infinity,
                    height: 44.h,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryDarkblue,
                        side: const BorderSide(color: AppColors.textbordercolor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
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
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontFamily: FontFamily.interSemiBold,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  SizedBox(
                    width: double.infinity,
                    height: 46.h,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryDarkblue,
                        foregroundColor: AppColors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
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
                      child: Text(
                        'Submit for Approval',
                        style: TextStyle(
                          fontSize: 14.sp,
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

  Color _statusColor(String status) {
    switch (status) {
      case 'active':
        return AppColors.primaryElementStatus;
      case 'pending_review':
      case 'pending_payment':
        return AppColors.primaryElementBg;
      case 'rejected':
        return AppColors.darkRed;
      case 'refunded':
        return AppColors.darkBlue;
      default:
        return AppColors.primaryGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isWideScreen = MediaQuery.of(context).size.width > 550;
    return Scaffold(
      backgroundColor: AppColors.primarySecondaryBackground,
      appBar: _buildAppBar(isWideScreen),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryDarkblue,
        foregroundColor: AppColors.white,
        elevation: 2,
        onPressed: () => Get.to(() => const BannerPlansScreen()),
        icon: const Icon(Icons.add_rounded),
        label: Text(
          'Book Ad',
          style: TextStyle(
            fontSize: 13.5.sp,
            fontFamily: FontFamily.interSemiBold,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.only(top: 4.h, bottom: 10.h),
                  child: SizedBox(
                    height: 36.h,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      itemCount: _filters.length,
                      separatorBuilder: (_, __) => SizedBox(width: 8.w),
                      itemBuilder: (context, index) {
                        final f = _filters[index];
                        final selected = _selectedFilter == f;
                        return ChoiceChip(
                          label: Text(
                            f.toUpperCase(),
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              fontFamily: FontFamily.interSemiBold,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? AppColors.white
                                  : AppColors.authTextNavy,
                            ),
                          ),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: AppColors.primaryDarkblue,
                          backgroundColor: AppColors.primaryBackground,
                          side: BorderSide(
                            color: selected
                                ? AppColors.primaryDarkblue
                                : AppColors.textbordercolor,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          onSelected: (_) {
                            setState(() => _selectedFilter = f);
                            _loadAds();
                          },
                        );
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: _loading
                      ? _buildSkeleton()
                      : _ads.isEmpty
                          ? _buildEmptyState()
                          : RefreshIndicator(
                              color: AppColors.primaryDarkblue,
                              onRefresh: _loadAds,
                              child: ListView.separated(
                                physics: const AlwaysScrollableScrollPhysics(
                                  parent: BouncingScrollPhysics(),
                                ),
                                padding: EdgeInsets.fromLTRB(
                                    16.w, 4.h, 16.w, 88.h),
                                itemCount: _ads.length,
                                separatorBuilder: (_, __) =>
                                    SizedBox(height: 14.h),
                                itemBuilder: (context, index) =>
                                    _buildAdCard(_ads[index]),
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

  PreferredSizeWidget _buildAppBar(bool isWideScreen) {
    return AppBar(
      backgroundColor: ToggleThemeData.darkPurple,
      elevation: 4,
      centerTitle: false,
      scrolledUnderElevation: 4,
      surfaceTintColor: AppBarStyle.surfaceTintColor,
      toolbarHeight: 64.h.clamp(58.0, 72.0),
      automaticallyImplyLeading: false,
      leadingWidth: AppBarStyle.leadingWidth,
      leading: AppBarStyle.leading(onTap: () => Get.back()),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'My Banner Ads',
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
            'Track status, views, clicks & renewals',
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

  Widget _buildAdCard(UserBannerAdModel ad) {
    final statusColor = _statusColor(ad.status);
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.primaryBackground,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: AppColors.textbordercolor),
        boxShadow: [
          BoxShadow(
            color: AppColors.authTextNavy.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (ad.resolvedImageUrl.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12.r),
              child: AspectRatio(
                aspectRatio: 2 / 1,
                child: CachedNetworkImage(
                  imageUrl: ad.resolvedImageUrl,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    color: AppColors.authIconBgCircle,
                    child: const Center(
                      child: Icon(
                        Icons.image_outlined,
                        color: AppColors.primaryDarkblue,
                      ),
                    ),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: AppColors.primarySecondaryBackground,
                    child: const Center(
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: AppColors.primaryThreeElementText,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 12.h),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  ad.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w700,
                    color: AppColors.authTextNavy,
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  ad.status.replaceAll('_', ' ').toUpperCase(),
                  style: TextStyle(
                    fontSize: 10.5.sp,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            children: [
              _metaChip(
                icon: Icons.view_carousel_rounded,
                label: 'Slide ${ad.slotNumber} • ${ad.planName ?? 'Plan'}',
              ),
              _metaChip(
                icon: Icons.visibility_outlined,
                label: 'Views: ${ad.impressionsCount}',
              ),
              _metaChip(
                icon: Icons.touch_app_outlined,
                label: 'Clicks: ${ad.clicksCount}',
              ),
            ],
          ),
          if (ad.startsAt != null && ad.expiresAt != null) ...[
            SizedBox(height: 8.h),
            Row(
              children: [
                Icon(
                  Icons.date_range_rounded,
                  size: 14.sp,
                  color: AppColors.primarySecondaryElementText,
                ),
                SizedBox(width: 5.w),
                Text(
                  '${ad.startsAt!.split('T').first} → ${ad.expiresAt!.split('T').first}',
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    fontFamily: FontFamily.interMedium,
                    color: AppColors.primarySecondaryElementText,
                  ),
                ),
              ],
            ),
          ],
          if (ad.status == 'rejected' && ad.rejectionReason != null) ...[
            SizedBox(height: 10.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                color: AppColors.darkRed.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                  color: AppColors.darkRed.withValues(alpha: 0.25),
                ),
              ),
              child: Text(
                'Reason: ${ad.rejectionReason}',
                style: TextStyle(
                  fontSize: 12.sp,
                  fontFamily: FontFamily.interMedium,
                  color: AppColors.darkRed,
                ),
              ),
            ),
            SizedBox(height: 10.h),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 42.h,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryDarkblue,
                        side: const BorderSide(
                          color: AppColors.primaryDarkblue,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                      ),
                      onPressed: () => _openResubmitSheet(ad),
                      child: Text(
                        'Edit & Resubmit (Free)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontFamily: FontFamily.interSemiBold,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: SizedBox(
                    height: 42.h,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.darkRed,
                        foregroundColor: AppColors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                      ),
                      onPressed: () => _confirmRefund(ad),
                      child: Text(
                        'Claim Refund',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontFamily: FontFamily.interSemiBold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (ad.status == 'expired' || ad.status == 'refunded') ...[
            SizedBox(height: 12.h),
            SizedBox(
              width: double.infinity,
              height: 44.h,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryDarkblue,
                  foregroundColor: AppColors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                onPressed: () => Get.to(
                  () => BannerPlansScreen(renewBanner: ad),
                ),
                child: Text(
                  'Renew Ad',
                  style: TextStyle(
                    fontSize: 13.5.sp,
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

  Widget _metaChip({required IconData icon, required String label}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: AppColors.primarySecondaryBackground,
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.sp, color: AppColors.primaryDarkblue),
          SizedBox(width: 4.w),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5.sp,
              fontFamily: FontFamily.interMedium,
              color: AppColors.authTextNavy,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Container(
          padding: EdgeInsets.all(24.w),
          decoration: BoxDecoration(
            color: AppColors.primaryBackground,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: AppColors.textbordercolor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54.w,
                height: 54.w,
                decoration: const BoxDecoration(
                  color: AppColors.authIconBgCircle,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.campaign_outlined,
                  size: 28.sp,
                  color: AppColors.primaryDarkblue,
                ),
              ),
              SizedBox(height: 14.h),
              Text(
                'No banner ads found.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontFamily: FontFamily.interSemiBold,
                  color: AppColors.authTextNavy,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    return Skeletonizer(
      enabled: true,
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
        itemCount: 3,
        separatorBuilder: (_, __) => SizedBox(height: 14.h),
        itemBuilder: (_, __) => Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: AppColors.primaryBackground,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: AppColors.textbordercolor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 130.h,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: ToggleThemeData.GreyShade,
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              SizedBox(height: 12.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Sponsored Banner Title',
                      style: TextStyle(fontSize: 16.sp)),
                  Text('ACTIVE', style: TextStyle(fontSize: 11.sp)),
                ],
              ),
              SizedBox(height: 8.h),
              Text('Slide 1 • 7 Days • Views: 120 • Clicks: 15',
                  style: TextStyle(fontSize: 12.sp)),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _sheetInputDecoration({
    required String label,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 19.sp, color: AppColors.primaryDarkblue),
      filled: true,
      fillColor: AppColors.primarySecondaryBackground,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: AppColors.textbordercolor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: AppColors.textbordercolor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(
          color: AppColors.primaryDarkblue,
          width: 1.5,
        ),
      ),
    );
  }
}
