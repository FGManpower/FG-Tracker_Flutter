import 'dart:async';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fgtracker/app/Core/theme/appTheme.dart';
import 'package:fgtracker/app/Core/values/utility.dart';
import 'package:fgtracker/app/Data/Repositories/banner_Repo.dart';
import 'package:fgtracker/app/Data/Services/local_banner_service.dart';
import 'package:fgtracker/app/modules/banners/Views/my_banners_screen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:fgtracker/app/modules/home/Controller/home_controller.dart';
import 'package:image_picker/image_picker.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../Model/banner_model.dart';

class BannerUi extends StatelessWidget {
  BannerUi({super.key});

  final HomeController controller = Get.isRegistered<HomeController>()
      ? Get.find<HomeController>()
      : Get.put(HomeController());

  Widget _buildBannerSkeleton(BuildContext context) {
    return SizedBox(
      height: 160.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 4.w),
        itemCount: 1,
        separatorBuilder: (_, __) => SizedBox(width: 8.w),
        itemBuilder: (_, index) {
          return Skeletonizer(
            enabled: true,
            child: Container(
              width: MediaQuery.sizeOf(context).width - 32.w,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(16.r),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final Widget child =
          controller.isLoadingBanners.value && controller.bannerList.isEmpty
              ? KeyedSubtree(
                  key: const ValueKey('banner_skeleton'),
                  child: _buildBannerSkeleton(context),
                )
              : BannerSlider(
                  key: const ValueKey('home_banner_slider'),
                  bannerList: List<BannerData>.of(controller.bannerList),
                );
      return Padding(
        padding: EdgeInsets.only(bottom: 8.h),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          child: child,
        ),
      );
    });
  }
}

class BannerSlider extends StatefulWidget {
  final List<BannerData> bannerList;

  const BannerSlider({super.key, required this.bannerList});

  @override
  State<BannerSlider> createState() => _BannerSliderState();
}

class _BannerSliderState extends State<BannerSlider>
    with WidgetsBindingObserver {
  late PageController _pageController;
  Timer? _timer;
  int _currentIndex = 0;
  bool _isUserInteracting = false;
  bool _tickerEnabled = true;
  static const int _initialPageFactor = 1000;

  File? _localBannerFile;
  bool _isLoadingLocal = true;
  final Set<int> _trackedImpressions = <int>{};
  int _lastBannerCount = 0;

  /// Width / height of one banner card (set in build from the real layout).
  /// The crop after picking a photo is locked to this shape.
  double _bannerAspect = 2.0;

  @override
  void initState() {
    super.initState();
    _lastBannerCount = widget.bannerList.length;
    WidgetsBinding.instance.addObserver(this);
    _loadLocalBanner();

    final int count = _totalSlides;
    final initialPage = count > 1 ? (count * _initialPageFactor) : 0;
    _pageController = PageController(initialPage: initialPage);
  }

  Future<void> _loadLocalBanner() async {
    final file = await LocalBannerService.getLocalBanner();
    if (mounted) {
      setState(() {
        _localBannerFile = file;
        _isLoadingLocal = false;
      });
    }
  }

  /// Up to 14 API banners (1-7 Premium Global, 8-14 Location-Wise) + 1 Local Custom Banner slide
  int get _apiCount {
    return widget.bannerList.length > 14 ? 14 : widget.bannerList.length;
  }

  int get _totalSlides {
    return _apiCount + 1;
  }

  @override
  void didUpdateWidget(covariant BannerSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_lastBannerCount != widget.bannerList.length) {
      _lastBannerCount = widget.bannerList.length;
      if (_totalSlides > 1 && _pageController.hasClients) {
        final targetPage = (_totalSlides * _initialPageFactor) +
            (_currentIndex % _totalSlides);
        if (_pageController.page?.round() != targetPage) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _pageController.hasClients) {
              _pageController.jumpToPage(targetPage);
            }
          });
        }
      }
      _stopAutoPlay();
      _startAutoPlay();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    if (_tickerEnabled) {
      _startAutoPlay();
    } else {
      _stopAutoPlay();
    }
  }

  @override
  void deactivate() {
    _stopAutoPlay();
    super.deactivate();
  }

  void _startAutoPlay() {
    if (!mounted ||
        !_tickerEnabled ||
        _totalSlides <= 1 ||
        _isUserInteracting) {
      return;
    }
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 3800), (timer) {
      if (!mounted || !_tickerEnabled) {
        timer.cancel();
        return;
      }
      if (_pageController.hasClients && !_isUserInteracting) {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  void _stopAutoPlay() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startAutoPlay();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _stopAutoPlay();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopAutoPlay();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final int count = _totalSlides;
    final int apiCount = _apiCount;

    return SizedBox(
      height: 160.h,
      child: Stack(
        children: [
          Listener(
            onPointerDown: (_) {
              _isUserInteracting = true;
              _stopAutoPlay();
            },
            onPointerUp: (_) {
              _isUserInteracting = false;
              _startAutoPlay();
            },
            onPointerCancel: (_) {
              _isUserInteracting = false;
              _startAutoPlay();
            },
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollStartNotification) {
                  _isUserInteracting = true;
                  _stopAutoPlay();
                } else if (notification is ScrollEndNotification) {
                  _isUserInteracting = false;
                  _startAutoPlay();
                }
                return false;
              },
              child: PageView.builder(
                controller: _pageController,
                physics: count > 1
                    ? const PageScrollPhysics()
                    : const NeverScrollableScrollPhysics(),
                itemCount: count > 1 ? null : count,
                onPageChanged: (index) {
                  if (mounted) {
                    setState(() {
                      _currentIndex = index % count;
                    });
                  }
                },
                itemBuilder: (context, index) {
                  final int slideIndex = index % count;

                  // Slides 0 through (apiCount - 1) -> Remote API Banners
                  if (slideIndex < apiCount) {
                    final BannerData banner = widget.bannerList[slideIndex];
                    return _buildApiBanner(banner);
                  }

                  // Final Slide (index == apiCount) -> Local Custom User Banner
                  return _buildLocalBannerSlide();
                },
              ),
            ),
          ),
          if (count > 1)
            Positioned(
              bottom: 8.h,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(count, (index) {
                  final bool isActive = _currentIndex == index;
                  final bool isLocalSlide = index == (count - 1);

                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: EdgeInsets.symmetric(horizontal: 2.5.w),
                    width: isActive ? 12.0.w : 6.0.r,
                    height: 6.0.r,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3.r),
                      color: isActive
                          ? (isLocalSlide
                              ? const Color(0xFF7C3AED)
                              : const Color(0xFF6B4DFF))
                          : Colors.white.withValues(alpha: 0.6),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  String _formatCount(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toString();
  }

  void _showBannerDetailSheet(
    BannerData banner,
    String resolvedUrl, {
    bool isOwner = false,
  }) {
    _stopAutoPlay();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
      ),
      builder: (ctx) {
        final target = banner.targetUrl?.trim();
        final hasCta = target != null && target.isNotEmpty;
        final isWhatsapp =
            hasCta && (target.contains('wa.me') || target.contains('whatsapp'));
        final ctaLabel =
            (banner.ctaText != null && banner.ctaText!.trim().isNotEmpty)
                ? banner.ctaText!.trim()
                : (isWhatsapp ? 'Chat on WhatsApp' : 'Open Website');
        final double ctr = banner.impressionsCount > 0
            ? (banner.clicksCount / banner.impressionsCount) * 100
            : 0.0;

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 20.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40.w,
                    height: 4.h,
                    margin: EdgeInsets.only(bottom: 12.h),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14.r),
                  child: CachedNetworkImage(
                    imageUrl: resolvedUrl,
                    height: 165.h,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                SizedBox(height: 12.h),
                Row(
                  children: [
                    if (isOwner)
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 8.w, vertical: 3.h),
                        margin: EdgeInsets.only(right: 8.w),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: Text(
                          'YOUR AD',
                          style: TextStyle(
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF059669),
                          ),
                        ),
                      )
                    else if (banner.advertiserType == 'politician')
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 8.w, vertical: 3.h),
                        margin: EdgeInsets.only(right: 8.w),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: Text(
                          'POLITICAL AD',
                          style: TextStyle(
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFB45309),
                          ),
                        ),
                      )
                    else if (banner.isSponsored)
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 8.w, vertical: 3.h),
                        margin: EdgeInsets.only(right: 8.w),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: Text(
                          'SPONSORED',
                          style: TextStyle(
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF4F46E5),
                          ),
                        ),
                      ),
                    Expanded(
                      child: Text(
                        (banner.title != null &&
                                banner.title!.trim().isNotEmpty)
                            ? banner.title!.trim()
                            : 'Sponsored Banner',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF111827),
                        ),
                      ),
                    ),
                  ],
                ),
                if (banner.description != null &&
                    banner.description!.trim().isNotEmpty) ...[
                  SizedBox(height: 6.h),
                  Text(
                    banner.description!.trim(),
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
                SizedBox(height: 12.h),
                Container(
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          Text(
                            '${banner.impressionsCount}',
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF1E293B),
                            ),
                          ),
                          Text(
                            'Views',
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          Text(
                            '${banner.clicksCount}',
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF4F46E5),
                            ),
                          ),
                          Text(
                            'Clicks',
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                      if (isOwner)
                        Column(
                          children: [
                            Text(
                              '${banner.ctaClicksCount}',
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0EA5E9),
                              ),
                            ),
                            Text(
                              'CTA Clicks',
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      if (isOwner)
                        Column(
                          children: [
                            Text(
                              '${ctr.toStringAsFixed(1)}%',
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF059669),
                              ),
                            ),
                            Text(
                              'CTR',
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                if (isOwner) ...[
                  SizedBox(height: 12.h),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            Get.to(() => const MyBannersScreen());
                          },
                          icon: const Icon(Icons.campaign_rounded),
                          label: const Text('My Ads'),
                        ),
                      ),
                      if (hasCta) ...[
                        SizedBox(width: 8.w),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF4F46E5),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () async {
                              Navigator.pop(ctx);
                              final uri = Uri.tryParse(target);
                              if (uri != null) {
                                await launchUrl(uri,
                                    mode: LaunchMode.externalApplication);
                              }
                            },
                            icon: const Icon(Icons.open_in_new_rounded),
                            label: Text(ctaLabel),
                          ),
                        ),
                      ],
                    ],
                  ),
                ] else if (hasCta) ...[
                  SizedBox(height: 14.h),
                  SizedBox(
                    width: double.infinity,
                    height: 46.h,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isWhatsapp
                            ? const Color(0xFF16A34A)
                            : const Color(0xFF4F46E5),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      icon: Icon(
                        isWhatsapp
                            ? Icons.chat_rounded
                            : Icons.open_in_new_rounded,
                      ),
                      label: Text(
                        ctaLabel,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: () async {
                        if (banner.id != null) {
                          setState(() {
                            banner.ctaClicksCount += 1;
                          });
                          BannerRepo.trackEvent(banner.id!, 'cta_click');
                        }
                        Navigator.pop(ctx);
                        final uri = Uri.tryParse(target);
                        if (uri != null) {
                          await launchUrl(uri,
                              mode: LaunchMode.externalApplication);
                        }
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    ).then((_) => _startAutoPlay());
  }

  /// Renders server-fetched API promotional banners
  Widget _buildApiBanner(BannerData banner) {
    if (banner.id != null && !_trackedImpressions.contains(banner.id)) {
      _trackedImpressions.add(banner.id!);
      banner.impressionsCount += 1;
      BannerRepo.trackEvent(banner.id!, 'impression');
    }

    final int? currentUserId = Get.isRegistered<HomeController>()
        ? Get.find<HomeController>().userData.value.userId
        : null;
    final bool isOwnBanner = banner.userId != null &&
        currentUserId != null &&
        banner.userId == currentUserId;

    final String resolvedUrl = banner.resolvedImageUrl.isNotEmpty
        ? banner.resolvedImageUrl
        : (Utility.isNullEmptyOrFalse(banner.imageUrl)
            ? MyAppTheme.notFoundImg
            : banner.imageUrl.toString());

    return GestureDetector(
      onTap: () {
        if (!isOwnBanner && banner.id != null) {
          setState(() {
            banner.clicksCount += 1;
          });
          BannerRepo.trackEvent(banner.id!, 'click');
        }
        _showBannerDetailSheet(banner, resolvedUrl, isOwner: isOwnBanner);
      },
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 4.w),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16.r),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CachedNetworkImage(
                imageUrl: resolvedUrl,
                fit: BoxFit.fill,
                width: double.infinity,
                height: double.infinity,
                memCacheWidth: 800,
                maxWidthDiskCache: 1200,
                placeholder: (context, url) {
                  return Container(
                    color: Colors.grey.shade100,
                    child: const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                },
                errorWidget: (context, url, error) {
                  return Container(
                    color: Colors.grey.shade300,
                    child: const Center(
                      child: Icon(
                        Icons.broken_image,
                        color: Colors.grey,
                      ),
                    ),
                  );
                },
              ),
              if (banner.isSponsored)
                Positioned(
                  top: 8.h,
                  left: 8.w,
                  child: Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: Text(
                      banner.advertiserType == 'politician'
                          ? 'Political Ad'
                          : 'Sponsored',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 8.h,
                right: 8.w,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.visibility, color: Colors.white, size: 11.sp),
                      SizedBox(width: 3.w),
                      Text(
                        _formatCount(banner.impressionsCount),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(width: 6.w),
                      Icon(Icons.touch_app, color: Colors.white, size: 11.sp),
                      SizedBox(width: 3.w),
                      Text(
                        _formatCount(banner.clicksCount),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Renders the 8th Local Custom Banner (either user's image or upload prompt)
  Widget _buildLocalBannerSlide() {
    return LayoutBuilder(builder: (context, constraints) {
      // Remember the card's real shape (page width minus the 4.w margins,
      // full height) so the crop after picking matches the banner exactly.
      final cardWidth = constraints.maxWidth - 8.w;
      if (cardWidth > 0 &&
          constraints.maxHeight.isFinite &&
          constraints.maxHeight > 0) {
        _bannerAspect = cardWidth / constraints.maxHeight;
      }
      return _localBannerCard();
    });
  }

  Widget _localBannerCard() {
    if (_isLoadingLocal) {
      return Container(
        margin: EdgeInsets.symmetric(horizontal: 4.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: const Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Color(0xFF6B4DFF),
          ),
        ),
      );
    }
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 4.w),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16.r),
        child: _localBannerFile != null
            ? _buildCustomBannerView()
            : _buildUploadPromptCard(),
      ),
    );
  }

  /// State 1: When user has uploaded their custom banner
  Widget _buildCustomBannerView() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.file(
          _localBannerFile!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          cacheWidth: 1080,
          gaplessPlayback: true,
        ),
        // Top Right Badge: "My Banner"
        Positioned(
          top: 10.h,
          right: 10.w,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.person_pin_rounded,
                    color: Colors.white, size: 13.sp),
                SizedBox(width: 4.w),
                Text(
                  context.l10n.banner_myBanner,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
        // Tap overlay to manage banner
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _showOptionsSheet,
            child: Align(
              alignment: Alignment.bottomRight,
              child: Container(
                margin: EdgeInsets.all(10.r),
                padding: EdgeInsets.all(6.r),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.95),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.edit_rounded,
                  size: 16.sp,
                  color: const Color(0xFF6B4DFF),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// State 2: When user has not uploaded yet (Interactive upload prompt)
  Widget _buildUploadPromptCard() {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: _showPickerSheet,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: const Color(0xFF6B4DFF).withValues(alpha: 0.35),
              width: 1.5,
            ),
            gradient: const LinearGradient(
              colors: [Color(0xFFF5F3FF), Colors.white],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          child: Row(
            children: [
              Container(
                width: 50.r,
                height: 50.r,
                decoration: BoxDecoration(
                  color: const Color(0xFF6B4DFF).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.add_photo_alternate_rounded,
                  color: const Color(0xFF6B4DFF),
                  size: 26.sp,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          context.l10n.banner_customTitle,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1E1B4B),
                          ),
                        ),
                        SizedBox(width: 6.w),
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 6.w, vertical: 2.h),
                          decoration: BoxDecoration(
                            color: const Color(0xFF6B4DFF),
                            borderRadius: BorderRadius.circular(4.r),
                          ),
                          child: Text(
                            context.l10n.banner_newBadge,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      context.l10n.banner_customSubtitle,
                      style: TextStyle(
                        fontSize: 10.5.sp,
                        color: Colors.grey.shade600,
                        height: 1.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14.sp,
                color: const Color(0xFF6B4DFF),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Sheet to Replace or Delete an existing custom banner
  void _showOptionsSheet() {
    _stopAutoPlay();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 20.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  context.l10n.banner_manageTitle,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1E1B4B),
                  ),
                ),
                SizedBox(height: 12.h),
                // Current banner preview
                if (_localBannerFile != null)
                  AspectRatio(
                    aspectRatio: _bannerAspect,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14.r),
                      child: Image.file(_localBannerFile!, fit: BoxFit.cover),
                    ),
                  ),
                SizedBox(height: 14.h),
                _optionRow(
                  key: const ValueKey('banner_replace'),
                  icon: Icons.photo_library_rounded,
                  color: const Color(0xFF6B4DFF),
                  title: context.l10n.banner_replaceTitle,
                  subtitle: context.l10n.banner_replaceSubtitle,
                  onTap: () {
                    Navigator.pop(ctx);
                    _showPickerSheet();
                  },
                ),
                SizedBox(height: 10.h),
                _optionRow(
                  key: const ValueKey('banner_remove'),
                  icon: Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                  title: context.l10n.banner_removeTitle,
                  subtitle: context.l10n.banner_removeSubtitle,
                  onTap: () async {
                    Navigator.pop(ctx);
                    await LocalBannerService.deleteLocalBanner();
                    if (mounted) {
                      setState(() => _localBannerFile = null);
                    }
                    _startAutoPlay();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    ).then((_) => _startAutoPlay());
  }

  Widget _optionRow({
    Key? key,
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      key: key,
      color: color.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(14.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
          child: Row(
            children: [
              Container(
                width: 40.r,
                height: 40.r,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(icon, color: color, size: 20.sp),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: color == Colors.redAccent
                            ? Colors.redAccent
                            : const Color(0xFF1E1B4B),
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: Colors.grey.shade400, size: 22.sp),
            ],
          ),
        ),
      ),
    );
  }

  /// Picks a photo, then opens the cropper locked to the banner's shape so
  /// the saved image fills the banner without being cut unexpectedly.
  ///
  /// Camera / gallery and the cropper are separate native screens; between
  /// them the app is back on Home for a moment (photo resize). A loader
  /// covers that gap so Home doesn't flash before the crop screen.
  Future<void> _pickBanner(ImageSource source) async {
    if (!await _sourceAllowed(source)) {
      _startAutoPlay();
      return;
    }
    try {
      final file = await LocalBannerService.pickAndSaveBanner(
        source,
        cropAspectRatio: _bannerAspect,
      );
      if (file != null && mounted) {
        setState(() => _localBannerFile = file);
      }
    } finally {
      // Done picking and cropping
    }
    // The system refused the camera / photos inside the picker (e.g. turned
    // off in Settings after our check): tell the user instead of nothing.
    final refused = LocalBannerService.lastAccessDenied;
    if (refused != null) {
      LocalBannerService.lastAccessDenied = null;
      try {
        if (mounted)
          await _showSettingsDialog(refused, _accessMessage(refused));
      } finally {
        if (!_inSettings) LocalBannerService.pickInProgress.value = false;
      }
    }
    _startAutoPlay();
  }

  String _accessMessage(ImageSource source) => source == ImageSource.camera
      ? context.l10n.permission_cameraSettingsMessage
      : context.l10n.permission_genericSettingsMessage;

  /// Asks for camera / photos. Granted → true. After "Don't allow" there is
  /// always a dialog (never silence):
  /// - can still ask (Android first refusal) → "Not now" / "Allow", and
  ///   Allow shows the system popup again;
  /// - blocked (Android "don't ask again" / second refusal, iOS after one
  ///   refusal, parental controls) → "Cancel" / "Open Settings"; coming back
  ///   with access allowed opens the camera / gallery by itself.
  Future<bool> _sourceAllowed(ImageSource source) async {
    final isCamera = source == ImageSource.camera;
    // The system popup and our dialogs pause / resume the app: Home's resume
    // permission check stays off until they are done (else it covered them).
    LocalBannerService.pickInProgress.value = true;
    var granted = false;
    var retry = false; // true after the user tapped "Allow" in our dialog
    try {
      while (true) {
        final access = isCamera
            ? await LocalBannerService.ensureCameraPermission(retry: retry)
            : await LocalBannerService.ensureGalleryPermission(retry: retry);
        if (access == BannerCameraAccess.granted) {
          granted = true;
          return true; // flag stays on; pickAndSaveBanner clears it
        }
        if (!mounted) return false;
        if (access == BannerCameraAccess.blocked) {
          await _showSettingsDialog(source, _accessMessage(source));
          return false;
        }
        // Denied but the system can ask again. "Allow" → system popup once
        // more; refused again (or no popup shown) → Settings dialog.
        if (!await _showAskAgainDialog(source)) return false;
        retry = true;
      }
    } finally {
      if (!granted && !_inSettings) {
        LocalBannerService.pickInProgress.value = false;
      }
    }
  }

  /// "Camera is needed" with Not now / Allow. True = ask the system again.
  Future<bool> _showAskAgainDialog(ImageSource source) async {
    final isCamera = source == ImageSource.camera;
    final again = await _showPermissionDialog(
      key: ValueKey(isCamera
          ? 'banner_camera_ask_again_dialog'
          : 'banner_gallery_ask_again_dialog'),
      icon: isCamera ? Icons.camera_alt_rounded : Icons.photo_library_rounded,
      title: isCamera
          ? context.l10n.permission_camera
          : context.l10n.imagePicker_gallery,
      message: isCamera
          ? context.l10n.permission_cameraWhy
          : context.l10n.permission_genericSettingsMessage,
      cancel: context.l10n.common_notNow,
      confirm: context.l10n.common_allow,
      confirmKey: const ValueKey('banner_permission_allow'),
    );
    return again && mounted;
  }

  /// Same look as the app's confirmation dialog (CommonDialog
  /// .ConfirmationDialog): white card, round icon on top, centred title and
  /// text, grey outlined "cancel" pill and filled purple "confirm" pill.
  /// Returns true when confirm is tapped. Back / outside tap = cancel.
  Future<bool> _showPermissionDialog({
    required Key key,
    required IconData icon,
    required String title,
    required String message,
    required String cancel,
    required String confirm,
    required Key confirmKey,
  }) async {
    const purple = Color(0xFF6B4DFF);
    final result = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black54,
      builder: (ctx) => Dialog(
        key: key,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: EdgeInsets.symmetric(horizontal: 32.w),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64.w,
                height: 64.w,
                decoration: BoxDecoration(
                  color: purple.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: purple, size: 32.sp),
              ),
              SizedBox(height: 16.h),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5.sp,
                  height: 1.4,
                  color: Colors.grey.shade700,
                ),
              ),
              SizedBox(height: 24.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.grey.shade700,
                        side:
                            BorderSide(color: Colors.grey.shade300, width: 1.5),
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        cancel,
                        style: TextStyle(
                            fontSize: 14.sp, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: ElevatedButton(
                      key: confirmKey,
                      onPressed: () => Navigator.pop(ctx, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: purple,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        confirm,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 14.sp, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return result == true;
  }

  Future<void> _showSettingsDialog(ImageSource source, String message) async {
    final isCamera = source == ImageSource.camera;
    final openSettings = await _showPermissionDialog(
      key: ValueKey(isCamera
          ? 'banner_camera_permission_dialog'
          : 'banner_gallery_permission_dialog'),
      icon: Icons.settings_rounded,
      title: isCamera
          ? context.l10n.permission_camera
          : context.l10n.imagePicker_gallery,
      message: message,
      cancel: context.l10n.common_cancel,
      confirm: context.l10n.permission_openSettings,
      confirmKey: const ValueKey('banner_open_settings'),
    );
    if (!openSettings || !mounted) return;

    // Back from Settings: if access is now allowed, continue. The flag
    // stays on until then, so Home's resume check doesn't run alongside.
    _inSettings = true;
    LocalBannerService.pickInProgress.value = true;
    late final AppLifecycleListener listener;
    listener = AppLifecycleListener(onResume: () async {
      listener.dispose();
      _inSettings = false;
      final ok = mounted &&
          (isCamera
              ? await LocalBannerService.isCameraGranted()
              : await LocalBannerService.isGalleryGranted());
      if (ok && mounted) {
        _stopAutoPlay();
        _pickBanner(source); // sets the flag again right away
      } else {
        LocalBannerService.pickInProgress.value = false; // runs Home's check
      }
    });
    if (!await LocalBannerService.openSettings()) {
      // Settings could not open: undo, nothing will resume.
      listener.dispose();
      _inSettings = false;
      LocalBannerService.pickInProgress.value = false;
    }
  }

  /// True while the user is in app Settings from our dialog.
  bool _inSettings = false;

  /// Sheet to select Camera or Gallery source
  void _showPickerSheet() {
    _stopAutoPlay();
    const purple = Color(0xFF6B4DFF);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 20.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                ),
                SizedBox(height: 16.h),
                // Header
                Row(
                  children: [
                    Container(
                      width: 44.r,
                      height: 44.r,
                      decoration: BoxDecoration(
                        color: purple.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      child: Icon(Icons.add_photo_alternate_rounded,
                          color: purple, size: 22.sp),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.banner_selectPhotoTitle,
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF1E1B4B),
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            context.l10n.banner_selectPhotoSubtitle,
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16.h),
                // Current banner (only when one is set, i.e. "Replace").
                // With no banner yet, nothing is shown here.
                if (_localBannerFile != null) ...[
                  AspectRatio(
                    aspectRatio: _bannerAspect,
                    child: ClipRRect(
                      key: const ValueKey('banner_current_preview'),
                      borderRadius: BorderRadius.circular(14.r),
                      child: Image.file(_localBannerFile!, fit: BoxFit.cover),
                    ),
                  ),
                  SizedBox(height: 16.h),
                ],
                // Source options
                Row(
                  children: [
                    Expanded(
                      child: _sourceOption(
                        key: const ValueKey('banner_pick_gallery'),
                        icon: Icons.photo_library_rounded,
                        title: context.l10n.imagePicker_gallery,
                        subtitle: context.l10n.banner_choosePhoto,
                        onTap: () {
                          Navigator.pop(ctx);
                          _pickBanner(ImageSource.gallery);
                        },
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: _sourceOption(
                        key: const ValueKey('banner_pick_camera'),
                        icon: Icons.camera_alt_rounded,
                        title: context.l10n.imagePicker_camera,
                        subtitle: context.l10n.banner_takePhoto,
                        onTap: () {
                          Navigator.pop(ctx);
                          _pickBanner(ImageSource.camera);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ).then((_) => _startAutoPlay());
  }

  Widget _sourceOption({
    Key? key,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    const purple = Color(0xFF6B4DFF);
    return Material(
      key: key,
      color: const Color(0xFFF7F5FF),
      borderRadius: BorderRadius.circular(16.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16.r),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 8.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: purple.withValues(alpha: 0.18)),
          ),
          child: Column(
            children: [
              Container(
                width: 48.r,
                height: 48.r,
                decoration: const BoxDecoration(
                  color: purple,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Colors.white, size: 22.sp),
              ),
              SizedBox(height: 10.h),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1E1B4B),
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.sp,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
