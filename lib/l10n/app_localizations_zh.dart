// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get about_aboutUs => '关于我们';

  @override
  String get about_address => '地址';

  @override
  String get about_appBarTitle => '关于 FG Tracker';

  @override
  String get about_company => '公司';

  @override
  String get about_contactUs => '联系我们';

  @override
  String get about_developerEmail => '开发者邮箱';

  @override
  String get about_downloadTitle => '📱 下载应用';

  @override
  String get about_howItWorksIntro => 'FG Tracker 让团队出行协作变得简单轻松。操作如下：';

  @override
  String get about_howItWorksTitle => '⚙️ 使用说明';

  @override
  String get about_howStep1 => '创建群组';

  @override
  String get about_howStep2 => '与同行人员分享群组代码或二维码';

  @override
  String get about_howStep3 => '每个成员使用分享的代码或二维码加入';

  @override
  String get about_howStep4 => '在共享地图上实时查看每个人的当前位置';

  @override
  String get about_howStep5 => '使用分享功能轻松邀请更多人加入';

  @override
  String get about_intro =>
      'FG Tracker 是您在团队出行时保持联系与安全的首选伴侣。无论是家庭自驾游、朋友野餐还是同事同行，FG Tracker 都能确保没有人掉队。';

  @override
  String get about_privacyBody =>
      '您的安全与隐私至关重要。FG Tracker 绝不会向群组以外的任何人共享您的位置。所有数据均经过加密，仅与您授权的人员共享。';

  @override
  String get about_privacyPolicy => '隐私政策';

  @override
  String get about_privacyTitle => '🔐 隐私与安全';

  @override
  String get about_supportEmail => '支持邮箱';

  @override
  String get about_supportTitle => '📩 支持与开发者信息';

  @override
  String get about_termsConditions => '条款与条件';

  @override
  String get about_title => '关于';

  @override
  String get about_website => '官网';

  @override
  String get about_welcomeTitle => '欢迎使用 FG Tracker';

  @override
  String get about_whyBuiltFor => '专为家庭、朋友和小型团队打造。';

  @override
  String get about_whyChooseTitle => '🌟 为什么选择 FG Tracker？';

  @override
  String get about_whyEasy => '轻量易用，并具备完善的隐私控制。';

  @override
  String get about_whyNoCalls => '无需频繁通话或发短信，直接在地图上实时追踪。';

  @override
  String get about_whyRealTime => '与所有群组成员进行实时位置共享。';

  @override
  String get account_deleteConfirm => '确定要永久删除你的账号吗？';

  @override
  String get account_deleteDialogTitle => '删除账号？';

  @override
  String get account_deleteFailed => '无法删除账号，请重试。';

  @override
  String get account_deleteForever => '永久删除';

  @override
  String get account_deleteSubtitle => '永久清除账号和数据';

  @override
  String get account_deleteTitle => '删除账号';

  @override
  String get account_deleteWarning =>
      '此操作会立即生效且无法撤销。你的所有个人资料、位置记录、群组成员身份和活动会话都将被永久清除。';

  @override
  String get account_deletedToast => '账号已成功删除';

  @override
  String get account_reasonLabel => '离开原因：';

  @override
  String get account_reasonNoLongerNeed => '我不再需要这个账号';

  @override
  String get account_reasonNotifications => '通知太多';

  @override
  String get account_reasonOther => '其他原因';

  @override
  String get account_reasonPrivacy => '隐私顾虑';

  @override
  String get account_reasonSwitching => '换用其他设备';

  @override
  String appUpdate_checkError(String error) {
    return '检查更新失败：$error';
  }

  @override
  String get appUpdate_exitConfirmTitle => '确定要退出吗？';

  @override
  String get appUpdate_noUpdateAvailable => '暂无可用更新';

  @override
  String get appUpdate_restartApp => '重启应用';

  @override
  String get appUpdate_updateApp => '更新应用';

  @override
  String get appUpdate_updateAvailable => '发现新版本';

  @override
  String get appUpdate_updateAvailableMessage => '有可用更新，请及时更新应用';

  @override
  String get appUpdate_updateUnavailable => '更新不可用';

  @override
  String appUpdate_updatingProgress(int progress) {
    return '正在更新... $progress%';
  }

  @override
  String get att_active => '生效中';

  @override
  String get att_activePlan => '当前方案';

  @override
  String get att_activeSchedules => '生效中的\n排班';

  @override
  String att_allSeatsUsedMessage(int count) {
    return '全部 $count 个席位已用完。请在下方购买额外席位，或取消勾选一位成员以进行替换。';
  }

  @override
  String get att_allowedRadius => '允许半径';

  @override
  String get att_amount => '金额';

  @override
  String get att_amountPaid => '实付金额';

  @override
  String get att_apply => '应用';

  @override
  String get att_assignMembers => '分配成员';

  @override
  String get att_assignMembersNow => '立即分配成员';

  @override
  String get att_attendanceDays => '考勤\n天数';

  @override
  String get att_attendanceHistory => '考勤记录';

  @override
  String get att_attendancePlanExpired => '考勤方案已过期';

  @override
  String get att_attendanceSubscription => '考勤订阅';

  @override
  String att_autoPostsMinEarly(int minutes) {
    return '提前 $minutes 分钟自动发布';
  }

  @override
  String get att_avgPresent => '平均\n出勤';

  @override
  String att_billingIntervalDuration(String interval, int months) {
    return '$interval（$months个月）';
  }

  @override
  String get att_cancelSchedule => '取消排班';

  @override
  String get att_cancelled => '已取消';

  @override
  String get att_clearSearch => '清除搜索';

  @override
  String get att_confirmSafeZone => '确认安全区域';

  @override
  String att_couldNotLoadMembers(String error) {
    return '无法加载成员：$error';
  }

  @override
  String get att_couldNotStartTrial => '无法开始试用';

  @override
  String get att_couponCodeHint => '优惠码（可选）';

  @override
  String get att_couponDiscount => '优惠券折扣';

  @override
  String get att_dailyPolls => '每日考勤投票';

  @override
  String att_dayOfTotal(int current, int total) {
    return '第 $current 天，共 $total 天';
  }

  @override
  String att_daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count天',
      one: '1天',
    );
    return '$_temp0';
  }

  @override
  String att_distanceKm(int count) {
    return '$count 公里';
  }

  @override
  String att_distanceMeters(int count) {
    return '$count米';
  }

  @override
  String get att_ended => '已结束';

  @override
  String get att_endedHeader => '已结束';

  @override
  String att_endedOn(String date) {
    return '结束于 $date';
  }

  @override
  String get att_endsOn => '结束日期';

  @override
  String get att_failed => '失败';

  @override
  String get att_failedToLoadHistory => '加载历史记录失败';

  @override
  String get att_failedToLoadMembers => '加载成员失败';

  @override
  String get att_failedToLoadSchedules => '加载排班失败';

  @override
  String get att_failedToLoadSummary => '加载汇总失败';

  @override
  String att_fixedFieldCounts(String fixed, String field) {
    return '定点：$fixed · 外勤：$field';
  }

  @override
  String get att_freeTrialAvailable => '可享 7 天免费试用';

  @override
  String get att_go => '前往';

  @override
  String att_goToMonth(String month) {
    return '前往 $month';
  }

  @override
  String get att_groupGrownBuySeats => '群组人数增加了？购买更多席位';

  @override
  String get att_locationNotFound => '未找到位置';

  @override
  String get att_locationNotFoundMessage => '未找到位置。请尝试输入更完整的地址或在地图上标点。';

  @override
  String get att_manageAttendanceSeats => '管理考勤席位';

  @override
  String att_markedCount(int count) {
    return '已标记 $count 人';
  }

  @override
  String get att_member => '成员';

  @override
  String get att_memberSeatsLabel => '成员席位：';

  @override
  String get att_memberSeatsUpdated => '成员席位已更新！';

  @override
  String get att_memberSeatsUpdatedSuccess => '成员席位更新成功！';

  @override
  String get att_monthly => '月度';

  @override
  String get att_monthlyReportEmptyHelper => '月度成员考勤统计将显示在此处。';

  @override
  String get att_nextMonth => '下个月';

  @override
  String att_noAttendanceInMonth(String month) {
    return '$month无考勤记录';
  }

  @override
  String get att_noGroupMembersPassed => '未传入群组成员列表。';

  @override
  String get att_noPackagesConfigured => '暂未配置考勤套餐。';

  @override
  String att_noReportInMonth(String month) {
    return '$month无报告';
  }

  @override
  String get att_noSchedulesYet => '暂无排班';

  @override
  String get att_oneMonth => '1 个月';

  @override
  String get att_orderId => '订单编号';

  @override
  String get att_other => '其他';

  @override
  String get att_pause => '暂停';

  @override
  String get att_paused => '已暂停';

  @override
  String att_payAndActivate(String amount) {
    return '支付 $amount 并激活';
  }

  @override
  String get att_paymentCancelledOrFailed => '支付已取消或失败';

  @override
  String get att_paymentError => '支付错误';

  @override
  String get att_paymentFailed => '支付失败';

  @override
  String get att_paymentSuccessful => '支付成功！';

  @override
  String get att_pickSafeZone => '选择安全区域';

  @override
  String get att_plan => '方案';

  @override
  String att_planExpiredMessage(String planName, int seats) {
    return '您的 $planName 方案（$seats 个席位）已过期。续费即可恢复使用权限。';
  }

  @override
  String get att_planNoLongerAvailable => '该方案已下线，请选择其他方案。';

  @override
  String get att_planRequired => '需要方案';

  @override
  String get att_planUnavailable => '方案不可用';

  @override
  String get att_pleasePurchasePlanFirst => '请先购买方案。';

  @override
  String get att_pollsGroupedByDayHelper => '此群组中发布的投票将按日期分组显示在这里。';

  @override
  String att_pollsSummary(int count, int liveCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count个投票',
      one: '1个投票',
    );
    return '$_temp0 · $liveCount 个进行中';
  }

  @override
  String get att_presentDays => '出勤天数';

  @override
  String get att_previousMonth => '上个月';

  @override
  String att_pricePerMember(String price) {
    return '$price / 成员';
  }

  @override
  String get att_processing => '处理中...';

  @override
  String get att_purchaseFailed => '购买失败';

  @override
  String att_renewSamePlanSeats(int seats) {
    return '续费同方案（$seats 个席位）';
  }

  @override
  String get att_resolvingAddress => '正在解析地址...';

  @override
  String get att_resume => '恢复';

  @override
  String get att_retryPayment => '重试支付';

  @override
  String get att_runningHeader => '进行中';

  @override
  String get att_saveSeatAssignments => '保存席位分配';

  @override
  String get att_saving => '正在保存...';

  @override
  String att_scheduleMarkedStatus(String status) {
    return '排班已标记为$status。';
  }

  @override
  String get att_scheduleUpdated => '排班已更新';

  @override
  String get att_schedules => '排班';

  @override
  String get att_schedulesEmptyHelper => '多日及月度考勤排班将显示在此处。';

  @override
  String get att_searchAreaHint => '搜索区域、办公地址、城市...';

  @override
  String get att_seatLimitReached => '已达席位上限';

  @override
  String att_seatLimitReachedTopup(int count) {
    return '已达席位上限（$count）。请在下方增购席位。';
  }

  @override
  String att_seatTopupDescription(int count) {
    return '考勤席位增购（$count 个席位）';
  }

  @override
  String att_seatsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count个席位',
      one: '1个席位',
    );
    return '$_temp0';
  }

  @override
  String get att_seatsPurchased => '席位已购买';

  @override
  String get att_seatsUpdated => '席位已更新';

  @override
  String att_seatsUsedOfMax(int used, int max) {
    return '已用 $used / $max 个席位';
  }

  @override
  String att_selectPackageCurrency(String currency) {
    return '选择套餐（$currency）';
  }

  @override
  String get att_selectedLocation => '已选位置';

  @override
  String get att_startTrial => '开始试用';

  @override
  String get att_startsOn => '开始日期';

  @override
  String get att_status => '状态';

  @override
  String get att_subscriptionActivated => '订阅已激活';

  @override
  String get att_subscriptionActivatedMessage => '考勤订阅已激活！';

  @override
  String get att_subscriptionNowActive => '您的考勤订阅现已生效。';

  @override
  String att_subtotalSeats(int seats, String price) {
    return '小计（$seats × $price）';
  }

  @override
  String get att_tapMapOrDragPin => '点击地图或拖动图钉以调整位置';

  @override
  String get att_topUp => '增购';

  @override
  String get att_totalPayable => '应付总额';

  @override
  String get att_trialActivated => '试用已激活';

  @override
  String get att_trialActivatedMessage => '7 天免费考勤试用已激活！';

  @override
  String get att_trialStartedMessage => '7 天免费考勤试用已开始！';

  @override
  String get att_tryGroupAttendanceFree => '在此群组免费试用 7 天群组考勤功能。';

  @override
  String att_untilTime(String time) {
    return '截至 $time';
  }

  @override
  String get att_updateFailed => '更新失败';

  @override
  String get att_useCurrentLocation => '使用当前位置';

  @override
  String get att_validTill => '有效期至';

  @override
  String get att_verificationFailed => '验证失败';

  @override
  String att_verificationFailedMessage(String error) {
    return '验证失败：$error';
  }

  @override
  String get attendance_addOption => '添加其他选项';

  @override
  String get attendance_admin => '管理员';

  @override
  String get attendance_allowChange => '允许更改回答';

  @override
  String get attendance_allowChangeSubtitle => '成员可以更改或撤销其回答';

  @override
  String get attendance_askCommunity => '询问您的团队社区';

  @override
  String get attendance_attention => '注意';

  @override
  String get attendance_cameraPermissionRequired => '标记考勤需要相机权限。';

  @override
  String get attendance_cameraStartFailed => '无法启动相机。';

  @override
  String attendance_cameraStartFailedCode(String code) {
    return '无法启动相机 ($code)。';
  }

  @override
  String get attendance_cameraStarting => '正在启动相机…';

  @override
  String get attendance_captureFailedBlink => '未能捕获。请再次眨眼以重试';

  @override
  String attendance_capturedAtVerified(String time) {
    return '于 $time 拍摄 • 已验证';
  }

  @override
  String get attendance_capturedCheck => '已捕获 ✓';

  @override
  String get attendance_changeResponse => '更改回答';

  @override
  String get attendance_chooseFolder => '选择文件夹，例如下载';

  @override
  String get attendance_closeAction => '关闭考勤';

  @override
  String get attendance_closeConfirmBody => '关闭后成员将无法再提交回答。';

  @override
  String get attendance_closeConfirmTitle => '关闭考勤？';

  @override
  String get attendance_closeEndOfDay => '在当天结束时关闭';

  @override
  String attendance_closeEndOfDaySubtitle(String time) {
    return '今天将在 $time 自动关闭';
  }

  @override
  String get attendance_closeFailed => '无法关闭考勤';

  @override
  String get attendance_closeFailedShort => '无法关闭';

  @override
  String attendance_closesAt(String dateTime) {
    return '截止于 $dateTime';
  }

  @override
  String get attendance_createFailed => '无法创建考勤';

  @override
  String get attendance_createSubtitle => '向此群组发送考勤投票';

  @override
  String get attendance_createTitle => '创建考勤';

  @override
  String get attendance_created => '考勤已创建';

  @override
  String get attendance_dateEnded => '所选日期已结束。请选择其他日期或关闭自动结束。';

  @override
  String get attendance_dateToday => '日期（今天）';

  @override
  String get attendance_dateTodaySemantics => '考勤日期，今天';

  @override
  String get attendance_deleteFailed => '无法删除考勤';

  @override
  String get attendance_deletedText => '此考勤记录已删除';

  @override
  String get attendance_downloadReport => '下载报告';

  @override
  String get attendance_everyoneResponded => '所有人均已回答';

  @override
  String get attendance_faceDetectedBlink => '已检测到面部 — 请眨眼';

  @override
  String get attendance_failed => '考勤失败';

  @override
  String attendance_filterNotRespondedCount(int count) {
    return '未回答 ($count)';
  }

  @override
  String attendance_filterResponded(int count) {
    return '已回答 ($count)';
  }

  @override
  String get attendance_fixErrors => '请在提交前修正高亮显示的错误';

  @override
  String get attendance_holdStill => '请保持静止…';

  @override
  String get attendance_howToTakePhoto => '如何拍摄照片';

  @override
  String get attendance_invalidGroup => '无效群组，请重新打开聊天。';

  @override
  String get attendance_keepFaceInCircle => '请将面部保持在圆圈内';

  @override
  String get attendance_limitReached => '已达上限';

  @override
  String get attendance_loadFailed => '无法加载考勤';

  @override
  String get attendance_loadMore => '加载更多';

  @override
  String get attendance_loadMoreFailed => '无法加载更多';

  @override
  String get attendance_loadVotersFailed => '无法加载投票者';

  @override
  String get attendance_lookAtCamera => '请注视摄像头';

  @override
  String get attendance_lookStraight => '请正视摄像头';

  @override
  String get attendance_markYourAttendance => '标记您的考勤';

  @override
  String attendance_markedAs(String option) {
    return '已标记为 $option';
  }

  @override
  String get attendance_markedSuccess => '考勤标记成功';

  @override
  String attendance_maxOptions(int count) {
    return '最多只能添加 $count 个选项';
  }

  @override
  String get attendance_members => '成员';

  @override
  String attendance_membersWithCount(int count) {
    return '成员 ($count)';
  }

  @override
  String attendance_minOptions(int count) {
    return '至少需要 $count 个选项';
  }

  @override
  String get attendance_moveCloser => '请稍微靠近一些';

  @override
  String get attendance_multipleFaces => '检测到多张面孔 — 画面中应仅有您一人';

  @override
  String get attendance_noCsvApp => '未找到可打开 CSV 文件的应用。请使用保存或分享。';

  @override
  String get attendance_noFace => '未检测到面部';

  @override
  String get attendance_noFrontCamera => '此设备上未找到前置摄像头。';

  @override
  String get attendance_noLocation => '无可用位置信息';

  @override
  String get attendance_noMembersMatch => '没有匹配的成员';

  @override
  String get attendance_noResponses => '暂无回答';

  @override
  String get attendance_notResponded => '未回答';

  @override
  String get attendance_openEyes => '睁开双眼并注视摄像头';

  @override
  String get attendance_openMapFailed => '无法打开地图';

  @override
  String get attendance_openSubtitle => '在 Excel、表格或其他应用中查看';

  @override
  String get attendance_optionHint => '输入选项名称';

  @override
  String get attendance_optionLabelRequired => '所有选项都必须有名称';

  @override
  String attendance_optionNumber(int number) {
    return '选项 $number';
  }

  @override
  String attendance_optionPhotoRequired(int number) {
    return '选项 $number • 📷 需要照片';
  }

  @override
  String get attendance_optionsUnique => '选项不能重复';

  @override
  String get attendance_photoCaptured => '照片已捕获';

  @override
  String get attendance_photoCapturedTapRetake => '照片已捕获 ✓（点击重拍）';

  @override
  String get attendance_photoProof => '照片凭证';

  @override
  String attendance_photoProofOf(String name) {
    return '$name 的照片凭证';
  }

  @override
  String attendance_photoRequiredFor(String option) {
    return '⚠ $option 需要拍摄照片';
  }

  @override
  String get attendance_photoRules => '仅使用前置摄像头。眨眼时将自动拍照，禁止从相册上传。';

  @override
  String get attendance_photoSubtitle => '拍摄实时照片以验证您的考勤';

  @override
  String get attendance_photoTitle => '考勤照片';

  @override
  String get attendance_photoVerified => '照片已验证';

  @override
  String get attendance_questionHint => '您今天能参加吗？';

  @override
  String get attendance_questionLabel => '考勤问题';

  @override
  String get attendance_questionRequired => '考勤问题为必填项';

  @override
  String attendance_questionTooShort(int count) {
    return '问题至少需要 $count 个字符';
  }

  @override
  String get attendance_removeFailedShort => '无法撤销';

  @override
  String get attendance_removeResponseBody => '您在此投票中的考勤记录将被清除。';

  @override
  String get attendance_removeResponseTitle => '撤回您的回答吗？';

  @override
  String get attendance_removeVoteFailed => '无法撤销投票';

  @override
  String get attendance_reportEmpty => '报告为空';

  @override
  String get attendance_reportFailed => '报告生成失败';

  @override
  String get attendance_reportInvalid => '服务器返回了无效的报告，请重试。';

  @override
  String attendance_reportReady(String fileName) {
    return '报告已就绪 • $fileName';
  }

  @override
  String get attendance_reportSaved => '报告已保存';

  @override
  String get attendance_reportSubject => '考勤报告';

  @override
  String attendance_reportSubjectWithTitle(String title) {
    return '考勤报告 • $title';
  }

  @override
  String attendance_respondedCount(int count) {
    return '$count 人已回答';
  }

  @override
  String get attendance_retakePhoto => '重新拍照';

  @override
  String get attendance_saveInFiles => '保存至文件应用';

  @override
  String get attendance_saveReportDialog => '保存考勤报告';

  @override
  String get attendance_saveToDevice => '保存至设备';

  @override
  String get attendance_searchMember => '搜索成员';

  @override
  String get attendance_selectPhotoOption => '选择需要实时照片验证的选项';

  @override
  String get attendance_selectStatus => '请选择您的状态';

  @override
  String get attendance_sentToAllMembers => '已发送给该群组的所有成员';

  @override
  String get attendance_sentToGroup => '考勤已发送至群组';

  @override
  String get attendance_shareSubtitle => '通过微信、邮件等发送...';

  @override
  String get attendance_statusCompleted => '已完成';

  @override
  String get attendance_statusOpen => '进行中';

  @override
  String get attendance_stepBlink => '眨眼以拍摄照片';

  @override
  String get attendance_stepEyeLevel => '将手机保持在平视位置';

  @override
  String get attendance_submit => '提交考勤';

  @override
  String get attendance_submitted => '考勤已提交';

  @override
  String get attendance_title => '考勤';

  @override
  String get attendance_update => '更新考勤';

  @override
  String get attendance_validationError => '验证错误';

  @override
  String get attendance_view => '查看';

  @override
  String get attendance_viewMap => '查看地图';

  @override
  String get attendance_viewPhoto => '查看照片';

  @override
  String get attendance_viewTitle => '查看考勤';

  @override
  String get attendance_voteFailed => '无法记录投票';

  @override
  String attendance_withinKm(String km) {
    return '$km 公里以内';
  }

  @override
  String attendance_withinMeters(int count) {
    return '$count 米以内';
  }

  @override
  String banner_aadhaarAlreadyVerified(String masked) {
    return '✓ Aadhaar 已验证（$masked）';
  }

  @override
  String get banner_aadhaarOtpMcmc => 'Aadhaar 验证码 + MCMC 证书';

  @override
  String get banner_aadhaarVerifiedChip => '✓ Aadhaar 已验证';

  @override
  String get banner_aadhaarVerifiedDigilocker => '✓ 已通过 DigiLocker 验证 Aadhaar';

  @override
  String banner_aadhaarVerifiedDigilockerMasked(String masked) {
    return '✓ 已通过 DigiLocker 验证 Aadhaar（$masked）';
  }

  @override
  String banner_aadhaarVerifiedMcmcPending(String masked) {
    return 'Aadhaar 已验证（$masked）。MCMC 证书正等待管理员审核。';
  }

  @override
  String get banner_actionDisplayOnlySubtitle => '无按钮';

  @override
  String get banner_actionDisplayOnlyTitle => '仅展示';

  @override
  String get banner_actionPhoneSubtitle => '拨打您的号码';

  @override
  String get banner_actionPhoneTitle => '电话呼叫';

  @override
  String get banner_actionWebsiteSubtitle => '打开链接';

  @override
  String get banner_actionWebsiteTitle => '网站';

  @override
  String get banner_actionWhatsappSubtitle => '发起聊天';

  @override
  String get banner_actionWhatsappTitle => 'WhatsApp';

  @override
  String get banner_addBannerImage => '添加横幅图片';

  @override
  String banner_addEditLocationsOnMap(int count) {
    return '在 Google 地图上添加/编辑位置 ($count)';
  }

  @override
  String get banner_addImageAndTitleToContinue => '请添加横幅图片和标题以继续';

  @override
  String get banner_addImageToContinue => '请添加横幅图片以继续';

  @override
  String get banner_allDoneStatus => '全部完成！以下是您的状态：';

  @override
  String get banner_allDoneVerified => '全部完成！您已通过验证。';

  @override
  String get banner_allGroups => '所有群组';

  @override
  String get banner_allowedFileTypes => 'PDF、JPG、JPEG、PNG 或 WEBP';

  @override
  String banner_alreadySelectedMessage(String label) {
    return '$label 已在您的列表中。';
  }

  @override
  String get banner_alreadySelectedTitle => '已选择';

  @override
  String get banner_anySlide1To7 => '第 1–7 页任意轮播位';

  @override
  String get banner_appliedCheck => '已应用 ✓';

  @override
  String get banner_applyCoupon => '使用优惠券';

  @override
  String get banner_approx5Sec => '约 5 秒';

  @override
  String get banner_attachBusinessDocPrompt => '最后一步：请附上您的企业注册文件。';

  @override
  String get banner_attachIdDocPrompt => '最后一步：请附上您的身份证件。';

  @override
  String get banner_attachIdOrBusinessDocPrompt => '最后一步：请附上您的身份证件或企业文件。';

  @override
  String get banner_attachMcmcPrompt => '最后一步：请附上您的 MCMC 预认证证书。';

  @override
  String get banner_available => '可用';

  @override
  String get banner_backToHome => '返回首页';

  @override
  String get banner_bannerAdPlans => '横幅广告方案';

  @override
  String get banner_bannerImageRequiredMessage => '继续前请上传横幅图片。';

  @override
  String get banner_bannerImageRequiredTitle => '需要横幅图片';

  @override
  String get banner_bannerTextHeading => '横幅文字';

  @override
  String get banner_bannerTitleHint => '例如：书包冬季特卖';

  @override
  String get banner_bannerTitleLabel => '横幅标题';

  @override
  String get banner_bestValue => '超值推荐';

  @override
  String get banner_bookBannerSlot => '预订横幅位置';

  @override
  String banner_bookPlanWithPrice(String planName, String price) {
    return '预订 $planName · $price';
  }

  @override
  String get banner_businessCompany => '企业 / 公司';

  @override
  String get banner_businessGstin => '企业（GSTIN）';

  @override
  String banner_businessGstinWithName(String name) {
    return '企业（GSTIN）· $name';
  }

  @override
  String get banner_businessOrBrand => '企业或品牌';

  @override
  String get banner_buttonTextLabel => '按钮文字';

  @override
  String get banner_cancelDraft => '取消草稿';

  @override
  String get banner_cancelDraftFailedTitle => '取消草稿失败';

  @override
  String banner_cancelDraftMessage(String title, int slot) {
    return '要取消第 $slot 轮播位上的“$title”吗？这将释放未付款的草稿广告位。';
  }

  @override
  String get banner_cancelDraftTitle => '取消未付款草稿？';

  @override
  String get banner_cancelOldDraftsRetry => '取消旧草稿并重试';

  @override
  String get banner_cancelUnpaidDraft => '取消未付款草稿';

  @override
  String get banner_changeButton => '更换';

  @override
  String get banner_changeType => '更改类型';

  @override
  String get banner_checkAreaSlotAvailability => '检查区域广告位可用性';

  @override
  String get banner_checkStatus => '检查状态';

  @override
  String get banner_checkYourDetailsTitle => '请检查您的信息';

  @override
  String get banner_checkoutFailedTitle => '结账失败';

  @override
  String get banner_chooseASlide => '选择轮播位';

  @override
  String get banner_chooseAgainWhoRunning => '好的，请重新选择：谁在投放此广告？';

  @override
  String get banner_chooseDurationSlide => '选择投放时长与首页轮播位';

  @override
  String get banner_chooseNewImageOptional => '选择新图片（可选）';

  @override
  String get banner_choosePhoto => '选择照片';

  @override
  String get banner_cityWiseSlides => '按城市 · 轮播位 9–11';

  @override
  String get banner_claimRefund => '申请退款';

  @override
  String get banner_claimRefundMessage =>
      '这将为您被拒绝的横幅广告发起 Razorpay 退款并释放已预订的广告位。';

  @override
  String get banner_claimRefundTitle => '申请退款？';

  @override
  String get banner_confirmAndPayArrow => '确认并支付 →';

  @override
  String get banner_confirmAndPayTitle => '确认并支付';

  @override
  String banner_confirmLocationsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '确认 $count 个位置',
      one: '确认 1 个位置',
    );
    return '$_temp0';
  }

  @override
  String get banner_confirmRefund => '确认退款';

  @override
  String get banner_constituencyRequiredMessage => '必须填写选举 / 选区名称';

  @override
  String get banner_constituencyRequiredTitle => '需要填写选区';

  @override
  String get banner_continueToBannerArrow => '继续设置横幅 →';

  @override
  String get banner_continueToPay => '继续支付';

  @override
  String get banner_couldNotClearDraftsTitle => '无法清除草稿';

  @override
  String banner_couponAppliedMessage(String code, String amount) {
    return '已应用优惠券 $code！您节省了 $amount。';
  }

  @override
  String banner_couponAppliedSaved(String code, String amount) {
    return '已应用 $code • 节省 $amount';
  }

  @override
  String get banner_couponAppliedTitle => '优惠券已应用';

  @override
  String get banner_couponNotApplicableTitle => '优惠券不适用';

  @override
  String get banner_couponRequiredMessage => '请输入要使用的优惠券代码。';

  @override
  String get banner_couponRequiredTitle => '需要优惠券';

  @override
  String get banner_cropBannerTitle => '裁剪横幅 (2:1)';

  @override
  String get banner_customSubtitle => '上传你自己的照片或公司横幅，仅在你的手机上显示！';

  @override
  String get banner_customTitle => '自定义横幅';

  @override
  String banner_dateRange(String start, String end) {
    return '$start 至 $end';
  }

  @override
  String banner_daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count天',
      one: '1天',
    );
    return '$_temp0';
  }

  @override
  String get banner_daysUpper => '天';

  @override
  String banner_designBannerForPlan(int days) {
    return '为您的 $days 天方案设计横幅';
  }

  @override
  String get banner_digilockerAadhaarTitle => 'DigiLocker Aadhaar 验证';

  @override
  String get banner_digilockerKycTitle => 'DigiLocker KYC (PAN / Aadhaar)';

  @override
  String get banner_digilockerLaunchFailed => 'DigiLocker 启动失败';

  @override
  String get banner_digilockerNotCompleted => 'DigiLocker 验证尚未完成';

  @override
  String get banner_digilockerRequiredMessage => '请先通过 DigiLocker 验证您的 Aadhaar';

  @override
  String get banner_digilockerRequiredTitle => '需要 DigiLocker 验证';

  @override
  String get banner_digilockerUrlFailed => '获取 DigiLocker 链接失败';

  @override
  String get banner_displayOnlyInfo => '您的横幅将不带按钮显示，适合公告和品牌推广。';

  @override
  String banner_docVerifiedDigilocker(String docType) {
    return '✓ 已通过 DigiLocker 验证 $docType';
  }

  @override
  String banner_docVerifiedDigilockerMasked(String docType, String masked) {
    return '✓ 已通过 DigiLocker 验证 $docType（$masked）';
  }

  @override
  String get banner_documentRequiredMessage => '请上传您的身份证件或企业文件';

  @override
  String get banner_documentRequiredTitle => '需要上传文件';

  @override
  String banner_doneCount(int count) {
    return '完成 ($count)';
  }

  @override
  String get banner_draftCancelledMessage => '未付款的横幅广告草稿已取消，广告位已释放。';

  @override
  String get banner_draftCancelledTitle => '草稿已取消';

  @override
  String get banner_editAndResubmit => '编辑并重新提交';

  @override
  String get banner_editResubmitFree => '编辑并重新提交（免费）';

  @override
  String get banner_enter15DigitGstin => '太好了！请输入您的 15 位 GSTIN。';

  @override
  String get banner_enterBannerTitleError => '请输入横幅标题';

  @override
  String get banner_enterBusinessNameOptional => '请输入您的企业名称（可选）。';

  @override
  String get banner_enterConstituencyPrompt => '请输入选举 / 选区名称。';

  @override
  String get banner_enterConstituencyResubmit => '请输入选举 / 选区名称以重新提交 MCMC。';

  @override
  String get banner_enterCouponCode => '输入优惠券代码';

  @override
  String get banner_enterFullNamePrompt => '请输入您的全名。';

  @override
  String get banner_enterPartyPrompt => '请输入政党名称（或点击“无党派”）。';

  @override
  String get banner_enterPhoneNumber => '输入电话号码';

  @override
  String get banner_enterTitleToContinue => '请输入横幅标题以继续';

  @override
  String get banner_enterValid10DigitNumber => '请输入有效的 10 位号码';

  @override
  String get banner_enterValid15Gstin => '请输入有效的 15 位 GSTIN';

  @override
  String get banner_enterValidPhoneNumber => '请输入有效的电话号码';

  @override
  String get banner_enterWebsiteLink => '请输入您的网站链接';

  @override
  String get banner_enterWhatsappNumber => '请输入您的 WhatsApp 号码';

  @override
  String get banner_filterAll => '全部';

  @override
  String banner_foundWithName(String name) {
    return '✓ 已找到\n$name';
  }

  @override
  String banner_freeOnDate(String date) {
    return '$date 空闲';
  }

  @override
  String get banner_fullNameRequiredMessage => '必须填写全名';

  @override
  String get banner_fullNameRequiredTitle => '需要填写全名';

  @override
  String get banner_globalAllUsers => '全球（所有用户）';

  @override
  String get banner_globalSlides => '全球 · 轮播位 1–5';

  @override
  String banner_gstPercentLabel(String percent) {
    return 'GST ($percent%)';
  }

  @override
  String get banner_gstinVerificationFailed => 'GSTIN 验证失败';

  @override
  String get banner_gstinVerified => '✓ GSTIN 已验证';

  @override
  String get banner_hintAttachFile => '添加附件…';

  @override
  String get banner_hintChooseOption => '请在上方选择一个选项…';

  @override
  String get banner_hintEnterBusinessName => '输入企业名称…';

  @override
  String get banner_hintEnterConstituency => '输入选区…';

  @override
  String get banner_hintEnterFullName => '输入全名…';

  @override
  String get banner_hintEnterGstin => '输入 15 位 GSTIN…';

  @override
  String get banner_hintEnterPan => '输入 10 位 PAN…';

  @override
  String get banner_hintEnterParty => '输入政党名称…';

  @override
  String get banner_hintUseDigilocker => '请使用上方的 DigiLocker 按钮…';

  @override
  String get banner_hintVerificationComplete => '验证完成';

  @override
  String get banner_homeScreenPreview => '主屏幕预览';

  @override
  String get banner_homeSlideLabel => '首页轮播位';

  @override
  String get banner_howBannerLooks => '这是您的横幅在主屏幕上的显示效果。';

  @override
  String banner_inclGst(String amount) {
    return '含 $amount GST';
  }

  @override
  String banner_incompleteAddressMessage(String scope) {
    return '此图钉位置未检测到$scope。请稍微移动地图图钉。';
  }

  @override
  String get banner_incompleteAddressTitle => '地址不完整';

  @override
  String get banner_independent => '无党派';

  @override
  String get banner_instantCheckGstin => '使用 GSTIN 即时验证';

  @override
  String get banner_internationalBusiness => '国际企业';

  @override
  String get banner_invalidGstinMessage => '它以 2 位数的邦代码开头，例如 27。';

  @override
  String get banner_invalidGstinTitle => '此 GSTIN 格式似乎不正确';

  @override
  String get banner_invalidPanMessage => '请输入有效的 10 位 PAN（例如 ABCDE1234F）';

  @override
  String get banner_invalidPanTitle => '此 PAN 格式似乎不正确';

  @override
  String get banner_keep => '保留';

  @override
  String get banner_kycHeaderSubtitle => '由 Cashfree 提供安全保障';

  @override
  String get banner_kycHeaderTitle => 'FG Verify';

  @override
  String get banner_kycSubmittedAdminPending => '您的 KYC 信息已提交，正在等待管理员审核。';

  @override
  String get banner_kycSubmittedPending => 'KYC 已提交 · 等待审核';

  @override
  String get banner_livePreviewTapToChange => '实时预览。点击横幅可更换图片。';

  @override
  String get banner_locationDisabledMessage => '请开启 GPS / 定位服务以跳转至当前位置。';

  @override
  String get banner_locationDisabledTitle => '定位未开启';

  @override
  String banner_locationLimitMessage(int count, String scope) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此方案最多允许选择 $count 个$scope位置。',
      one: '此方案最多允许选择 1 个$scope位置。',
    );
    return '$_temp0';
  }

  @override
  String get banner_locationLimitTitle => '已达位置数量上限';

  @override
  String get banner_locationNotFoundMessage => '无法解析该地点的坐标。';

  @override
  String get banner_locationNotFoundTitle => '未找到位置';

  @override
  String get banner_locationPermissionDeniedMessage =>
      '定位权限已被拒绝。请在应用设置中开启以使用 GPS。';

  @override
  String get banner_locationRequiredMessage => '请从 Google 实时地图中至少选择 1 个位置。';

  @override
  String get banner_locationRequiredTitle => '需要位置';

  @override
  String get banner_locationWise => '按区域';

  @override
  String get banner_locked => '已锁定';

  @override
  String get banner_longerPlansCostLess => '时长越长的方案，日均费用越低。';

  @override
  String get banner_longerPlansSaveMore => '时长越长的方案每日更省钱，且能提升曝光度。';

  @override
  String get banner_manageTitle => '管理自定义横幅';

  @override
  String get banner_mcmcRequiredMessage => '请上传 MCMC 预认证文件';

  @override
  String get banner_mcmcRequiredTitle => '需要 MCMC 证书';

  @override
  String banner_metaPaidInReview(String details) {
    return '$details。已付款。我们会在横幅上线前进行审核。';
  }

  @override
  String get banner_moveMapToSelect => '移动地图以选择位置';

  @override
  String get banner_myAds => '我的广告';

  @override
  String get banner_myBanner => '我的横幅';

  @override
  String get banner_myBannerAds => '我的横幅广告';

  @override
  String get banner_myBusinessGstin => '我的企业（GSTIN）';

  @override
  String get banner_myShort => '我的';

  @override
  String get banner_myselfPanAadhaar => '本人（PAN / Aadhaar）';

  @override
  String get banner_newBadge => '新';

  @override
  String get banner_newImageSelected => '已选择新图片';

  @override
  String get banner_noAdsYet => '这里还没有广告';

  @override
  String get banner_noPlansAvailable => '暂无可用的横幅广告方案。';

  @override
  String banner_noResultsForQuery(String query) {
    return '未找到与“$query”匹配的位置。请尝试附近的城市或邮编。';
  }

  @override
  String get banner_noResultsTitle => '无结果';

  @override
  String get banner_noSlide => '未选择';

  @override
  String get banner_notEligibleForPlan => '不适用于此方案';

  @override
  String get banner_notInPlan => '不在方案内';

  @override
  String get banner_noticeTitle => '提示';

  @override
  String get banner_openDigilocker => '打开 DigiLocker';

  @override
  String get banner_panVerificationFailed => 'PAN 验证失败';

  @override
  String get banner_panVerified => '✓ PAN 已验证';

  @override
  String banner_payAndSubmit(String amount) {
    return '支付 $amount 并提交';
  }

  @override
  String get banner_paymentCancelledOrFailed => '支付已取消或失败';

  @override
  String get banner_paymentSuccessSubtitle => '您的横幅广告已提交\n管理员审核。上线后我们\n会立即通知您。';

  @override
  String get banner_paymentSuccessTitle => '支付成功！';

  @override
  String get banner_pendingAdminApprovalTitle => '等待管理员审核';

  @override
  String banner_perDayPrice(String price) {
    return '$price/天';
  }

  @override
  String get banner_permissionRequiredTitle => '需要权限';

  @override
  String banner_personalDocType(String docType) {
    return '个人（$docType）';
  }

  @override
  String get banner_personalIndividual => '个人';

  @override
  String get banner_personalLabel => '个人';

  @override
  String get banner_personalPan => '个人（PAN）';

  @override
  String banner_personalPanWithName(String name) {
    return '个人（PAN）· $name';
  }

  @override
  String get banner_phoneNumberLabel => '电话号码';

  @override
  String get banner_pickLocationsOnMap => '在 Google 实时地图上选择位置';

  @override
  String banner_pickScopeOnMap(String scope) {
    return '在 Google 地图上选择$scope';
  }

  @override
  String get banner_pincodeWiseSlides => '按邮编 · 轮播位 12–14';

  @override
  String banner_planNameAndDays(String name, int days) {
    return '$name · $days 天';
  }

  @override
  String get banner_planSubtotal => '方案小计';

  @override
  String get banner_politicalAdsClosedMessage =>
      '政治 / 选举类广告目前已关闭，仅在有效选举窗口期内开放。';

  @override
  String get banner_politicalAdsClosedTitle => '政治广告已关闭';

  @override
  String get banner_politicianOrParty => '政治人物或政党';

  @override
  String get banner_politicianPartyLabel => '政治人物 / 政党';

  @override
  String get banner_previousKycRejected => '先前的 KYC 已被拒绝';

  @override
  String banner_pricesExcludeGst(String percent) {
    return '价格不含 $percent% GST。';
  }

  @override
  String get banner_readyMessageHint => '您好，我想了解您的优惠活动';

  @override
  String get banner_readyMessageLabel => '预设消息';

  @override
  String get banner_refreshStatus => '刷新状态';

  @override
  String get banner_refundFailedTitle => '退款失败';

  @override
  String get banner_refundInitiatedMessage => '您的退款已发起，该广告位现已释放。';

  @override
  String get banner_refundInitiatedTitle => '退款已发起';

  @override
  String get banner_removeSubtitle => '恢复为默认上传卡片';

  @override
  String get banner_removeTitle => '移除横幅';

  @override
  String get banner_renewAd => '续期广告';

  @override
  String get banner_renewAndSelectSlot => '续费并选择位置';

  @override
  String get banner_renewBannerAd => '续期横幅广告';

  @override
  String get banner_replaceSubtitle => '从相册或相机选择新照片';

  @override
  String get banner_replaceTitle => '更换横幅';

  @override
  String get banner_resolvingAddress => '正在解析 Google 地图地址...';

  @override
  String get banner_resubmitFailedTitle => '重新提交失败';

  @override
  String get banner_resubmitValidDetails => '请重新提交有效信息';

  @override
  String get banner_resubmittedMessage => '您更新后的横幅广告已提交管理员审核。';

  @override
  String get banner_resubmittedTitle => '已重新提交';

  @override
  String get banner_reviewPending => '等待审核';

  @override
  String get banner_reviewStillPending => '仍在审核中';

  @override
  String get banner_reviewTag => '审核';

  @override
  String get banner_runsLabel => '投放时间';

  @override
  String banner_saveOnPlan(String amount) {
    return '此方案立省 $amount';
  }

  @override
  String get banner_scopeCityWise => '按城市';

  @override
  String get banner_scopeGlobal => '全球';

  @override
  String get banner_scopePincodeWise => '按邮编';

  @override
  String get banner_scopeStateWise => '按省份/邦';

  @override
  String banner_scopeWise(String scope) {
    return '按$scope';
  }

  @override
  String get banner_searchCountryOrCode => '搜索国家或区号';

  @override
  String get banner_searchErrorMessage => '无法定位所选地点，请尝试其他搜索词。';

  @override
  String get banner_searchErrorTitle => '搜索出错';

  @override
  String get banner_searchLocationHint => '搜索邮编、城市或省份/邦...';

  @override
  String get banner_securePaymentTrackMyAds => '安全支付 · 在我的广告中追踪';

  @override
  String banner_selectAtLeastOneScope(String scope) {
    return '请从地图上至少选择 1 个$scope以继续。';
  }

  @override
  String get banner_selectPhotoSubtitle => '仅在你的手机上显示';

  @override
  String get banner_selectPhotoTitle => '选择横幅照片';

  @override
  String get banner_selectPlanToRenew => '选择要续期的方案';

  @override
  String get banner_selectSlot => '选择广告位';

  @override
  String banner_selectedLocationsCount(int count, int max) {
    return '已选位置 ($count / 最多 $max)';
  }

  @override
  String get banner_shortDescriptionHint => '用一句话介绍您的优惠';

  @override
  String get banner_shortDescriptionLabel => '简短描述';

  @override
  String get banner_skip => '跳过';

  @override
  String banner_slideEnds(int slot, String date) {
    return '轮播位 $slot，$date 结束';
  }

  @override
  String banner_slideOnly(int slot) {
    return '轮播位 $slot';
  }

  @override
  String banner_slideOnlyLabel(int slot) {
    return '仅轮播位 $slot';
  }

  @override
  String get banner_slideRequiredMessage => '请选择一个可用的轮播位。';

  @override
  String get banner_slideRequiredTitle => '需要选择轮播位';

  @override
  String banner_slideWithTier(int slot, String tier) {
    return '轮播位 $slot · $tier';
  }

  @override
  String get banner_slotAvailabilityErrorTitle => '广告位可用性错误';

  @override
  String banner_slotsAvailableCount(int available, int total) {
    return '可用 $available / $total';
  }

  @override
  String get banner_somethingWentWrongTitle => '出错了';

  @override
  String get banner_sponsoredBadge => '赞助';

  @override
  String get banner_startDateLabel => '开始日期';

  @override
  String banner_startsOn(String date) {
    return '$date 开始';
  }

  @override
  String get banner_statClicks => '点击量';

  @override
  String get banner_statTaps => '轻触次数';

  @override
  String get banner_statViews => '浏览量';

  @override
  String get banner_stateWiseSlides => '按省份/邦 · 轮播位 6–8';

  @override
  String get banner_statusCheckFailed => '状态检查失败';

  @override
  String get banner_statusExpired => '已过期';

  @override
  String get banner_statusInReview => '审核中';

  @override
  String get banner_statusLive => '已上线';

  @override
  String get banner_statusPaymentDue => '待付款';

  @override
  String get banner_statusPendingReview => '状态：待审核';

  @override
  String get banner_statusRefunded => '已退款';

  @override
  String get banner_statusRejected => '已拒绝';

  @override
  String get banner_statusViewsClicks => '状态、浏览量和点击量';

  @override
  String get banner_stepBanner => '横幅';

  @override
  String get banner_stepPlan => '方案';

  @override
  String get banner_stepSlot => '位置';

  @override
  String get banner_submissionFailed => '提交失败';

  @override
  String get banner_submitForApproval => '提交审核';

  @override
  String get banner_submittedForReview => '已提交审核';

  @override
  String get banner_takePhoto => '拍照';

  @override
  String get banner_takesAboutOneMin => '在聊天中大约需要 1 分钟';

  @override
  String banner_tapAboveSelectLocations(String scope) {
    return '点击上方从 Google 实时地图中选择一个或多个 $scope 位置。';
  }

  @override
  String get banner_tapAddToSelect => '点击“添加”以选择 1 个或多个位置';

  @override
  String get banner_tapAvailableSlideBelow => '点击下方可用的轮播位';

  @override
  String get banner_targetUrlOptional => '目标网址（可选）';

  @override
  String get banner_titleLabel => '标题';

  @override
  String get banner_totalPayable => '应付总额';

  @override
  String get banner_unableToLoadBanners => '无法加载横幅广告';

  @override
  String get banner_unpaidDraftsLimitMessage =>
      '您有 2 个未支付的旧横幅草稿占用了广告位。是否取消这些草稿并继续当前横幅？';

  @override
  String get banner_unpaidDraftsLimitTitle => '未支付草稿已达上限';

  @override
  String get banner_uploadCertificate => '上传证书';

  @override
  String get banner_usePersonalDigilocker => '改用个人 DigiLocker';

  @override
  String get banner_verifiedAdvertiser => '已认证广告主';

  @override
  String get banner_verifiedAdvertiserTitle => '已认证广告主';

  @override
  String get banner_verifiedViaChat => '✓ 已通过聊天认证';

  @override
  String get banner_verifyAadhaarDigilocker =>
      '通过 DigiLocker 验证您的 Aadhaar。点击下方的“Verify with DigiLocker”——完成后我们将自动继续。';

  @override
  String get banner_verifyFirst => '先进行认证';

  @override
  String get banner_verifyInChat => '在聊天中认证';

  @override
  String get banner_verifyPanAadhaarDigilocker =>
      '通过 DigiLocker 验证您的 PAN 或 Aadhaar。点击下方的“Verify with DigiLocker”——完成后我们将自动验证您的账号。';

  @override
  String get banner_verifyPromptIntro => '您好！在预订横幅广告之前，我将先问您 2–3 个简单问题。';

  @override
  String get banner_verifyWithDigilocker => '使用 DigiLocker 验证';

  @override
  String get banner_viewInMyAds => '在“我的广告”中查看';

  @override
  String get banner_viewPlans => '查看方案';

  @override
  String get banner_weAddHttps => '我们会自动为您添加 https://。';

  @override
  String get banner_websiteLinkLabel => '网站链接';

  @override
  String get banner_whatsappNumberLabel => 'WhatsApp 号码';

  @override
  String get banner_whenSomeoneTaps => '当有人点击横幅时';

  @override
  String get banner_whoIsRunningAd => '您好！谁在投放此广告？';

  @override
  String banner_yourBannerHomeSlide(int slot) {
    return '您的横幅 · 首页第 $slot 位';
  }

  @override
  String get call_accept => '接听';

  @override
  String get call_addParticipantSubtitle => '选择联系人以切换为群组通话';

  @override
  String get call_addParticipantTitle => '添加到通话';

  @override
  String get call_addPerson => '添加成员';

  @override
  String get call_allContacts => '所有联系人';

  @override
  String get call_allowAccess => '允许访问';

  @override
  String get call_alreadyInCall => '您已在通话中';

  @override
  String get call_answer => '接听';

  @override
  String get call_audioCallBrand => 'FG TRACKER 语音通话';

  @override
  String get call_audioOutput => '音频输出';

  @override
  String get call_callAgain => '重新拨打';

  @override
  String get call_callBack => '回拨';

  @override
  String get call_callFrom => '来电自';

  @override
  String get call_callIdNotFound => '未找到通话ID';

  @override
  String get call_callInformation => '通话信息';

  @override
  String get call_callLinkReady => '您的通话链接已就绪';

  @override
  String get call_callSummary => '通话摘要';

  @override
  String get call_caller => '呼叫者';

  @override
  String call_callerAndOthers(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name 及另外 $count 人',
      one: '$name 及另外 1 人',
      zero: '$name',
    );
    return '$_temp0';
  }

  @override
  String call_callsDeleteFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '无法删除 $count 条通话。请重试。',
      one: '无法删除 1 条通话。请重试。',
    );
    return '$_temp0';
  }

  @override
  String call_callsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已删除 $count 条通话记录',
      one: '已删除 1 条通话记录',
    );
    return '$_temp0';
  }

  @override
  String get call_camera => '相机';

  @override
  String get call_cameraMicRequired => '需要相机或麦克风权限';

  @override
  String get call_cameraOff => '相机已关闭';

  @override
  String get call_cameraOn => '相机已开启';

  @override
  String get call_cameraUnavailable => '相机访问目前不可用，请稍后重试。';

  @override
  String get call_cannotReachCallServer => '无法连接到通话服务器，请检查网络。';

  @override
  String get call_chatFallback => '聊天';

  @override
  String get call_closeFullScreen => '退出全屏';

  @override
  String get call_communicationUnavailable => '无法与该用户通信';

  @override
  String get call_connectingProgress => '正在连接…';

  @override
  String get call_connectionTimeout => '连接超时';

  @override
  String get call_contactInformation => '联系人信息';

  @override
  String get call_contactsAccessBannerMessage => '轻松查找并致电您的团队成员。';

  @override
  String get call_contactsAccessBannerTitle => '请允许我们访问您的通讯录';

  @override
  String get call_contactsAccessMessage =>
      '我们需要访问您的通讯录以显示谁在使用 FG Tracker，并方便您向其呼叫或发送邀请。';

  @override
  String get call_contactsAccessTitle => '允许访问通讯录';

  @override
  String get call_copyCallLinkAction => '复制链接';

  @override
  String get call_createCallLinkSubtitle => '分享链接以便任何人加入此通话';

  @override
  String get call_createCallLinkTitle => '创建通话链接';

  @override
  String get call_decline => '拒绝';

  @override
  String get call_deleteCallsMessage => '这些记录将从您的通话历史中移除。';

  @override
  String call_deleteCallsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '删除 $count 条通话？',
      one: '删除 1 条通话？',
    );
    return '$_temp0';
  }

  @override
  String get call_deleteHistoryMessage => '确定要删除此通话记录吗？';

  @override
  String get call_deleteHistoryTitle => '删除通话记录';

  @override
  String call_deleteSelectedMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '确定要删除选中的这 $count 条通话记录吗？',
      one: '确定要删除此选定的通话记录吗？',
    );
    return '$_temp0';
  }

  @override
  String get call_deleteSelectedTitle => '删除选中的通话';

  @override
  String call_deleteWithCount(int count) {
    return '删除 ($count)';
  }

  @override
  String call_durHr(int hours) {
    return '$hours 小时';
  }

  @override
  String call_durHrMin(int hours, int minutes) {
    return '$hours 小时 $minutes 分钟';
  }

  @override
  String call_durMin(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String call_durMinSec(int minutes, int seconds) {
    return '$minutes 分钟 $seconds 秒';
  }

  @override
  String call_durSec(int seconds) {
    return '$seconds 秒';
  }

  @override
  String call_durShortHr(int hours) {
    return '$hours小时';
  }

  @override
  String call_durShortHrMin(int hours, int minutes) {
    return '$hours小时 $minutes分';
  }

  @override
  String call_durShortMin(int minutes) {
    return '$minutes分';
  }

  @override
  String call_durShortMinSec(int minutes, int seconds) {
    return '$minutes分 $seconds秒';
  }

  @override
  String call_durShortSec(int seconds) {
    return '$seconds秒';
  }

  @override
  String get call_duration => '时长';

  @override
  String call_durationValue(String duration) {
    return '时长：$duration';
  }

  @override
  String get call_e2eeDialogBody => '此通话中的音频和视频在参与者之间通过 DTLS-SRTP 加密保护。';

  @override
  String get call_e2eeDialogTitle => '端到端加密';

  @override
  String get call_earpiece => '听筒';

  @override
  String get call_end => '结束';

  @override
  String get call_endAndAccept => '结束并接听';

  @override
  String get call_endCall => '结束通话';

  @override
  String get call_endConnectionLost => '连接已断开';

  @override
  String get call_endDeclined => '通话被拒绝';

  @override
  String get call_endNoAnswer => '无人接听';

  @override
  String get call_endUnavailable => '无法接通';

  @override
  String get call_ended => '结束时间';

  @override
  String get call_enterNumber => '输入号码';

  @override
  String get call_enterPhoneNumber => '请输入电话号码';

  @override
  String get call_entryDeleteFailed => '删除通话记录失败';

  @override
  String call_entryDeleteFailedError(String error) {
    return '删除通话记录失败：$error';
  }

  @override
  String get call_entryDeleted => '通话记录已删除';

  @override
  String get call_everyoneInCall => '所有人均已在通话中';

  @override
  String get call_failedTitle => '通话失败';

  @override
  String get call_feedbackSubmitted => '感谢您的反馈';

  @override
  String get call_goodConnection => '连接良好';

  @override
  String get call_groupBadge => '群组';

  @override
  String get call_groupCallComingSoon => '群组通话即将推出';

  @override
  String get call_groupCallInitFailed => '无法初始化群组通话';

  @override
  String get call_groupCallStartFailed => '无法发起群组通话，请重试。';

  @override
  String get call_groupInformation => '群组信息';

  @override
  String call_groupWithId(String id) {
    return '群组 $id';
  }

  @override
  String get call_headphones => '耳机';

  @override
  String call_historyCancelled(String callType) {
    return '已取消的 $callType';
  }

  @override
  String get call_historyClearFailed => '清除通话记录失败';

  @override
  String call_historyClearFailedError(String error) {
    return '清除通话记录失败：$error';
  }

  @override
  String get call_historyCleared => '所有通话记录已清除';

  @override
  String call_historyIncoming(String callType) {
    return '呼入 $callType';
  }

  @override
  String call_historyMissed(String callType) {
    return '未接 $callType';
  }

  @override
  String call_historyOutgoing(String callType) {
    return '呼出 $callType';
  }

  @override
  String call_historyRejected(String callType) {
    return '已拒绝 $callType';
  }

  @override
  String get call_inCall => '通话中';

  @override
  String call_inCallWithGroup(String groupName) {
    return '通话中 · $groupName';
  }

  @override
  String call_inThisCall(int count) {
    return '通话中 ($count)';
  }

  @override
  String get call_incomingAudio => '语音来电';

  @override
  String get call_incomingCallChannelName => '来电';

  @override
  String get call_incomingGroupAudio => '群组语音来电';

  @override
  String get call_incomingGroupVideo => '群组视频来电';

  @override
  String get call_incomingVideo => '视频来电';

  @override
  String get call_infoDescription => '描述';

  @override
  String get call_infoEmail => '电子邮件';

  @override
  String get call_infoGroupCode => '群组代码';

  @override
  String get call_infoGroupName => '群组名称';

  @override
  String get call_infoMobile => '手机';

  @override
  String get call_infoTotalMembers => '总成员数';

  @override
  String get call_invite => '邀请';

  @override
  String call_inviteSelected(int count) {
    return '添加 ($count)';
  }

  @override
  String get call_inviteToApp => '邀请加入 FG Tracker';

  @override
  String get call_isCallingYou => '正在呼叫你…';

  @override
  String get call_isVideoCallingYou => '正在邀请你视频通话…';

  @override
  String get call_join => '加入';

  @override
  String get call_joinCallLinkAction => '加入通话';

  @override
  String get call_joinOnAnswer => '接听后立即加入';

  @override
  String get call_kindAudio => '语音通话';

  @override
  String get call_kindCall => '通话';

  @override
  String get call_kindGroupAudio => '群组语音通话';

  @override
  String get call_kindGroupCall => '群组通话';

  @override
  String call_kindGroupOther(String kind) {
    return '群组 $kind 通话';
  }

  @override
  String get call_kindGroupVideo => '群组视频通话';

  @override
  String call_kindOther(String kind) {
    return '$kind 通话';
  }

  @override
  String get call_kindVideo => '视频通话';

  @override
  String get call_loadDetailFailed => '加载通话详情失败';

  @override
  String get call_loadMore => '加载更多';

  @override
  String get call_loadRecentFailed => '加载最近通话失败';

  @override
  String get call_loginToCall => '请先登录后再拨打电话';

  @override
  String call_membersInCall(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 位成员在此通话中',
      one: '1 位成员在此通话中',
    );
    return '$_temp0';
  }

  @override
  String get call_message => '消息';

  @override
  String get call_micActive => '麦克风处于活动状态';

  @override
  String get call_missedCall => '未接来电';

  @override
  String get call_missedCallChannelName => '未接来电';

  @override
  String get call_missedCallNotification => '未接来电';

  @override
  String get call_more => '更多';

  @override
  String get call_mute => '静音';

  @override
  String get call_muted => '已静音';

  @override
  String call_nameYou(String name) {
    return '$name（您）';
  }

  @override
  String get call_noActiveParticipants => '无活跃参与者';

  @override
  String get call_noContactsMatch => '没有匹配的联系人';

  @override
  String get call_noContactsToAdd => '没有可添加的联系人';

  @override
  String get call_noGroupsFound => '未找到群组';

  @override
  String get call_noGroupsYet => '暂无群组';

  @override
  String get call_noNameGroup => '未命名群组';

  @override
  String get call_noRecentCalls => '无最近通话';

  @override
  String get call_noRecentMatch => '没有匹配的最近通话';

  @override
  String get call_noRecentYet => '暂无最近通话';

  @override
  String get call_noRegisteredContacts => '未找到已注册的联系人';

  @override
  String get call_notInContacts => '此号码不在您的联系人中';

  @override
  String call_notInThisCall(int count) {
    return '未在通话中 ($count)';
  }

  @override
  String get call_notReady => '通话未就绪';

  @override
  String get call_notificationPermissionRationale => '用于显示来电。';

  @override
  String get call_notificationPermissionSettings => '在设置中启用通知。';

  @override
  String get call_notificationPermissionTitle => '通知权限';

  @override
  String get call_notify => '通知';

  @override
  String get call_notifyFailed => '通知失败';

  @override
  String get call_notifySent => '通知已发送';

  @override
  String get call_onAnotherCall => '正在通话中';

  @override
  String get call_onHold => '通话保持中';

  @override
  String get call_ongoingChannelDescription => '保持通话和屏幕共享';

  @override
  String get call_ongoingChannelName => '正在通话';

  @override
  String get call_otherAlreadySharing => '对方已经在共享屏幕';

  @override
  String get call_otherStartingVideo => '对方正在开启视频';

  @override
  String get call_participant => '参与者';

  @override
  String get call_participants => '参与者';

  @override
  String get call_permAnswerReadyBody => '现在允许使用麦克风，这样即使在锁屏界面也能接听电话。';

  @override
  String get call_permAnswerReadyTitle => '随时准备接听电话';

  @override
  String get call_permCameraBlockedBody =>
      'FG Tracker 的摄像头权限已关闭。现在发起语音通话，或在设置中开启摄像头。';

  @override
  String get call_permCameraMidCallBody => '摄像头权限已关闭。请在设置中开启摄像头以共享视频。通话将继续。';

  @override
  String get call_permCameraOffChip => '摄像头已关闭 · 允许';

  @override
  String get call_permCameraTitle => '摄像头已关闭';

  @override
  String get call_permMicBlockedBody =>
      'FG Tracker 的麦克风权限已关闭。请打开设置，开启麦克风，然后返回继续。';

  @override
  String get call_permMicBody => '对方需要听到你的声音。请允许使用麦克风以拨打和接听电话。';

  @override
  String get call_permMicNeededToAnswer => '接听电话需要麦克风权限';

  @override
  String get call_permMicTitle => '允许使用麦克风';

  @override
  String get call_permRingBanner => '来电可能不会响铃';

  @override
  String get call_permVoiceInstead => '改为发起语音通话';

  @override
  String call_personIsSharing(String name) {
    return '$name 正在共享';
  }

  @override
  String call_personSharingScreen(String name) {
    return '$name 正在共享屏幕';
  }

  @override
  String get call_phone => '电话';

  @override
  String get call_pleaseWait => '请稍候';

  @override
  String get call_poorConnection => '网络连接较差';

  @override
  String get call_poorConnectionTip => '网络连接较差。关闭摄像头可让声音更清晰。';

  @override
  String get call_privacyTitle => '通话隐私';

  @override
  String get call_protectIpSubtitle => '通过 FG Tracker 服务器中继通话以隐藏您的 IP 地址';

  @override
  String get call_protectIpTitle => '在通话中保护 IP 地址';

  @override
  String get call_rateCallQuality => '通话质量如何？';

  @override
  String get call_recentCalls => '最近通话';

  @override
  String call_remoteMuted(String name) {
    return '$name 已静音';
  }

  @override
  String get call_remoteOnHold => '通话保持中';

  @override
  String get call_resetZoom => '重置缩放';

  @override
  String get call_returnToCall => '返回通话';

  @override
  String get call_screenBeingShared => '正在共享屏幕';

  @override
  String get call_screenShareChannelDescription => '活跃屏幕共享会话通知';

  @override
  String get call_screenShareChannelName => '屏幕共享服务';

  @override
  String get call_screenSharePermissionDenied => '屏幕共享权限被拒绝';

  @override
  String get call_screenShareStartFailed => '无法启动屏幕共享';

  @override
  String get call_screenShareStopped => '屏幕共享已停止';

  @override
  String get call_screenSharingTitle => '屏幕共享';

  @override
  String call_screenVisibleToName(String name) {
    return '$name 可以看到您的屏幕';
  }

  @override
  String get call_screenVisibleToOther => '对方可以看到您的屏幕';

  @override
  String get call_searchContactsHint => '搜索联系人';

  @override
  String get call_searchHint => '搜索联系人或群组';

  @override
  String get call_sectionLastWeek => '上周';

  @override
  String get call_sectionOlder => '更早';

  @override
  String get call_sectionThisWeek => '本周';

  @override
  String get call_secureCallLabel => 'FG Tracker 通话';

  @override
  String get call_selectAll => '全选';

  @override
  String call_selectedCount(int count) {
    return '已选择 $count 项';
  }

  @override
  String get call_selectedDeleteFailed => '删除选中的通话失败';

  @override
  String call_selectedDeleteFailedError(String error) {
    return '删除选中的通话失败：$error';
  }

  @override
  String get call_selectedDeleted => '已删除选中的通话';

  @override
  String get call_selfCallWarning => '您不能拨打自己的号码。';

  @override
  String get call_sessionConnectFailed => '连接通话会话失败';

  @override
  String get call_shareCallLinkAction => '分享链接';

  @override
  String get call_shareScreen => '共享屏幕';

  @override
  String get call_shareScreenShort => '共享';

  @override
  String call_sharingInGroupTapReturn(String groupName) {
    return '在 $groupName 中共享 • 点击返回通话';
  }

  @override
  String get call_sharingYourScreen => '正在共享您的屏幕';

  @override
  String get call_silenceUnknownSubtitle => '将联系人和群组之外的来电静音';

  @override
  String get call_silenceUnknownTitle => '静音未知来电';

  @override
  String get call_someone => '某人';

  @override
  String get call_speaker => '扬声器';

  @override
  String get call_started => '开始时间';

  @override
  String get call_startingScreenShare => '正在启动屏幕共享…';

  @override
  String get call_statusBusy => '占线';

  @override
  String get call_statusCalling => '正在呼叫';

  @override
  String get call_statusCancelled => '已取消';

  @override
  String get call_statusCompleted => '已完成';

  @override
  String get call_statusConnected => '已连接';

  @override
  String get call_statusConnecting => '正在连接';

  @override
  String get call_statusDeclined => '已拒绝';

  @override
  String get call_statusJoined => '已加入';

  @override
  String get call_statusMissed => '未接';

  @override
  String get call_statusReconnecting => '正在重新连接';

  @override
  String get call_statusRinging => '响铃中';

  @override
  String get call_statusVideoConnecting => '正在连接视频';

  @override
  String get call_stop => '停止';

  @override
  String get call_stopSharing => '停止共享';

  @override
  String get call_subtitle => '音频 / 视频通话';

  @override
  String get call_swipeUpToAnswer => '上滑接听';

  @override
  String get call_switch => '切换';

  @override
  String get call_switchCameraFailed => '无法切换相机';

  @override
  String get call_switchToVideoToShare => '切换到视频通话以共享屏幕';

  @override
  String get call_tabContacts => '联系人';

  @override
  String get call_tabGroups => '群组';

  @override
  String get call_tabRecent => '最近';

  @override
  String get call_tapNotifyToInvite => '点击通知以邀请';

  @override
  String get call_tapStartBroadcastHint => '如果出现系统提示，请点击“开始直播”';

  @override
  String get call_title => '通话';

  @override
  String call_todayAt(String value) {
    return '今天 $value';
  }

  @override
  String get call_total => '总计';

  @override
  String get call_turnOnVideo => '开启视频';

  @override
  String get call_unableToCallContact => '无法呼叫此联系人';

  @override
  String get call_unableToMakeCall => '无法拨打电话';

  @override
  String get call_unableToOpenChat => '无法为此联系人打开聊天';

  @override
  String get call_unableToShareScreen => '无法共享屏幕';

  @override
  String get call_unavailableTitle => '通话不可用';

  @override
  String get call_unexpectedResponse => '服务器返回异常响应';

  @override
  String get call_unknown => '未知';

  @override
  String get call_unknownGroup => '未知群组';

  @override
  String get call_unknownUser => '未知用户';

  @override
  String get call_unmute => '取消静音';

  @override
  String get call_unselectAll => '取消全选';

  @override
  String get call_user => '用户';

  @override
  String get call_userNotFound => '未找到用户';

  @override
  String call_userWithId(String id) {
    return '用户 $id';
  }

  @override
  String get call_video => '视频';

  @override
  String get call_videoCallBrand => 'FG TRACKER 视频通话';

  @override
  String get call_videoPaused => '视频已暂停';

  @override
  String call_videoUpgradeRequestTitle(String name) {
    return '$name 想要切换到视频通话';
  }

  @override
  String get call_videoUpgradeSwitchAction => '切换';

  @override
  String call_waitingCall(String name) {
    return '$name 来电…';
  }

  @override
  String get call_waitingForBroadcast => '等待开始直播';

  @override
  String get call_waitingForBroadcastMessage => '请在系统弹窗中点击“开始直播”以共享屏幕。';

  @override
  String get call_waitingForMedia => '正在等待媒体流...';

  @override
  String get call_wired => '有线';

  @override
  String get call_yesDelete => '是，删除';

  @override
  String call_yesterdayAt(String value) {
    return '昨天 $value';
  }

  @override
  String get call_youAreSharing => '您正在共享';

  @override
  String get call_youAreSharingScreen => '您正在共享屏幕';

  @override
  String get call_zoomIn => '放大';

  @override
  String get call_zoomOut => '缩小';

  @override
  String get chatList_allChats => '所有聊天';

  @override
  String get chatList_allContacts => '所有联系人';

  @override
  String get chatList_allowAccess => '允许访问';

  @override
  String get chatList_allowContactsBody =>
      '我们需要访问您的通讯录以显示谁在使用 FG Tracker，并方便您发起聊天或发送邀请。';

  @override
  String get chatList_allowContactsTitle => '允许访问通讯录';

  @override
  String get chatList_archiveChat => '归档聊天';

  @override
  String get chatList_archived => '已归档';

  @override
  String get chatList_archivedChatsSubtitle => '您的隐藏会话';

  @override
  String get chatList_archivedChatsTitle => '已归档聊天';

  @override
  String chatList_archivedCount(int count) {
    return '已归档 ($count)';
  }

  @override
  String get chatList_block => '屏蔽';

  @override
  String get chatList_blockFailed => '无法屏蔽用户';

  @override
  String chatList_blockName(String name) {
    return '屏蔽 $name';
  }

  @override
  String get chatList_blockUser => '屏蔽用户';

  @override
  String get chatList_blockUserConfirm => '确定要屏蔽此用户吗？';

  @override
  String get chatList_blocked => '已屏蔽';

  @override
  String get chatList_chatCleared => '聊天已清空';

  @override
  String get chatList_chooseContactToShare => '选择要在聊天中分享的联系人。';

  @override
  String get chatList_clear => '清空';

  @override
  String get chatList_clearChat => '清空聊天';

  @override
  String get chatList_clearChatConfirm => '删除与此用户的所有消息吗？';

  @override
  String get chatList_clearChatFailed => '无法清空聊天';

  @override
  String get chatList_clearSearch => '清除搜索';

  @override
  String get chatList_contactAndInfo => '联系人与信息';

  @override
  String get chatList_contactPermissionNeededMsg => '在聊天中共享联系人需要通讯录权限。';

  @override
  String chatList_contactsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个联系人',
      one: '1 个联系人',
    );
    return '$_temp0';
  }

  @override
  String chatList_contactsLoadFailed(String error) {
    return '加载联系人失败：$error';
  }

  @override
  String get chatList_contactsPermissionNeeded => '需要通讯录权限';

  @override
  String get chatList_contactsWillAppear => '您的联系人将在就绪后显示在此处。';

  @override
  String chatList_daysShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天',
      one: '1 天',
    );
    return '$_temp0';
  }

  @override
  String get chatList_deactivated => '已停用';

  @override
  String get chatList_defaultAbout => '您好！我正在使用 FG Tracker';

  @override
  String get chatList_deleteChat => '删除聊天';

  @override
  String get chatList_deleteChatConfirm => '从聊天列表中删除此会话吗？';

  @override
  String get chatList_forwardFailed => '无法转发消息。';

  @override
  String get chatList_forwardListLoadFailed => '无法加载转发列表。';

  @override
  String get chatList_forwardTo => '转发至...';

  @override
  String get chatList_forwarded => '已转发';

  @override
  String get chatList_groupChatFallback => '群聊';

  @override
  String get chatList_groupDeactivatedBanner => '该群组已被管理员停用';

  @override
  String get chatList_groupFallback => '群组';

  @override
  String get chatList_howToAllow => '如何允许';

  @override
  String get chatList_howToAllowStep1 => '点击“允许访问”以打开设置';

  @override
  String get chatList_howToAllowStep2 => '点击“权限”';

  @override
  String get chatList_howToAllowStep3 => '选择“通讯录”';

  @override
  String get chatList_howToAllowStep4 => '选择“允许”，然后返回应用';

  @override
  String get chatList_invite => '邀请';

  @override
  String get chatList_inviteChooseHow => '选择发送邀请的方式';

  @override
  String chatList_inviteMessage(
      String name, String playStoreLink, String appStoreLink) {
    return '您好 $name！快来 FG Tracker 加入我吧。\n\nAndroid 下载：$playStoreLink\n\niOS 下载：$appStoreLink';
  }

  @override
  String get chatList_inviteMoreApps => '更多应用';

  @override
  String chatList_inviteName(String name) {
    return '邀请 $name';
  }

  @override
  String get chatList_inviteViaMessage => '短信';

  @override
  String get chatList_locationHidden => '位置已隐藏';

  @override
  String chatList_manyTyping(String name1, String name2, int count) {
    return '$name1、$name2 等 $count 人正在输入...';
  }

  @override
  String get chatList_markAsRead => '标为已读';

  @override
  String get chatList_markAsUnread => '标为未读';

  @override
  String get chatList_mediaLinksDocs => '媒体、链接和文档';

  @override
  String get chatList_memberFallback => '成员';

  @override
  String get chatList_messageDeleted => '此消息已删除';

  @override
  String get chatList_messageForwarded => '消息已转发';

  @override
  String get chatList_messageIdMissing => '缺少消息ID。';

  @override
  String chatList_minutesShort(int count) {
    return '$count 分钟';
  }

  @override
  String get chatList_mute1Hour => '1 小时';

  @override
  String get chatList_mute8Hours => '8 小时';

  @override
  String get chatList_muteAlways => '直到我手动开启';

  @override
  String get chatList_muteSubtitle => '选择暂停接收通知的时间。';

  @override
  String get chatList_muteTitle => '静音通知';

  @override
  String get chatList_muteUntilTomorrow => '直到明天';

  @override
  String get chatList_newChat => '新聊天';

  @override
  String get chatList_newChatSectionContacts => '发起新聊天（联系人）';

  @override
  String get chatList_newChatSectionInvite => '邀请加入聊天（未注册联系人）';

  @override
  String get chatList_noArchivedChats => '没有已归档的聊天';

  @override
  String get chatList_noArchivedChatsSubtitle => '已归档的会话将在此显示。';

  @override
  String get chatList_noChatsFound => '未找到聊天';

  @override
  String get chatList_noChatsSubtitle => '您的私聊消息将在此显示。';

  @override
  String get chatList_noContactsAvailable => '无可用联系人';

  @override
  String get chatList_noContactsFound => '未找到联系人';

  @override
  String get chatList_noGroupsAvailable => '没有可用的群组';

  @override
  String get chatList_noGroupsFound => '未找到群组';

  @override
  String get chatList_noMediaYet => '暂无共享媒体';

  @override
  String get chatList_noMessagesYet => '暂无消息';

  @override
  String get chatList_noPeopleOrGroups => '未找到人员或群组';

  @override
  String chatList_noResultsFor(String query) {
    return '未找到与“$query”相关的结果';
  }

  @override
  String chatList_noResultsForQuery(String query) {
    return '没有关于“$query”的结果';
  }

  @override
  String get chatList_noTrackerContacts => '未找到活跃的追踪联系人';

  @override
  String get chatList_offlineNotSaved => '您处于离线状态。更改未保存，请重试。';

  @override
  String chatList_oneTyping(String name) {
    return '$name 正在输入...';
  }

  @override
  String get chatList_openSettings => '打开设置';

  @override
  String get chatList_pinChat => '置顶聊天';

  @override
  String get chatList_pinnedChats => '置顶聊天';

  @override
  String get chatList_pleaseTryAgain => '请重试。';

  @override
  String get chatList_profileCall => '通话';

  @override
  String get chatList_profileMessage => '消息';

  @override
  String get chatList_profileNotFound => '未找到个人资料';

  @override
  String get chatList_profileVideoCall => '视频通话';

  @override
  String get chatList_quickCommSubtitle => '即时连接您的团队';

  @override
  String get chatList_quickCommTitle => '快捷沟通';

  @override
  String get chatList_quickGroups => '群组';

  @override
  String get chatList_quickGroupsSub => '团队群聊';

  @override
  String get chatList_quickSafeZone => '安全区域';

  @override
  String get chatList_quickSafeZoneSub => '安全与警报';

  @override
  String get chatList_quickTracking => '追踪';

  @override
  String get chatList_quickTrackingSub => '实时位置';

  @override
  String get chatList_quickWalkie => '对讲';

  @override
  String get chatList_quickWalkieSub => '一键对讲';

  @override
  String get chatList_searchByNameOrNumber => '按姓名或号码搜索...';

  @override
  String get chatList_searchGroupsHint => '搜索群组...';

  @override
  String get chatList_searchHint => '搜索聊天或消息...';

  @override
  String get chatList_searchHintShort => '搜索...';

  @override
  String get chatList_searchNameOrNumber => '搜索姓名或号码';

  @override
  String get chatList_searchResults => '搜索结果';

  @override
  String get chatList_sectionGroups => '群组';

  @override
  String get chatList_sectionMyContacts => '我的联系人';

  @override
  String get chatList_sectionOtherContacts => '其他联系人';

  @override
  String get chatList_sectionRecentChats => '最近聊天';

  @override
  String get chatList_selectDestination => '选择目标';

  @override
  String get chatList_selectDestinationMsg => '请选择至少一个人或群组。';

  @override
  String chatList_selectedCount(int count) {
    return '已选择 $count 项';
  }

  @override
  String get chatList_shareContactTitle => '分享联系人';

  @override
  String chatList_shareMenuFailed(String error) {
    return '无法打开分享菜单：$error';
  }

  @override
  String get chatList_smsOpenFailed => '无法打开短信应用';

  @override
  String get chatList_someone => '某人';

  @override
  String get chatList_startConversation => '发起会话';

  @override
  String get chatList_subtitle => '与您的团队保持联系';

  @override
  String get chatList_telegramOpenFailed => '无法打开 Telegram';

  @override
  String get chatList_title => '聊天';

  @override
  String get chatList_tryAnotherNameOrNumber => '请尝试搜索其他姓名或电话号码。';

  @override
  String get chatList_tryDifferentSearch => '请尝试用其他名称或消息内容搜索。';

  @override
  String chatList_twoTyping(String name1, String name2) {
    return '$name1、$name2 正在输入...';
  }

  @override
  String get chatList_typing => '正在输入...';

  @override
  String get chatList_unableToCallContact => '无法呼叫此联系人';

  @override
  String get chatList_unableToLoadContacts => '无法加载联系人';

  @override
  String get chatList_unarchiveChat => '取消归档聊天';

  @override
  String get chatList_unblock => '解除屏蔽';

  @override
  String get chatList_unblockFailed => '无法解除屏蔽用户';

  @override
  String chatList_unblockName(String name) {
    return '解除屏蔽 $name';
  }

  @override
  String get chatList_unblockUser => '解除屏蔽用户';

  @override
  String get chatList_unblockUserConfirm => '确定要解除屏蔽此用户吗？';

  @override
  String get chatList_unknown => '未知';

  @override
  String get chatList_unknownUser => '未知用户';

  @override
  String get chatList_unnamedContact => '未命名联系人';

  @override
  String get chatList_unpinChat => '取消置顶';

  @override
  String chatList_unreadMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条未读消息',
      one: '1 条未读消息',
    );
    return '$_temp0';
  }

  @override
  String get chatList_updateFailed => '无法更新聊天，请重试。';

  @override
  String get chatList_userFallback => '用户';

  @override
  String get chatList_userNotFound => '未找到用户';

  @override
  String get chatList_viewArchived => '查看已归档的会话';

  @override
  String get chatList_whatsappOpenFailed => '无法打开 WhatsApp';

  @override
  String get chatList_yourContacts => '您的通讯录';

  @override
  String chatSys_actorAdded(String actor, String target) {
    return '$actor 添加了 $target';
  }

  @override
  String chatSys_actorAddedTo(String actor, String group, String target) {
    return '$actor 将 $target 添加到 $group';
  }

  @override
  String chatSys_actorAddedYou(String actor) {
    return '$actor 添加了你';
  }

  @override
  String chatSys_actorChangedDesc(String actor) {
    return '$actor 更改了群组简介';
  }

  @override
  String chatSys_actorChangedIcon(String actor) {
    return '$actor 更改了此群组的图标';
  }

  @override
  String chatSys_actorDismissedAdmin(String actor, String target) {
    return '$actor 取消了 $target 的管理员身份';
  }

  @override
  String chatSys_actorDismissedAdminIn(
      String actor, String group, String target) {
    return '$actor 取消了 $target 在 $group 的管理员身份';
  }

  @override
  String chatSys_actorMadeAdmin(String actor, String target) {
    return '$actor 将 $target 设为管理员';
  }

  @override
  String chatSys_actorMadeAdminIn(String actor, String group, String target) {
    return '$actor 将 $target 设为 $group 的管理员';
  }

  @override
  String chatSys_actorRemoved(String actor, String target) {
    return '$actor 移除了 $target';
  }

  @override
  String chatSys_actorRemovedFrom(String actor, String group, String target) {
    return '$actor 将 $target 移出 $group';
  }

  @override
  String chatSys_actorRenamed(String actor) {
    return '$actor 更改了群组名称';
  }

  @override
  String chatSys_actorRenamedTo(String actor, String name) {
    return '$actor 将群组名称改为\"$name\"';
  }

  @override
  String chatSys_actorSetAdminsOnly(String actor) {
    return '$actor 更改了群组设置：仅管理员可在此群组发送消息';
  }

  @override
  String chatSys_actorSetAllCanSend(String actor) {
    return '$actor 更改了群组设置：所有成员均可在此群组发送消息';
  }

  @override
  String get chatSys_callBack => '回拨';

  @override
  String get chatSys_delivered => '已送达';

  @override
  String chatSys_joinedViaLink(String target) {
    return '$target 通过此群组的邀请链接加入';
  }

  @override
  String chatSys_left(String target) {
    return '$target 已退出';
  }

  @override
  String get chatSys_notDeliveredYet => '尚未送达';

  @override
  String get chatSys_unreadDivider => '未读消息';

  @override
  String chatSys_unreadDividerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条未读消息',
    );
    return '$_temp0';
  }

  @override
  String chatSys_youAdded(String target) {
    return '你添加了 $target';
  }

  @override
  String get chatSys_youAddedMembers => '你添加了成员';

  @override
  String chatSys_youAddedTo(String group, String target) {
    return '你将 $target 添加到 $group';
  }

  @override
  String get chatSys_youAreAdmin => '你现在是管理员';

  @override
  String chatSys_youAreAdminIn(String group) {
    return '你现在是 $group 的管理员';
  }

  @override
  String get chatSys_youChangedDesc => '你更改了群组简介';

  @override
  String get chatSys_youChangedIcon => '你更改了此群组的图标';

  @override
  String chatSys_youDismissedAdmin(String target) {
    return '你取消了 $target 的管理员身份';
  }

  @override
  String chatSys_youDismissedAdminIn(String group, String target) {
    return '你取消了 $target 在 $group 的管理员身份';
  }

  @override
  String get chatSys_youJoinedViaLink => '你通过此群组的邀请链接加入';

  @override
  String get chatSys_youLeft => '你已退出';

  @override
  String chatSys_youMadeAdmin(String target) {
    return '你将 $target 设为管理员';
  }

  @override
  String chatSys_youMadeAdminIn(String group, String target) {
    return '你将 $target 设为 $group 的管理员';
  }

  @override
  String get chatSys_youNoLongerAdmin => '你已不再是管理员';

  @override
  String chatSys_youNoLongerAdminIn(String group) {
    return '你已不再是 $group 的管理员';
  }

  @override
  String chatSys_youRemoved(String target) {
    return '你移除了 $target';
  }

  @override
  String chatSys_youRemovedFrom(String group, String target) {
    return '你将 $target 移出 $group';
  }

  @override
  String get chatSys_youRenamed => '你更改了群组名称';

  @override
  String chatSys_youRenamedTo(String name) {
    return '你将群组名称改为\"$name\"';
  }

  @override
  String get chatSys_youSetAdminsOnly => '你更改了群组设置：仅管理员可在此群组发送消息';

  @override
  String get chatSys_youSetAllCanSend => '你更改了群组设置：所有成员均可在此群组发送消息';

  @override
  String chatSys_youWereAddedTo(String actor, String group) {
    return '$actor 将你添加到 $group';
  }

  @override
  String get chatSys_youWereRemoved => '你已被移出群组';

  @override
  String chatSys_youWereRemovedFrom(String group) {
    return '你已被移出 $group';
  }

  @override
  String get chat_addCaptionHint => '添加说明...';

  @override
  String get chat_audioUnavailable => '此音频已不再可用';

  @override
  String get chat_blockFailed => '无法屏蔽用户';

  @override
  String get chat_call => '通话';

  @override
  String get chat_cameraAccessNeeded => '在聊天中拍摄照片和视频需要相机权限。';

  @override
  String get chat_cameraModePhoto => '照片';

  @override
  String get chat_cameraModePortrait => '人像';

  @override
  String get chat_cameraModeVideo => '视频';

  @override
  String get chat_cameraStartFailed => '无法启动相机。';

  @override
  String get chat_cantMessageUser => '您无法向此用户发送消息';

  @override
  String get chat_chatActionsSubtitle => '管理您的聊天';

  @override
  String get chat_chatActionsTitle => '聊天操作';

  @override
  String get chat_chooseFutureTime => '请选择将来的时间';

  @override
  String get chat_clear => '清空';

  @override
  String get chat_clearChat => '清空聊天';

  @override
  String get chat_clearChatConfirm => '清除此聊天的所有消息吗？';

  @override
  String get chat_clearGroupChatFailed => '清除群聊失败';

  @override
  String get chat_contactBlockedYou => '此联系人已将您屏蔽';

  @override
  String get chat_contactUnavailable => '联系人不可用';

  @override
  String get chat_deleteForEveryone => '为所有人删除';

  @override
  String get chat_deleteForEveryoneConfirm => '确定要为所有人删除此消息吗？';

  @override
  String get chat_deleteForMe => '为我删除';

  @override
  String get chat_deleteForMeConfirm => '确定要为您删除此消息吗？';

  @override
  String get chat_deleteMember => '删除成员';

  @override
  String get chat_deleteMemberSubtitle => '从此群组中移除成员';

  @override
  String get chat_deleteMessageTitle => '删除消息？';

  @override
  String get chat_deleteScheduledMessageTitle => '删除定时消息？';

  @override
  String get chat_directions => '路线导航';

  @override
  String get chat_documentAvailable => '文档可用';

  @override
  String get chat_documentDownloadFailed => '文档无法下载。';

  @override
  String get chat_documentOpenFailed => '无法打开文档，请重试。';

  @override
  String get chat_documentPreviewUnavailable => '此类文件不支持预览。请使用已安装的应用程序打开文档。';

  @override
  String get chat_documentUnavailable => '此文档已不再可用';

  @override
  String get chat_downloadFailed => '下载失败';

  @override
  String get chat_edited => '已编辑';

  @override
  String get chat_emptySubtitle => '打个招呼 👋 开始聊天吧';

  @override
  String get chat_emptyTitle => '这里还没有消息';

  @override
  String get chat_fetchingLocation => '正在获取位置...';

  @override
  String get chat_finishVoiceRecordingFirst => '请先完成或取消语音录音';

  @override
  String get chat_forwarded => '已转发';

  @override
  String chat_galleryCounter(int current, int total) {
    return '$current / $total';
  }

  @override
  String get chat_groupActionsSubtitle => '管理您的群组设置';

  @override
  String get chat_groupActionsTitle => '群组操作';

  @override
  String get chat_groupChatCleared => '群聊已成功清除';

  @override
  String get chat_groupDeactivated => '该群组已被管理员停用';

  @override
  String get chat_imageFailed => '图片加载失败';

  @override
  String get chat_listen => '收听';

  @override
  String get chat_listenEnglish => '收听（英语）';

  @override
  String get chat_listenHindi => '收听（印地语）';

  @override
  String get chat_liveLocation => '实时位置';

  @override
  String get chat_liveLocationActive => '实时位置共享中';

  @override
  String get chat_liveLocationEnded => '实时位置共享已结束';

  @override
  String get chat_loadFailedSubtitle => '请检查网络连接并重试。';

  @override
  String get chat_loadFailedTitle => '无法加载消息';

  @override
  String get chat_locationFetchFailed => '无法获取您的位置，请重试。';

  @override
  String get chat_locationPermissionNeeded => '共享位置需要位置权限。';

  @override
  String get chat_locationPermissionOff => '此应用的位置权限已关闭。请在设置中启用它以共享您的位置。';

  @override
  String get chat_locationServicesOff => '请开启位置服务以共享您的位置。';

  @override
  String get chat_locationUnavailable => '位置不可用';

  @override
  String get chat_mediaMissing => '媒体缺失';

  @override
  String get chat_mediaMissingToast => '媒体缺失。此文件已不再可用。';

  @override
  String get chat_mediaUnavailable => '此媒体已不再可用';

  @override
  String get chat_menuForward => '转发';

  @override
  String get chat_menuMessageInfo => '消息信息';

  @override
  String get chat_menuPin => '置顶消息';

  @override
  String get chat_menuReply => '回复';

  @override
  String get chat_menuUnpin => '取消置顶消息';

  @override
  String get chat_messageCopied => '消息已复制';

  @override
  String get chat_messageDeleted => '此消息已删除';

  @override
  String get chat_messageNotAvailable => '消息不可用';

  @override
  String get chat_messageNotSent => '消息未发送，请重试。';

  @override
  String get chat_noCameraFound => '在此设备上未找到相机。';

  @override
  String get chat_noLongerMember => '您已不再是此群组成员';

  @override
  String get chat_noMediaAvailable => '无可用媒体';

  @override
  String chat_noScheduledMessagesFor(String name) {
    return '没有发给 $name 的定时消息';
  }

  @override
  String get chat_offlineNotSent => '您处于离线状态。消息未发送。';

  @override
  String get chat_openDocument => '打开文档';

  @override
  String get chat_openInGoogleMaps => '在 Google 地图中打开';

  @override
  String get chat_openSettings => '打开设置';

  @override
  String chat_peopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count人',
      one: '1人',
    );
    return '$_temp0';
  }

  @override
  String get chat_photoUnavailable => '此照片已不再可用';

  @override
  String get chat_previewAttendancePoll => '考勤投票';

  @override
  String get chat_previewAudio => '音频';

  @override
  String get chat_previewContact => '联系人';

  @override
  String get chat_previewDocument => '文档';

  @override
  String get chat_previewLocation => '位置';

  @override
  String get chat_previewMessage => '消息';

  @override
  String get chat_previewNewMessage => '新消息';

  @override
  String get chat_previewOwnDeleted => '您删除了此消息';

  @override
  String get chat_previewPhoto => '照片';

  @override
  String chat_previewPhotosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count张照片',
      one: '1张照片',
    );
    return '$_temp0';
  }

  @override
  String get chat_previewPoll => '投票';

  @override
  String get chat_previewSticker => '贴纸';

  @override
  String get chat_previewVideo => '视频';

  @override
  String chat_previewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count个视频',
      one: '1个视频',
    );
    return '$_temp0';
  }

  @override
  String get chat_previewVoiceMessage => '语音消息';

  @override
  String chat_previewVoiceMessageDuration(String duration) {
    return '语音消息 ($duration)';
  }

  @override
  String get chat_recordingFailed => '录制失败';

  @override
  String get chat_refreshFailed => '无法刷新';

  @override
  String get chat_removeMember => '移除成员';

  @override
  String get chat_removeMemberConfirm => '确定要将此成员从群组中移除吗？';

  @override
  String get chat_replyHint => '回复消息...';

  @override
  String get chat_scheduleMessage => '定时发送消息';

  @override
  String chat_scheduledHeader(int count) {
    return '已定时 ($count)';
  }

  @override
  String get chat_scheduledMessages => '定时消息';

  @override
  String get chat_searchMessages => '搜索消息';

  @override
  String get chat_searchMessagesHint => '搜索消息...';

  @override
  String get chat_searchMessagesSubtitle => '按关键词查找消息';

  @override
  String chat_sendAtTime(String day, String time) {
    return '将于 $day $time 发送';
  }

  @override
  String get chat_sendLocation => '发送位置';

  @override
  String get chat_sendNow => '立即发送';

  @override
  String chat_sentAtTime(String time) {
    return '已发送 · $time';
  }

  @override
  String chat_sentHeader(int count) {
    return '已发送 ($count)';
  }

  @override
  String get chat_shareLocation => '共享位置';

  @override
  String get chat_shareVideoFailed => '无法分享视频';

  @override
  String get chat_sharedFromApp => '分享自 FG Tracker';

  @override
  String get chat_sharedLocation => '共享位置';

  @override
  String get chat_showOriginal => '显示原文';

  @override
  String get chat_someone => '某人';

  @override
  String get chat_statusLabel => '状态';

  @override
  String get chat_statusUnavailable => '此状态更新已不再可用';

  @override
  String get chat_stop => '停止';

  @override
  String get chat_stopEnglish => '停止（英语）';

  @override
  String get chat_stopHindi => '停止（印地语）';

  @override
  String get chat_stopSharing => '停止共享';

  @override
  String get chat_takePhotoFailed => '拍照失败';

  @override
  String chat_tomorrowAt(String time) {
    return '明天 $time';
  }

  @override
  String get chat_translatedToEnglish => '已翻译为英语';

  @override
  String get chat_translatedToHindi => '已翻译为印地语';

  @override
  String get chat_translating => '翻译中...';

  @override
  String get chat_tryAgain => '重试';

  @override
  String get chat_typeMessageHint => '输入消息...';

  @override
  String get chat_typing => '正在输入...';

  @override
  String chat_typingMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count人正在输入...',
      one: '1人正在输入...',
    );
    return '$_temp0';
  }

  @override
  String chat_typingOne(String name) {
    return '$name 正在输入...';
  }

  @override
  String chat_typingTwo(String name1, String name2) {
    return '$name1、$name2 正在输入...';
  }

  @override
  String get chat_unableToOpen => '无法打开';

  @override
  String get chat_unableToOpenGoogleMaps => '无法打开 Google 地图';

  @override
  String get chat_unblock => '解除屏蔽';

  @override
  String get chat_unblockContact => '解除屏蔽联系人';

  @override
  String get chat_unblockContactConfirm => '确定要解除屏蔽此联系人吗？';

  @override
  String get chat_unblockFailed => '无法解除屏蔽用户';

  @override
  String get chat_unknown => '未知';

  @override
  String get chat_unknownLocation => '未知位置';

  @override
  String get chat_unsupportedMessage => '此版本的应用不支持此消息';

  @override
  String get chat_updateGroup => '更新群组';

  @override
  String get chat_updateGroupSubtitle => '更改当前群组详细信息';

  @override
  String chat_uploadFileFailed(String path) {
    return '上传 $path 失败';
  }

  @override
  String get chat_userBlocked => '用户已被成功屏蔽';

  @override
  String get chat_userUnblocked => '用户已解除屏蔽';

  @override
  String get chat_videoDownloaded => '视频下载成功';

  @override
  String get chat_videoThumbnailFailed => '生成视频缩略图失败';

  @override
  String get chat_videoUnavailable => '此视频已不再可用';

  @override
  String get chat_videoUploadFailed => '视频上传失败';

  @override
  String get chat_voicePlayFailed => '无法播放语音消息';

  @override
  String get chat_voiceUploadFailed => '语音消息上传失败，请重试。';

  @override
  String get chat_youBlockedContact => '您已屏蔽此联系人';

  @override
  String get common_add => '添加';

  @override
  String get common_allow => '允许';

  @override
  String get common_back => '返回';

  @override
  String get common_cancel => '取消';

  @override
  String get common_close => '关闭';

  @override
  String get common_comingSoon => '敬请期待';

  @override
  String get common_confirm => '确认';

  @override
  String get common_continue => '继续';

  @override
  String get common_copied => '已复制';

  @override
  String get common_copy => '复制';

  @override
  String common_daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count天前',
      one: '1天前',
    );
    return '$_temp0';
  }

  @override
  String get common_delete => '删除';

  @override
  String get common_dismiss => '关闭';

  @override
  String get common_done => '完成';

  @override
  String get common_edit => '编辑';

  @override
  String get common_error => '错误';

  @override
  String get common_exit => '退出';

  @override
  String get common_gotIt => '知道了';

  @override
  String common_hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count小时前',
      one: '1小时前',
    );
    return '$_temp0';
  }

  @override
  String get common_justNow => '刚刚';

  @override
  String common_lastSeen(String time) {
    return '最后上线: $time';
  }

  @override
  String get common_loading => '加载中…';

  @override
  String common_membersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count位成员',
      one: '1位成员',
    );
    return '$_temp0';
  }

  @override
  String common_minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count分钟前',
      one: '1分钟前',
    );
    return '$_temp0';
  }

  @override
  String get common_next => '下一步';

  @override
  String get common_no => '否';

  @override
  String get common_noData => '暂无数据';

  @override
  String get common_noInternet => '无网络连接';

  @override
  String get common_notNow => '暂不';

  @override
  String get common_offline => '离线';

  @override
  String get common_ok => '确定';

  @override
  String get common_online => '在线';

  @override
  String get common_open => '打开';

  @override
  String get common_permissionDenied => '权限被拒绝';

  @override
  String get common_remove => '移除';

  @override
  String get common_retry => '重试';

  @override
  String get common_save => '保存';

  @override
  String get common_search => '搜索';

  @override
  String get common_send => '发送';

  @override
  String get common_settings => '设置';

  @override
  String get common_share => '分享';

  @override
  String get common_somethingWentWrong => '出错了，请重试。';

  @override
  String get common_submit => '提交';

  @override
  String get common_success => '成功';

  @override
  String get common_today => '今天';

  @override
  String common_todayAt(String time) {
    return '今天 $time';
  }

  @override
  String get common_tryAgain => '再试一次';

  @override
  String get common_viewAll => '查看全部';

  @override
  String get common_yes => '是';

  @override
  String get common_yesterday => '昨天';

  @override
  String get common_you => '你';

  @override
  String get dialog_allowLocationAccess => '允许访问位置信息';

  @override
  String get dialog_anErrorOccurred => '发生错误！';

  @override
  String get dialog_important => '重要！';

  @override
  String get dialog_locationPermissionRequired => '需要位置权限';

  @override
  String get dialog_locationPurposeBody =>
      '为了提高服务效率，我们的应用程序请求访问并保存您的位置信息，以方便准确导航至指定工作地点。';

  @override
  String get dialog_locationSettingsAndroid =>
      '没有位置访问权限，我们将无法检测到您的当前位置。请点击“设置”，然后点击“权限”，允许访问位置。';

  @override
  String get dialog_locationSettingsIos =>
      '此应用需要访问您的位置信息以提供基于位置的服务。请前往“设置”并启用位置权限。';

  @override
  String get dialog_loggedInElsewhere => '您已在另一台设备上登录。';

  @override
  String get dialog_loggedInElsewhereLogInAgain => '您已在另一台设备上登录，请重新登录。';

  @override
  String get dialog_logoutConfirm => '您确定要退出登录吗？';

  @override
  String get dialog_selectAllowAllTheTime => '在接下来的弹窗中，请选择\n“始终允许”。';

  @override
  String get dialog_sessionExpiredTitle => '会话已过期';

  @override
  String get editProfile_fullNameLabel => '全名';

  @override
  String get editProfile_personalInfo => '个人信息';

  @override
  String get editProfile_phoneLabel => '电话号码';

  @override
  String get editProfile_saveButton => '保存更改';

  @override
  String get editProfile_tapPhotoHint => '点击照片以更换';

  @override
  String get editProfile_title => '编辑个人资料';

  @override
  String get forceUpdate_currentInstalled => '当前安装版本';

  @override
  String get forceUpdate_defaultMessage => 'FG Tracker 有新版本可用。请更新后继续使用。';

  @override
  String get forceUpdate_defaultTitle => '需要更新';

  @override
  String get forceUpdate_fallbackMessage =>
      'FG Tracker 包含重要优化的新版本已发布。请更新以继续使用该应用。';

  @override
  String get forceUpdate_footer => '必须更新才能继续使用 FG Tracker';

  @override
  String get forceUpdate_requiredVersion => '要求版本';

  @override
  String forceUpdate_updateOnStore(String storeName) {
    return '在 $storeName 上更新';
  }

  @override
  String groupAdmin_addMemberConfirm(String group, String name) {
    return '将 $name 添加到 $group？';
  }

  @override
  String get groupAdmin_addMembersSubtitle => '将联系人添加到此群组';

  @override
  String get groupAdmin_addMembersTitle => '添加成员';

  @override
  String get groupAdmin_allMembersCanSend => '所有成员均可发送消息';

  @override
  String get groupAdmin_allParticipantsNowToast => '现在所有成员均可发送消息';

  @override
  String get groupAdmin_candidatesHint => '只能添加已存联系人和你其他群组中的成员。';

  @override
  String get groupAdmin_contactsPermissionOff => '通讯录权限已关闭，仅显示你所在群组的成员。';

  @override
  String get groupAdmin_dismissAction => '撤销';

  @override
  String groupAdmin_dismissAdminConfirm(String name) {
    return '撤销 $name 的群组管理员身份？';
  }

  @override
  String get groupAdmin_dismissAdminTitle => '撤销管理员';

  @override
  String get groupAdmin_enable => '开启';

  @override
  String get groupAdmin_loadFailedBody => '请检查网络后重试。';

  @override
  String get groupAdmin_loadFailedTitle => '无法加载成员';

  @override
  String get groupAdmin_makeAdminAction => '设为管理员';

  @override
  String groupAdmin_makeAdminConfirm(String name) {
    return '将 $name 设为群组管理员？';
  }

  @override
  String get groupAdmin_makeAdminTitle => '设为群组管理员';

  @override
  String get groupAdmin_memberAdded => '成员已成功添加';

  @override
  String get groupAdmin_menuDismissAdmin => '撤销管理员';

  @override
  String get groupAdmin_menuMakeAdmin => '设为群组管理员';

  @override
  String get groupAdmin_noCandidates => '没有可添加的联系人或群组成员';

  @override
  String get groupAdmin_noMatchingContacts => '未找到匹配的联系人';

  @override
  String get groupAdmin_onlyAdminsCanSend => '仅管理员可发送消息';

  @override
  String get groupAdmin_onlyAdminsNowToast => '现在仅管理员可发送消息';

  @override
  String get groupAdmin_searchHint => '搜索姓名或电话号码...';

  @override
  String get groupAdmin_selectContactSubtitle => '选择要添加到群组的联系人';

  @override
  String get groupAdmin_sendMessagesTitle => '发送消息';

  @override
  String get groupAdmin_tagContactAndGroup => '联系人 • 群组';

  @override
  String get groupAdmin_tagSavedContact => '已存联系人';

  @override
  String get groupAdmin_tagYourGroups => '你的群组';

  @override
  String get groupAdmin_updateSettingFailed => '无法更新群组设置';

  @override
  String get groupDialog_audioCall => '语音通话';

  @override
  String get groupDialog_audioCallSubtitle => '发起语音通话';

  @override
  String get groupDialog_call => '通话';

  @override
  String get groupDialog_chat => '聊天';

  @override
  String get groupDialog_codeEmpty => '群组代码不能为空';

  @override
  String get groupDialog_codeLabel => '群组代码';

  @override
  String get groupDialog_createButton => '创建群组';

  @override
  String get groupDialog_createTitle => '创建新群组';

  @override
  String get groupDialog_descHint => '输入群组描述';

  @override
  String get groupDialog_descLabel => '群组描述（选填）';

  @override
  String groupDialog_distance(String distance) {
    return '距离：$distance';
  }

  @override
  String get groupDialog_enterCodeManually => '手动输入群组代码';

  @override
  String get groupDialog_enterCodeTitle => '输入群组代码';

  @override
  String get groupDialog_fillDetails => '请填写以下详细信息';

  @override
  String get groupDialog_getDirections => '获取路线';

  @override
  String get groupDialog_join => '加入群组';

  @override
  String groupDialog_lastSeen(String time) {
    return '最后上线: $time';
  }

  @override
  String get groupDialog_locationHidden => '位置已隐藏';

  @override
  String get groupDialog_locationUnavailable => '位置不可用';

  @override
  String get groupDialog_member => '成员';

  @override
  String get groupDialog_memberInfo => '成员信息';

  @override
  String get groupDialog_nameHint => '输入群组名称';

  @override
  String get groupDialog_nameLabel => '群组名称';

  @override
  String get groupDialog_noQrInImage => '所选图片中未找到二维码。';

  @override
  String get groupDialog_noValidQr => '未找到有效的二维码。';

  @override
  String groupDialog_qrDecodeError(String error) {
    return '从相册解析二维码出错：$error';
  }

  @override
  String get groupDialog_scanCamera => '用相机扫描';

  @override
  String get groupDialog_selectCallType => '选择通话类型';

  @override
  String get groupDialog_update => '更新';

  @override
  String get groupDialog_updateTitle => '更新群组';

  @override
  String get groupDialog_uploadGallery => '从相册上传';

  @override
  String get groupDialog_videoCall => '视频通话';

  @override
  String get groupDialog_videoCallSubtitle => '发起视频通话';

  @override
  String get groupDialog_yourLocation => '您的当前位置';

  @override
  String get groupInfo_active => '活跃';

  @override
  String get groupInfo_admin => '管理员';

  @override
  String get groupInfo_allGroups => '所有群组';

  @override
  String get groupInfo_allGroupsSubtitle => '与您的团队保持联系';

  @override
  String get groupInfo_areYouSure => '确定吗？';

  @override
  String get groupInfo_audioCall => '语音通话';

  @override
  String get groupInfo_clearChatConfirm => '从此设备删除所有消息吗？';

  @override
  String get groupInfo_createdBy => '创建者';

  @override
  String get groupInfo_detailsNotFound => '未找到群组详细信息';

  @override
  String get groupInfo_exitGroup => '退出群组';

  @override
  String groupInfo_exitGroupConfirm(String groupName) {
    return '确定要退出“$groupName”吗？';
  }

  @override
  String get groupInfo_exitGroupQuestion => '您要退出此群组吗？';

  @override
  String get groupInfo_group => '群组';

  @override
  String get groupInfo_groupAdmin => '群组管理员';

  @override
  String get groupInfo_groupCallFailed => '无法发起群组通话，请重试。';

  @override
  String get groupInfo_groupCodeCopied => '群组代码已复制！';

  @override
  String get groupInfo_groupSettings => '群组设置';

  @override
  String get groupInfo_groupSettingsSubtitle => '编辑群组信息、隐私等';

  @override
  String get groupInfo_inactive => '未激活';

  @override
  String get groupInfo_inviteCopied => '邀请文本已复制';

  @override
  String groupInfo_inviteText(String groupName) {
    return '加入我在 FG Tracker 上的群组“$groupName”';
  }

  @override
  String groupInfo_inviteTextWithCode(String groupName, String code) {
    return '加入我在 FG Tracker 上的群组“$groupName”。代码：$code';
  }

  @override
  String get groupInfo_inviteViaLink => '通过链接邀请';

  @override
  String get groupInfo_mediaLinksDocs => '媒体、链接和文档';

  @override
  String get groupInfo_member => '成员';

  @override
  String get groupInfo_members => '成员';

  @override
  String get groupInfo_messageAction => '发送消息';

  @override
  String groupInfo_nameYou(String name) {
    return '$name（您）';
  }

  @override
  String groupInfo_noGroupFound(String query) {
    return '未找到与“$query”相关的群组';
  }

  @override
  String get groupInfo_noGroupsYet => '您尚未加入或创建任何群组。\n立即开始探索吧！';

  @override
  String get groupInfo_noMediaYet => '暂无共享媒体';

  @override
  String get groupInfo_removeFromGroup => '从群组中移除';

  @override
  String groupInfo_removeMemberConfirm(String name) {
    return '确定要将 $name 从群组中移除吗？';
  }

  @override
  String get groupInfo_searchGroupsHint => '搜索群组...';

  @override
  String get groupInfo_showLess => '收起';

  @override
  String get groupInfo_teamCode => '团队代码';

  @override
  String groupInfo_totalCount(int count) {
    return '共 $count 个';
  }

  @override
  String get groupInfo_unknownGroup => '未知群组';

  @override
  String get groupInfo_unnamedGroup => '未命名群组';

  @override
  String get groupInfo_videoCall => '视频通话';

  @override
  String get groupInfo_viewAllMembers => '查看全部成员';

  @override
  String get group_activatedSuccess => '群组已成功激活';

  @override
  String get group_addMember => '添加成员';

  @override
  String get group_alignQr => '将二维码对准扫描框内';

  @override
  String get group_areYouSure => '确定吗？';

  @override
  String get group_chatWithMembers => '与群组成员聊天';

  @override
  String get group_codeCopied => '群组代码已复制！';

  @override
  String group_codeShareInfo(String code) {
    return '群组代码：$code — 分享给他人即可加入';
  }

  @override
  String get group_copyCode => '复制代号';

  @override
  String get group_created => '已创建';

  @override
  String get group_createdJustNow => '刚刚创建';

  @override
  String get group_deactivatedSuccess => '群组已停用';

  @override
  String get group_defaultName => '群组';

  @override
  String get group_deleteGroup => '解散群组';

  @override
  String get group_deleteGroupConfirm => '确定要解散该群组吗？';

  @override
  String get group_deletedSuccess => '群组已成功解散';

  @override
  String get group_download => '下载';

  @override
  String get group_downloadChannelDescription => '二维码下载完成后发送提醒';

  @override
  String get group_downloadChannelName => '下载通知';

  @override
  String get group_enableLocationToJoin => '请开启定位服务以加入群组。';

  @override
  String get group_exitGroup => '退出群组';

  @override
  String get group_exitGroupConfirm => '确定要退出该群组吗？';

  @override
  String group_exitGroupNamedConfirm(String groupName) {
    return '确定要退出“$groupName”吗？重新加入需要群组代码。';
  }

  @override
  String get group_exitedSuccess => '已成功退出群组';

  @override
  String get group_goToGroups => '前往群组 →';

  @override
  String get group_groupMessage => '群组消息';

  @override
  String get group_invalidResponseFormat => '格式无效';

  @override
  String get group_joinedJustNow => '刚刚加入';

  @override
  String get group_joinedRecently => '最近';

  @override
  String get group_leftJustNow => '刚刚退出';

  @override
  String get group_locationNoLongerShared => '您的实时位置已停止与该群组共享';

  @override
  String get group_locationPermissionToJoin => '加入群组需要位置权限。';

  @override
  String get group_locationShared => '您的位置正在与该群组共享';

  @override
  String get group_memberFallbackName => '成员';

  @override
  String group_membersMeta(int count, String when) {
    return '$count 名成员 · $when';
  }

  @override
  String get group_noContactsFound => '未找到联系人';

  @override
  String get group_noGroupCode => '暂无可用群组代码';

  @override
  String get group_noNewMessages => '您将不会收到来自该群组的新消息';

  @override
  String get group_noNumber => '无号码';

  @override
  String get group_openGroup => '进入群组 →';

  @override
  String get group_other => '其他';

  @override
  String get group_qrSavedBody => '点击打开二维码';

  @override
  String get group_qrSavedTitle => '二维码已保存';

  @override
  String group_qrShareMessage(String groupCode, String appLink) {
    return '📌 群组代码：$groupCode\n\n使用上述代码或扫描二维码即可快速加入群组。\n\n📲 下载应用保持联系：\n$appLink';
  }

  @override
  String get group_scanToJoin => '扫描此二维码加入群组';

  @override
  String get group_searchMemberHint => '搜索成员...';

  @override
  String get group_shareCodeInfo => '分享群组代码以便他人加入';

  @override
  String get group_shareQr => '分享二维码';

  @override
  String get group_shareQrToInvite => '分享二维码邀请成员';

  @override
  String get group_sheetCreatedSubtitle => '群组已创建完毕。分享代码即可邀请成员加入。';

  @override
  String group_sheetCreatedSubtitleNamed(String name) {
    return '$name，您的群组已准备就绪。分享代码即可邀请成员加入。';
  }

  @override
  String get group_sheetCreatedTitle => '群组创建成功！';

  @override
  String get group_sheetJoinedSubtitle => '欢迎，您现在已成为该群组成员。';

  @override
  String group_sheetJoinedSubtitleNamed(String name) {
    return '欢迎 $name，您现在已加入该群组。';
  }

  @override
  String get group_sheetJoinedTitle => '加入成功！';

  @override
  String get group_sheetLeftSubtitle => '您已不再是该群组的成员。';

  @override
  String group_sheetLeftSubtitleNamed(String name) {
    return '$name，您已退出该群组。';
  }

  @override
  String get group_sheetLeftTitle => '您已退出该群组';

  @override
  String get group_showQrCode => '显示二维码';

  @override
  String get group_startConversation => '随时发送第一条消息开启畅聊';

  @override
  String get group_statusUpdateFailed => '更新群组状态失败';

  @override
  String get group_teamCode => '团队代码';

  @override
  String get group_teamCodeLabel => '团队代码：';

  @override
  String get group_track => '追踪';

  @override
  String get group_unnamedMember => '未命名成员';

  @override
  String get group_unnamedTrip => '未命名行程';

  @override
  String get group_updateGroupConfirm => '确定要更新该群组资料吗？';

  @override
  String get group_updateGroupTitle => '更新群组';

  @override
  String get group_youAreAdmin => '您是该群组的管理员';

  @override
  String get home_actionAllContacts => '所有联系人';

  @override
  String get home_actionAudioVideoCall => '语音/视频通话';

  @override
  String get home_actionChatting => '聊天';

  @override
  String get home_actionSafeZone => '安全区域';

  @override
  String get home_actionTracking => '实时追踪';

  @override
  String get home_actionWalkieTalkie => '对讲机';

  @override
  String get home_active => '活跃';

  @override
  String get home_activeSessions => '活跃会话';

  @override
  String home_activeSessionsCount(int count) {
    return '$count 个活跃会话';
  }

  @override
  String get home_allMembers => '全部成员';

  @override
  String get home_createGroup => '创建群组';

  @override
  String get home_createGroupSubtitle => '创建新群组';

  @override
  String get home_goodToSeeYou => '很高兴再次见到您 👋';

  @override
  String home_groupsCount(int count) {
    return '$count 个群组';
  }

  @override
  String home_helloName(String name) {
    return '您好，$name';
  }

  @override
  String get home_inactive => '非活跃';

  @override
  String get home_joinGroup => '加入群组';

  @override
  String get home_joinGroupSubtitle => '加入现有群组';

  @override
  String home_lastSeen(String time) {
    return '最后在线：$time';
  }

  @override
  String get home_newThisMonth => '本月新增';

  @override
  String get home_noActivePrivateSessions => '暂无活跃的隐身会话';

  @override
  String get home_noGroupsAvailable => '暂无群组';

  @override
  String get home_noGroupsFound => '未找到群组';

  @override
  String get home_noMembersFound => '未找到成员';

  @override
  String home_noMembersMatch(String query) {
    return '未找到匹配“$query”的成员';
  }

  @override
  String get home_noMembersOnline => '当前没有成员在线';

  @override
  String get home_noNameGroup => '未命名群组';

  @override
  String get home_noRecentlyActiveMembers => '最近没有活跃成员';

  @override
  String get home_onlineNow => '当前在线';

  @override
  String get home_peopleOnline => '在线用户';

  @override
  String get home_peopleOnlineSubtitle => '这些成员当前在应用中保持活跃，可随时发起联络。';

  @override
  String get home_privateMode => '隐身模式';

  @override
  String get home_privateModeIsOn => '隐身模式已开启';

  @override
  String get home_privateModeOffHint => '关闭隐身模式后，授权成员可以查看您的实时位置。';

  @override
  String get home_privateModeOnHint => '开启隐身模式后，其他人无法查看您的实时位置。';

  @override
  String get home_quickActionsSubtitle => '触手可及，一键直达所有功能。';

  @override
  String get home_quickActionsTitle => '快捷操作';

  @override
  String get home_recentlyOnline => '最近在线';

  @override
  String get home_searchGroupsHint => '搜索群组...';

  @override
  String get home_searchMembersHint => '搜索成员...';

  @override
  String get home_showLess => '收起';

  @override
  String get home_sortNameAsc => '排序：姓名 (A-Z)';

  @override
  String get home_sortNameDesc => '排序：姓名 (Z-A)';

  @override
  String home_startedAt(String time) {
    return '开始于 $time';
  }

  @override
  String get home_statGroups => '群组';

  @override
  String get home_statMembers => '成员';

  @override
  String get home_statNow => '现在';

  @override
  String get home_statTotal => '总计';

  @override
  String get home_totalMembers => '总成员数';

  @override
  String home_totalMembersCount(int count) {
    return '共 $count 名成员';
  }

  @override
  String get home_unableToFetchGroups => '获取群组列表失败';

  @override
  String get home_unknownMember => '未知成员';

  @override
  String get home_upgradeSubtitle => '为您的团队解锁高级功能';

  @override
  String get home_upgradeToPremium => '升级至高级版';

  @override
  String get home_viewPlans => '查看套餐';

  @override
  String get home_walkieExpired => '已过期';

  @override
  String get home_walkieOneHourFree => '1小时免费';

  @override
  String get home_walkieRenew => '续订';

  @override
  String get home_walkieSubscribed => '已订阅';

  @override
  String get home_youAreInvisible => '您当前处于隐身状态';

  @override
  String get home_youAreVisible => '您当前对他人可见';

  @override
  String get http_networkError => '发生错误，请重试！';

  @override
  String get http_sessionExpired => '会话已过期，请重新登录。';

  @override
  String get http_unexpectedError => '发生意外错误，请重试。';

  @override
  String get imagePicker_camera => '相机';

  @override
  String get imagePicker_cancel => '取消';

  @override
  String get imagePicker_cropTitle => '裁剪图片';

  @override
  String get imagePicker_gallery => '相册';

  @override
  String get imagePicker_title => '选择一个选项';

  @override
  String get intro_realTimeTrackingSubtitle => '在地图上即时查看朋友、家人或团队成员的实时位置。';

  @override
  String get intro_realTimeTrackingTitle => '实时追踪';

  @override
  String get intro_secureSubtitle => '安全私密地与指定联系人\n共享您的实时位置。';

  @override
  String get intro_secureTitle => '安全便捷';

  @override
  String get intro_skip => '跳过';

  @override
  String get intro_walkieSubtitle => '信号薄弱无须担心，随时随地\n保持联系。';

  @override
  String get intro_walkieTitle => '对讲机\n功能';

  @override
  String get legal_dpaSubtitle => '我们如何处理客户数据';

  @override
  String get legal_dpaTitle => '数据处理协议';

  @override
  String get legal_draftNotice => '这些文件为草稿，可能会有变动。';

  @override
  String get legal_emptyDocument => '此文件暂不可用。';

  @override
  String get legal_enterpriseSubtitle => '面向企业客户';

  @override
  String get legal_enterpriseTitle => '企业服务协议';

  @override
  String get legal_loadError => '无法打开此文件。';

  @override
  String get legal_menuSubtitle => '政策与协议';

  @override
  String get legal_privacySubtitle => '我们如何收集和使用您的数据';

  @override
  String get legal_privacyTitle => '隐私政策';

  @override
  String get legal_retentionSubtitle => '我们保留数据的时长';

  @override
  String get legal_retentionTitle => '数据保留与删除政策';

  @override
  String get legal_securitySubtitle => '我们如何保护数据';

  @override
  String get legal_securityTitle => '数据保护与信息安全政策';

  @override
  String get legal_termsSubtitle => 'FG Tracker 使用规则';

  @override
  String get legal_termsTitle => '条款与条件（EULA）';

  @override
  String get legal_title => '法律信息';

  @override
  String login_dataSecure(String percent) {
    return '您的数据 $percent 安全';
  }

  @override
  String get login_enterMobileNumber => '输入手机号码';

  @override
  String get media_cannotOpen => '无法打开';

  @override
  String get media_documentNotFound => '未找到文档';

  @override
  String get media_invalidLink => '无效链接';

  @override
  String get media_noDocuments => '未找到文档';

  @override
  String get media_noLinks => '未找到链接';

  @override
  String get media_noMedia => '未找到媒体';

  @override
  String get media_tabDocs => '文档';

  @override
  String media_tabDocsCount(int count) {
    return '文档 ($count)';
  }

  @override
  String get media_tabLinks => '链接';

  @override
  String media_tabLinksCount(int count) {
    return '链接 ($count)';
  }

  @override
  String get media_tabMedia => '媒体';

  @override
  String media_tabMediaCount(int count) {
    return '媒体 ($count)';
  }

  @override
  String get media_title => '媒体、链接和文档';

  @override
  String get media_videoNotFound => '未找到视频';

  @override
  String get menu_contactUsSubtitle => '了解更多关于我们';

  @override
  String get menu_editProfile => '编辑个人资料';

  @override
  String get menu_editProfileSubtitle => '更新个人信息';

  @override
  String get menu_followUsOn => '关注我们';

  @override
  String get menu_logOut => '退出登录';

  @override
  String get menu_logOutConfirmMessage => '您确定要退出登录吗？';

  @override
  String get menu_logOutSubtitle => '退出当前账号';

  @override
  String get menu_profileImageUpdateFailed => '更新头像失败';

  @override
  String get menu_profileImageUpdated => '头像更新成功';

  @override
  String get msgInfo_deliveredTo => '已送达';

  @override
  String get msgInfo_readBy => '已读';

  @override
  String msgInfo_remainingCount(int count) {
    return '还剩 $count 人';
  }

  @override
  String get notif_accept => '接听';

  @override
  String get notif_channelHighImportanceDesc => '高优先级通知的默认渠道';

  @override
  String get notif_channelHighImportanceName => '高优先级通知';

  @override
  String get notif_channelWalkieAudioDesc => '维持实时语音通信并在后台采集麦克风音频';

  @override
  String get notif_channelWalkieAudioName => '对讲实时音频';

  @override
  String get notif_channelWalkieCallsDesc => '对讲呼入';

  @override
  String get notif_channelWalkieCallsName => '对讲呼叫';

  @override
  String get notif_channelWalkieDesc => '群组对讲通话及发言更新';

  @override
  String get notif_channelWalkieLiveDesc => '活跃对讲频道的通知';

  @override
  String get notif_channelWalkieLiveName => '对讲实时频道';

  @override
  String get notif_channelWalkieName => '对讲机';

  @override
  String notif_connectedIn(String group) {
    return '已连接至 $group • 实时音频流';
  }

  @override
  String get notif_goToWalkie => '前往对讲页面';

  @override
  String get notif_incomingWalkieTitle => '对讲呼入';

  @override
  String notif_isTalking(String name) {
    return '$name 正在讲话';
  }

  @override
  String get notif_leave => '离开';

  @override
  String get notif_openWalkie => '打开对讲';

  @override
  String get notif_reject => '拒绝';

  @override
  String notif_stoppedTalking(String name) {
    return '$name 已停止讲话';
  }

  @override
  String get notif_walkieActiveConversation => '活跃的对讲对话';

  @override
  String get notif_walkieActiveTitle => '对讲机处于活跃状态';

  @override
  String notif_wantsToTalk(String name) {
    return '$name 请求发言';
  }

  @override
  String get notifications_clearAll => '清除全部通知';

  @override
  String get notifications_clearedSuccess => '已成功清除所有通知';

  @override
  String get notifications_emptySubtitle => '您当前没有任何新通知或提醒。';

  @override
  String get notifications_emptyTitle => '暂无通知';

  @override
  String get notifications_filterAll => '全部';

  @override
  String get notifications_filterCalls => '通话';

  @override
  String get notifications_filterChats => '聊天';

  @override
  String get notifications_filterUnread => '未读';

  @override
  String get notifications_loadingDetails => '正在加载通知详情';

  @override
  String get notifications_recentCalls => '最近通话';

  @override
  String get notifications_title => '通知';

  @override
  String get otpCharges_chargedNotice =>
      '后续向该号码发送登录验证码将产生相应费用。重发验证码免费（最多 3 次）。';

  @override
  String get otpCharges_chargesApplyTo => '资费适用于';

  @override
  String get otpCharges_eachOtpCosts => '每条验证码费用';

  @override
  String otpCharges_eachOtpCostsSpoken(String amount) {
    return '每条验证码费用为 $amount';
  }

  @override
  String otpCharges_eachOtpCostsSpokenGst(String amount, String percent) {
    return '每条验证码费用为 $amount（含 $percent% 税费）';
  }

  @override
  String get otpCharges_firstLoginFree => '您的首次登录为免费体验。';

  @override
  String get otpCharges_freeBody => '发送至该号码的登录短信验证码不产生任何费用。';

  @override
  String get otpCharges_freeTitle => '您的手机号接收验证码完全免费';

  @override
  String otpCharges_gstTitle(String percent) {
    return '增值税 ($percent%)';
  }

  @override
  String otpCharges_includingGst(String percent) {
    return '含 $percent% 税费';
  }

  @override
  String otpCharges_includingTax(String percent) {
    return '含 $percent% 综合税';
  }

  @override
  String get otpCharges_noInternet => '无网络连接，请检查您的网络设置后重试。';

  @override
  String get otpCharges_otpCharge => '短信资费';

  @override
  String otpCharges_pay(String amount) {
    return '支付 $amount';
  }

  @override
  String get otpCharges_paymentCancelled => '支付已取消。您主动取消了交易，未产生任何扣费。';

  @override
  String get otpCharges_paymentFailed => '支付失败。如已扣款，费用将在 5–7 个工作日内退还。';

  @override
  String otpCharges_paymentPausedButton(String amount) {
    return '支付暂停 ($amount)';
  }

  @override
  String get otpCharges_paymentReceived => '已收到付款。验证码可能需要稍等片刻送达。';

  @override
  String get otpCharges_paymentStartFailed => '发起支付失败，请重试。';

  @override
  String get otpCharges_paymentsPaused => '管理员已暂停短信支付功能。详情请点击下方。';

  @override
  String get otpCharges_paymentsUnavailable => '短信支付服务暂时不可用，请稍后重试。';

  @override
  String get otpCharges_sessionExpired => '会话已过期，请重新发起操作。';

  @override
  String get otpCharges_title => '短信验证码费用';

  @override
  String get otpCharges_totalPerOtp => '每条验证码总计';

  @override
  String get otpCharges_tryAgainMoment => '发生未知错误，请稍后重试。';

  @override
  String get otpCharges_unknownBody => '印度号码的登录验证码免费。其他国家或地区将在登录付款前显示具体资费。';

  @override
  String get otpCharges_unknownTitle => '短信验证码费用取决于您所在的国家或地区';

  @override
  String get otpCharges_updateApp => '无法启动支付，请更新应用后重试。';

  @override
  String otpCharges_vatTitle(String percent) {
    return '税率 ($percent%)';
  }

  @override
  String get otpCharges_verificationFailed =>
      '支付验证失败。如果已扣款，款项将在 5–7 个工作日内原路退回。';

  @override
  String get otpCharges_yourNumber => '您的号码';

  @override
  String get package_bannerAdsBadge => '可用';

  @override
  String get package_bannerAdsHighlight1 => '固定 7 个展示位（按日期和版位）';

  @override
  String get package_bannerAdsHighlight2 => '实时档期可用性';

  @override
  String get package_bannerAdsHighlight3 => '展示与点击数据分析';

  @override
  String get package_bannerAdsTagline => '在首页轮播图第 1–7 页推广您的业务';

  @override
  String get package_bannerAdsTitle => '付费横幅广告';

  @override
  String get package_noPackages => '目前暂无可用套餐。';

  @override
  String package_plansComingSoon(String title) {
    return '$title 相关套餐即将推出';
  }

  @override
  String get package_subtitle => '选择功能模块以查看相应套餐';

  @override
  String get package_title => '套餐与定价';

  @override
  String get package_viewPlans => '查看套餐';

  @override
  String get perm_alwaysLocationBody => '为了在后台实时跟踪群组，请在应用设置中将位置访问权限设为“始终允许”。';

  @override
  String get perm_alwaysLocationTitle => '启用“始终允许”位置权限';

  @override
  String get perm_chooseAllowAllTime => '请在随后的弹窗中选择“始终允许”。';

  @override
  String get perm_collectsLocationBody =>
      '即使在应用程序关闭或未使用时，此应用也会收集位置数据，以确保顺利进行工作并提供高效跟踪。';

  @override
  String get perm_enableDeviceGpsBody => '请开启设备上的 GPS（Google 位置服务）。';

  @override
  String get perm_enableGpsTitle => '开启 GPS';

  @override
  String get perm_exitBody => '您要退出应用吗？';

  @override
  String get perm_exitTitle => '确定吗？';

  @override
  String get perm_gpsRequiredBody => '需要开启 GPS 才能实时跟踪您的群组。';

  @override
  String get perm_locationTitle => '位置权限';

  @override
  String get perm_trackingPermissionBody => 'FG Partner 应用需要您的许可才能在登录期间跟踪位置。';

  @override
  String get permission_allowAllTheTime => '始终允许';

  @override
  String get permission_allowLocation => '允许位置信息';

  @override
  String get permission_allowLocationFirst => '请先允许位置权限。';

  @override
  String permission_allowNamed(String permission) {
    return '允许 $permission';
  }

  @override
  String get permission_allowNotifications => '允许通知';

  @override
  String get permission_appPermissionsSubtitle => '查看应用所需的各项权限。';

  @override
  String get permission_appPermissionsTitle => '应用权限';

  @override
  String get permission_badgeGranted => '已授予';

  @override
  String get permission_badgeOptional => '可选';

  @override
  String get permission_badgeRecommended => '推荐';

  @override
  String get permission_badgeRequired => '必需';

  @override
  String get permission_camera => '相机';

  @override
  String get permission_cameraDescription => '供应用中拍摄照片或录制视频的功能使用。';

  @override
  String get permission_cameraSettingsMessage => '拍摄照片和视频需要相机权限，请在应用设置中开启。';

  @override
  String get permission_cameraWhy => '允许您拍摄照片和录制视频，用于个人资料、聊天及其他应用功能。';

  @override
  String get permission_contacts => '通讯录';

  @override
  String get permission_contactsDescription => '用于查找或选择联系人，以配合相关应用功能。';

  @override
  String get permission_contactsSettingsMessage => '查找和选择联系人需要通讯录权限，请在设置中开启。';

  @override
  String get permission_contactsWhy => '帮助您在使用相关功能时快速查找并选择手机联系人。';

  @override
  String get permission_gateCheckFailed => '检查权限状态失败，请重试。';

  @override
  String get permission_gateSubtitle =>
      'FG Tracker 需要这些权限来接听电话、接收通知并运行考勤、实时追踪与安全区域功能。';

  @override
  String get permission_gateTitle => '需要授权';

  @override
  String get permission_genericSettingsMessage => '需要此权限，请在应用设置中开启。';

  @override
  String get permission_iosLocationServicesOff =>
      '定位服务已关闭。请打开 设置 → 隐私与安全性 → 定位服务 并开启，然后返回。';

  @override
  String get permission_location => '位置信息';

  @override
  String get permission_locationAndNotificationRequired => '需要位置和通知权限才能继续。';

  @override
  String get permission_locationAndNotificationsRequiredHint =>
      '必须授予位置和通知权限才能继续。';

  @override
  String get permission_locationDescription => '考勤签到、实时追踪及安全区域警报（包含后台运行）所必需。';

  @override
  String get permission_locationRequiredToContinue => '需要位置权限才能继续。';

  @override
  String get permission_locationStatusApproximate => '仅允许了粗略位置，需要授予精确位置。';

  @override
  String get permission_locationStatusBlocked => '位置权限已被阻止，请在设置中开启。';

  @override
  String get permission_locationStatusDone => '始终允许 · 精确位置 · GPS已开启';

  @override
  String get permission_locationStatusGpsOff => '设备定位 (GPS) 已关闭。';

  @override
  String get permission_locationStatusNeedAlways => '需要选择“始终允许”。';

  @override
  String get permission_locationStatusNotAllowed => '尚未授予位置权限。';

  @override
  String get permission_locationWhyExtra => '请选择“始终允许”并保持“精确位置”开启。';

  @override
  String get permission_logout => '退出';

  @override
  String get permission_microphone => '麦克风 / 音频';

  @override
  String get permission_microphoneDescription => '供语音聊天、对讲机和语音呼叫等功能使用。';

  @override
  String get permission_microphoneSettingsMessage =>
      '语音、对讲和通话功能需要麦克风权限，请在设置中开启。';

  @override
  String get permission_microphoneWhy => '在您使用相关功能时支持语音交流、对讲传输和电话呼叫。';

  @override
  String permission_notGrantedNamed(String permission) {
    return '未授予 $permission 权限，请重试。';
  }

  @override
  String get permission_notificationRequiredToContinue => '需要通知权限才能继续。';

  @override
  String get permission_notificationSettingsText =>
      'FG Tracker 的通知已关闭。请打开 设置 → 通知 并允许通知。';

  @override
  String get permission_notificationStatusBlocked => '通知已被拦截，请在系统设置中开启。';

  @override
  String get permission_notificationStatusDone => '已允许';

  @override
  String get permission_notificationStatusNotAllowed => '尚未授予通知权限。';

  @override
  String get permission_notifications => '通知';

  @override
  String get permission_notificationsDescription => '接收来电呼叫、聊天消息及考勤/安全区域警报所必需。';

  @override
  String get permission_notificationsWhyExtra => '未授予该权限时，来电将无法响铃提醒。';

  @override
  String get permission_openSettings => '打开设置';

  @override
  String get permission_preciseLocation => '精确位置';

  @override
  String get permission_pushNotifications => '推送通知';

  @override
  String get permission_reasonLocation => '考勤签到、实时位置追踪及安全区域警报需要位置权限。';

  @override
  String get permission_reasonLocationAlways =>
      '请选择“始终允许”，以便在后台运行时也能保持实时追踪和安全区域警报。';

  @override
  String get permission_reasonNotification => '接收来电、聊天消息、考勤和安全区域警报需要通知权限。';

  @override
  String get permission_reasonPrecise => '精准考勤、实时追踪和安全区域警报需要精确位置权限。';

  @override
  String get permission_required => '需要权限';

  @override
  String get permission_selectAllowAllTheTime => '请选择“始终允许”以继续。';

  @override
  String get permission_settingsAndroidAlways =>
      '打开 设置 → 应用权限 → 位置信息，选择“始终允许”。';

  @override
  String get permission_settingsAndroidBlocked =>
      'FG Tracker 的位置权限被拦截。请打开 设置 → 应用权限 → 位置信息 并选择“始终允许”。';

  @override
  String get permission_settingsAndroidPrecise =>
      '打开 设置 → 应用权限 → 位置信息，开启“使用精确位置”。';

  @override
  String get permission_settingsIosAlways => '打开 设置 → 位置，选择“始终”。';

  @override
  String get permission_settingsIosBlocked =>
      'FG Tracker 的位置权限已关闭。请打开 设置 → 位置 并选择“始终”。';

  @override
  String get permission_settingsIosPrecise => '打开 设置 → 位置，开启“精确位置”。';

  @override
  String get permission_skipAndContinue => '跳过并继续';

  @override
  String get permission_turnOnLocation => '开启位置信息';

  @override
  String get permission_turnOnPreciseLocation => '开启精准位置';

  @override
  String get permission_unableToRequest => '无法请求权限。';

  @override
  String get permission_whyWeNeedThis => '为什么需要此权限？';

  @override
  String pkg_goToModule(String title) {
    return '前往 $title';
  }

  @override
  String get pkg_whatYouGet => '包含内容';

  @override
  String get registration_contactNumberHint => '输入联系电话';

  @override
  String get registration_contactNumberLabel => '联系电话';

  @override
  String get registration_doneButton => '完成';

  @override
  String get registration_emailHint => '输入电子邮件地址';

  @override
  String get registration_emailLabel => '电子邮件地址';

  @override
  String get registration_genderFemale => '女';

  @override
  String get registration_genderLabel => '选择性别';

  @override
  String get registration_genderMale => '男';

  @override
  String get registration_genderOther => '其他';

  @override
  String get registration_selectGenderError => '请选择您的性别';

  @override
  String get registration_userNameHint => '输入用户名';

  @override
  String get registration_userNameLabel => '用户名';

  @override
  String get repo_allCallsCleared => '所有通话记录已成功清除';

  @override
  String get repo_callDeleted => '通话记录已成功删除';

  @override
  String get repo_invalidResponse => '无效的响应格式';

  @override
  String get repo_loadLocationsFailed => '加载群组位置失败';

  @override
  String get repo_pkgConflict => '此方案已激活或付款正在进行中。';

  @override
  String get repo_pkgNotFound => '方案目前不可用，请稍后再试。';

  @override
  String get repo_pkgOffline => '无网络连接，请检查网络并重试。';

  @override
  String get repo_pkgSessionExpired => '您的会话已过期，请重新登录。';

  @override
  String get repo_pkgTimeout => '服务器响应时间过长，请重试。';

  @override
  String get repo_selectedCallsDeleted => '选定通话记录已成功删除';

  @override
  String get repo_unnamedGroup => '未命名群组';

  @override
  String safeRoute_activatedSummary(
      String target, String route, String deviation) {
    return '$target • $route • 允许偏离 $deviation';
  }

  @override
  String get safeRoute_activatedTitle => '安全路线已启用';

  @override
  String safeRoute_activeDetails(String distance, String deviation) {
    return '总距离：$distance  •  允许偏离：$deviation';
  }

  @override
  String get safeRoute_activeTitle => '生效中的安全路线';

  @override
  String get safeRoute_alertSettingsDesc => '管理安全路线警报、偏离限额及通知偏好。';

  @override
  String get safeRoute_alertSheetDesc => '团队成员偏离既定安全路线时的实时警报';

  @override
  String get safeRoute_alertTitle => '安全路线偏离警报';

  @override
  String get safeRoute_allowedCorridor => '沿路线的允许走廊';

  @override
  String get safeRoute_allowedDeviation => '允许偏离';

  @override
  String get safeRoute_appBarSubtitle => '为您的团队成员规划一条安全行进路线。';

  @override
  String get safeRoute_best => '最佳';

  @override
  String get safeRoute_clear => '清除';

  @override
  String safeRoute_corridorAlertDesc(String deviation) {
    return '如果成员偏离所选路线超过 $deviation，系统将发送警报。';
  }

  @override
  String get safeRoute_createSubtitle => '4步引导式路线设置';

  @override
  String get safeRoute_createTitle => '创建安全路线';

  @override
  String get safeRoute_destination => '目的地点';

  @override
  String get safeRoute_deviated => '已偏离安全路线';

  @override
  String safeRoute_deviationAlertNote(String distance) {
    return '当成员偏离安全路线超过 $distance 时将触发警报。';
  }

  @override
  String safeRoute_deviationAt(String place, String distance) {
    return '$place (偏离距离：$distance)';
  }

  @override
  String get safeRoute_deviationLimit => '偏离限额';

  @override
  String get safeRoute_deviationSubtitle => '设置允许偏离既定路线的最大距离。';

  @override
  String get safeRoute_distance => '距离';

  @override
  String safeRoute_distanceEta(String distance, int minutes) {
    return '$distance 公里 • $minutes 分钟';
  }

  @override
  String get safeRoute_edit => '编辑安全路线';

  @override
  String get safeRoute_end => '终点';

  @override
  String safeRoute_estTime(int minutes) {
    return '预计用时：$minutes 分钟';
  }

  @override
  String safeRoute_failedToLoad(String error) {
    return '加载失败：$error';
  }

  @override
  String get safeRoute_featureDesc => '为成员设定预定行进路线。一旦有人偏离路线即可即时收到提醒。';

  @override
  String get safeRoute_findingBestRoutes => '正在查找最佳路线...';

  @override
  String get safeRoute_fitRoute => '适配路线';

  @override
  String get safeRoute_group => '群组';

  @override
  String safeRoute_groupWithCount(String group, int count) {
    return '$group ($count 名成员)';
  }

  @override
  String get safeRoute_helpDeviationBody => '设置成员可以偏离既定路线的距离阈值。超出阈值将自动发送警报。';

  @override
  String get safeRoute_helpDeviationTitle => '什么是偏离限额？';

  @override
  String get safeRoute_helpHowBody => '选择成员，设定起点与终点，选取最佳路线并设置允许的偏离范围。';

  @override
  String get safeRoute_helpHowTitle => '如何创建安全路线？';

  @override
  String get safeRoute_helpTitle => '安全路线帮助';

  @override
  String get safeRoute_helpWhatBody => '设定起点和目的地，为团队成员规划安全的通勤或出行路线。';

  @override
  String get safeRoute_helpWhatTitle => '什么是安全路线？';

  @override
  String get safeRoute_hide => '隐藏';

  @override
  String get safeRoute_livePreviewSummaryCaps => '实时预览摘要';

  @override
  String safeRoute_memberDeviated(String name) {
    return '$name 已偏离预定安全路线';
  }

  @override
  String get safeRoute_modeBike => '摩托车';

  @override
  String get safeRoute_modeCustom => '自定义';

  @override
  String get safeRoute_modeCycling => '骑行';

  @override
  String get safeRoute_modeDriving => '驾车';

  @override
  String get safeRoute_modeWalking => '步行';

  @override
  String get safeRoute_noAdminGroups => '未找到管理的群组。请先创建一个群组。';

  @override
  String get safeRoute_noMembersFound => '未找到成员。';

  @override
  String get safeRoute_recommended => '推荐路线';

  @override
  String safeRoute_recommendedRoute(String name) {
    return '$name (推荐)';
  }

  @override
  String safeRoute_routeFor(String name) {
    return '路线 ($name)';
  }

  @override
  String get safeRoute_saveActivate => '保存并激活安全路线';

  @override
  String get safeRoute_saveActivateGroup => '保存并为群组激活安全路线';

  @override
  String get safeRoute_saving => '正在保存...';

  @override
  String get safeRoute_searchPlaceEmpty => '按地区、城市、省份、国家或邮编搜索';

  @override
  String get safeRoute_searchPlaceHint => '搜索地区、城市、省份、国家或邮编...';

  @override
  String get safeRoute_selectDestination => '选择目的地';

  @override
  String get safeRoute_selectGroupCaps => '选择路线的群组';

  @override
  String get safeRoute_selectGroupMsg => '请选择您担任管理员的群组。';

  @override
  String get safeRoute_selectGroupTitle => '选择群组';

  @override
  String get safeRoute_selectMemberCaps => '选择路线的成员';

  @override
  String get safeRoute_selectMemberMsg => '请选择要监控的成员。';

  @override
  String get safeRoute_selectMemberTitle => '选择成员';

  @override
  String safeRoute_selectMembersInGroupCaps(int count) {
    return '选择群组成员（已选 $count 人）';
  }

  @override
  String get safeRoute_selectRoute => '选择路线';

  @override
  String get safeRoute_selectStartLocation => '选择起点';

  @override
  String get safeRoute_selectedRoute => '已选路线';

  @override
  String get safeRoute_setRoutesSubtitle => '为所有群组成员创建并管理安全行进路线。';

  @override
  String get safeRoute_single => '个人';

  @override
  String get safeRoute_singleUser => '单个用户';

  @override
  String get safeRoute_start => '起点';

  @override
  String get safeRoute_startLocation => '出发地点';

  @override
  String get safeRoute_step2Of4 => '第 2 步（共 4 步）';

  @override
  String get safeRoute_stepAction => '操作';

  @override
  String get safeRoute_stepCorridor => '走廊';

  @override
  String safeRoute_stepDeviation(int step) {
    return '$step. 设置允许偏离限额';
  }

  @override
  String safeRoute_stepPreviewApply(int step) {
    return '$step. 预览并生效';
  }

  @override
  String safeRoute_stepPreviewRoute(int step) {
    return '$step. 预览路线';
  }

  @override
  String get safeRoute_stepRoute => '路线';

  @override
  String safeRoute_stepSelectRoute(int step) {
    return '$step. 选择路线';
  }

  @override
  String safeRoute_stepSetRoutesForMembers(int step) {
    return '$step. 为成员设置路线';
  }

  @override
  String safeRoute_stepStartDest(int step) {
    return '$step. 设置起点与终点';
  }

  @override
  String get safeRoute_stepTarget => '目标';

  @override
  String get safeRoute_subtitle => '路线监护';

  @override
  String get safeRoute_summaryAlertTrigger => '警报触发器';

  @override
  String get safeRoute_summaryAlertTriggerDesc => '成员偏离路线时通知管理员';

  @override
  String get safeRoute_summaryMode => '模式';

  @override
  String safeRoute_summaryModeValue(String mode, String distance, int minutes) {
    return '$mode • $distance 公里 • $minutes 分钟';
  }

  @override
  String get safeRoute_summaryRoute => '路线';

  @override
  String get safeRoute_summaryTarget => '目标';

  @override
  String safeRoute_summaryTargetValue(String type, String target) {
    return '$type：$target';
  }

  @override
  String safeRoute_tapMapWaypoints(int count) {
    return '点击地图添加途经点 ($count)';
  }

  @override
  String get safeRoute_tapToSelectDestination => '点击选择目的地';

  @override
  String get safeRoute_tapToSelectGroupMembers => '点击选择并在下方选择成员';

  @override
  String get safeRoute_tapToSelectStart => '点击选择起点';

  @override
  String get safeRoute_title => '安全路线';

  @override
  String get safeRoute_undo => '撤销';

  @override
  String get safeRoute_useCurrentLocation => '使用当前位置';

  @override
  String get safeRoute_zoomIn => '放大';

  @override
  String get safeRoute_zoomOut => '缩小';

  @override
  String safeZone_activatedStatusMsg(String name) {
    return '$name 已启用。';
  }

  @override
  String get safeZone_activatedTitle => '安全区域已启用';

  @override
  String get safeZone_activeAlways247 => '全天候生效（始终）';

  @override
  String safeZone_activeDetails(String radius, String center) {
    return '半径：$radius  •  中心：$center';
  }

  @override
  String get safeZone_activeDuringHours => '仅在选定时段内生效';

  @override
  String get safeZone_activePreview => '生效中 (预览)';

  @override
  String get safeZone_activeTimeSchedule => '生效时间计划';

  @override
  String get safeZone_activeTitle => '生效中的安全区域';

  @override
  String get safeZone_alertSettingsDesc => '管理安全区域、警报距离及通知偏好设置';

  @override
  String get safeZone_alertSheetDesc => '团队成员离开安全区域时的实时警报';

  @override
  String get safeZone_alertTitle => '安全区域警报';

  @override
  String safeZone_allMonitored(int count) {
    return '该安全区域内将对全部 $count 名成员进行实时监护。';
  }

  @override
  String get safeZone_alwaysActive247 => '24/7 全天候生效';

  @override
  String get safeZone_appBarSubtitle => '划定安全防护区。当有人离开该区域时\n即刻向您发送警报。';

  @override
  String safeZone_appliedToGroup(int count) {
    return '该安全区域将应用于所选群组内的全部 $count 名成员。';
  }

  @override
  String get safeZone_areaProtection => '安全区域（区域防护）';

  @override
  String safeZone_assignedBy(String admin) {
    return '由 $admin 分配的安全区域';
  }

  @override
  String get safeZone_assignedYou => '为您分配了一个安全区域';

  @override
  String get safeZone_badgeCaps => '安全区域';

  @override
  String get safeZone_centerDragTitle => '区域中心（拖动移动）';

  @override
  String get safeZone_changeLocationLabel => '更改位置';

  @override
  String get safeZone_circle => '圆形';

  @override
  String safeZone_circleRadius(String radius) {
    return '圆形（$radius）';
  }

  @override
  String safeZone_circleSummary(String radius) {
    return '圆形 • $radius';
  }

  @override
  String safeZone_cornerDragTitle(int number) {
    return '顶点 $number（拖动移动）';
  }

  @override
  String safeZone_cornerLabel(int number) {
    return '顶点 $number';
  }

  @override
  String get safeZone_createTitle => '创建安全区域';

  @override
  String get safeZone_current => '当前';

  @override
  String safeZone_deleteConfirmMsg(String name) {
    return '确定要删除“$name”吗？实时监控将立即停止。';
  }

  @override
  String get safeZone_deleteTitle => '删除安全区域？';

  @override
  String safeZone_deletedMsg(String name) {
    return '$name 已删除。';
  }

  @override
  String get safeZone_deletedTitle => '安全区域已删除';

  @override
  String get safeZone_dragPinToMove => '• 拖动图钉以移动';

  @override
  String get safeZone_edit => '编辑安全区域';

  @override
  String safeZone_endTimeValue(String time) {
    return '结束 $time';
  }

  @override
  String get safeZone_errorTitle => '安全区错误';

  @override
  String get safeZone_exited => '已离开安全区域';

  @override
  String get safeZone_featureCirclePolygonDesc =>
      '绘制 50 米以上的圆形区域或自定义多边形范围，并支持可选的生效时间计划。';

  @override
  String get safeZone_featureCirclePolygonTitle => '安全区域（圆形与多边形）';

  @override
  String get safeZone_featureDesc => '为团队划定安全地理区域。当有人离开安全区时立即收到警报。';

  @override
  String get safeZone_helpHowBody => '选择成员，在地图上选定中心点并设置相应半径。';

  @override
  String get safeZone_helpHowTitle => '如何创建安全区域？';

  @override
  String get safeZone_helpRadiusBody => '根据实际需求设定安全区域半径（500米、1公里、2公里或5公里）。';

  @override
  String get safeZone_helpRadiusTitle => '什么是安全区半径？';

  @override
  String get safeZone_helpTitle => '安全区域帮助';

  @override
  String get safeZone_helpWhatBody => '在地图上划定特定范围，并在成员走出该范围时自动触发警报。';

  @override
  String get safeZone_helpWhatTitle => '什么是安全区域？';

  @override
  String get safeZone_liveAlert => '安全区域实时警报';

  @override
  String get safeZone_locationErrorTitle => '定位错误';

  @override
  String get safeZone_locationPermissionMessage => '请允许访问位置信息以使用您的当前位置。';

  @override
  String safeZone_memberLeft(String name) {
    return '$name 已离开安全区域';
  }

  @override
  String get safeZone_membersMonitored => '成员将在此安全区域内受到实时监护。';

  @override
  String get safeZone_monitoringCaps => '监控中';

  @override
  String safeZone_nearOutsideZone(String place, String zone) {
    return '靠近 $place (在 $zone 之外)';
  }

  @override
  String get safeZone_noMembersRefresh => '未找到成员。下拉刷新或检查您的群组。';

  @override
  String get safeZone_noneForFilter => '此筛选条件下未找到安全区域。';

  @override
  String safeZone_outsideZone(String place, String zone) {
    return '$place (在 $zone 之外)';
  }

  @override
  String safeZone_pausedStatusMsg(String name) {
    return '$name 已暂停。';
  }

  @override
  String get safeZone_polygon => '多边形';

  @override
  String get safeZone_polygonBoundaryTitle => '多边形边界';

  @override
  String safeZone_polygonCorners(int count) {
    return '多边形（$count 个顶点）';
  }

  @override
  String safeZone_polygonCornersSummary(int count) {
    return '多边形 • $count 个顶点';
  }

  @override
  String safeZone_polygonCount(int count) {
    return '多边形（$count）';
  }

  @override
  String get safeZone_polygonIncompleteMessage => '请在地图上至少点击 3 个角以使用多边形模式。';

  @override
  String get safeZone_polygonIncompleteTitle => '多边形不完整';

  @override
  String get safeZone_polygonMinCornersMsg => '请在地图上至少点击 3 个顶点。';

  @override
  String safeZone_polygonPts(int count) {
    return '多边形（$count 个点）';
  }

  @override
  String get safeZone_radiusMetersLabel => '半径（米）';

  @override
  String get safeZone_saveActivate => '保存并激活安全区域';

  @override
  String get safeZone_saveActivateGroup => '保存并为群组激活安全区域';

  @override
  String get safeZone_scheduleEnabledLabel => '已启用时间计划';

  @override
  String get safeZone_scheduleOptionalHint => '可选。关闭则保持该区域 24/7 全天候生效。';

  @override
  String get safeZone_searchAddressHint => '搜索地区、地址、城市或邮编...';

  @override
  String get safeZone_searchAreaHint => '搜索地区、城市或邮编';

  @override
  String get safeZone_searchLocation => '搜索地点...';

  @override
  String get safeZone_selectGroupAdminError => '保存前请选择一个您担任管理员的群组。';

  @override
  String get safeZone_selectGroupCaps => '选择群组';

  @override
  String get safeZone_selectMemberCaps => '选择成员';

  @override
  String get safeZone_setZone => '设置区域';

  @override
  String safeZone_startTimeValue(String time) {
    return '开始 $time';
  }

  @override
  String get safeZone_statusInside => '在安全区域内';

  @override
  String get safeZone_statusLabel => '状态：';

  @override
  String get safeZone_statusOutside => '在安全区域外';

  @override
  String safeZone_stepPreview(int step) {
    return '$step. 预览安全区域';
  }

  @override
  String safeZone_stepRadius(int step) {
    return '$step. 设置安全区半径';
  }

  @override
  String get safeZone_stepReview => '核对';

  @override
  String get safeZone_stepSchedule => '时段';

  @override
  String safeZone_stepSelectLocation(int step) {
    return '$step. 在地图上选择位置';
  }

  @override
  String get safeZone_stepZone => '区域';

  @override
  String get safeZone_subtitle => '区域防护';

  @override
  String get safeZone_summaryAlertTriggerDesc => '成员离开区域时通知管理员';

  @override
  String get safeZone_summaryBoundary => '边界';

  @override
  String get safeZone_summaryLocation => '位置';

  @override
  String safeZone_tabZonesCount(int count) {
    return '区域 ($count)';
  }

  @override
  String get safeZone_tapMapAddCorners => '点击地图添加顶点 • 拖动标记以移动';

  @override
  String get safeZone_title => '安全区域';

  @override
  String safeZone_totalMembers(int count) {
    return '共 $count 名成员';
  }

  @override
  String get safeZone_updatedSuccessMsg => '安全区域更新成功。';

  @override
  String get safeZone_updatedTitle => '安全区域已更新';

  @override
  String get safeZone_zoneActiveLabel => '区域已启用';

  @override
  String get safeZone_zoneDetailsCaps => '区域详情';

  @override
  String get safeZone_zoneNameHint => '例如：上海办公室、家';

  @override
  String get safeZone_zoneNameLabel => '区域名称';

  @override
  String get safeZone_zoneNameOptional => '区域名称（可选）';

  @override
  String get safeZone_zoneRadius => '区域半径';

  @override
  String get safety_accept => '接受';

  @override
  String get safety_acceptedTitle => '已接受';

  @override
  String safety_acceptedTrackingMsg(String name) {
    return '已启用“$name”的实时追踪。';
  }

  @override
  String get safety_activating => '正在激活...';

  @override
  String get safety_activatingTrial => '正在激活 7 天免费试用...';

  @override
  String get safety_active => '有效';

  @override
  String safety_activeDaysLeft(int days) {
    return '生效中（剩余 $days 天）';
  }

  @override
  String get safety_admin => '管理员';

  @override
  String get safety_alertSettings => '警报设置';

  @override
  String get safety_alerts => '警报';

  @override
  String get safety_alertsDesc => '需要立即处理';

  @override
  String safety_amountSaved(String amount) {
    return '已省 $amount';
  }

  @override
  String get safety_apply => '应用';

  @override
  String safety_assignedByCaps(String admin) {
    return '由 $admin 分配';
  }

  @override
  String safety_assignedMonitorsDesc(int count) {
    return '您有 $count 个被分配的监控任务。点击“查看全部”查看详情。';
  }

  @override
  String get safety_assignedRouteYou => '为您分配了一条安全路线';

  @override
  String safety_assignedToYouCount(int count) {
    return '分配给您 ($count)';
  }

  @override
  String get safety_bannerBody => '借助智能安全功能实时监护并守护您的团队。';

  @override
  String get safety_bannerTitle => '您的安全，我们的首要使命';

  @override
  String get safety_buyNow => '立即购买';

  @override
  String get safety_cancelRouteBtn => '取消路线';

  @override
  String safety_cancelRouteConfirmMsg(String name) {
    return '确定要取消“$name”吗？实时路线监控将停止。';
  }

  @override
  String get safety_cancelRouteTitle => '取消安全路线？';

  @override
  String get safety_centerMapOnMember => '将地图居中至成员位置';

  @override
  String get safety_checkout => '结账';

  @override
  String get safety_chooseFeature => '选择安全功能';

  @override
  String get safety_comingSoonBody => '保护团队安全的智能防护功能即将上线。';

  @override
  String get safety_compareAdminLiveView => '管理员实时视图';

  @override
  String get safety_compareAll => '全部对比';

  @override
  String get safety_compareDeviationAlerts => '偏离警报';

  @override
  String get safety_compareEntryExitAlerts => '进出区域警报';

  @override
  String get safety_compareFeature => '功能';

  @override
  String get safety_compareGroupWide => '全群组';

  @override
  String get safety_compareMembers => '成员';

  @override
  String get safety_comparePersonal => '个人';

  @override
  String safety_comparePriceInterval(String interval) {
    return '价格 / $interval';
  }

  @override
  String get safety_compareSafeRoutes => '安全路线';

  @override
  String get safety_compareSafeZones => '安全区域';

  @override
  String get safety_completeBtn => '完成';

  @override
  String safety_consentStatus(String status) {
    return '同意状态：$status';
  }

  @override
  String get safety_contactSupport => '联系支持团队';

  @override
  String get safety_coordinatesLabel => '坐标';

  @override
  String safety_corridorMeters(int meters) {
    return '走廊 $meters米';
  }

  @override
  String safety_couponApplied(String code) {
    return '已应用 $code';
  }

  @override
  String safety_couponLabel(String code) {
    return '优惠券 $code';
  }

  @override
  String get safety_createdByYouCaps => '由您创建';

  @override
  String safety_daysAgoShort(int count) {
    return '$count天前';
  }

  @override
  String safety_declinedItemMsg(String name) {
    return '您已拒绝“$name”。';
  }

  @override
  String get safety_declinedTitle => '已拒绝';

  @override
  String safety_declinedTrackingMsg(String name) {
    return '您已拒绝“$name”的追踪。';
  }

  @override
  String get safety_defaultFeatureAlerts => '即时警报';

  @override
  String get safety_defaultFeatureMonitoring => '实时监控';

  @override
  String get safety_deviationLimitMetersLabel => '偏离限制（米，最小 50）';

  @override
  String get safety_dismiss => '关闭';

  @override
  String get safety_editAnytime => '您可以在日后随时对其进行修改或停用。';

  @override
  String get safety_enterCouponError => '请输入优惠码';

  @override
  String get safety_expired => '已过期';

  @override
  String get safety_faqGroupSeats => '以后可以增加更多席位吗？可以，您可以随时在订阅中管理席位。';

  @override
  String get safety_faqSinglePlan => '单人方案适合谁？适合在单个账号上进行个人安全监控。';

  @override
  String get safety_faqTaxes => '价格是否含税？适用的 GST 税费将在付款前的结账页面计算。';

  @override
  String get safety_featureConsentDesc => '成员可接受或拒绝请求；3 次定位防抖过滤有效防止误报。';

  @override
  String get safety_featureConsentTitle => '同意机制与智能警报';

  @override
  String get safety_featureLiveMapDesc =>
      '在地图上实时查看移动轨迹与状态（区域内、区域外、路线中、已偏离、已到达）。';

  @override
  String get safety_featureLiveMapTitle => '实时追踪地图';

  @override
  String get safety_featureRouteModesDesc =>
      '支持驾车、摩托车、步行、骑行或自定义途经点走廊追踪，并提供偏离警报。';

  @override
  String get safety_featureRouteModesTitle => '安全路线（5 种模式 + 自定义）';

  @override
  String get safety_filterAll => '全部';

  @override
  String get safety_filterAssignedToMe => '分配给我的';

  @override
  String get safety_filterCreatedByMe => '我创建的';

  @override
  String get safety_freeTrialDetails => '免费试用详情';

  @override
  String get safety_freeTrialTitle => '免费试用';

  @override
  String get safety_geofencesSubtitle => '地理围栏、实时路线走廊与即时警报';

  @override
  String get safety_getGroup => '获取群组版';

  @override
  String get safety_getSingle => '获取单人版';

  @override
  String get safety_groupMembersSeats => '群组成员（席位）';

  @override
  String get safety_groupPlan => '群组方案';

  @override
  String get safety_groupPlanCaps => '群组方案';

  @override
  String get safety_gstIncluded => '已含 GST';

  @override
  String safety_gstPercent(String percent) {
    return 'GST ($percent%)';
  }

  @override
  String get safety_heroDesc => '通过实时地图追踪、自定义边界和基于同意的监控，保护员工、外勤人员及家人的安全。';

  @override
  String safety_hoursAgoShort(int count) {
    return '$count小时前';
  }

  @override
  String get safety_howManyMembers => '需要追踪多少名成员？';

  @override
  String get safety_howRoute1 => '1. 在地图上设置起点和终点路线。';

  @override
  String get safety_howRoute2 => '2. 为您自己或群组成员分配席位。';

  @override
  String get safety_howRoute3 => '3. 当有人偏离路线时，立即接收偏离警报。';

  @override
  String get safety_howZone1 => '1. 在地图上绘制或选择安全区域地理围栏。';

  @override
  String get safety_howZone3 => '3. 立即接收进入和离开通知。';

  @override
  String get safety_keepBtn => '保留';

  @override
  String get safety_liveMemberRouteStatus => '成员实时路线状态';

  @override
  String get safety_liveMemberStatusCaps => '成员实时状态';

  @override
  String get safety_liveTrackingCaps => '实时追踪';

  @override
  String safety_liveTrackingNowEnabledMsg(String name) {
    return '现已为“$name”启用实时追踪。';
  }

  @override
  String get safety_manageSafety => '管理安全';

  @override
  String get safety_mapCityPark => '城市公园';

  @override
  String get safety_mapMainRoad => '主干道';

  @override
  String get safety_mapMarketLane => '集市巷';

  @override
  String get safety_mapRiver => '河畔';

  @override
  String get safety_mapStationRoad => '车站路';

  @override
  String get safety_markAsRead => '标为已读';

  @override
  String safety_memberNumber(int id) {
    return '成员 #$id';
  }

  @override
  String safety_minutesAgoShort(int count) {
    return '$count分钟前';
  }

  @override
  String safety_monitoredMembersCount(int count) {
    return '受监控成员 ($count)';
  }

  @override
  String get safety_needHelpBody => '如需任何安全相关支持，请联络我们的技术客服团队。';

  @override
  String get safety_nextReviewPay => '下一步：核对与支付';

  @override
  String get safety_noAlertLogs => '暂无警报日志。';

  @override
  String get safety_noAlertsYet => '暂无警报。创建安全区或安全路线即可开始监控。';

  @override
  String get safety_noCoordinatesYet => '暂无坐标';

  @override
  String get safety_noPingYet => '暂无定位信号';

  @override
  String get safety_noPlansAvailable => '当前选择暂无可用方案。';

  @override
  String get safety_noRoutesForFilter => '此筛选条件下未找到安全路线。';

  @override
  String get safety_now => '刚刚';

  @override
  String get safety_openZoneAndRoute => '打开安全区域与路线';

  @override
  String get safety_openingPayment => '正在打开支付页面...';

  @override
  String get safety_orderSummaryTitle => '订单摘要';

  @override
  String get safety_origin => '起点';

  @override
  String get safety_paidPlansDesc => '需要更多席位或无限监控？对比方案与价格';

  @override
  String get safety_paidPlansTitle => '单人与群组付费方案';

  @override
  String get safety_paused => '已暂停';

  @override
  String safety_payAmount(String amount) {
    return '支付 $amount';
  }

  @override
  String get safety_paymentCancelledMsg => '支付在完成前已取消。';

  @override
  String get safety_paymentErrorTitle => '支付错误';

  @override
  String get safety_paymentFailedMsg => '未能完成支付，请重试。';

  @override
  String get safety_paymentNetworkMsg => '支付过程中出现网络问题，请重试。';

  @override
  String get safety_perSeatPlusGst => '每席位 · + GST';

  @override
  String safety_perSeatPrice(String price) {
    return '$price/席位';
  }

  @override
  String get safety_plansSubtitle => '对比并选择您的方案';

  @override
  String get safety_plansTitle => '安全方案与价格';

  @override
  String get safety_plusGst => '+ GST';

  @override
  String safety_privateModeMobile(String mobile) {
    return '$mobile • 隐私模式';
  }

  @override
  String get safety_promoCodeHint => '有优惠码？在此输入';

  @override
  String get safety_quickOverview => '快速概览';

  @override
  String get safety_realTimeMonitoring => '实时安全监控';

  @override
  String get safety_recentAlerts => '最近警报';

  @override
  String get safety_recenter => '重新居中';

  @override
  String get safety_reconnectingCaps => '正在重连...';

  @override
  String get safety_refreshLiveLocation => '刷新实时位置';

  @override
  String get safety_reject => '拒绝';

  @override
  String get safety_removing => '正在移除';

  @override
  String safety_routeAssignedBy(String admin) {
    return '由 $admin 分配的安全路线';
  }

  @override
  String get safety_routeBadgeCaps => '安全路线';

  @override
  String get safety_routeDetailsEditTitle => '安全路线详情与编辑';

  @override
  String get safety_routeLiveAlert => '安全路线实时警报';

  @override
  String safety_routeMarkedAsMsg(String name, String status) {
    return '已将 $name 标记为$status。';
  }

  @override
  String get safety_routeNameLabel => '路线名称';

  @override
  String get safety_routeUpdatedSuccessMsg => '安全路线更新成功。';

  @override
  String get safety_routeUpdatedTitle => '安全路线已更新';

  @override
  String get safety_safeMonitor => '安全监控';

  @override
  String get safety_safeNow => '当前安全';

  @override
  String get safety_safeNowDesc => '所有成员均在安全区域/路线内';

  @override
  String get safety_safeRouteProtection => '安全路线（路线防护）';

  @override
  String get safety_saveChanges => '保存更改';

  @override
  String get safety_savedItemsSubtitle => '管理已创建的安全区域、安全路线与警报';

  @override
  String get safety_savedItemsTitle => '区域、路线与警报日志';

  @override
  String get safety_searchLocalityHint => '搜索地区、街道、城市、省份、邮编...';

  @override
  String safety_seatsCount(int count) {
    return '$count 个席位';
  }

  @override
  String safety_seatsEdit(int count) {
    return '$count 个席位 · 编辑';
  }

  @override
  String safety_secondsAgo(int count) {
    return '$count秒前';
  }

  @override
  String get safety_securedAppleIap => '由 Apple 应用内购买提供安全保障';

  @override
  String get safety_securedRazorpay => 'UPI、银行卡与网银 · 由 Razorpay 提供安全保障';

  @override
  String get safety_selectNewRoute => '选择新路线';

  @override
  String get safety_selectPlan => '选择方案';

  @override
  String get safety_selectStart => '选择起点';

  @override
  String safety_selectedLocation(String location) {
    return '已选：$location';
  }

  @override
  String get safety_sevenDayFreeTrialCta => '7 天免费试用 ›';

  @override
  String get safety_sevenDaysFree => '7 天免费';

  @override
  String get safety_singleUserCaps => '单用户';

  @override
  String get safety_startFreeTrial => '开始免费试用';

  @override
  String get safety_startSevenDayTrial => '开始 7 天免费试用';

  @override
  String get safety_statusArrived => '已到达目的地';

  @override
  String get safety_statusCancelled => '已取消';

  @override
  String get safety_statusCompleted => '已完成';

  @override
  String safety_statusDeviatedMeters(int meters) {
    return '已偏离（偏离路线 $meters米）';
  }

  @override
  String get safety_statusLabel => '状态';

  @override
  String get safety_statusOffRoute => '已偏离路线';

  @override
  String get safety_statusOnRoute => '在路线上';

  @override
  String get safety_statusWaitingGps => '正在等待 GPS 信号';

  @override
  String get safety_stepPlan => '方案';

  @override
  String get safety_stepReviewAndPay => '核对与支付';

  @override
  String get safety_stepSeats => '席位';

  @override
  String safety_stepSelectGroup(int step) {
    return '$step. 选择群组';
  }

  @override
  String safety_stepSelectMember(int step) {
    return '$step. 选择成员';
  }

  @override
  String safety_subtotalSeats(int count) {
    return '小计（$count 个席位）';
  }

  @override
  String get safety_subtotalSingle => '小计（1 位用户）';

  @override
  String safety_tabAlertsCount(int count) {
    return '警报 ($count)';
  }

  @override
  String get safety_tabFaq => '常见问题';

  @override
  String get safety_tabFeatures => '功能特点';

  @override
  String get safety_tabHowItWorks => '工作原理';

  @override
  String get safety_tabIndividual => '个人';

  @override
  String safety_tabRoutesCount(int count) {
    return '路线 ($count)';
  }

  @override
  String get safety_tagline => '时刻守护，保持连接。';

  @override
  String get safety_tapForLiveMap => '点击查看实时地图';

  @override
  String get safety_tapToFocus => '点击聚焦';

  @override
  String get safety_timeLabel => '时间';

  @override
  String get safety_title => '安全守护';

  @override
  String get safety_total => '总计';

  @override
  String get safety_totalPayable => '应付总额';

  @override
  String get safety_trackingDeclinedByUser => '用户已拒绝追踪';

  @override
  String safety_trackingDeclinedDesc(String feature) {
    return '用户已拒绝此$feature的追踪请求。';
  }

  @override
  String get safety_trialActivatedMsg => '您的 7 天安全区域与安全路线免费试用现已激活。';

  @override
  String get safety_trialActivatedTitle => '免费试用已激活';

  @override
  String safety_trialActiveDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '7天免费试用生效中（剩余$days天）',
      one: '7天免费试用生效中（剩余1天）',
    );
    return '$_temp0';
  }

  @override
  String get safety_trialBullet1 => '7 天免费使用安全区域与安全路线功能';

  @override
  String get safety_trialBullet2 => '最多创建 2 个有效监控并追踪最多 2 名成员';

  @override
  String get safety_trialBullet3 => '包含实时地图追踪、接受/拒绝同意机制与推送警报';

  @override
  String get safety_trialOverviewSubtitle => '7 天免费试用与功能概览';

  @override
  String safety_trialStartedMsg(String feature) {
    return '已为 $feature 激活 7 天免费试用。';
  }

  @override
  String get safety_trialStartedTitle => '试用已开始';

  @override
  String get safety_trialUsed => '7 天免费试用已用完 — 请在下方选择方案';

  @override
  String get safety_unreadCaps => '未读';

  @override
  String safety_updatedAgo(String time) {
    return '$time前更新';
  }

  @override
  String get safety_viewAllMembers => '查看全部成员';

  @override
  String get safety_viewDetails => '查看详情';

  @override
  String get safety_viewLiveMap => '查看实时地图';

  @override
  String get safety_viewPlansBanner => '查看个人与团队方案 / 开始 7 天免费试用';

  @override
  String get safety_viewPlansUpgrade => '查看方案与升级';

  @override
  String get safety_waitingAcceptanceDesc => '一旦用户接受此请求，实时位置将自动显示。';

  @override
  String get safety_waitingInitialGps => '正在等待被监控成员的初始 GPS 数据...';

  @override
  String get safety_waitingUserAcceptance => '等待用户接受';

  @override
  String get safety_whatYouGet => '包含权益';

  @override
  String get safety_zoneAndRouteTitle => '安全区域与安全路线';

  @override
  String get scanText_autoDetect => '自动检测';

  @override
  String get scanText_cameraNotReady => '相机未就绪';

  @override
  String get scanText_cameraPermissionDenied => '相机权限被拒绝。请允许访问相机以扫描文本。';

  @override
  String get scanText_cameraPermissionDeniedSettings =>
      '相机权限被拒绝。请在“设置”中允许使用相机。';

  @override
  String get scanText_cameraPermissionPermanentlyDenied =>
      '相机权限已被永久拒绝。请在“设置”中允许。';

  @override
  String get scanText_cameraPermissionPermanentlyDeniedLong =>
      '相机权限已被永久拒绝。请在“设置”中允许使用相机。';

  @override
  String get scanText_cameraPreviewFailed => '相机预览启动失败，请重试。';

  @override
  String get scanText_chooseGallerySubtitle => '从设备中选择任意现有照片';

  @override
  String get scanText_chooseGalleryTitle => '从相册选择';

  @override
  String get scanText_clearText => '清空文本';

  @override
  String get scanText_copyText => '复制文本';

  @override
  String get scanText_editableScannedText => '可编辑的扫描文本';

  @override
  String get scanText_enableCameraAccess => '请开启相机权限。';

  @override
  String get scanText_extractingText => '正在从图片提取文本...';

  @override
  String get scanText_failedStartPreview => '启动相机预览失败。';

  @override
  String get scanText_insert => '插入';

  @override
  String get scanText_noTextFound => '未识别到文本，请使用清晰的照片重试';

  @override
  String get scanText_noTextToCopy => '没有可复制的文本';

  @override
  String get scanText_noTextToSend => '没有可发送的文本';

  @override
  String get scanText_noTextToShare => '没有可分享的文本';

  @override
  String get scanText_permissionRequired => '需要权限';

  @override
  String get scanText_rescan => '重新扫描';

  @override
  String get scanText_resultHint => '扫描出的文本将显示在这里。点击任意位置进行编辑...';

  @override
  String get scanText_resultTitle => '扫描结果';

  @override
  String get scanText_scanningAndInserting => '正在扫描并插入...';

  @override
  String get scanText_scanningTitle => '正在扫描...';

  @override
  String get scanText_selectPhotoSource => '选择图片来源以扫描文本';

  @override
  String get scanText_startingCamera => '正在启动相机...';

  @override
  String get scanText_takePhotoSubtitle => '拍摄文件、纸张、书籍或屏幕照片';

  @override
  String get scanText_takePhotoTitle => '使用相机拍照';

  @override
  String get scanText_title => '扫描文本';

  @override
  String scanText_wordCharCount(int words, int chars) {
    return '$words 词 • $chars 字符';
  }

  @override
  String share_appMessage(String playStoreUrl, String appStoreUrl) {
    return '在 FG Tracker 上追踪您的团队并保持联系！\n\nAndroid 下载：$playStoreUrl\n\niOS 下载：$appStoreUrl';
  }

  @override
  String get share_appSubtitle => '通过任意应用邀请好友和团队';

  @override
  String get share_appTitle => '分享 FG Tracker';

  @override
  String get share_failed => '暂时无法分享，请重试。';

  @override
  String get share_fileNotAvailable => '所选文件不可用或无法读取。';

  @override
  String share_fileTooLarge(String fileName, String limitMb) {
    return '$fileName 超过了 $limitMb MB 大小限制。';
  }

  @override
  String get share_locationNotReady => '正在获取当前位置，请稍后再试。';

  @override
  String get share_loginRequiredToComplete => '请先登录以完成分享。';

  @override
  String get share_noInternet => '无网络连接。请连接后重试。';

  @override
  String get share_nothingToShare => '没有可分享的内容。';

  @override
  String get share_permissionDenied => '访问共享文件时权限被拒绝。';

  @override
  String get share_sentSuccess => '分享成功';

  @override
  String get share_toTitle => '分享给';

  @override
  String get share_viaApps => '通过应用分享';

  @override
  String get sheet_addGroupMember => '添加群组成员';

  @override
  String get sheet_admin => '管理员';

  @override
  String get sheet_attachSubtitle => '与团队共享文件和媒体';

  @override
  String get sheet_attachUpload => '附加 / 上传';

  @override
  String get sheet_attendance => '考勤';

  @override
  String get sheet_callOptions => '通话选项';

  @override
  String get sheet_cantRemoveSelf => '您不能将自己从群组中移除。';

  @override
  String get sheet_contact => '联系人';

  @override
  String get sheet_contactsNotOnApp => '您的联系人尚未使用 FG Tracker。';

  @override
  String get sheet_document => '文档';

  @override
  String get sheet_groupMembers => '群组成员';

  @override
  String get sheet_location => '位置';

  @override
  String get sheet_memberRemoved => '成员已成功移除';

  @override
  String get sheet_noMembers => '未找到成员';

  @override
  String get sheet_noRegisteredContacts => '没有已注册的联系人';

  @override
  String get sheet_noUserFound => '未找到用户';

  @override
  String get sheet_normalAudioCall => '普通语音通话';

  @override
  String get sheet_normalAudioCallSubtitle => '标准清晰音质';

  @override
  String sheet_registeredContacts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count位已注册联系人',
      one: '1位已注册联系人',
    );
    return '$_temp0';
  }

  @override
  String sheet_removeMemberConfirm(String name) {
    return '确定要将 $name 从群组中移除吗？';
  }

  @override
  String get sheet_removeMemberTitle => '移除成员';

  @override
  String get sheet_searchContacts => '搜索联系人';

  @override
  String get sheet_walkieCall => '对讲通话';

  @override
  String get sheet_walkieCallSubtitle => '一键即通通信';

  @override
  String get sos_addDetailsMandatory => '补充说明 (必填)';

  @override
  String get sos_addDetailsOptional => '补充说明 (可选)';

  @override
  String get sos_addFamilyMember => '添加家庭成员';

  @override
  String get sos_addFamilyMemberRequired => '发送 SOS 紧急求救前请至少添加 1 位家庭成员';

  @override
  String get sos_addPhotoHint => '附上照片有助于他人快速了解现场状况。';

  @override
  String get sos_addPhotoOptional => '添加现场照片 (可选)';

  @override
  String get sos_alertSent => 'SOS 求救信号已发出！';

  @override
  String get sos_alertSentToNearby => '您的求救警报已发送给附近的人。';

  @override
  String get sos_alertWillBeSent => '警报将发送给附近的联络人';

  @override
  String get sos_alertWillBeSentFamily => '您的警报将同时发送给附近人员及紧急联系家属。';

  @override
  String sos_availableUsers(int count) {
    return '$count 位可用用户';
  }

  @override
  String get sos_detailsHint => '请输入其他补充信息...';

  @override
  String get sos_detailsMandatoryForOther => '选择“其他”原因时必须填写补充说明';

  @override
  String get sos_howItWorks => '运作流程';

  @override
  String get sos_howItWorksIntro => 'SOS 求救警报可在紧急情况下及时通知附近的人员和您的家人。';

  @override
  String get sos_howItWorksTitle => 'SOS 紧急求救如何运作？';

  @override
  String get sos_liveTrackingStarted => '实时追踪已启动';

  @override
  String sos_locationSharedWithFamily(int count) {
    return '正在与 $count 位家庭成员共享您的实时位置';
  }

  @override
  String sos_membersSelected(int count) {
    return '已选择 $count 位成员';
  }

  @override
  String get sos_needHelp => '需要帮助吗？';

  @override
  String get sos_needHelpBody => '向附近的人发送 SOS 警报。\n他们将收到提醒并前来协助您。';

  @override
  String get sos_noMatchFound => '未找到匹配项';

  @override
  String get sos_noUsersFound => '未找到用户';

  @override
  String get sos_notifyFamilyTitle => '通知您的家人 (需选择 1 至 5 位)';

  @override
  String get sos_notifyUpdates => '有最新动态我们将第一时间通知您';

  @override
  String get sos_okGotIt => '知道了';

  @override
  String get sos_peopleWithinRadius => '方圆 2 公里范围内的人员';

  @override
  String get sos_privacyNote => '隐私安全第一。您的实时位置仅在 SOS 警报生效期间共享。';

  @override
  String get sos_reasonAccident => '交通事故';

  @override
  String get sos_reasonMedical => '医疗急救';

  @override
  String get sos_reasonOther => '其他';

  @override
  String get sos_reasonSafety => '人身安全';

  @override
  String get sos_reasonThreat => '威胁/危险';

  @override
  String get sos_required => '必需';

  @override
  String get sos_searchUsers => '搜索用户';

  @override
  String get sos_selectReason => '选择紧急原因';

  @override
  String get sos_sendSosAlert => '立即发送 SOS 警报';

  @override
  String get sos_stayCalm => '请保持冷静，救援正在赶来';

  @override
  String get sos_step1Body => '点击 SOS 按钮向附近人员发出紧急警报。';

  @override
  String get sos_step1Title => '1. 发出 SOS 警报';

  @override
  String get sos_step2Body => '附近人员将收到包含您精确位置的紧急警报。';

  @override
  String get sos_step2Title => '2. 通知附近人群';

  @override
  String get sos_step3Body => '附近的人可以查看警报并尽快前往协助您。';

  @override
  String get sos_step3Title => '3. 迅速获得援助';

  @override
  String get sos_step4Body => '您的家人将立即收到您的 SOS 求救信息。';

  @override
  String get sos_step4Title => '4. 家属即时获悉';

  @override
  String get sos_subtitle => '向附近人员发送警报';

  @override
  String get sos_title => 'SOS 求救';

  @override
  String get sos_willBeNotified => '将收到通知';

  @override
  String status_activeCount(int count) {
    return '$count 个有效';
  }

  @override
  String get status_addToMyStatus => '添加到我的状态';

  @override
  String get status_allContacts => '所有联系人';

  @override
  String get status_cameraAccessFailed => '无法访问相机';

  @override
  String get status_captionHint => '添加说明...';

  @override
  String get status_changeMedia => '更换媒体';

  @override
  String status_dayAtTime(String day, String time) {
    return '$day $time';
  }

  @override
  String get status_deleted => '状态已删除';

  @override
  String get status_deletedByOwner => '此状态已被作者删除';

  @override
  String get status_exceptContacts => '排除联系人';

  @override
  String get status_exceptSelected => '排除所选';

  @override
  String get status_flip => '翻转';

  @override
  String get status_gallery => '相册';

  @override
  String get status_modePhoto => '照片';

  @override
  String get status_modeText => '文字';

  @override
  String get status_modeVideo => '视频';

  @override
  String get status_myStatus => '我的状态';

  @override
  String get status_new => '新状态';

  @override
  String get status_noCamera => '无可用相机';

  @override
  String get status_noLongerAvailable => '此状态已不可用';

  @override
  String get status_noViewsYet => '暂无浏览';

  @override
  String get status_onlyShareWith => '仅分享给';

  @override
  String get status_pause => '暂停';

  @override
  String get status_pinchZoomHint => '双指捏合可缩放照片';

  @override
  String get status_play => '播放';

  @override
  String get status_postStatus => '发布状态';

  @override
  String get status_previewStatus => '预览状态';

  @override
  String get status_privacy => '隐私';

  @override
  String get status_privacyTitle => '状态隐私';

  @override
  String get status_publishFailed => '无法发布状态';

  @override
  String get status_replyHint => '回复状态...';

  @override
  String get status_retake => '重拍';

  @override
  String get status_selectPhotoFirst => '请先拍照或选择照片';

  @override
  String get status_selectVideoFirst => '请先拍摄或选择视频';

  @override
  String get status_shareUpdatesHint => '与您的团队分享动态';

  @override
  String get status_tapVideoHint => '点击视频播放 / 暂停';

  @override
  String get status_textRequired => '文字状态需要输入文字内容';

  @override
  String get status_title => '状态';

  @override
  String get status_typeHint => '输入状态...';

  @override
  String get status_uploadFailed => '上传失败';

  @override
  String get status_viewMyStatus => '查看我的状态';

  @override
  String get status_viewed => '已查看';

  @override
  String status_viewedBy(int count) {
    return '$count 人已查看';
  }

  @override
  String status_viewsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 次浏览',
      one: '1 次浏览',
    );
    return '$_temp0';
  }

  @override
  String get status_whoCanSee => '谁可以看到？';

  @override
  String get support_changeTopic => '更改';

  @override
  String get support_composerHint => '请输入您的反馈或留言…';

  @override
  String support_describePrompt(Object topic, Object type) {
    return '请在下方详细描述您关于「$topic」的「$type」，以便我们更快为您提供帮助。';
  }

  @override
  String get support_emptyMessageError => '请简短描述您的反馈或问题。';

  @override
  String get support_headerSubtitle => '帮助与反馈助手';

  @override
  String get support_headerTitle => 'FG 支持';

  @override
  String get support_hintChooseRelated => '请在上方选择具体项…';

  @override
  String get support_hintChooseTopic => '请选择上方功能…';

  @override
  String get support_hintChooseType => '请选择上方选项…';

  @override
  String get support_hintCompleted => '已准备好发送 — 请在下方选择邮件或 WhatsApp';

  @override
  String get support_menuSubtitle => '分享反馈或报告问题';

  @override
  String get support_menuTitle => '帮助与反馈';

  @override
  String support_selectRelatedPrompt(String topic) {
    return '这与「$topic」的哪一项有关？';
  }

  @override
  String support_selectTypePrompt(Object topic) {
    return '了解 — $topic。您需要哪种支持或反馈？';
  }

  @override
  String get support_sendEmail => '通过邮件发送';

  @override
  String get support_sendWhatsApp => '通过 WhatsApp 发送';

  @override
  String get support_sentConfirmed => '反馈内容已在您选择的应用中准备好，感谢您帮助改进 FG Tracker！';

  @override
  String get support_skipDetails => '跳过并继续';

  @override
  String get support_startOver => '重新开始';

  @override
  String get support_subAttCamera => '相机/自拍验证';

  @override
  String get support_subAttPunch => '打卡签到/签退';

  @override
  String get support_subAttReport => '位置/考勤报表';

  @override
  String get support_subBannerAnalytics => '点击量/曝光统计';

  @override
  String get support_subBannerKyc => '广告主KYC验证';

  @override
  String get support_subBannerUpload => '广告上传/审核状态';

  @override
  String get support_subCallDrop => '通话中断/连接问题';

  @override
  String get support_subCallQuality => '通话音视频质量';

  @override
  String get support_subCallRinging => '来电响铃/通知';

  @override
  String get support_subChatDelivery => '消息发送/接收';

  @override
  String get support_subChatGroup => '群聊/管理员设置';

  @override
  String get support_subChatMedia => '媒体/位置分享';

  @override
  String get support_subOtherAccount => '账号/资料/登录';

  @override
  String get support_subOtherCrash => '应用卡顿/闪退';

  @override
  String get support_subOtherFeature => '新功能建议';

  @override
  String get support_subPayActivation => '套餐激活/续费';

  @override
  String get support_subPayCoupon => '优惠券/价格咨询';

  @override
  String get support_subPayFailed => '扣款/支付失败';

  @override
  String get support_subRouteCreate => '创建路线/途经点';

  @override
  String get support_subRouteDeviation => '偏离路线提醒';

  @override
  String get support_subRouteLive => '实时路线追踪';

  @override
  String get support_subTrackAccuracy => '定位不准/地图显示';

  @override
  String get support_subTrackBackground => '后台/电量同步';

  @override
  String get support_subTrackUpdate => '位置未更新';

  @override
  String get support_subWalkieAudio => '音频/语音延迟';

  @override
  String get support_subWalkieChannel => '频道/麦克风问题';

  @override
  String get support_subWalkieSeats => '成员席位/分配';

  @override
  String get support_subZoneAlert => '进出区域提醒异常';

  @override
  String get support_subZoneMembers => '成员分配';

  @override
  String get support_subZoneSetup => '创建/编辑安全区';

  @override
  String get support_summaryMessageLabel => '详情';

  @override
  String get support_summaryModuleLabel => '功能模块';

  @override
  String get support_summaryRelatedLabel => '相关项';

  @override
  String get support_summaryTitle => '支持请求摘要';

  @override
  String get support_summaryTypeLabel => '类别';

  @override
  String get support_topicAttendance => '考勤';

  @override
  String get support_topicBannerAds => '横幅广告';

  @override
  String get support_topicCalls => '通话';

  @override
  String get support_topicChat => '聊天';

  @override
  String get support_topicChatCalls => '聊天与通话';

  @override
  String get support_topicOther => '其他';

  @override
  String get support_topicPlansPayments => '套餐与付款';

  @override
  String get support_topicSafeRoute => '安全路线';

  @override
  String get support_topicSafeZone => '安全区域';

  @override
  String get support_topicTracking => '实时追踪';

  @override
  String get support_topicWalkie => '对讲机';

  @override
  String get support_typeAccountBilling => '套餐/付款帮助';

  @override
  String get support_typeFeedback => '意见反馈 / 建议';

  @override
  String get support_typeIssue => '报告问题';

  @override
  String get support_typeOther => '其他咨询';

  @override
  String get support_welcomePrompt => '您好！请选择您需要支持或反馈的功能：';

  @override
  String get track_admin => '管理员';

  @override
  String get track_applyRadius => '应用半径';

  @override
  String get track_checkNetworkConnection => '请检查网络连接后重试。';

  @override
  String get track_checkNetworkMembers => '请检查网络连接后重试以查看附近成员。';

  @override
  String get track_currentLocation => '当前位置';

  @override
  String get track_custom => '自定义';

  @override
  String track_customWithValue(String radius) {
    return '自定义 ($radius)';
  }

  @override
  String track_distanceAway(String distance) {
    return '距离 $distance';
  }

  @override
  String get track_enable => '开启';

  @override
  String get track_enableGpsBody => '若要实时追踪群组位置，请开启手机 GPS。';

  @override
  String get track_enableGpsTitle => '开启 GPS 定位';

  @override
  String get track_errorFailedLoadGroups => '加载群组失败';

  @override
  String get track_errorLoadGroupLocations => '加载群组位置失败，请重试。';

  @override
  String get track_errorLoadGroups => '无法加载群组，请重试。';

  @override
  String get track_errorLoadMembers => '无法加载附近成员，请重试。';

  @override
  String get track_errorNoInternet => '无网络连接，请检查您的网络。';

  @override
  String get track_errorServer => '无法连接到服务器，请重试。';

  @override
  String track_groupCode(String code) {
    return '代码：$code';
  }

  @override
  String get track_groupMembers => '群组成员';

  @override
  String track_groupMembersAndCode(int count, String code) {
    return '$count 名成员 • 代码：$code';
  }

  @override
  String get track_groupTab => '群组';

  @override
  String track_groupsCount(int count) {
    return '$count 个群组';
  }

  @override
  String track_groupsHeader(int count) {
    return '群组 ($count)';
  }

  @override
  String get track_helpGroupBody => '创建群组以同时追踪多位成员。';

  @override
  String get track_helpGroupTitle => '如何添加群组？';

  @override
  String get track_helpLiveBody => '在地图上实时追踪团队成员的具体位置。';

  @override
  String get track_helpLiveTitle => '什么是实时追踪？';

  @override
  String get track_helpRadiusBody => '设定用于在地图上搜索周边成员的区域范围。';

  @override
  String get track_helpRadiusTitle => '什么是追踪半径？';

  @override
  String get track_helpTitle => '追踪帮助';

  @override
  String track_lastSeen(String time) {
    return '最后在线：$time';
  }

  @override
  String track_liveCount(int count) {
    return '$count 在线';
  }

  @override
  String get track_liveMembers => '在线成员';

  @override
  String get track_liveTracking => '实时追踪';

  @override
  String get track_locating => '正在定位...';

  @override
  String get track_locationHidden => '位置已隐藏';

  @override
  String get track_locationUnavailable => '位置不可用';

  @override
  String get track_mapOfflineBody => '需要连接网络以加载实时地图数据及成员位置。';

  @override
  String get track_mapTheme => '地图主题';

  @override
  String get track_mapUnavailableOffline => '离线状态下地图不可用';

  @override
  String get track_member => '成员';

  @override
  String track_memberPausedSharing(String name) {
    return '$name 已暂停位置共享，其实时位置暂不可用。';
  }

  @override
  String track_membersHeader(int count) {
    return '成员 ($count)';
  }

  @override
  String track_membersLive(int count) {
    return '$count 位成员在线';
  }

  @override
  String get track_menuMembers => '成员';

  @override
  String get track_menuRefreshMap => '刷新地图';

  @override
  String get track_menuTheme => '地图主题';

  @override
  String get track_nearbyYou => '在您附近';

  @override
  String get track_noActiveMembers => '暂无活跃成员';

  @override
  String track_noActiveMembersWithin(String radius) {
    return '在 $radius 范围内未发现活跃成员';
  }

  @override
  String get track_noDescription => '暂无描述';

  @override
  String get track_noGroupsFound => '未找到群组';

  @override
  String get track_noGroupsMatch => '未找到匹配的群组';

  @override
  String track_noGroupsMatchQuery(String query) {
    return '未找到匹配“$query”的群组';
  }

  @override
  String get track_noGroupsYet => '您尚未加入或创建任何群组。';

  @override
  String get track_noInternetPrivateMode => '无网络连接，无法更新隐私模式。';

  @override
  String get track_noInternetTitle => '无网络连接';

  @override
  String get track_noMembersFound => '未找到成员';

  @override
  String get track_noMembersFoundPlain => '未找到成员';

  @override
  String get track_noMembersInGroup => '该群组中暂无成员';

  @override
  String track_noMembersMatch(String query) {
    return '未找到匹配“$query”的成员';
  }

  @override
  String track_noSearchMatches(String query) {
    return '未找到匹配的成员或群组';
  }

  @override
  String track_noSearchResults(String query) {
    return '未找到符合“$query”的成员或群组';
  }

  @override
  String track_noUserWithId(String userId) {
    return '未找到 ID 为“$userId”的用户。';
  }

  @override
  String get track_notAvailable => '无';

  @override
  String get track_offlineBanner => '无网络连接，地图与追踪当前处于离线模式。';

  @override
  String get track_private => '私密';

  @override
  String get track_radius => '半径';

  @override
  String get track_refresh => '刷新';

  @override
  String get track_refreshing => '正在刷新...';

  @override
  String get track_retryConnection => '重试连接';

  @override
  String get track_searchHint => '搜索成员或群组...';

  @override
  String get track_searchMembersHint => '搜索成员...';

  @override
  String get track_selectedLocation => '选定位置';

  @override
  String get track_setRadiusSubtitle => '滑动滑块选择区域半径';

  @override
  String get track_setRadiusTitle => '设置追踪半径';

  @override
  String get track_themeDark => '深色';

  @override
  String get track_themeHybrid => '混合';

  @override
  String get track_themeLight => '浅色';

  @override
  String get track_themeSatellite => '卫星';

  @override
  String get track_themeTerrain => '地形';

  @override
  String get track_unableToLoadGroups => '加载群组失败';

  @override
  String get track_unableToLoadMembers => '加载成员列表失败';

  @override
  String get track_unableToUpdatePrivateMode => '无法更新隐私模式';

  @override
  String get track_unnamedGroup => '未命名群组';

  @override
  String get track_unnamedMember => '未命名成员';

  @override
  String get track_userNotFound => '未找到用户';

  @override
  String get track_yourGroups => '您的群组';

  @override
  String get track_yourLocationPaused => '您的实时位置共享已暂停，当前处于私密状态。';

  @override
  String get util_previewContact => '👤 联系人';

  @override
  String get util_previewDocument => '📄 文档';

  @override
  String get util_previewLocation => '📍 位置';

  @override
  String get util_previewPhoto => '📷 照片';

  @override
  String get util_previewVideo => '🎥 视频';

  @override
  String get util_previewVoice => '🎤 语音消息';

  @override
  String util_spokenEur(String amount) {
    return '$amount 欧元';
  }

  @override
  String util_spokenGbp(String amount) {
    return '$amount 英镑';
  }

  @override
  String util_spokenRupees(int rupees) {
    String _temp0 = intl.Intl.pluralLogic(
      rupees,
      locale: localeName,
      other: '$rupees卢比',
      one: '1卢比',
    );
    return '$_temp0';
  }

  @override
  String util_spokenRupeesPaise(int rupees, int paise) {
    return '$rupees 卢比 $paise 派士';
  }

  @override
  String util_spokenUsd(String amount) {
    return '$amount 美元';
  }

  @override
  String get util_unableToCallContact => '无法呼叫此联系人';

  @override
  String get util_unableToStartGroupCall => '无法发起群组通话';

  @override
  String get validation_emailEmpty => '电子邮件地址不能为空';

  @override
  String get validation_emailInvalid => '请输入有效的电子邮件地址。';

  @override
  String validation_required(String field) {
    return '$field 为必填项';
  }

  @override
  String get voice_appLanguage => '应用语言';

  @override
  String get voice_audioChip => '音频';

  @override
  String get voice_captionReady => '说明文字已准备就绪';

  @override
  String get voice_chooseSpeechLanguage => '选择语音识别语言';

  @override
  String get voice_couldntPlay => '无法播放语音消息';

  @override
  String get voice_didntCatch => '未能识别。请点击麦克风并稍微提高音量重试。';

  @override
  String get voice_language => '语言';

  @override
  String get voice_listenBack => '试听录音';

  @override
  String get voice_listenBeforeSending => '在发出前可先试听您的语音消息。';

  @override
  String get voice_listening => '正在聆听…';

  @override
  String get voice_micPermissionNeeded => '使用语音功能需要麦克风权限。';

  @override
  String get voice_micUnavailable => '麦克风不可用，请检查系统设置。';

  @override
  String get voice_noTextCaptured => '未能获取文本，请尝试重新录制。';

  @override
  String get voice_openSettings => '打开设置';

  @override
  String get voice_permissionRequired => '需要权限';

  @override
  String get voice_reRecord => '重新录制';

  @override
  String get voice_readyToSend => '准备发送';

  @override
  String get voice_recordVoice => '录制语音';

  @override
  String get voice_recordVoiceSubtitle => '录制并发送为语音消息';

  @override
  String get voice_recordingYourVoice => '正在录制您的语音…';

  @override
  String get voice_replyReady => '回复已准备就绪';

  @override
  String get voice_reviewTextHint => '可在上方试听语音，或在发送前于输入框中校对修改文字。';

  @override
  String get voice_sendMessage => '发送消息';

  @override
  String get voice_sendVoiceMessage => '发送语音消息';

  @override
  String get voice_speakNowCaption => '请说话 – 正在输入说明文字';

  @override
  String get voice_speakNowMessage => '请说话 – 识别出的文字将填入输入框';

  @override
  String get voice_speakNowReply => '请说话 – 正在将语音转为文字回复';

  @override
  String get voice_speakPlaceholder => '请说话… 转换的文字将显示在此处';

  @override
  String get voice_speechPermissionNeeded => '语音转文字需要语音识别权限。';

  @override
  String get voice_tapToStop => '点击停止';

  @override
  String get voice_textReady => '文字已生成';

  @override
  String get voice_tooMuchNoise => '环境噪音较大 – 请靠近手机并清晰发音';

  @override
  String get voice_type => '类型';

  @override
  String get voice_voiceToText => '语音转文字';

  @override
  String get voice_voiceToTextSubtitle => '说话即可自动转换为文字输入';

  @override
  String get voice_willSendAudioMessage => '您的声音将作为语音消息发送';

  @override
  String get voice_willSendAudioReply => '您的录音将作为语音回复发出';

  @override
  String get voice_willSendWithFile => '您的语音将随文件一同发送';

  @override
  String get voice_yourMessage => '您的消息';

  @override
  String get voice_yourVoiceMessage => '您的语音消息';

  @override
  String get walkiePlan_appleIap => 'Apple 应用内购买';

  @override
  String get walkiePlan_appleIapDisclaimer => '确认购买时，款项将从您的 Apple ID 账户中扣除。';

  @override
  String get walkiePlan_availableIndividualPlans => '个人套餐';

  @override
  String get walkiePlan_availablePerMonth => '/ 月';

  @override
  String get walkiePlan_availablePerSeat => '/ 席位';

  @override
  String get walkiePlan_availableSingleMember => '单成员 (个人专属权限)';

  @override
  String get walkiePlan_availableSubtitle => '选择心仪套餐以开通或升级您的订阅';

  @override
  String get walkiePlan_availableTeamPlans => '团队套餐';

  @override
  String walkiePlan_availableTeamSeats(int min, int max) {
    return '$min–$max 席位  •  团队高效协作';
  }

  @override
  String get walkiePlan_availableTitle => '可选套餐';

  @override
  String get walkiePlan_bottomBarAfterTrial => '免费试用期结束后';

  @override
  String get walkiePlan_bottomBarChoosePlan => '选择套餐';

  @override
  String get walkiePlan_bottomBarContinue => '继续使用对讲机';

  @override
  String walkiePlan_bottomBarPricePer(String price, String period) {
    return '$price / $period';
  }

  @override
  String walkiePlan_bottomBarPurchaseFor(String price) {
    return '$price 立即购买';
  }

  @override
  String get walkiePlan_cardActive => '已激活';

  @override
  String walkiePlan_cardActiveSince(String date) {
    return '自 $date 起生效';
  }

  @override
  String get walkiePlan_cardAssigned => '已分配';

  @override
  String walkiePlan_cardAssignedBy(String name) {
    return '由 $name 分配';
  }

  @override
  String get walkiePlan_cardAssignedToYou => '分配给您';

  @override
  String get walkiePlan_cardAvailable => '剩余可用';

  @override
  String get walkiePlan_cardManageMembers => '管理成员';

  @override
  String get walkiePlan_cardNoActiveIndividual => '暂无有效个人订阅';

  @override
  String get walkiePlan_cardNoActiveTeam => '暂无有效团队套餐或分配席位';

  @override
  String get walkiePlan_cardOneSeatSelf => '1 席位 (本人)';

  @override
  String get walkiePlan_cardPersonal => '个人版';

  @override
  String get walkiePlan_cardPurchased => '已购';

  @override
  String get walkiePlan_cardPurchasedByYou => '本人购买';

  @override
  String get walkiePlan_cardPurchasedOn => '购买日期';

  @override
  String get walkiePlan_cardSeatsMembers => '席位 / 成员';

  @override
  String get walkiePlan_cardSubscribedByYou => '本人订阅';

  @override
  String get walkiePlan_cardTeamAdministrator => '团队管理员';

  @override
  String get walkiePlan_cardValidUntil => '有效期至';

  @override
  String get walkiePlan_cardView => '查看';

  @override
  String get walkiePlan_cardViewPlan => '查看套餐';

  @override
  String walkiePlan_couponDiscount(String value) {
    return '$value 优惠';
  }

  @override
  String get walkiePlan_couponExpired => '优惠券已过期';

  @override
  String walkiePlan_couponFlatOff(String amount) {
    return '立减 $amount';
  }

  @override
  String get walkiePlan_couponMinOrderNotMet => '未达到最低订单金额门槛';

  @override
  String get walkiePlan_couponNotEligible => '当前套餐不满足使用条件';

  @override
  String get walkiePlan_couponNotStarted => '该优惠活动尚未开始';

  @override
  String walkiePlan_couponPercentOff(int percent) {
    return '$percent% 折扣';
  }

  @override
  String get walkiePlan_couponPlanNotApplicable => '此优惠券不可用于该套餐';

  @override
  String walkiePlan_couponValidTill(String date) {
    return '有效期至 $date';
  }

  @override
  String get walkiePlan_ctrlContinueToPayment => '继续支付';

  @override
  String walkiePlan_ctrlContinueWith(String plan) {
    return '继续开通 $plan';
  }

  @override
  String get walkiePlan_ctrlCouponApplied => '优惠券已成功生效！';

  @override
  String walkiePlan_ctrlCouponAppliedSave(String amount) {
    return '优惠券兑换成功！立省 $amount';
  }

  @override
  String get walkiePlan_ctrlCouponFailed => '应用优惠券失败';

  @override
  String get walkiePlan_ctrlCouponRemoved => '已移除优惠券';

  @override
  String walkiePlan_ctrlGatewayError(String code) {
    return 'Cashfree 错误 ($code)';
  }

  @override
  String get walkiePlan_ctrlGatewayInitFailed => '支付初始化失败。';

  @override
  String walkiePlan_ctrlGatewaySessionFailed(String error) {
    return '创建支付会话失败：$error';
  }

  @override
  String walkiePlan_ctrlGatewayUnableToProcess(String error) {
    return '无法处理付款：$error';
  }

  @override
  String get walkiePlan_ctrlLoadingPlans => '正在加载套餐...';

  @override
  String get walkiePlan_ctrlUnableToLoadPlans => '无法加载套餐列表，请重试。';

  @override
  String get walkiePlan_detailsAllBanks => '支持所有主流印度银行';

  @override
  String get walkiePlan_detailsApplied => '已应用';

  @override
  String get walkiePlan_detailsApply => '应用';

  @override
  String get walkiePlan_detailsApplyCaps => '兑换';

  @override
  String get walkiePlan_detailsAvailableCoupons => '可用优惠券';

  @override
  String get walkiePlan_detailsCard => '信用卡 / 借记卡';

  @override
  String get walkiePlan_detailsChooseTitle => '选择套餐';

  @override
  String walkiePlan_detailsCodeLabel(String code) {
    return '代码：$code';
  }

  @override
  String get walkiePlan_detailsCouponsOffers => '优惠券与促销';

  @override
  String get walkiePlan_detailsEnterCouponHint => '输入优惠券码';

  @override
  String get walkiePlan_detailsEnterValidCoupon => '请输入有效的优惠代码';

  @override
  String get walkiePlan_detailsFeatGroupComm => '团队多人对讲';

  @override
  String get walkiePlan_detailsFeatHqVoice => '高保真低延迟语音';

  @override
  String get walkiePlan_detailsFeatPrioritySupport => '优先客服支持';

  @override
  String get walkiePlan_detailsFeatUnlimitedRange => '不受距离限制';

  @override
  String get walkiePlan_detailsFeatUnlimitedWalkie => '无限对讲时长';

  @override
  String get walkiePlan_detailsHavePromoCode => '拥有优惠码？';

  @override
  String get walkiePlan_detailsIndividualSubtitle => '选择最适合您的套餐，享受无缝对讲通话';

  @override
  String get walkiePlan_detailsLockedCaps => '未解锁';

  @override
  String walkiePlan_detailsMaxMembersReached(int count) {
    return '已达最大上限 $count 人';
  }

  @override
  String get walkiePlan_detailsMemberPlural => '人';

  @override
  String get walkiePlan_detailsMemberSingular => '人';

  @override
  String walkiePlan_detailsMembersTimesRate(int count, String rate) {
    return '$count 位成员 × $rate';
  }

  @override
  String walkiePlan_detailsMinTeamSize(int count) {
    return '最低团队规模为 $count 人';
  }

  @override
  String get walkiePlan_detailsMoreMembersBody => '日后可随时添加或调整成员。';

  @override
  String get walkiePlan_detailsMoreMembersTitle => '需要更多席位？';

  @override
  String get walkiePlan_detailsMostPopular => '最受欢迎';

  @override
  String get walkiePlan_detailsNetBanking => '网银快捷支付';

  @override
  String get walkiePlan_detailsNoCouponsBody => '当前该套餐暂无生效中的优惠券。';

  @override
  String get walkiePlan_detailsNoCouponsTitle => '暂无可用优惠券';

  @override
  String get walkiePlan_detailsNoIndividualPlans => '当前暂无个人对讲套餐，请稍后重试或查看。';

  @override
  String get walkiePlan_detailsNoPlansTitle => '暂无可用套餐';

  @override
  String get walkiePlan_detailsNoTeamPlans => '当前暂无团队对讲套餐，请稍后重试或查看。';

  @override
  String walkiePlan_detailsOriginalTotal(String amount) {
    return '原价总计 $amount';
  }

  @override
  String get walkiePlan_detailsPayActivate => '支付并开通套餐';

  @override
  String get walkiePlan_detailsPerPerson => '/ 人';

  @override
  String get walkiePlan_detailsPillAllSizes => '无论团队大小';

  @override
  String get walkiePlan_detailsPillCommunication => '对讲通信';

  @override
  String get walkiePlan_detailsPillForTeams => '专为团队';

  @override
  String get walkiePlan_detailsPillInstant => '即时';

  @override
  String get walkiePlan_detailsPillPriority => '专属';

  @override
  String get walkiePlan_detailsPillReliable => '稳定且';

  @override
  String get walkiePlan_detailsPillSecure => '安全';

  @override
  String get walkiePlan_detailsPillSupport => '客服支持';

  @override
  String get walkiePlan_detailsPillUnlimited => '无限畅聊';

  @override
  String get walkiePlan_detailsPillWalkieTalkie => '对讲机';

  @override
  String get walkiePlan_detailsPlanActivated => '套餐开通成功！';

  @override
  String get walkiePlan_detailsPlanActiveBody =>
      '您的对讲机套餐现已生效。尽情享受不间断的高清实时语音沟通。';

  @override
  String get walkiePlan_detailsPlanSummary => '套餐概要';

  @override
  String walkiePlan_detailsPromoApplied(String code) {
    return '优惠代码 ($code) 已应用';
  }

  @override
  String get walkiePlan_detailsRemoveCaps => '移除';

  @override
  String get walkiePlan_detailsSelectPaymentMethod => '选择付款方式';

  @override
  String get walkiePlan_detailsSkeletonCouponNote => '全套餐通用 • 即将到期';

  @override
  String get walkiePlan_detailsStep1Subtitle => '选择您希望开通权限的团队成员人数';

  @override
  String get walkiePlan_detailsStep1Title => '选择成员数量';

  @override
  String get walkiePlan_detailsStep2Subtitle => '选择最适合您的订阅周期';

  @override
  String get walkiePlan_detailsStep2Title => '选择套餐时长';

  @override
  String get walkiePlan_detailsSubtitleDefault => '即时对讲语音权限';

  @override
  String get walkiePlan_detailsSubtitleGrowingTeams => '成长型团队的高性价比之选';

  @override
  String get walkiePlan_detailsSubtitleLongTerm => '长期使用的最佳超值之选';

  @override
  String get walkiePlan_detailsSubtitleShortTerm => '适合短期灵活出行';

  @override
  String get walkiePlan_detailsTabIndividual => '个人版';

  @override
  String get walkiePlan_detailsTabMultipleMembers => '多成员版';

  @override
  String get walkiePlan_detailsTabPerPerson => '单人';

  @override
  String get walkiePlan_detailsTeamSubtitle => '添加团队成员，让每个人都能通过对讲机保持畅通联系';

  @override
  String get walkiePlan_detailsUpiQr => 'UPI / 二维码';

  @override
  String walkiePlan_detailsYouSaveWithCoupon(String amount) {
    return '使用此券可立减 $amount！';
  }

  @override
  String get walkiePlan_durationFallback => '有效期';

  @override
  String get walkiePlan_durationMonthly => '包月';

  @override
  String walkiePlan_durationMonths(int count) {
    return '$count 个月';
  }

  @override
  String get walkiePlan_durationQuarterly => '包季';

  @override
  String get walkiePlan_durationYearly => '包年';

  @override
  String get walkiePlan_individualPlan => '个人套餐';

  @override
  String walkiePlan_intervalPlan(String interval) {
    return '$interval 套餐';
  }

  @override
  String get walkiePlan_monthlyPlan => '月度套餐';

  @override
  String get walkiePlan_noInternetCheckNetwork => '无网络连接，请检查您的网络。';

  @override
  String get walkiePlan_order100Secure => '100% 安全保证';

  @override
  String get walkiePlan_order3ds2Secure => '3DS2 安全认证';

  @override
  String get walkiePlan_orderAgreePrefix => '继续操作即表示您同意我们的 ';

  @override
  String get walkiePlan_orderAmountAfterDiscount => '折后金额';

  @override
  String get walkiePlan_orderCards => '银行卡';

  @override
  String get walkiePlan_orderChangeMethod => '更改支付方式';

  @override
  String get walkiePlan_orderCouldNotStart => '无法启动支付，请重试。';

  @override
  String get walkiePlan_orderCouponApplied => '优惠券兑换成功！';

  @override
  String walkiePlan_orderCouponAppliedSaved(String amount) {
    return '优惠券已生效！为您减免 $amount';
  }

  @override
  String get walkiePlan_orderCouponRemoved => '已移除优惠券';

  @override
  String get walkiePlan_orderCreateFailed => '创建支付订单失败，请重试。';

  @override
  String get walkiePlan_orderDiscount => '优惠折扣';

  @override
  String walkiePlan_orderDiscountWithCode(String code) {
    return '优惠扣减 ($code)';
  }

  @override
  String get walkiePlan_orderDomesticHint => '下一步可自由选择银行卡、电子钱包或网银快捷付款。';

  @override
  String get walkiePlan_orderEncryptedPayment => '全程加密支付';

  @override
  String get walkiePlan_orderEnterValidCoupon => '请输入有效的优惠券代码';

  @override
  String get walkiePlan_orderForMultipleMembers => '多成员套餐';

  @override
  String get walkiePlan_orderForSingleMember => '单人套餐';

  @override
  String walkiePlan_orderGstTitle(String percent) {
    return '增值税 ($percent%)';
  }

  @override
  String get walkiePlan_orderIntlHint =>
      '支持使用国际信用卡/借记卡（Visa、Mastercard、Amex）安全付款。';

  @override
  String get walkiePlan_orderIntlHintPaypal => '支持使用国际信用卡/借记卡或 PayPal 进行安全支付。';

  @override
  String get walkiePlan_orderInvalidCoupon => '优惠券代码无效或已过期';

  @override
  String walkiePlan_orderMemberCount(int count) {
    return '$count 位成员';
  }

  @override
  String get walkiePlan_orderMembersLabel => '成员';

  @override
  String walkiePlan_orderMembersTimesRate(int count, String rate) {
    return '$count 人 × $rate';
  }

  @override
  String get walkiePlan_orderNetBanking => '网银支付';

  @override
  String get walkiePlan_orderOnlineViaRazorpay => '通过 Razorpay 在线支付';

  @override
  String get walkiePlan_orderOpeningCheckout => '正在打开 Razorpay 支付结银台...';

  @override
  String get walkiePlan_orderPaymentDetails => '支付明细';

  @override
  String get walkiePlan_orderPaymentMethod => '支付方式';

  @override
  String get walkiePlan_orderPricePerMember => '单人价格';

  @override
  String walkiePlan_orderProceedToPay(String amount) {
    return '立即支付 • $amount';
  }

  @override
  String get walkiePlan_orderProcessingPayment => '正在处理付款...';

  @override
  String get walkiePlan_orderRetryPay => '重新支付';

  @override
  String get walkiePlan_orderSecureBadge => '安全';

  @override
  String get walkiePlan_orderSubtitle => '核对您的套餐详情并继续支付';

  @override
  String get walkiePlan_orderSubtotal => '小计';

  @override
  String get walkiePlan_orderTaxExport => '税费 (0% 境外出口)';

  @override
  String get walkiePlan_orderTermsConditions => '服务条款与协议';

  @override
  String get walkiePlan_orderTitle => '订单摘要';

  @override
  String get walkiePlan_orderTotalAmount => '总计金额';

  @override
  String get walkiePlan_orderTotalPayable => '应付总额';

  @override
  String get walkiePlan_orderUnableToLoad => '无法加载订单摘要。';

  @override
  String get walkiePlan_orderUpiQr => 'UPI / 二维码';

  @override
  String walkiePlan_orderVatTitle(String percent) {
    return '增值税/综合税 ($percent%)';
  }

  @override
  String get walkiePlan_orderWallets => '电子钱包';

  @override
  String walkiePlan_orderYouSaved(String amount) {
    return '本单已为您节省 $amount！';
  }

  @override
  String get walkiePlan_otherPaymentMethods => '其他支付方式';

  @override
  String get walkiePlan_payAnnualPlan => '年度套餐';

  @override
  String get walkiePlan_payBadgeCompleted => '已完成';

  @override
  String get walkiePlan_payBadgeInProgress => '进行中';

  @override
  String get walkiePlan_payBadgePending => '等待中';

  @override
  String get walkiePlan_payCancelledByUser => '支付已被取消，您的账户未产生任何扣费。';

  @override
  String get walkiePlan_payCouldNotBeProcessed => '未能处理您的付款';

  @override
  String get walkiePlan_payFailedContactSupport => '联系客服支持';

  @override
  String walkiePlan_payFailedOn(String time) {
    return '付款失败于 $time';
  }

  @override
  String get walkiePlan_payFailedSubtitleLong => '未能完成付款。\n请重试或更换其他支付方式。';

  @override
  String get walkiePlan_payFailedSubtitleShort => '未能完成您的支付';

  @override
  String get walkiePlan_payFailedSupportHelp => '支付遇到问题？我们的专业团队 7x24 小时为您提供协助。';

  @override
  String get walkiePlan_payFailedTitle => '支付失败';

  @override
  String get walkiePlan_payIndividualFeatures => '实时监控 • 即时警报';

  @override
  String walkiePlan_payInitiatedOn(String time) {
    return '支付发起于 $time';
  }

  @override
  String get walkiePlan_payIntervalMonth => '月';

  @override
  String get walkiePlan_payIntervalPlan => '套餐';

  @override
  String get walkiePlan_payIntervalQuarter => '季度';

  @override
  String get walkiePlan_payIntervalYear => '年';

  @override
  String get walkiePlan_payMethodBhimUpi => 'BHIM UPI';

  @override
  String walkiePlan_payMethodCreditCard(String network) {
    return '信用卡 ($network)';
  }

  @override
  String walkiePlan_payMethodDebitCard(String network) {
    return '借记卡 ($network)';
  }

  @override
  String get walkiePlan_payMethodInternational => '国际信用卡 / PayPal';

  @override
  String walkiePlan_payMethodNetBanking(String bank) {
    return '网银支付 ($bank)';
  }

  @override
  String get walkiePlan_payMethodRazorpay => 'Razorpay 支付';

  @override
  String get walkiePlan_payMethodRazorpayCheckout => 'Razorpay 收银台';

  @override
  String get walkiePlan_payMethodRazorpayUpiCard => 'Razorpay (UPI / 银行卡)';

  @override
  String get walkiePlan_payMethodUpi => 'UPI 支付';

  @override
  String walkiePlan_payMethodUpiApp(String app) {
    return '$app (UPI)';
  }

  @override
  String walkiePlan_payMethodWallet(String wallet) {
    return '电子钱包 ($wallet)';
  }

  @override
  String get walkiePlan_payNetworkIssue => '支付过程中网络连接中断，请检查网络后重试。';

  @override
  String get walkiePlan_payNotCompleted => '您的付款未完成，账户未发生任何扣费。';

  @override
  String get walkiePlan_payOtpCharge => '短信验证码费用';

  @override
  String get walkiePlan_payOtpChargeDetails => '验证码费用明细';

  @override
  String get walkiePlan_payOtpChargedPerLogin => '按每次登录计费。重发验证码免费';

  @override
  String get walkiePlan_payOtpCharges => '验证码资费';

  @override
  String get walkiePlan_payPendingDoNotClose =>
      '请勿关闭应用。一旦支付确认成功且套餐开通，我们将立即通知您。';

  @override
  String get walkiePlan_payPendingStillInProgress => '支付仍在进行中，确认后将立即更新。';

  @override
  String get walkiePlan_payPendingStillProcessing => '付款状态正在处理中，请稍候。';

  @override
  String get walkiePlan_payPendingSubtitleLong => '支付渠道正在处理您的订单，\n这可能需要几分钟时间。';

  @override
  String get walkiePlan_payPendingSubtitleShort => '正在处理您的支付';

  @override
  String get walkiePlan_payPendingTitle => '待确认支付';

  @override
  String get walkiePlan_payPlanDetails => '套餐详情';

  @override
  String get walkiePlan_payRefreshStatus => '刷新状态';

  @override
  String get walkiePlan_payStatusTitle => '支付状态';

  @override
  String get walkiePlan_payStepActivate => '开通套餐';

  @override
  String get walkiePlan_payStepActivateSub => '套餐将在确认后自动为您激活';

  @override
  String get walkiePlan_payStepInitiated => '已发起支付';

  @override
  String get walkiePlan_payStepProcessing => '处理中';

  @override
  String get walkiePlan_payStepProcessingSub => '正在确认您的支付结果';

  @override
  String get walkiePlan_payTeamFeatures => '多成员权限 • 即时警报';

  @override
  String get walkiePlan_payTotalPerOtp => '每条验证码总计';

  @override
  String get walkiePlan_payTryAgain => '再试一次';

  @override
  String get walkiePlan_payViaDebitCreditCard => '借记卡 / 信用卡';

  @override
  String get walkiePlan_payViaDigitalWallet => '通过数字钱包支付';

  @override
  String walkiePlan_payViaNetBankingBank(String bank) {
    return '通过网上银行 ($bank) 支付';
  }

  @override
  String get walkiePlan_payViaUpiQr => '通过 UPI / 二维码支付';

  @override
  String get walkiePlan_payViewPlanDetails => '查看套餐详情';

  @override
  String get walkiePlan_perMember => '每位成员';

  @override
  String get walkiePlan_planFallback => '套餐';

  @override
  String get walkiePlan_quarterlyPlan => '季度套餐';

  @override
  String get walkiePlan_razorpayCompleteInWindow => '请在弹出的 Razorpay 支付窗口中完成交易。';

  @override
  String get walkiePlan_razorpayCompletePayment => '完成付款';

  @override
  String get walkiePlan_razorpayConfirmingWithBank => '支付已发起，正在与银行确认交易状态。';

  @override
  String get walkiePlan_razorpayConnecting => '正在连接 Razorpay...';

  @override
  String get walkiePlan_razorpayCouldNotProcess => '未能处理您的付款，请重新尝试。';

  @override
  String get walkiePlan_razorpayFailedTryAgain => '付款失败，请重新尝试。';

  @override
  String get walkiePlan_razorpayOneMonthActive => '1 个月有效期';

  @override
  String walkiePlan_razorpayPayAmountVia(String amount) {
    return '通过 Razorpay 支付 $amount';
  }

  @override
  String get walkiePlan_razorpayPaymentCancelled => '支付已取消';

  @override
  String get walkiePlan_razorpayPaymentIdCopied => '交易订单号已复制到剪贴板！';

  @override
  String get walkiePlan_razorpayPciCompliant => '100% 安全且符合 PCI-DSS 国际安全认证';

  @override
  String get walkiePlan_razorpayPendingConfirmation => '支付处理中，等待系统最终确认。';

  @override
  String get walkiePlan_razorpayProcessing => '正在由 Razorpay 处理付款...';

  @override
  String walkiePlan_razorpayReceiptAmount(String amount) {
    return '付款金额：$amount';
  }

  @override
  String get walkiePlan_razorpayReceiptCopied => '收据详情已复制到剪贴板！';

  @override
  String walkiePlan_razorpayReceiptDate(String date) {
    return '交易时间：$date';
  }

  @override
  String walkiePlan_razorpayReceiptMode(String mode) {
    return '支付方式：$mode';
  }

  @override
  String walkiePlan_razorpayReceiptOrderId(String id) {
    return '订单编号：$id';
  }

  @override
  String walkiePlan_razorpayReceiptPaymentId(String id) {
    return '交易ID：$id';
  }

  @override
  String walkiePlan_razorpayReceiptPlan(String plan) {
    return '购买套餐：$plan';
  }

  @override
  String get walkiePlan_razorpayReceiptStatusCompleted => '交易状态：已完成';

  @override
  String get walkiePlan_razorpayReceiptTitle => 'FG Tracker 付款收据';

  @override
  String get walkiePlan_razorpayRetryPayment => '重试付款';

  @override
  String get walkiePlan_razorpaySecureCheckout => '由 Razorpay 提供安全支付保障';

  @override
  String get walkiePlan_razorpaySslEncrypted => '交易全程采用 256 位 SSL 端到端安全加密保护。';

  @override
  String get walkiePlan_razorpaySubscriptionDesc => '对讲机订阅';

  @override
  String get walkiePlan_razorpaySupportedModes => '支持的支付方式';

  @override
  String get walkiePlan_razorpayTotalPayableAmount => '应付总金额';

  @override
  String walkiePlan_razorpayUnableToLaunch(String error) {
    return '无法打开支付网关：$error';
  }

  @override
  String get walkiePlan_razorpayVerifyFailed => '支付验证失败。';

  @override
  String get walkiePlan_restorePurchases => '恢复购买';

  @override
  String get walkiePlan_safeRoutePlanFallback => '安全路线套餐';

  @override
  String get walkiePlan_seatAssignedSeat => '已分配席位';

  @override
  String get walkiePlan_seatAssignment => '席位分配';

  @override
  String get walkiePlan_seatTeamAccess => '团队权限';

  @override
  String get walkiePlan_seatTeamMember => '团队成员';

  @override
  String get walkiePlan_secureEncryptedPayment => '安全加密支付';

  @override
  String get walkiePlan_successAccessActivated => '权限已开通';

  @override
  String get walkiePlan_successAccessActivatedDesc => '您的个人对讲机权限已正式开通。';

  @override
  String get walkiePlan_successAmountPaid => '实付金额';

  @override
  String get walkiePlan_successAssignLaterNote => '您可以日后随时在“团队设置”中分配对讲机权限。';

  @override
  String get walkiePlan_successAssignMembers => '分配成员';

  @override
  String get walkiePlan_successAssignWalkieAccess => '分配对讲权限';

  @override
  String get walkiePlan_successChooseMembersDesc => '选择哪些成员拥有对讲机使用权。';

  @override
  String get walkiePlan_successContinueHome => '返回主页';

  @override
  String get walkiePlan_successDateTime => '交易时间';

  @override
  String get walkiePlan_successDefaultPaymentMethod => 'Razorpay (UPI / 银行卡)';

  @override
  String get walkiePlan_successIndividualActive => '您的个人套餐已生效';

  @override
  String get walkiePlan_successIndividualActiveDesc =>
      '您的个人套餐已生效。返回主页即可随时发起对讲。';

  @override
  String get walkiePlan_successIndividualLinkedNote => '您的个人订阅已生效并直接绑定至当前账号。';

  @override
  String get walkiePlan_successManageAccessNote => '您可以随时在团队设置中管理或更改对讲机访问权限。';

  @override
  String get walkiePlan_successMaybeLater => '稍后再说';

  @override
  String get walkiePlan_successNoAccessUntilAssigned =>
      '套餐已生效。在您完成分配前，团队成员暂无法使用对讲机。';

  @override
  String get walkiePlan_successNotNow => '暂不分配？';

  @override
  String get walkiePlan_successPaid => '已付款';

  @override
  String get walkiePlan_successPaymentId => '支付ID';

  @override
  String get walkiePlan_successPaymentIdCopied => '交易ID已复制！';

  @override
  String get walkiePlan_successPaymentMode => '支付方式';

  @override
  String get walkiePlan_successPaymentReceipt => '付款收据';

  @override
  String get walkiePlan_successPushToTalkDesc => '按住说话，即刻与团队沟通。';

  @override
  String get walkiePlan_successRazorpayVerified => 'Razorpay 官方认证';

  @override
  String walkiePlan_successReceiptAmount(String amount) {
    return '金额：$amount';
  }

  @override
  String get walkiePlan_successReceiptCopied => '收据信息已复制！';

  @override
  String walkiePlan_successReceiptDate(String date) {
    return '日期：$date';
  }

  @override
  String get walkiePlan_successReceiptHeader => 'FG Tracker 付款收据';

  @override
  String walkiePlan_successReceiptOrderId(String id) {
    return '订单编号：$id';
  }

  @override
  String walkiePlan_successReceiptPaymentId(String id) {
    return '交易ID：$id';
  }

  @override
  String walkiePlan_successReceiptPaymentMode(String mode) {
    return '支付方式：$mode';
  }

  @override
  String walkiePlan_successReceiptPlan(String plan) {
    return '套餐：$plan';
  }

  @override
  String get walkiePlan_successReceiptStatusCompleted => '状态：已完成';

  @override
  String get walkiePlan_successSelectChannel => '选择频道';

  @override
  String get walkiePlan_successSelectChannelDesc => '加入任意群组或对讲频道即可联系成员。';

  @override
  String get walkiePlan_successSelectMembersDesc => '选择可以使用对讲机功能的团队成员。';

  @override
  String get walkiePlan_successSetUpTeam => '设置团队';

  @override
  String get walkiePlan_successSetUpTeamDesc => '邀请成员，管理角色与访问权限。';

  @override
  String get walkiePlan_successShareReceipt => '分享收据';

  @override
  String get walkiePlan_successStartCommunicating => '立即开始对讲沟通';

  @override
  String get walkiePlan_successStatus => '状态';

  @override
  String get walkiePlan_successSuccessful => '成功';

  @override
  String get walkiePlan_successTeamActive => '您的团队套餐已生效';

  @override
  String get walkiePlan_successTeamReady => '您的团队已准备就绪！';

  @override
  String get walkiePlan_successTitle => '购买成功！';

  @override
  String walkiePlan_successValidTill(String date) {
    return '有效期至 $date';
  }

  @override
  String get walkiePlan_successVisitHome => '前往主页面';

  @override
  String get walkiePlan_successWhatsNext => '后续操作';

  @override
  String get walkiePlan_teamPlan => '团队套餐';

  @override
  String walkiePlan_teamPlanWithDuration(String duration) {
    return '团队套餐 ($duration)';
  }

  @override
  String get walkiePlan_trial7DaysPeriod => '7 天试用有效期';

  @override
  String get walkiePlan_trialActiveLabel => '试用体验中';

  @override
  String get walkiePlan_trialActiveSubscription => '有效订阅';

  @override
  String get walkiePlan_trialActiveSubscriptions => '当前有效订阅';

  @override
  String get walkiePlan_trialAvailableToStart => '随时可开启';

  @override
  String get walkiePlan_trialCheckConnectionRetry => '请检查网络连接后重试。';

  @override
  String get walkiePlan_trialChoosePlanBelow => '在下方选择套餐以开启对讲机功能。';

  @override
  String get walkiePlan_trialChooseSubscription => '选择合适的订阅套餐以继续使用对讲机。';

  @override
  String get walkiePlan_trialCompleted => '试用已完成';

  @override
  String walkiePlan_trialDaysLeft(int count) {
    return '还剩 $count 天';
  }

  @override
  String walkiePlan_trialDurationFree(String duration) {
    return '$duration 免费试用';
  }

  @override
  String walkiePlan_trialEndedOn(String date) {
    return '结束于 $date';
  }

  @override
  String walkiePlan_trialEnjoyAllFeatures(String duration) {
    return '免费体验对讲机全部功能 $duration。\n无需预先支付。';
  }

  @override
  String get walkiePlan_trialEnjoyDuringActive => '在试用有效期内尽情体验对讲机所有功能。';

  @override
  String get walkiePlan_trialErrAccessMissing => '对讲机访问权限信息缺失。';

  @override
  String get walkiePlan_trialErrFetchDetails => '获取对讲机详细信息失败。';

  @override
  String get walkiePlan_trialErrInvalidResponse => '收到服务器无效响应。';

  @override
  String get walkiePlan_trialErrNoInternetRetry => '无网络连接，请检查网络设置后重试。';

  @override
  String get walkiePlan_trialErrOverviewMissing => '对讲机概览数据缺失。';

  @override
  String get walkiePlan_trialErrTimeout => '请求超时，请重试。';

  @override
  String get walkiePlan_trialErrUnableToLoad => '无法加载对讲机详情，请检查网络连接。';

  @override
  String get walkiePlan_trialExpired => '试用已过期';

  @override
  String get walkiePlan_trialExpiredLabel => '试用已过期';

  @override
  String get walkiePlan_trialExpiringSoon => '即将到期';

  @override
  String get walkiePlan_trialFeatClearAudio => '高清音质';

  @override
  String get walkiePlan_trialFeatClearAudioDesc => '低延迟高保真语音体验';

  @override
  String get walkiePlan_trialFeatGroupComm => '团队对讲';

  @override
  String get walkiePlan_trialFeatGroupCommDesc => '与您的团队快速联络';

  @override
  String get walkiePlan_trialFeatPtt => '一键对讲 (PTT)';

  @override
  String get walkiePlan_trialFeatPttDesc => '按住按钮即时发送语音';

  @override
  String get walkiePlan_trialFeatUnlimited => '无限畅聊';

  @override
  String get walkiePlan_trialFeatUnlimitedDesc => '无任何时长与频次限制';

  @override
  String get walkiePlan_trialFreeAvailable => '可享受免费试用';

  @override
  String get walkiePlan_trialFreeTrialLabel => '免费试用';

  @override
  String get walkiePlan_trialFreeTrialRunning => '免费试用进行中';

  @override
  String get walkiePlan_trialFullAccess => '解锁全部功能权限';

  @override
  String get walkiePlan_trialFullyConsumed => '您的免费试用额度已全部用尽。';

  @override
  String get walkiePlan_trialHasEnded => '您的试用期已结束';

  @override
  String get walkiePlan_trialHeaderInstant => '与群组即时保持语音联络';

  @override
  String get walkiePlan_trialHeaderPlanStatus => '您的套餐与订阅状态';

  @override
  String walkiePlan_trialHours(int count) {
    return '$count 小时';
  }

  @override
  String walkiePlan_trialHoursLeft(int count) {
    return '还剩 $count 小时';
  }

  @override
  String walkiePlan_trialHr(int count) {
    return '$count 小时';
  }

  @override
  String walkiePlan_trialHrMin(int hours, int minutes) {
    return '$hours 小时 $minutes 分钟';
  }

  @override
  String get walkiePlan_trialIsActive => '试用正在生效';

  @override
  String walkiePlan_trialMin(int count) {
    return '$count 分钟';
  }

  @override
  String walkiePlan_trialMinSec(int minutes, int seconds) {
    return '$minutes 分 $seconds 秒';
  }

  @override
  String walkiePlan_trialMinsLeft(int count) {
    return '还剩 $count 分钟';
  }

  @override
  String walkiePlan_trialMinutes(int count) {
    return '$count 分钟';
  }

  @override
  String get walkiePlan_trialNoActivePlan => '暂无有效套餐';

  @override
  String get walkiePlan_trialNoCardRequired => '7 天内随时可用  •  无需绑定信用卡';

  @override
  String get walkiePlan_trialNoInternetTitle => '无网络连接';

  @override
  String walkiePlan_trialNoPaymentNow(String price) {
    return '现在无需付款。试用结束后，您可以自主选择按需订阅付费套餐 ($price/人)。';
  }

  @override
  String get walkiePlan_trialPeriodMonth => '月';

  @override
  String get walkiePlan_trialRetrying => '正在重试...';

  @override
  String walkiePlan_trialSec(int count) {
    return '$count 秒';
  }

  @override
  String walkiePlan_trialStartFreeTrial(String duration) {
    return '开启 $duration 免费试用';
  }

  @override
  String get walkiePlan_trialStartYourFreeTrial => '开启您的免费试用';

  @override
  String get walkiePlan_trialStatusCompleted => '已完成';

  @override
  String get walkiePlan_trialStatusExpired => '已过期';

  @override
  String get walkiePlan_trialSubscriptionActive => '订阅已生效';

  @override
  String get walkiePlan_trialSubscriptionEndedMsg =>
      '您的对讲机订阅已到期。续费后可继续与团队保持对讲联系。';

  @override
  String get walkiePlan_trialSubscriptionExpired => '订阅已过期';

  @override
  String get walkiePlan_trialTalkFree => '与群组成员免费畅聊。';

  @override
  String walkiePlan_trialTalkFreeTill(String date) {
    return '截至 $date 前均可与群组成员免费语音对讲。';
  }

  @override
  String get walkiePlan_trialTeamAccessMsg => '您已通过团队套餐获得对讲机使用权限。';

  @override
  String walkiePlan_trialTimeLeft(String time) {
    return '剩余 $time';
  }

  @override
  String get walkiePlan_trialTimeRemaining => '试用剩余时长';

  @override
  String get walkiePlan_trialTimeUsedUp => '试用时长已耗尽';

  @override
  String get walkiePlan_trialTryAgain => '再试一次';

  @override
  String get walkiePlan_trialUnableToLoadTitle => '无法加载对讲机数据';

  @override
  String get walkiePlan_trialUsage => '试用用量';

  @override
  String get walkiePlan_trialUseAnytime7Days => '7 天内可随时使用';

  @override
  String walkiePlan_trialUseWithin7Days(String duration) {
    return '可在 7 天内随时使用您的 $duration 免费试用。';
  }

  @override
  String get walkiePlan_trialUsed => '试用已用完';

  @override
  String get walkiePlan_trialValidityPeriod => '试用有效期';

  @override
  String get walkiePlan_trialWalkieTalkieTitle => '对讲机';

  @override
  String get walkiePlan_trialWhatYouCanDo => '试用期间您可享有的特权';

  @override
  String get walkiePlan_unableToConnect => '无法连接到服务器，请重试。';

  @override
  String get walkiePlan_yearlyPlan => '年度套餐';

  @override
  String get walkie_aMember => '一位成员';

  @override
  String get walkie_accept => '接听';

  @override
  String get walkie_activeAccess => '有效权限';

  @override
  String get walkie_activeBadge => '活跃';

  @override
  String walkie_activeInWalkie(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 人在对讲中活跃',
      one: '1 人在对讲中活跃',
    );
    return '$_temp0';
  }

  @override
  String get walkie_activeMember => '活跃成员';

  @override
  String get walkie_admin => '管理员';

  @override
  String get walkie_adminMuted => '管理员 • 已静音';

  @override
  String get walkie_adminOnlyAction => '仅限管理员操作';

  @override
  String get walkie_adminOnlyActionMessage => '仅群组管理员可向成员发送通知警报。';

  @override
  String walkie_alertSentMessage(String name) {
    return '通知已发送至 $name。可在 10 秒后重试。';
  }

  @override
  String get walkie_alertSentTitle => '警报已发送';

  @override
  String get walkie_assignMembersToCommunicate => '分配成员以在此群组中进行对讲';

  @override
  String get walkie_assignedByYou => '由您分配';

  @override
  String walkie_assignedCount(int count) {
    return '已分配 $count 人';
  }

  @override
  String get walkie_assignedSeats => '已分配席位';

  @override
  String get walkie_audioBluetooth => '蓝牙';

  @override
  String get walkie_audioHeadset => '头戴式耳机';

  @override
  String get walkie_audioOutput => '音频输出';

  @override
  String get walkie_audioPhone => '听筒';

  @override
  String get walkie_audioSpeaker => '扬声器';

  @override
  String get walkie_audioWiredHeadphones => '有线耳机';

  @override
  String walkie_autoUnlockIn(int seconds) {
    return '$seconds 秒后自动解锁';
  }

  @override
  String get walkie_availableMembers => '可用成员';

  @override
  String walkie_canAssignUpTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '您可以在此群组中最多分配 $count 位成员',
      one: '您可以在此群组中最多分配 1 位成员',
    );
    return '$_temp0';
  }

  @override
  String get walkie_cannotRemoveOtherAdminSeat => '无法移除其他管理员分配的席位';

  @override
  String get walkie_cannotSpeak => '无法在此频道讲话';

  @override
  String get walkie_channelBusy => '频道正忙';

  @override
  String get walkie_channelLocked => '频道已锁定';

  @override
  String get walkie_channelSpeaking => '频道正在通话...';

  @override
  String walkie_channelSwitchErrorMessage(String group) {
    return '无法将 $group 设置为当前活跃对讲频道。';
  }

  @override
  String get walkie_channelSwitchErrorTitle => '切换频道出错';

  @override
  String get walkie_channelUnlocked => '频道已解锁';

  @override
  String get walkie_chat => '聊天';

  @override
  String get walkie_checkNetworkTryAgain => '请检查网络连接并重试。';

  @override
  String get walkie_chooseAPlan => '选择方案';

  @override
  String get walkie_connected => '已连接';

  @override
  String get walkie_connectedWaiting => '已连接至频道 • 等待其他人加入';

  @override
  String get walkie_connectingChannel => '正在连接频道...';

  @override
  String get walkie_consumingTrial => '正在使用试用...';

  @override
  String get walkie_continueListenOnly => '继续以仅收听模式运行';

  @override
  String walkie_currentlyAssigned(int count) {
    return '当前已分配 ($count)';
  }

  @override
  String get walkie_defaultGroupName => '对讲群组';

  @override
  String get walkie_description => '描述';

  @override
  String get walkie_disconnected => '已断开连接';

  @override
  String get walkie_editAssignedMembers => '编辑已分配成员';

  @override
  String get walkie_enable => '开启';

  @override
  String walkie_errorWithDetails(String details) {
    return '错误：$details';
  }

  @override
  String get walkie_exitWalkie => '退出对讲';

  @override
  String get walkie_exitWalkieMessage => '您将与此对讲频道断开连接。您仍保留群组成员身份。';

  @override
  String get walkie_exitWalkieTitle => '退出对讲机？';

  @override
  String get walkie_fairConnection => '信号一般';

  @override
  String walkie_fairConnectionMs(int ms) {
    return '信号一般 (${ms}ms)';
  }

  @override
  String get walkie_featureAllDevices => '全设备支持';

  @override
  String get walkie_featureEasyCoordination => '便捷群组协同';

  @override
  String get walkie_featureHoldToTalk => '按住通话';

  @override
  String get walkie_featurePtt => '一键对讲';

  @override
  String get walkie_featureQuickGroup => '快速群组沟通';

  @override
  String get walkie_featureRealtime => '实时连接';

  @override
  String get walkie_featureSafeReliable => '安全可靠';

  @override
  String get walkie_featureStayConnected => '时刻保持联系';

  @override
  String get walkie_featureTeamCommunication => '团队沟通';

  @override
  String get walkie_featureUnlimited => '无限制';

  @override
  String get walkie_fieldTeam => '现场团队';

  @override
  String get walkie_freeTrialEnded => '免费试用已结束';

  @override
  String get walkie_freeTrialEndedMessage =>
      '您的 1 小时对讲机免费试用已结束。\n立即升级以继续与团队进行对讲沟通。';

  @override
  String get walkie_freeTrialEndedTitle => '免费试用已结束';

  @override
  String get walkie_genericError => '对讲机错误';

  @override
  String get walkie_getPlan => '获取方案';

  @override
  String walkie_goodConnectionMs(int ms) {
    return '信号良好 (${ms}ms)';
  }

  @override
  String walkie_groupCode(String code) {
    return '群组代码：$code';
  }

  @override
  String get walkie_groupCommunication => '群组通信';

  @override
  String get walkie_groupFallback => '群组';

  @override
  String get walkie_groupMembers => '群组成员';

  @override
  String get walkie_heroSubtitle => '无需拨打电话，即可通过一键对讲功能与群组成员进行语音沟通。';

  @override
  String get walkie_heroTitle => '保持连接，即时对讲';

  @override
  String get walkie_holdToTalk => '按住通话';

  @override
  String get walkie_holdToTalkSlideLock => '按住讲话，上滑锁定';

  @override
  String get walkie_inWalkieChannel => '在对讲频道中';

  @override
  String get walkie_individualActiveUpgrade => '个人方案已激活（仅本人可用）• 升级至团队方案以分配成员。';

  @override
  String get walkie_individualLimitMessage =>
      '您的个人方案仅支持 1 个席位。如需分配多名成员并连接整个团队，请升级至团队方案。';

  @override
  String get walkie_individualPlan => '个人方案';

  @override
  String walkie_individualSelectedCount(int count) {
    return '$count/1 (个人)';
  }

  @override
  String get walkie_individualSelfOnlyUpgrade => '个人方案（仅限个人使用）• 升级至团队方案以分配成员';

  @override
  String get walkie_individualSubscribedSelf => '个人方案 • 自行订阅';

  @override
  String get walkie_info => '信息';

  @override
  String walkie_isSpeaking(String name) {
    return '$name 正在讲话...';
  }

  @override
  String walkie_isTalking(String name) {
    return '$name 正在讲话...';
  }

  @override
  String walkie_joinedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 人已加入',
      one: '1 人已加入',
    );
    return '$_temp0';
  }

  @override
  String walkie_lastSeen(String time) {
    return '上次在线 $time';
  }

  @override
  String get walkie_listenOnly => '仅收听';

  @override
  String get walkie_listenOnlyTapPlan => '仅收听 — 点击查看方案';

  @override
  String get walkie_listening => '正在收听';

  @override
  String get walkie_listeningOnly => '仅收听中';

  @override
  String get walkie_live => '实时';

  @override
  String get walkie_lockTimeout => '锁定超时 — 麦克风已释放';

  @override
  String get walkie_lockedTapMic => '已锁定 — 点击麦克风停止';

  @override
  String get walkie_maybeLater => '以后再说';

  @override
  String get walkie_member => '成员';

  @override
  String get walkie_membersInChannel => '频道中的成员';

  @override
  String walkie_membersOnlineLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '位在线成员',
      one: '位在线成员',
    );
    return '$_temp0';
  }

  @override
  String get walkie_membersUpdateFailed => '更新分配成员失败';

  @override
  String get walkie_membersUpdated => '已成功更新分配的成员';

  @override
  String get walkie_micAccessRequired => '讲话需要麦克风权限。';

  @override
  String get walkie_micDisabledMessage =>
      '设备设置中已禁用麦克风访问权限。如需在此群组中讲话，请在设置中允许访问麦克风。\n\n您仍可收听其他成员的语音。';

  @override
  String get walkie_micPermissionRequired => '需要麦克风权限';

  @override
  String get walkie_micPermissionTitle => '麦克风权限';

  @override
  String get walkie_micRequiredMessage =>
      '在此对讲群组中讲话需要麦克风权限。\n\n即使不开启麦克风，您仍可收听其他人发言。';

  @override
  String get walkie_muteMe => '将我静音';

  @override
  String get walkie_muted => '已静音';

  @override
  String get walkie_mutedInWalkie => '已静音 • 正在对讲';

  @override
  String get walkie_mutedListeningOnly => '您已静音 — 仅收听';

  @override
  String walkie_nameSpeaking(String name) {
    return '$name 正在讲话...';
  }

  @override
  String get walkie_noActivePlan => '无活跃方案';

  @override
  String get walkie_noAvailableMembers => '无可用成员';

  @override
  String get walkie_noBluetoothDevice => '未连接蓝牙音频设备。请在设置中配对您的蓝牙耳机。';

  @override
  String get walkie_noGroupsFound => '未找到群组';

  @override
  String get walkie_noMembersAssigned => '目前未分配任何成员';

  @override
  String get walkie_noMembersFound => '未找到成员';

  @override
  String get walkie_noMembersFoundTitle => '未找到成员';

  @override
  String get walkie_noMembersMatch => '没有匹配的成员';

  @override
  String walkie_noMembersMatchQuery(String query) {
    return '没有匹配“$query”的成员';
  }

  @override
  String get walkie_noMembersToAssign => '没有可供分配的群组成员。';

  @override
  String get walkie_noNameGroup => '未命名群组';

  @override
  String get walkie_noPlanSubscribeAssign => '无活跃方案 • 订阅以分配成员';

  @override
  String get walkie_noSeatMessage =>
      '您拥有有效的团队方案，但所有语音席位当前均已分配给其他成员。\n\n您可以实时收听群组对话，但如需讲话，请为自己分配席位或升级方案。';

  @override
  String get walkie_noSeatTitle => '未分配语音席位';

  @override
  String get walkie_noSeatsRefreshing => '无可用团队席位，正在刷新成员列表...';

  @override
  String get walkie_noSubscriptionMessage => '您没有活跃的对讲机订阅。请订阅方案以分配成员并开始即时语音对讲。';

  @override
  String get walkie_noTeamSubscription => '未找到活跃的团队订阅';

  @override
  String get walkie_noValidMembers => '未选择有效的成员进行分配';

  @override
  String get walkie_noVoiceSeatListenOnly => '未分配语音席位 — 您处于仅收听模式';

  @override
  String get walkie_noWiredDevice => '未连接有线耳机。请将其插入设备。';

  @override
  String get walkie_notConnected => '未连接';

  @override
  String get walkie_notifLeave => '离开';

  @override
  String get walkie_notifOpenWalkie => '打开对讲';

  @override
  String walkie_notifStoppedTalking(String name) {
    return '$name 已停止讲话';
  }

  @override
  String walkie_notifTalking(String name) {
    return '$name 正在讲话';
  }

  @override
  String walkie_notificationSettingFailed(String group) {
    return '无法更新 $group 的通知设置，请重试。';
  }

  @override
  String get walkie_notificationSettingTitle => '通知设置';

  @override
  String get walkie_onlyAdminCanAlert => '仅群组管理员可发送警报';

  @override
  String get walkie_openWalkieTalkie => '打开对讲机';

  @override
  String get walkie_otherTeam => '其他团队';

  @override
  String get walkie_othersWontHear => '其他人将听不到您的声音';

  @override
  String get walkie_planRequiredTitle => '需要对讲机方案';

  @override
  String get walkie_planRequiredToTalk => '讲话需要订购方案';

  @override
  String get walkie_planStartsOnFirstAssign => '方案自第一位成员被分配时起生效。';

  @override
  String get walkie_poorConnection => '网络连接较差 — 音频可能有延迟';

  @override
  String get walkie_preparingAudio => '正在准备音频...';

  @override
  String get walkie_purchaseTeamPlanToAssign => '购买团队方案以为成员分配对讲机使用权限。';

  @override
  String get walkie_purchaseUpgradePlan => '购买 / 升级方案';

  @override
  String get walkie_ready => '准备就绪';

  @override
  String get walkie_reconnecting => '正在重新连接...';

  @override
  String get walkie_reconnectingServer => '正在重新连接对讲服务器...';

  @override
  String get walkie_releaseToStop => '松开停止';

  @override
  String get walkie_removeAll => '全部移除';

  @override
  String get walkie_searchGroups => '搜索群组';

  @override
  String get walkie_searchMembers => '搜索成员...';

  @override
  String walkie_seatsFraction(int assigned, int total) {
    return '$assigned/$total 席位';
  }

  @override
  String walkie_seatsSummary(int total, int assigned, int available) {
    return '总计 $total 席位 • 已分配 $assigned • 可用 $available';
  }

  @override
  String walkie_seatsUsed(String assigned, String total) {
    return '已使用 $assigned / $total 个席位';
  }

  @override
  String walkie_secondsShort(int seconds) {
    return '$seconds 秒';
  }

  @override
  String get walkie_selectAtLeastOne => '请选择至少一位成员进行分配';

  @override
  String get walkie_selectGroupFirst => '请先选择一个群组';

  @override
  String get walkie_selectGroupToConnect => '选择要连接的群组';

  @override
  String get walkie_selected => '已选';

  @override
  String get walkie_selfAccess => '本人访问';

  @override
  String get walkie_selfPlan => '自购方案';

  @override
  String get walkie_slideUpToLock => '上滑锁定';

  @override
  String get walkie_someone => '某人';

  @override
  String get walkie_someoneSpeaking => '有人正在讲话...';

  @override
  String get walkie_speaking => '正在讲话...';

  @override
  String walkie_startFreeTrial(String duration) {
    return '开始 $duration 免费试用';
  }

  @override
  String get walkie_strongConnection => '信号极佳';

  @override
  String walkie_strongConnectionMs(int ms) {
    return '信号极佳 (${ms}ms)';
  }

  @override
  String get walkie_subscribeToStartTalk => '订阅以开始语音对讲并分配成员';

  @override
  String get walkie_subscribed => '已订阅';

  @override
  String get walkie_talking => '正在讲话...';

  @override
  String get walkie_tapToUnlock => '点击解锁';

  @override
  String get walkie_teamAssignedElsewhere => '团队方案 • 已在别处分配';

  @override
  String get walkie_teamPlan => '团队方案';

  @override
  String get walkie_teamPlanRequired => '需要团队方案';

  @override
  String get walkie_teamPlanRequiredToAssign => '分配成员需要团队方案';

  @override
  String get walkie_teamPlanStatus => '团队方案状态';

  @override
  String get walkie_teamSeatMember => '团队席位成员';

  @override
  String get walkie_title => '对讲机';

  @override
  String walkie_totalCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '共 $count 人',
      one: '共 1 人',
    );
    return '$_temp0';
  }

  @override
  String get walkie_trialActive1hr => '1小时试用激活';

  @override
  String get walkie_trialEndedSubscribe => '免费试用已结束 — 请订阅以继续使用';

  @override
  String get walkie_unableToConnectReconnecting => '无法连接至频道 — 正在重新连接...';

  @override
  String get walkie_unavailable => '不可用';

  @override
  String walkie_updateMembers(int assigned, int total) {
    return '更新成员 ($assigned/$total)';
  }

  @override
  String get walkie_updatingMembers => '正在更新成员...';

  @override
  String get walkie_upgradeAddSeats => '升级并增添席位';

  @override
  String get walkie_upgradeNow => '立即升级';

  @override
  String get walkie_upgradeTeamAssign => '升级至团队方案（分配成员）';

  @override
  String get walkie_upgradeToTeamPlan => '升级至团队方案';

  @override
  String walkie_userCancelled(String name) {
    return '$name 已取消';
  }

  @override
  String walkie_userJoined(String name) {
    return '$name 已加入';
  }

  @override
  String walkie_userLeft(String name) {
    return '$name 已离开';
  }

  @override
  String walkie_validTill(String date) {
    return '有效期至 $date';
  }

  @override
  String get walkie_viewPlan => '查看方案';

  @override
  String get walkie_voiceNotPermitted => '不允许进行语音传输';

  @override
  String get walkie_weakSignal => '信号微弱';

  @override
  String walkie_weakSignalMs(int ms) {
    return '信号微弱 (${ms}ms)';
  }

  @override
  String get walkie_youAreConnected => '您已连接';

  @override
  String get walkie_yourVoiceAccess => '您的语音权限';

  @override
  String widget_inviteDownloadLinks(String playStoreLink, String appStoreLink) {
    return 'Android 下载链接：$playStoreLink\n\niOS 下载链接：$appStoreLink';
  }

  @override
  String get widget_live => '实时';

  @override
  String get widget_lostConnection => '网络连接断开';

  @override
  String get widget_manageGroups => '轻松管理您的群组';

  @override
  String get widget_noInternetBody => '哎呀... 未检测到网络连接，请检查您的网络设置';

  @override
  String get widget_notSeenYet => '尚未查看';

  @override
  String get widget_pinnedMessage => '置顶消息';

  @override
  String get widget_private => '私密';

  @override
  String get widget_refreshPage => '刷新页面';

  @override
  String get widget_seen => '已读';

  @override
  String widget_seenCount(int count) {
    return '($count)';
  }

  @override
  String widget_seenCountOfTotal(int count, int total) {
    return '($count/$total)';
  }

  @override
  String get widget_somethingWentWrongTitle => '出错了';

  @override
  String get widget_userFallback => '用户';

  @override
  String get comingSoon_attendanceTitle => '考勤';

  @override
  String get comingSoon_attendanceDescription =>
      '智能 GPS 打卡、班次追踪以及实时团队考勤报告即将推出。';

  @override
  String get comingSoon_attendanceFeatureGpsTitle => 'GPS 打卡';

  @override
  String get comingSoon_attendanceFeatureGpsSubtitle => '已验证的位置与班次记录';

  @override
  String get comingSoon_attendanceFeatureReportsTitle => '团队报告';

  @override
  String get comingSoon_attendanceFeatureReportsSubtitle => '每日与每月汇总';

  @override
  String get comingSoon_bannerTitle => '付费横幅';

  @override
  String get comingSoon_bannerDescription => '通过主页赞助横幅、本地定向投放以及实时点击数据推广您的业务。';

  @override
  String get comingSoon_bannerFeatureAdsTitle => '赞助广告';

  @override
  String get comingSoon_bannerFeatureAdsSubtitle => '全球及按位置定向触达';

  @override
  String get comingSoon_bannerFeatureAnalyticsTitle => '实时分析';

  @override
  String get comingSoon_bannerFeatureAnalyticsSubtitle => '展示次数与 CTA 追踪';

  @override
  String get comingSoon_safeKidsTitle => '儿童安全';

  @override
  String get comingSoon_safeKidsDescription => '儿童位置签到、学校与到家提醒以及可靠的家庭安全工具即将推出。';

  @override
  String get comingSoon_safeKidsFeatureAlertsTitle => '到达提醒';

  @override
  String get comingSoon_safeKidsFeatureAlertsSubtitle => '学校与到家签到';

  @override
  String get comingSoon_safeKidsFeatureShieldTitle => '家庭守护';

  @override
  String get comingSoon_safeKidsFeatureShieldSubtitle => '儿童安全区域保护';

  @override
  String get voiceTyping_micAccessTitle => '麦克风权限';

  @override
  String get voiceTyping_micPermissionMessage => '需要麦克风权限才能使用语音输入。';

  @override
  String get voiceTyping_speakToTypeSemantics => '说话输入';

  @override
  String get voiceTyping_didntCatchTitle => '未听清';

  @override
  String get voiceTyping_tryAgain => '重试';

  @override
  String get voiceTyping_somethingWentWrongTitle => '出错了';

  @override
  String get voiceTyping_unavailableError => '此设备不支持语音输入。';

  @override
  String get voiceTyping_cancelSemantics => '取消语音输入';

  @override
  String get voiceTyping_stopRecordingSemantics => '轻点停止录音';

  @override
  String get voiceTyping_toggleLanguageSemantics => '切换语音识别语言';

  @override
  String get voiceTyping_yourVoiceTitle => '您的语音';

  @override
  String get voiceTyping_doneSemantics => '完成语音输入';

  @override
  String get voiceTyping_pauseVoiceSemantics => '暂停语音';

  @override
  String get voiceTyping_playVoiceSemantics => '播放语音';

  @override
  String get voiceTyping_reviewHint => '再次试听您的语音。文字已填入输入框中，您可以在发送前进行编辑。';

  @override
  String get voiceTyping_reRecordSemantics => '重新录制语音消息';

  @override
  String get voiceTyping_deleteSemantics => '删除语音文字';

  @override
  String get payHistory_allPlans => '全部套餐';

  @override
  String get payHistory_applyRange => '应用范围';

  @override
  String get payHistory_clear => '清除';

  @override
  String get payHistory_clearAll => '全部清除';

  @override
  String get payHistory_clearFilters => '清除筛选';

  @override
  String get payHistory_contactSupport => '联系支持';

  @override
  String get payHistory_dateCustomRange => '自定义范围';

  @override
  String get payHistory_dateLast30Days => '最近 30 天';

  @override
  String get payHistory_dateLast3Months => '最近 3 个月';

  @override
  String get payHistory_dateLast7Days => '最近 7 天';

  @override
  String get payHistory_dateThisYear => '今年';

  @override
  String payHistory_daysCount(int count) {
    return '$count 天';
  }

  @override
  String get payHistory_detailsTitle => '付款详情';

  @override
  String get payHistory_download => '下载';

  @override
  String get payHistory_downloadPdf => '下载 PDF';

  @override
  String get payHistory_downloading => '正在下载...';

  @override
  String get payHistory_fieldAdTitle => '广告标题';

  @override
  String get payHistory_fieldBilling => '计费';

  @override
  String get payHistory_fieldCoupon => '优惠券';

  @override
  String get payHistory_fieldGroup => '群组';

  @override
  String payHistory_fieldGst(String percent) {
    return 'GST（$percent%）';
  }

  @override
  String get payHistory_fieldPaidVia => '支付方式';

  @override
  String get payHistory_fieldPaymentId => '付款 ID';

  @override
  String get payHistory_fieldPlan => '套餐';

  @override
  String get payHistory_fieldPlanPrice => '套餐价格';

  @override
  String get payHistory_fieldRuns => '有效期';

  @override
  String get payHistory_fieldSeats => '席位';

  @override
  String get payHistory_fieldSlot => '展位';

  @override
  String get payHistory_fieldType => '类型';

  @override
  String get payHistory_fieldValid => '有效';

  @override
  String get payHistory_filter => '筛选';

  @override
  String payHistory_filterCount(int count) {
    return '筛选 · $count';
  }

  @override
  String get payHistory_from => '从';

  @override
  String get payHistory_fullDetails => '完整详情';

  @override
  String get payHistory_generatingPdf => '正在生成 PDF...';

  @override
  String get payHistory_invoice => '发票';

  @override
  String get payHistory_invoiceDownloadError => '无法下载发票 PDF';

  @override
  String get payHistory_invoicePdf => '发票 PDF';

  @override
  String get payHistory_needHelp => '这笔付款需要帮助吗？';

  @override
  String get payHistory_noPaymentsFound => '未找到付款记录';

  @override
  String get payHistory_noPaymentsYet => '暂无付款记录';

  @override
  String get payHistory_otherMonth => '其他';

  @override
  String payHistory_paymentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 笔付款',
      one: '1 笔付款',
    );
    return '$_temp0';
  }

  @override
  String get payHistory_pdf => 'PDF';

  @override
  String get payHistory_pdfGenerateError => '无法生成 PDF';

  @override
  String get payHistory_pdfInvoicesSubtitle => '将各单笔收据合并为一个 PDF';

  @override
  String get payHistory_pdfInvoicesTitle => '所有发票';

  @override
  String get payHistory_pdfStatementSubtitle => '将列出的所有付款合并为一个 PDF';

  @override
  String get payHistory_pdfStatementTitle => '对账单';

  @override
  String get payHistory_planAttendance => '考勤';

  @override
  String get payHistory_planBanner => '横幅广告';

  @override
  String get payHistory_planSafeRoute => '安全路线';

  @override
  String get payHistory_planSafeZone => '安全区域';

  @override
  String get payHistory_planWalkieTalkie => '对讲机';

  @override
  String get payHistory_planWalkieTalkieTeam => '对讲机团队';

  @override
  String get payHistory_searchHint => '搜索套餐、金额或 ID';

  @override
  String payHistory_seatsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个席位',
      one: '1 个席位',
    );
    return '$_temp0';
  }

  @override
  String get payHistory_sectionDate => '日期';

  @override
  String get payHistory_sectionPlan => '套餐';

  @override
  String get payHistory_sectionStatus => '状态';

  @override
  String get payHistory_selectDate => '选择';

  @override
  String payHistory_shareAmount(String amount) {
    return '金额：$amount';
  }

  @override
  String payHistory_shareDate(String date) {
    return '日期：$date';
  }

  @override
  String payHistory_sharePlan(String plan) {
    return '套餐：$plan';
  }

  @override
  String get payHistory_shareReceiptHeader => 'FG Tracker - 付款收据';

  @override
  String payHistory_shareStatus(String status) {
    return '状态：$status';
  }

  @override
  String payHistory_showPaymentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 笔付款',
      one: '1 笔付款',
    );
    return '显示 $_temp0';
  }

  @override
  String payHistory_slideNumber(String number) {
    return '幻灯片 $number';
  }

  @override
  String payHistory_slotNumber(String number) {
    return '展位 $number';
  }

  @override
  String get payHistory_sortAmountHighToLow => '金额：从高到低';

  @override
  String get payHistory_sortAmountLowToHigh => '金额：从低到高';

  @override
  String get payHistory_sortBy => '排序方式';

  @override
  String get payHistory_sortNewestFirst => '最新优先';

  @override
  String get payHistory_sortOldestFirst => '最早优先';

  @override
  String get payHistory_sortPillHighLow => '高–低';

  @override
  String get payHistory_sortPillLowHigh => '低–高';

  @override
  String get payHistory_sortPillNewest => '最新';

  @override
  String get payHistory_sortPillOldest => '最早';

  @override
  String get payHistory_statusAll => '全部';

  @override
  String get payHistory_statusFailed => '失败';

  @override
  String get payHistory_statusPaid => '已支付';

  @override
  String get payHistory_statusPending => '待处理';

  @override
  String get payHistory_statusRefunded => '已退款';

  @override
  String get payHistory_title => '付款记录';

  @override
  String get payHistory_to => '至';

  @override
  String get payHistory_typeIndividual => '个人';

  @override
  String get payHistory_usesCurrentFilter => '使用您当前的筛选条件';

  @override
  String get payHistory_weekdayFri => '五';

  @override
  String get payHistory_weekdayMon => '一';

  @override
  String get payHistory_weekdaySat => '六';

  @override
  String get payHistory_weekdaySun => '日';

  @override
  String get payHistory_weekdayThu => '四';

  @override
  String get payHistory_weekdayTue => '二';

  @override
  String get payHistory_weekdayWed => '三';

  @override
  String get storage_title => '数据与存储';

  @override
  String get storage_sectionCalls => '通话';

  @override
  String get storage_useLessDataForCalls => '通话时使用较少流量';

  @override
  String get storage_useLessDataOnSubtitle => '开启（默认）— 针对低速网络优化';

  @override
  String get storage_useLessDataOffSubtitle => '关闭 — 高清音视频（消耗更多移动流量）';

  @override
  String get storage_sectionMediaUploadQuality => '媒体上传画质';

  @override
  String get storage_photoUploadQuality => '图片上传画质';

  @override
  String get storage_videoUploadQuality => '视频上传画质';

  @override
  String get storage_sectionAutoDownloadMobile => '媒体自动下载（使用移动数据时）';

  @override
  String get storage_photosOnMobileData => '移动数据下自动下载图片';

  @override
  String get storage_videosOnMobileData => '移动数据下自动下载视频';

  @override
  String get storage_documentsOnMobileData => '移动数据下自动下载文档';

  @override
  String get storage_autoDownloadEnabled => '已启用自动下载';

  @override
  String get storage_autoDownloadOffSubtitle => '关闭（默认）— 点击下载';

  @override
  String get storage_sectionAutoDownloadWifi => '媒体自动下载（连接 Wi-Fi 时）';

  @override
  String get storage_photosOnWifi => 'Wi-Fi 下自动下载图片';

  @override
  String get storage_videosOnWifi => 'Wi-Fi 下自动下载视频';

  @override
  String get storage_autoDownloadEnabledWifi => '已启用 Wi-Fi 下自动下载';

  @override
  String get storage_sectionLocationSync => '位置与后台同步';

  @override
  String get storage_liveLocationSyncFrequency => '实时位置同步频率';

  @override
  String get storage_backgroundPreloading => '后台预加载';

  @override
  String get storage_backgroundPreloadingOnSubtitle => '在后台预加载联系人和动态';

  @override
  String get storage_backgroundPreloadingOffSubtitle => '关闭（默认）— 节省流量与电量';

  @override
  String get storage_restoredDefaultsToast => '已恢复为低流量 / 省流模式默认设置';

  @override
  String get storage_resetToDefaults => '重置为低流量 / 省流模式默认设置';

  @override
  String get storage_qualityLow => '省流模式（低画质 — 推荐用于慢速网络）';

  @override
  String get storage_qualityStandard => '标准（均衡）';

  @override
  String get storage_qualityHigh => '最佳画质（消耗更多移动流量）';

  @override
  String get storage_locationSuperSaver => '超级省流（每 1 分钟 / 100 米）';

  @override
  String get storage_locationLow => '省流省电（低 — 每 30 秒 / 50 米）';

  @override
  String get storage_locationBalanced => '均衡（每 15 秒 / 25 米）';

  @override
  String get storage_locationHigh => '实时（高 — 每 5 秒 / 10 米）';

  @override
  String get chat_unableToPlayVideo => '无法播放视频';

  @override
  String get chat_opening => '正在打开...';

  @override
  String get chat_openInExternalPlayer => '在外部播放器中打开';

  @override
  String get chat_optimizingVideo => '正在优化视频...';

  @override
  String get chat_editPhoto => '编辑图片';

  @override
  String get chat_typeSomethingHint => '输入内容...';

  @override
  String chat_maxMediaLimit(int count) {
    return '最多只能分享 $count 个媒体文件';
  }

  @override
  String chat_sendingTo(String name) {
    return '正在发送给 $name';
  }

  @override
  String get chat_tapToRetry => '点击重试';

  @override
  String chat_uploadingProgress(int current, int total, int percent) {
    return '正在上传第 $current / $total 个 • $percent%';
  }

  @override
  String get chat_translationLanguageTitle => '聊天翻译语言';

  @override
  String get chat_translationLanguageSubtitle => '在任意消息上向左滑动即可翻译为该语言';

  @override
  String get chat_searchLanguageHint => '搜索语言';

  @override
  String get chat_noLanguageFound => '未找到语言';

  @override
  String chat_languageDefaultToHindi(String language) {
    return '$language（默认 → 印地语）';
  }

  @override
  String get chat_tapToDownload => '点击下载';

  @override
  String get chat_disappearingMessages => '限时消息';

  @override
  String get chat_disappearingMessagesDesc =>
      '为保护隐私和节省存储空间，此聊天中的所有新消息将在所选时长后自动消失。';

  @override
  String get chat_messageTimer => '消息计时器';

  @override
  String get chat_disappearingOff => '已关闭限时消息';

  @override
  String chat_disappearingSetTo(String duration) {
    return '限时消息已设为 $duration';
  }

  @override
  String chat_disappearingBanner(String duration) {
    return '限时消息已开启 · 新消息将在 $duration 后消失。点击更改。';
  }

  @override
  String get chat_tapToDownloadVideo => '点击下载视频';

  @override
  String get call_maxParticipantsToast => '通话最多支持 32 位参与者';

  @override
  String get call_selectAtLeastOne => '请至少选择一人';

  @override
  String get call_newGroupCall => '发起群组通话';

  @override
  String get call_selectUpTo31 => '最多选择 31 位联系人或群成员';

  @override
  String call_selectedCountLower(int count) {
    return '已选 $count 人';
  }

  @override
  String get call_searchContactsOrGroupMembers => '搜索联系人或群成员';

  @override
  String get call_noContactsOrGroupMembers => '暂无可用联系人或群成员';

  @override
  String get call_voiceCall => '语音通话';

  @override
  String call_groupSyncDefaultTitle(String groupName) {
    return '$groupName 同步会议';
  }

  @override
  String get call_selectParticipants => '选择参与者';

  @override
  String get call_scheduledCall => '预约通话';

  @override
  String get call_noLinkOrParticipants => '此通话未配置通话链接或参与者';

  @override
  String get call_enterCallTitle => '请输入通话标题';

  @override
  String get call_callScheduled => '通话已预约';

  @override
  String get call_couldNotScheduleCall => '无法预约通话';

  @override
  String get call_scheduleCall => '预约通话';

  @override
  String get call_scheduleCallSubtitle => '规划即将进行的群组通话并设置提醒';

  @override
  String get call_callTitleHint => '通话标题（例如：每日站会）';

  @override
  String get call_inviteParticipantsOptional => '邀请参与者（可选 · 或分享链接）';

  @override
  String call_participantsInvitedCount(int count) {
    return '已邀请 $count 位参与者';
  }

  @override
  String get call_voice => '语音';

  @override
  String get call_upcomingScheduledCalls => '即将开始的预约通话';

  @override
  String get call_noUpcomingScheduledCalls => '暂无即将开始的预约通话';

  @override
  String get call_start => '开始';

  @override
  String get call_scheduledCalls => '预约通话';

  @override
  String get call_incomingCall => '来电';

  @override
  String get call_resume => '恢复';

  @override
  String get call_hold => '保持';

  @override
  String get call_shareScreenAfterAnswer => '接听通话后即可共享屏幕。';

  @override
  String get call_switchToVideoAfterAnswer => '接听通话后即可切换为视频通话。';

  @override
  String get att_activating => '正在激活...';

  @override
  String att_activeDays(int days) {
    return '生效中（$days天）';
  }

  @override
  String get att_addSeat => '添加席位';

  @override
  String get att_assignAttendanceMembers => '分配考勤成员';

  @override
  String get att_assignManageMembers => '分配 / 管理成员';

  @override
  String get att_assignToAnyGroupMembersAfterPayment => '付款后可分配给任意群成员';

  @override
  String get att_assigned => '已分配';

  @override
  String att_assignedBy(String name) {
    return '由 $name 分配';
  }

  @override
  String get att_assignedCanMark => '已分配 · 可打卡考勤';

  @override
  String att_assignedCount(int count) {
    return '已分配（$count）';
  }

  @override
  String get att_assignedToMe => '分配给我的';

  @override
  String get att_attendancePlanAndTrial => '考勤方案与试用';

  @override
  String get att_attendancePlans => '考勤方案';

  @override
  String get att_attendancePlusSafeZone => '考勤 + 安全区域';

  @override
  String get att_attendanceSafeZoneBundle => '考勤 + 安全区域套餐';

  @override
  String get att_attendanceSafeZoneBundleDesc =>
      '包含 GPS 安全区域地理围栏，成员只能在已批准的区域内打卡考勤。';

  @override
  String get att_attendanceWithoutSafeZone => '不含安全区域的考勤';

  @override
  String get att_attendanceWithoutSafeZoneDesc => '最适合只需随时随地记录每日考勤的团队。';

  @override
  String get att_basePlans => '基础方案';

  @override
  String get att_buyPlanFirstToAssign => '请先购买方案再分配席位';

  @override
  String get att_buySeats => '购买席位';

  @override
  String get att_buySeatsToAddTeam => '购买席位以添加您的团队';

  @override
  String get att_buySeatsToStart => '购买席位以开始使用';

  @override
  String get att_chooseSafeZoneGeofencing => '选择是否包含安全区域地理围栏';

  @override
  String get att_daysUnit => '天';

  @override
  String get att_eachSeatLetsOnePerson => '每个席位允许您群组中的一名成员进行考勤打卡。';

  @override
  String att_endedDate(String date) {
    return '结束于 $date';
  }

  @override
  String att_endsDate(String date) {
    return '截止至 $date';
  }

  @override
  String get att_expired => '已过期';

  @override
  String att_expiredOnDate(String date) {
    return '已于 $date 过期';
  }

  @override
  String att_expiringDays(int days) {
    return '即将到期（$days天）';
  }

  @override
  String get att_expiringSoon => '即将到期';

  @override
  String get att_featureCompulsorySafeZone => '强制安全区域地理围栏限制';

  @override
  String get att_featureCreateAsAdmin => '作为管理员创建考勤';

  @override
  String get att_featureDailyCheckInOut => '每日签到与签退追踪';

  @override
  String get att_featureDailyMonthlyReports => '日报与月报';

  @override
  String get att_featureEverythingInBase => '包含基础考勤方案的全部功能';

  @override
  String get att_featureMembersCheckInOut => '成员签到与签退';

  @override
  String get att_featureNoSafeZoneRestriction => '无 GPS 安全区域半径限制';

  @override
  String get att_featureRealtimeBoundary => '实时位置边界验证';

  @override
  String get att_featureSheetsReports => '考勤表与可导出报告';

  @override
  String att_firstMonthAtPrice(String price) {
    return '首月 $price';
  }

  @override
  String att_groupSeatsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个群组席位',
      one: '1 个群组席位',
    );
    return '$_temp0';
  }

  @override
  String get att_howMany => '需要多少个？';

  @override
  String get att_included => '已包含';

  @override
  String get att_manageSeatsAndSubscription => '管理席位与订阅';

  @override
  String get att_manageTeamSeats => '管理团队席位';

  @override
  String get att_memberSeatsTitle => '成员席位';

  @override
  String get att_membersFromAllGroupsAppear => '您所有群组中的成员都会显示在此处。';

  @override
  String att_monthsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个月',
      one: '1 个月',
    );
    return '$_temp0';
  }

  @override
  String get att_myPlans => '我的方案';

  @override
  String att_myPlansCount(int count) {
    return '我的方案（$count）';
  }

  @override
  String get att_myPurchasedSubscriptions => '我购买的订阅';

  @override
  String get att_needMoreSeats => '需要更多席位？';

  @override
  String get att_noActivePlans => '暂无生效方案';

  @override
  String get att_noAssignedSeats => '暂无已分配席位';

  @override
  String get att_noCoGroupMembersFound => '未找到同群组成员。';

  @override
  String get att_noMembersAvailable => '暂无可用成员';

  @override
  String get att_noPlansAssignedToYou => '暂无分配给您的方案';

  @override
  String get att_noPlansAssignedToYouDesc =>
      '当群组管理员为您分配考勤席位后，它将连同有效期和群组详情一起显示在这里。';

  @override
  String att_noPlansConfiguredForCurrency(String currency) {
    return '未针对 $currency 配置考勤方案。';
  }

  @override
  String get att_noPurchasedSubscriptions => '暂无已购买的订阅';

  @override
  String get att_noPurchasedSubscriptionsDesc =>
      '您尚未购买考勤方案。点击下方的“查看套餐并升级”为您的团队选择方案。';

  @override
  String get att_notAssignedNoAccess => '未分配 · 无考勤权限';

  @override
  String get att_numberOfMemberSeats => '成员席位数量';

  @override
  String get att_onlyAssignedCanMark => '仅已分配的成员可打卡考勤';

  @override
  String get att_overview => '概览';

  @override
  String att_paidExpiredBody(String planName) {
    return '您的 $planName 已过期。立即续订以恢复创建考勤和成员席位。';
  }

  @override
  String get att_perMemberSlash => '/ 成员';

  @override
  String att_planActive(String planName) {
    return '$planName 生效中';
  }

  @override
  String att_planExpired(String planName) {
    return '$planName 已过期';
  }

  @override
  String att_planExpiringSoon(String planName) {
    return '$planName 即将到期';
  }

  @override
  String att_planPricePerMemberSemantics(String planName, String price) {
    return '$planName 每位成员 $price';
  }

  @override
  String get att_plansAssignedToMe => '分配给我的方案';

  @override
  String get att_removeSeat => '移除席位';

  @override
  String get att_renewPlan => '续订方案';

  @override
  String get att_revoked => '已撤销';

  @override
  String get att_safeZone => '安全区域';

  @override
  String get att_safeZoneIncludedLabel => '含安全区域';

  @override
  String get att_safeZoneIncludedPricePerMember => '含安全区域地理围栏 · 按成员计价';

  @override
  String att_saveMembersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 位成员',
      one: '1 位成员',
    );
    return '保存 $_temp0';
  }

  @override
  String get att_saveZeroRevokeAll => '保存（0 位成员 • 全部撤销）';

  @override
  String get att_seatUsage => '席位使用情况';

  @override
  String att_seatsAssignedFree(int used, int free) {
    return '已分配 $used · 空闲 $free';
  }

  @override
  String att_seatsAssignedSummary(int used, int total) {
    return '席位：已分配 $used / $total';
  }

  @override
  String att_seatsRange(int min, String max) {
    return '$min–$max 个席位';
  }

  @override
  String att_seatsUsedTotal(int used, int total) {
    return '$used / $total 个席位';
  }

  @override
  String get att_selectAttendancePlan => '选择考勤方案';

  @override
  String att_selectPlanSemantics(String name, String price) {
    return '选择 $name $price';
  }

  @override
  String get att_selected => '已选择';

  @override
  String get att_sevenDayFreeTrial => '7 天免费试用';

  @override
  String get att_sevenDayFreeTrialActive => '7 天免费试用生效中';

  @override
  String get att_sevenDayFreeTrialExpired => '7 天免费试用已结束';

  @override
  String get att_startAtNine => '仅需 ₹9 开启';

  @override
  String att_startFirstMonthAtPrice(String price) {
    return '首月 $price 开启';
  }

  @override
  String get att_startSevenDayFreeTrial => '开始 7 天免费试用';

  @override
  String att_starterOfferBody(String price) {
    return '只需 $price 即可开启 1 个月考勤（1 个席位）。之后每月按原价自动续订。';
  }

  @override
  String get att_startsOnlyWhenYouSubscribe => '仅在您订阅后开始计算';

  @override
  String get att_subscribe => '订阅';

  @override
  String att_subscriptionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 项订阅',
      one: '1 项订阅',
    );
    return '$_temp0';
  }

  @override
  String att_thenRenewsMonthlyAt(String price) {
    return '之后每月按 $price 自动续订';
  }

  @override
  String get att_trialActive => '试用生效中';

  @override
  String get att_trialActiveBody =>
      '在 7 天试用期内，您可以作为管理员创建考勤并作为成员打卡考勤。随时为您的团队升级。';

  @override
  String att_trialDays(int days) {
    return '试用（$days天）';
  }

  @override
  String get att_trialEndedBody => '您的 7 天试用已结束。请购买按成员计费的方案，或联系群组管理员为您分配席位。';

  @override
  String att_trialEndedWithAssignedSeat(String groupName, int days) {
    return '您的 7 天试用已结束，但您在 $groupName 拥有有效的已分配席位（剩余 $days 天）。';
  }

  @override
  String get att_trialNotStartedBody => '免费试用考勤功能 7 天！您可以作为管理员创建考勤并作为成员打卡。';

  @override
  String get att_unlimited => '无限制';

  @override
  String att_validTillDate(String date) {
    return '有效期至 $date';
  }

  @override
  String get att_viewPackagesAndUpgrade => '查看套餐并升级';

  @override
  String get att_withSafeZone => '含安全区域';

  @override
  String get att_withoutSafeZonePricePerMember => '不含安全区域 · 按成员计价';

  @override
  String get safeRoute_addEndLocation => '添加终点位置';

  @override
  String get safeRoute_alertEvery => '提醒间隔';

  @override
  String safeRoute_alertIfOffRoute(String deviation) {
    return '若成员偏离路线 $deviation 则发出警报';
  }

  @override
  String get safeRoute_changeLocation => '更改位置';

  @override
  String get safeRoute_chooseGroup => '选择一个群组';

  @override
  String get safeRoute_choosePerson => '选择一个人';

  @override
  String get safeRoute_confirmEndLocation => '确认终点位置';

  @override
  String get safeRoute_confirmLocation => '确认位置';

  @override
  String get safeRoute_confirmStartLocation => '确认起点位置';

  @override
  String safeRoute_continueMembersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 位成员',
      one: '1 位成员',
    );
    return '继续 · $_temp0';
  }

  @override
  String safeRoute_continueWithName(String name) {
    return '继续 · $name';
  }

  @override
  String safeRoute_countSelected(int count) {
    return '已选 $count 项';
  }

  @override
  String get safeRoute_createAnother => '再创建一条';

  @override
  String safeRoute_createStepOf4(int step) {
    return '创建安全路线 · 第 $step/4 步';
  }

  @override
  String get safeRoute_creating => '正在创建...';

  @override
  String get safeRoute_deviation => '偏离距离';

  @override
  String get safeRoute_dropEndHint => '下车点 / 终点（建筑、地标、区域...）';

  @override
  String safeRoute_editStepOf4(int step) {
    return '编辑安全路线 · 第 $step/4 步';
  }

  @override
  String safeRoute_failedToLoadGroups(String error) {
    return '加载群组失败：$error';
  }

  @override
  String safeRoute_groupNumber(int id) {
    return '群组 #$id';
  }

  @override
  String get safeRoute_liveGps => '实时 GPS';

  @override
  String get safeRoute_mapStyle => '地图样式';

  @override
  String safeRoute_membersSelectedSummary(int total, int selected) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total 位成员',
      one: '1 位成员',
    );
    return '$_temp0 · 已选 $selected 位';
  }

  @override
  String safeRoute_membersTapToView(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total 位成员',
      one: '1 位成员',
    );
    return '$_temp0 · 点击查看';
  }

  @override
  String safeRoute_minutesShort(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String get safeRoute_modeCycleShort => '骑行';

  @override
  String get safeRoute_modeDriveShort => '驾车';

  @override
  String get safeRoute_modeWalkShort => '步行';

  @override
  String get safeRoute_moveMapDropEndPin => '移动地图或点击以放置终点图钉';

  @override
  String get safeRoute_moveMapDropStartPin => '移动地图或点击以放置起点图钉';

  @override
  String get safeRoute_moveMapOrTapEndPin => '移动地图或点击以放置终点图钉';

  @override
  String get safeRoute_myLocation => '我的位置';

  @override
  String get safeRoute_noMatchingGroups => '未找到匹配的群组。';

  @override
  String get safeRoute_noMatchingMembers => '未找到匹配的成员。';

  @override
  String get safeRoute_noMembersInGroup => '此群组中未找到成员。';

  @override
  String get safeRoute_onePerson => '单人';

  @override
  String get safeRoute_pickARoute => '选择一条路线';

  @override
  String get safeRoute_pickupStartHint => '上车点 / 起点位置';

  @override
  String safeRoute_pinnedAddress(String address) {
    return '已标记：$address';
  }

  @override
  String get safeRoute_privateMode => '私密模式';

  @override
  String get safeRoute_refresh => '刷新';

  @override
  String get safeRoute_resolvingPinnedLocation => '正在解析标记的位置...';

  @override
  String get safeRoute_reviewAndAlerts => '查看与提醒';

  @override
  String get safeRoute_routeIsLive => '路线已启用';

  @override
  String safeRoute_routeLiveSummary(
      String target, String startTime, String endTime, int minutes) {
    return '$target · $startTime–$endTime · 每 $minutes 分钟提醒一次';
  }

  @override
  String get safeRoute_routeUpdated => '路线已更新';

  @override
  String get safeRoute_saveChanges => '保存更改';

  @override
  String get safeRoute_searchBuildingHint => '搜索建筑名称、公寓、地标、区域、城市或邮编';

  @override
  String get safeRoute_searchGroupOrMemberHint => '搜索群组或成员...';

  @override
  String get safeRoute_searchPersonHint => '按姓名或手机号搜索人员...';

  @override
  String safeRoute_selectAllCount(int count) {
    return '全选（$count）';
  }

  @override
  String get safeRoute_selectMembers => '选择成员';

  @override
  String get safeRoute_selectOnMap => '在地图上选择';

  @override
  String get safeRoute_selectPerson => '选择人员';

  @override
  String get safeRoute_selectedPoint => '已选地点';

  @override
  String get safeRoute_setTheRoute => '设置路线';

  @override
  String get safeRoute_swapStartEnd => '互换起点与终点';

  @override
  String get safeRoute_tapMapDropEndPin => '点击地图任意位置以放置终点图钉';

  @override
  String get safeRoute_tapMapDropStartPin => '点击地图任意位置以放置起点图钉';

  @override
  String get safeRoute_verifyLocationBeforeSaving => '保存前请核实此位置';

  @override
  String get safeRoute_whereShouldItEnd => '终点设在哪里？';

  @override
  String get safeRoute_whoIsRouteFor => '这条路线是为谁设置的？';

  @override
  String safeRoute_wholeGroupSelected(int selected) {
    return '整个群组或成员 · 已选 $selected 位';
  }

  @override
  String safeRoute_wholeGroupWithCap(int selected, int cap) {
    return '整个群组或成员 · $selected/$cap 个席位';
  }

  @override
  String get home_quickActionsCoachMessage => '从这里访问追踪、安全区、通话、聊天等更多功能。';

  @override
  String get home_actionSafeKids => 'Safe Kids';

  @override
  String get home_actionAttendance => '考勤';

  @override
  String get home_coachSafeKidsMsg => '用智能家庭守护功能保护孩子的安全。';

  @override
  String get home_coachChattingMsg => '随时与家人和群组成员发送消息。';

  @override
  String get home_coachTrackingMsg => '在地图上查看实时位置和移动轨迹。';

  @override
  String get home_coachWalkieTalkieMsg => '通过一键通语音频道即时通话。';

  @override
  String get home_coachAttendanceMsg => '轻松打卡并追踪团队每日考勤。';

  @override
  String get home_coachSafeZoneMsg => '设置安全围栏，进出区域即时收到提醒。';

  @override
  String get home_coachMenuTitle => '菜单与个人资料';

  @override
  String get home_coachMenuMsg => '从这里打开您的个人资料、设置和账号选项。';

  @override
  String get home_coachLocationTitle => '位置状态';

  @override
  String get home_coachLocationMsg => '查看您的实时位置是否正在共享或处于隐私模式。';

  @override
  String get home_coachNotificationsTitle => '通知';

  @override
  String get home_coachNotificationsMsg => '在此查看提醒、邀请和未读更新。';

  @override
  String get home_coachBannerTitle => '公告与横幅';

  @override
  String get home_coachBannerMsg => '查看最新动态、优惠活动或自定义首页横幅。';

  @override
  String get home_coachStatsTitle => '实时概览';

  @override
  String get home_coachStatsMsg => '追踪您的群组、在线成员、总成员数和隐私模式统计。';

  @override
  String get home_coachUpgradeMsg => '解锁高级套餐和更多团队进阶功能。';

  @override
  String get home_coachJoinGroupMsg => '使用邀请码或扫描二维码加入现有群组。';

  @override
  String get home_coachCreateGroupMsg => '创建新群组并邀请您的团队或家人。';

  @override
  String get home_coachSupportTitle => '支持与帮助';

  @override
  String get home_coachSupportMsg => '需要帮助？随时点击这里联系客服支持。';
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant() : super('zh_Hant');

  @override
  String get about_aboutUs => '關於我們';

  @override
  String get about_address => '地址';

  @override
  String get about_appBarTitle => '關於FG追蹤器';

  @override
  String get about_company => '公司';

  @override
  String get about_contactUs => '聯絡我們';

  @override
  String get about_developerEmail => '開發者信箱';

  @override
  String get about_downloadTitle => '📱 下載應用程式';

  @override
  String get about_howItWorksIntro => 'FG Tracker 簡化了團體旅遊協調。方法如下：';

  @override
  String get about_howItWorksTitle => '⚙️ 它是如何運作的';

  @override
  String get about_howStep1 => '建立群組';

  @override
  String get about_howStep2 => '與您的同伴分享群組代碼或二維碼';

  @override
  String get about_howStep3 => '每個成員使用共享代碼或 QR 加入';

  @override
  String get about_howStep4 => '在共享地圖上即時追蹤每個人的即時位置';

  @override
  String get about_howStep5 => '使用分享功能輕鬆邀請更多人';

  @override
  String get about_intro =>
      'FG Tracker 是您在團體旅行時保持聯繫和安全的首選伴侶。無論您是全家公路旅行、與朋友野餐，還是只是與同事通勤 - FG Tracker 都能確保沒有人落下。';

  @override
  String get about_privacyBody =>
      '您的安全和隱私很重要。 FG Tracker 不會與團隊以外的任何人共用您的位置。所有資料均經過加密，並且僅與您授權的人員共用。';

  @override
  String get about_privacyPolicy => '隱私權政策';

  @override
  String get about_privacyTitle => '🔐 隱私與安全';

  @override
  String get about_supportEmail => '支援電子郵件';

  @override
  String get about_supportTitle => '📩 支援與開發者訊息';

  @override
  String get about_termsConditions => '條款及條件';

  @override
  String get about_title => '關於';

  @override
  String get about_website => '網站';

  @override
  String get about_welcomeTitle => '歡迎來到 FG 追蹤器';

  @override
  String get about_whyBuiltFor => '專為家人、朋友和小團隊打造。';

  @override
  String get about_whyChooseTitle => '🌟 為什麼要選擇FG追蹤器？';

  @override
  String get about_whyEasy => '易於使用且具有隱私控制的輕量級應用程式。';

  @override
  String get about_whyNoCalls => '無需打電話或發短信，即可在地圖上即時追蹤。';

  @override
  String get about_whyRealTime => '與所有群組成員即時共享位置。';

  @override
  String get account_deleteConfirm => '確定要永久刪除你的帳號嗎？';

  @override
  String get account_deleteDialogTitle => '刪除帳號？';

  @override
  String get account_deleteFailed => '無法刪除帳號，請重試。';

  @override
  String get account_deleteForever => '永久刪除';

  @override
  String get account_deleteSubtitle => '永久清除帳號和資料';

  @override
  String get account_deleteTitle => '刪除帳號';

  @override
  String get account_deleteWarning =>
      '此操作會立即生效且無法復原。你的所有個人資料、位置記錄、群組成員身分和使用中的工作階段都將被永久清除。';

  @override
  String get account_deletedToast => '帳號已成功刪除';

  @override
  String get account_reasonLabel => '離開原因：';

  @override
  String get account_reasonNoLongerNeed => '我不再需要這個帳號';

  @override
  String get account_reasonNotifications => '通知太多';

  @override
  String get account_reasonOther => '其他原因';

  @override
  String get account_reasonPrivacy => '隱私顧慮';

  @override
  String get account_reasonSwitching => '換用其他裝置';

  @override
  String appUpdate_checkError(String error) {
    return '檢查更新時發生錯誤：$error';
  }

  @override
  String get appUpdate_exitConfirmTitle => '您想退出嗎？';

  @override
  String get appUpdate_noUpdateAvailable => '無可用更新';

  @override
  String get appUpdate_restartApp => '重新啟動應用程式';

  @override
  String get appUpdate_updateApp => '更新應用程式';

  @override
  String get appUpdate_updateAvailable => '可用更新';

  @override
  String get appUpdate_updateAvailableMessage => '有新的更新可用。請更新應用程式';

  @override
  String get appUpdate_updateUnavailable => '無法更新';

  @override
  String appUpdate_updatingProgress(int progress) {
    return '正在更新...$progress%';
  }

  @override
  String get att_active => '生效中';

  @override
  String get att_activePlan => '目前方案';

  @override
  String get att_activeSchedules => '生效中的\n排程';

  @override
  String att_allSeatsUsedMessage(int count) {
    return '全部 $count 個席位已用完。請在下方購買額外席位，或取消勾選一位成員以進行替換。';
  }

  @override
  String get att_allowedRadius => '允許半徑';

  @override
  String get att_amount => '金額';

  @override
  String get att_amountPaid => '實付金額';

  @override
  String get att_apply => '套用';

  @override
  String get att_assignMembers => '指派成員';

  @override
  String get att_assignMembersNow => '立即指派成員';

  @override
  String get att_attendanceDays => '考勤\n天數';

  @override
  String get att_attendanceHistory => '考勤紀錄';

  @override
  String get att_attendancePlanExpired => '考勤方案已過期';

  @override
  String get att_attendanceSubscription => '考勤訂閱';

  @override
  String att_autoPostsMinEarly(int minutes) {
    return '提前 $minutes 分鐘自動發佈';
  }

  @override
  String get att_avgPresent => '平均\n出席';

  @override
  String att_billingIntervalDuration(String interval, int months) {
    return '$interval（$months 個月）';
  }

  @override
  String get att_cancelSchedule => '取消排程';

  @override
  String get att_cancelled => '已取消';

  @override
  String get att_clearSearch => '清除搜尋';

  @override
  String get att_confirmSafeZone => '確認安全區';

  @override
  String att_couldNotLoadMembers(String error) {
    return '無法載入成員：$error';
  }

  @override
  String get att_couldNotStartTrial => '無法開始試用';

  @override
  String get att_couponCodeHint => '優惠碼（選填）';

  @override
  String get att_couponDiscount => '優惠券折扣';

  @override
  String get att_dailyPolls => '每日考勤投票';

  @override
  String att_dayOfTotal(int current, int total) {
    return '第 $current 天，共 $total 天';
  }

  @override
  String att_daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天',
      one: '1 天',
    );
    return '$_temp0';
  }

  @override
  String att_distanceKm(int count) {
    return '$count 公里';
  }

  @override
  String att_distanceMeters(int count) {
    return '$count 公尺';
  }

  @override
  String get att_ended => '已結束';

  @override
  String get att_endedHeader => '已結束';

  @override
  String att_endedOn(String date) {
    return '結束於 $date';
  }

  @override
  String get att_endsOn => '結束日期';

  @override
  String get att_failed => '失敗';

  @override
  String get att_failedToLoadHistory => '載入紀錄失敗';

  @override
  String get att_failedToLoadMembers => '載入成員失敗';

  @override
  String get att_failedToLoadSchedules => '載入排程失敗';

  @override
  String get att_failedToLoadSummary => '載入摘要失敗';

  @override
  String att_fixedFieldCounts(String fixed, String field) {
    return '定點：$fixed · 外勤：$field';
  }

  @override
  String get att_freeTrialAvailable => '可享 7 天免費試用';

  @override
  String get att_go => '前往';

  @override
  String att_goToMonth(String month) {
    return '前往 $month';
  }

  @override
  String get att_groupGrownBuySeats => '群組人數增加了？購買額外席位';

  @override
  String get att_locationNotFound => '找不到位置';

  @override
  String get att_locationNotFoundMessage => '找不到位置。請嘗試輸入更完整的地址或在地圖上標記。';

  @override
  String get att_manageAttendanceSeats => '管理考勤席位';

  @override
  String att_markedCount(int count) {
    return '已標記 $count 人';
  }

  @override
  String get att_member => '成員';

  @override
  String get att_memberSeatsLabel => '成員席位：';

  @override
  String get att_memberSeatsUpdated => '成員席位已更新！';

  @override
  String get att_memberSeatsUpdatedSuccess => '成員席位更新成功！';

  @override
  String get att_monthly => '每月';

  @override
  String get att_monthlyReportEmptyHelper => '每月成員考勤統計將顯示於此。';

  @override
  String get att_nextMonth => '下個月';

  @override
  String att_noAttendanceInMonth(String month) {
    return '$month無考勤紀錄';
  }

  @override
  String get att_noGroupMembersPassed => '未傳入群組成員清單。';

  @override
  String get att_noPackagesConfigured => '尚未設定考勤方案。';

  @override
  String att_noReportInMonth(String month) {
    return '$month無報告';
  }

  @override
  String get att_noSchedulesYet => '尚無排程';

  @override
  String get att_oneMonth => '1 個月';

  @override
  String get att_orderId => '訂單編號';

  @override
  String get att_other => '其他';

  @override
  String get att_pause => '暫停';

  @override
  String get att_paused => '已暫停';

  @override
  String att_payAndActivate(String amount) {
    return '支付 $amount 並啟用';
  }

  @override
  String get att_paymentCancelledOrFailed => '付款已取消或失敗';

  @override
  String get att_paymentError => '付款錯誤';

  @override
  String get att_paymentFailed => '付款失敗';

  @override
  String get att_paymentSuccessful => '付款成功！';

  @override
  String get att_pickSafeZone => '選擇安全區';

  @override
  String get att_plan => '方案';

  @override
  String att_planExpiredMessage(String planName, int seats) {
    return '您的 $planName 方案（$seats 個席位）已過期。續訂即可恢復存取權限。';
  }

  @override
  String get att_planNoLongerAvailable => '此方案已不再提供，請選擇新方案。';

  @override
  String get att_planRequired => '需要方案';

  @override
  String get att_planUnavailable => '方案無法使用';

  @override
  String get att_pleasePurchasePlanFirst => '請先購買方案。';

  @override
  String get att_pollsGroupedByDayHelper => '此群組中發佈的投票將按日期分組顯示於此。';

  @override
  String att_pollsSummary(int count, int liveCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個投票',
      one: '1 個投票',
    );
    return '$_temp0 · $liveCount 個進行中';
  }

  @override
  String get att_presentDays => '出席天數';

  @override
  String get att_previousMonth => '上個月';

  @override
  String att_pricePerMember(String price) {
    return '$price / 成員';
  }

  @override
  String get att_processing => '處理中...';

  @override
  String get att_purchaseFailed => '購買失敗';

  @override
  String att_renewSamePlanSeats(int seats) {
    return '續訂相同方案（$seats 個席位）';
  }

  @override
  String get att_resolvingAddress => '正在解析地址...';

  @override
  String get att_resume => '恢復';

  @override
  String get att_retryPayment => '重試付款';

  @override
  String get att_runningHeader => '進行中';

  @override
  String get att_saveSeatAssignments => '儲存席位指派';

  @override
  String get att_saving => '正在儲存...';

  @override
  String att_scheduleMarkedStatus(String status) {
    return '排程已標記為$status。';
  }

  @override
  String get att_scheduleUpdated => '排程已更新';

  @override
  String get att_schedules => '排程';

  @override
  String get att_schedulesEmptyHelper => '多日及每月考勤排程將顯示於此。';

  @override
  String get att_searchAreaHint => '搜尋區域、辦公室地址、城市...';

  @override
  String get att_seatLimitReached => '已達席位上限';

  @override
  String att_seatLimitReachedTopup(int count) {
    return '已達席位上限（$count）。請在下方加購席位。';
  }

  @override
  String att_seatTopupDescription(int count) {
    return '考勤席位加購（$count 個席位）';
  }

  @override
  String att_seatsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個席位',
      one: '1 個席位',
    );
    return '$_temp0';
  }

  @override
  String get att_seatsPurchased => '席位已購買';

  @override
  String get att_seatsUpdated => '席位已更新';

  @override
  String att_seatsUsedOfMax(int used, int max) {
    return '已用 $used / $max 個席位';
  }

  @override
  String att_selectPackageCurrency(String currency) {
    return '選擇方案（$currency）';
  }

  @override
  String get att_selectedLocation => '已選位置';

  @override
  String get att_startTrial => '開始試用';

  @override
  String get att_startsOn => '開始日期';

  @override
  String get att_status => '狀態';

  @override
  String get att_subscriptionActivated => '訂閱已啟用';

  @override
  String get att_subscriptionActivatedMessage => '考勤訂閱已啟用！';

  @override
  String get att_subscriptionNowActive => '您的考勤訂閱現已生效。';

  @override
  String att_subtotalSeats(int seats, String price) {
    return '小計（$seats × $price）';
  }

  @override
  String get att_tapMapOrDragPin => '點擊地圖或拖動圖釘以調整位置';

  @override
  String get att_topUp => '加購';

  @override
  String get att_totalPayable => '應付總額';

  @override
  String get att_trialActivated => '試用已啟用';

  @override
  String get att_trialActivatedMessage => '7 天免費考勤試用已啟用！';

  @override
  String get att_trialStartedMessage => '7 天免費考勤試用已開始！';

  @override
  String get att_tryGroupAttendanceFree => '在此群組免費試用 7 天群組考勤功能。';

  @override
  String att_untilTime(String time) {
    return '截至 $time';
  }

  @override
  String get att_updateFailed => '更新失敗';

  @override
  String get att_useCurrentLocation => '使用目前位置';

  @override
  String get att_validTill => '有效期限至';

  @override
  String get att_verificationFailed => '驗證失敗';

  @override
  String att_verificationFailedMessage(String error) {
    return '驗證失敗：$error';
  }

  @override
  String get attendance_addOption => '新增另一個選項';

  @override
  String get attendance_admin => '行政';

  @override
  String get attendance_allowChange => '允許改變響應';

  @override
  String get attendance_allowChangeSubtitle => '會員可以更改或刪除他們的回复';

  @override
  String get attendance_askCommunity => '詢問您的社區';

  @override
  String get attendance_attention => '注意';

  @override
  String get attendance_cameraPermissionRequired => '需要相機許可才能標記出勤情況。';

  @override
  String get attendance_cameraStartFailed => '無法啟動相機。';

  @override
  String attendance_cameraStartFailedCode(String code) {
    return '無法啟動相機 ($code)。';
  }

  @override
  String get attendance_cameraStarting => '啟動相機...';

  @override
  String get attendance_captureFailedBlink => '無法捕捉。再次閃爍重試';

  @override
  String attendance_capturedAtVerified(String time) {
    return '攝於 $time • 已驗證';
  }

  @override
  String get attendance_capturedCheck => '捕獲 ✓';

  @override
  String get attendance_changeResponse => '變更回應';

  @override
  String get attendance_chooseFolder => '選擇一個資料夾，例如下載';

  @override
  String get attendance_closeAction => '出席人數密切';

  @override
  String get attendance_closeConfirmBody => '關閉後會員將無法回覆。';

  @override
  String get attendance_closeConfirmTitle => '密切出席？';

  @override
  String get attendance_closeEndOfDay => '當天結束時關閉';

  @override
  String attendance_closeEndOfDaySubtitle(String time) {
    return '今天 $time 自動關閉';
  }

  @override
  String get attendance_closeFailed => '無法關閉出席';

  @override
  String get attendance_closeFailedShort => '無法關閉';

  @override
  String attendance_closesAt(String dateTime) {
    return '關閉 $dateTime';
  }

  @override
  String get attendance_createFailed => '無法創建考勤';

  @override
  String get attendance_createSubtitle => '向該群組發送出席率調查';

  @override
  String get attendance_createTitle => '創建考勤';

  @override
  String get attendance_created => '考勤已創建';

  @override
  String get attendance_dateEnded => '所選日期已結束。選擇另一個日期或關閉自動關閉。';

  @override
  String get attendance_dateToday => '日期（今天）';

  @override
  String get attendance_dateTodaySemantics => '出席日期，今天';

  @override
  String get attendance_deleteFailed => '無法刪除考勤';

  @override
  String get attendance_deletedText => '此出席已被刪除';

  @override
  String get attendance_downloadReport => '下載報告';

  @override
  String get attendance_everyoneResponded => '大家都已經回覆了';

  @override
  String get attendance_faceDetectedBlink => '偵測到臉部 - 現在眨一下眼睛';

  @override
  String get attendance_failed => '考勤失敗';

  @override
  String attendance_filterNotRespondedCount(int count) {
    return '未回覆 ($count)';
  }

  @override
  String attendance_filterResponded(int count) {
    return '已回覆 ($count)';
  }

  @override
  String get attendance_fixErrors => '請在提交前修正突出顯示的錯誤';

  @override
  String get attendance_holdStill => '保持不動…';

  @override
  String get attendance_howToTakePhoto => '如何拍攝你的照片';

  @override
  String get attendance_invalidGroup => '無效組。請重新開始聊天。';

  @override
  String get attendance_keepFaceInCircle => '將臉保持在圓圈內';

  @override
  String get attendance_limitReached => '已達到限制';

  @override
  String get attendance_loadFailed => '無法加載考勤';

  @override
  String get attendance_loadMore => '加載更多';

  @override
  String get attendance_loadMoreFailed => '無法加載更多';

  @override
  String get attendance_loadVotersFailed => '無法加載選民';

  @override
  String get attendance_lookAtCamera => '看相機';

  @override
  String get attendance_lookStraight => '直視相機';

  @override
  String get attendance_markYourAttendance => '標記您的出席情況';

  @override
  String attendance_markedAs(String option) {
    return '標記為 $option';
  }

  @override
  String get attendance_markedSuccess => '考勤標記成功';

  @override
  String attendance_maxOptions(int count) {
    return '您最多只能新增 $count 選項';
  }

  @override
  String get attendance_members => '會員';

  @override
  String attendance_membersWithCount(int count) {
    return '成員 ($count)';
  }

  @override
  String attendance_minOptions(int count) {
    return '至少需要 $count 選項';
  }

  @override
  String get attendance_moveCloser => '再靠近一點';

  @override
  String get attendance_multipleFaces => '偵測到多張臉孔 — 只有您應該出現在畫面中';

  @override
  String get attendance_noCsvApp => '找不到可開啟 CSV 檔案的應用程式。請改用「儲存」或「共享」。';

  @override
  String get attendance_noFace => '未偵測到人臉';

  @override
  String get attendance_noFrontCamera => '該裝置上未找到前置鏡頭。';

  @override
  String get attendance_noLocation => '沒有可用的位置';

  @override
  String get attendance_noMembersMatch => '沒有符合您搜尋條件的成員';

  @override
  String get attendance_noResponses => '尚未回覆';

  @override
  String get attendance_notResponded => '未回覆';

  @override
  String get attendance_openEyes => '睜開眼睛看著相機';

  @override
  String get attendance_openMapFailed => '無法打開地圖';

  @override
  String get attendance_openSubtitle => '在 Excel、表格或其他應用程式中查看';

  @override
  String get attendance_optionHint => '輸入選項標籤';

  @override
  String get attendance_optionLabelRequired => '所有選項都必須有標籤';

  @override
  String attendance_optionNumber(int number) {
    return '選項 $number';
  }

  @override
  String attendance_optionPhotoRequired(int number) {
    return '選項 $number • 📷 需要照片';
  }

  @override
  String get attendance_optionsUnique => '選項必須是唯一的';

  @override
  String get attendance_photoCaptured => '拍攝的照片';

  @override
  String get attendance_photoCapturedTapRetake => '拍攝的照片 ✓（點擊即可重拍）';

  @override
  String get attendance_photoProof => '照片證明';

  @override
  String attendance_photoProofOf(String name) {
    return '$name 的照片證明';
  }

  @override
  String attendance_photoRequiredFor(String option) {
    return '⚠ $option 需要照片';
  }

  @override
  String get attendance_photoRules => '僅使用前置鏡頭。當您眨眼時，照片會自動拍攝，並且不允許從圖庫上傳。';

  @override
  String get attendance_photoSubtitle => '拍攝即時照片以驗證您的出席情況';

  @override
  String get attendance_photoTitle => '出席照片';

  @override
  String get attendance_photoVerified => '照片已驗證';

  @override
  String get attendance_questionHint => '您今天有空嗎？';

  @override
  String get attendance_questionLabel => '考勤問題';

  @override
  String get attendance_questionRequired => '需詢問出席狀況';

  @override
  String attendance_questionTooShort(int count) {
    return '問題的長度必須至少為 $count 個字符';
  }

  @override
  String get attendance_removeFailedShort => '無法刪除';

  @override
  String get attendance_removeResponseBody => '您參加本次投票的情況將被清除。';

  @override
  String get attendance_removeResponseTitle => '刪除您的回覆？';

  @override
  String get attendance_removeVoteFailed => '無法刪除投票';

  @override
  String get attendance_reportEmpty => '報告為空';

  @override
  String get attendance_reportFailed => '報告失敗';

  @override
  String get attendance_reportInvalid => '伺服器傳回無效報告。請再試一次。';

  @override
  String attendance_reportReady(String fileName) {
    return '報告準備就緒 • $fileName';
  }

  @override
  String get attendance_reportSaved => '報告已儲存';

  @override
  String get attendance_reportSubject => '考勤報告';

  @override
  String attendance_reportSubjectWithTitle(String title) {
    return '出席報告 • $title';
  }

  @override
  String attendance_respondedCount(int count) {
    return '$count 已回复';
  }

  @override
  String get attendance_retakePhoto => '重拍照片';

  @override
  String get attendance_saveInFiles => '儲存在「檔案」應用程式中';

  @override
  String get attendance_saveReportDialog => '保存考勤報告';

  @override
  String get attendance_saveToDevice => '儲存到設備';

  @override
  String get attendance_searchMember => '搜尋會員';

  @override
  String get attendance_selectPhotoOption => '選擇一個需要即時照片的選項';

  @override
  String get attendance_selectStatus => '請選擇您的狀態';

  @override
  String get attendance_sentToAllMembers => '發送給該群組的所有成員';

  @override
  String get attendance_sentToGroup => '出席率已寄至群組';

  @override
  String get attendance_shareSubtitle => '透過 WhatsApp、電子郵件發送...';

  @override
  String get attendance_statusCompleted => '完全的';

  @override
  String get attendance_statusOpen => '打開';

  @override
  String get attendance_stepBlink => '眨眼捕捉你的照片';

  @override
  String get attendance_stepEyeLevel => '將手機放在與視線齊平的位置';

  @override
  String get attendance_submit => '提交考勤';

  @override
  String get attendance_submitted => '已提交出席情況';

  @override
  String get attendance_title => '出席率';

  @override
  String get attendance_update => '更新考勤';

  @override
  String get attendance_validationError => '驗證錯誤';

  @override
  String get attendance_view => '看法';

  @override
  String get attendance_viewMap => '查看地圖';

  @override
  String get attendance_viewPhoto => '查看照片';

  @override
  String get attendance_viewTitle => '查看出席狀況';

  @override
  String get attendance_voteFailed => '無法記錄投票';

  @override
  String attendance_withinKm(String km) {
    return '$km 公里內';
  }

  @override
  String attendance_withinMeters(int count) {
    return '$count 公尺以內';
  }

  @override
  String banner_aadhaarAlreadyVerified(String masked) {
    return '✓ Aadhaar 已驗證（$masked）';
  }

  @override
  String get banner_aadhaarOtpMcmc => 'Aadhaar 驗證碼 + MCMC 證書';

  @override
  String get banner_aadhaarVerifiedChip => '✓ Aadhaar 已驗證';

  @override
  String get banner_aadhaarVerifiedDigilocker => '✓ 已透過 DigiLocker 驗證 Aadhaar';

  @override
  String banner_aadhaarVerifiedDigilockerMasked(String masked) {
    return '✓ 已透過 DigiLocker 驗證 Aadhaar（$masked）';
  }

  @override
  String banner_aadhaarVerifiedMcmcPending(String masked) {
    return 'Aadhaar 已驗證（$masked）。MCMC 證書正等待管理員核准。';
  }

  @override
  String get banner_actionDisplayOnlySubtitle => '無按鈕';

  @override
  String get banner_actionDisplayOnlyTitle => '僅展示';

  @override
  String get banner_actionPhoneSubtitle => '撥打您的號碼';

  @override
  String get banner_actionPhoneTitle => '電話撥號';

  @override
  String get banner_actionWebsiteSubtitle => '開啟連結';

  @override
  String get banner_actionWebsiteTitle => '網站';

  @override
  String get banner_actionWhatsappSubtitle => '發起聊天';

  @override
  String get banner_actionWhatsappTitle => 'WhatsApp';

  @override
  String get banner_addBannerImage => '新增橫幅圖片';

  @override
  String banner_addEditLocationsOnMap(int count) {
    return '在 Google 地圖上新增/編輯位置 ($count)';
  }

  @override
  String get banner_addImageAndTitleToContinue => '請新增橫幅圖片和標題以繼續';

  @override
  String get banner_addImageToContinue => '請新增橫幅圖片以繼續';

  @override
  String get banner_allDoneStatus => '全部完成！以下是您的狀態：';

  @override
  String get banner_allDoneVerified => '全部完成！您已通過驗證。';

  @override
  String get banner_allGroups => '所有群組';

  @override
  String get banner_allowedFileTypes => 'PDF、JPG、JPEG、PNG 或 WEBP';

  @override
  String banner_alreadySelectedMessage(String label) {
    return '$label 已在您的清單中。';
  }

  @override
  String get banner_alreadySelectedTitle => '已選擇';

  @override
  String get banner_anySlide1To7 => '第 1–7 頁任意輪播位';

  @override
  String get banner_appliedCheck => '已套用 ✓';

  @override
  String get banner_applyCoupon => '使用優惠券';

  @override
  String get banner_approx5Sec => '約 5 秒';

  @override
  String get banner_attachBusinessDocPrompt => '最後一步：請附上您的企業登記文件。';

  @override
  String get banner_attachIdDocPrompt => '最後一步：請附上您的身分證件。';

  @override
  String get banner_attachIdOrBusinessDocPrompt => '最後一步：請附上您的身分證件或企業文件。';

  @override
  String get banner_attachMcmcPrompt => '最後一步：請附上您的 MCMC 預認證證書。';

  @override
  String get banner_available => '可用';

  @override
  String get banner_backToHome => '返回首頁';

  @override
  String get banner_bannerAdPlans => '橫幅廣告方案';

  @override
  String get banner_bannerImageRequiredMessage => '繼續前請上傳橫幅圖片。';

  @override
  String get banner_bannerImageRequiredTitle => '需要橫幅圖片';

  @override
  String get banner_bannerTextHeading => '橫幅文字';

  @override
  String get banner_bannerTitleHint => '例如：書包冬季特賣';

  @override
  String get banner_bannerTitleLabel => '橫幅標題';

  @override
  String get banner_bestValue => '超值推薦';

  @override
  String get banner_bookBannerSlot => '預訂橫幅位置';

  @override
  String banner_bookPlanWithPrice(String planName, String price) {
    return '預訂 $planName · $price';
  }

  @override
  String get banner_businessCompany => '企業 / 公司';

  @override
  String get banner_businessGstin => '企業（GSTIN）';

  @override
  String banner_businessGstinWithName(String name) {
    return '企業（GSTIN）· $name';
  }

  @override
  String get banner_businessOrBrand => '企業或品牌';

  @override
  String get banner_buttonTextLabel => '按鈕文字';

  @override
  String get banner_cancelDraft => '取消草稿';

  @override
  String get banner_cancelDraftFailedTitle => '取消草稿失敗';

  @override
  String banner_cancelDraftMessage(String title, int slot) {
    return '要取消第 $slot 輪播位上的「$title」嗎？這將釋放未付款的草稿廣告位。';
  }

  @override
  String get banner_cancelDraftTitle => '取消未付款草稿？';

  @override
  String get banner_cancelOldDraftsRetry => '取消舊草稿並重試';

  @override
  String get banner_cancelUnpaidDraft => '取消未付款草稿';

  @override
  String get banner_changeButton => '更換';

  @override
  String get banner_changeType => '變更類型';

  @override
  String get banner_checkAreaSlotAvailability => '檢查區域廣告位可用性';

  @override
  String get banner_checkStatus => '檢查狀態';

  @override
  String get banner_checkYourDetailsTitle => '請檢查您的資訊';

  @override
  String get banner_checkoutFailedTitle => '結帳失敗';

  @override
  String get banner_chooseASlide => '選擇輪播位';

  @override
  String get banner_chooseAgainWhoRunning => '好的，請重新選擇：誰在投放此廣告？';

  @override
  String get banner_chooseDurationSlide => '選擇投放時長與首頁輪播位';

  @override
  String get banner_chooseNewImageOptional => '選擇新圖片（選填）';

  @override
  String get banner_choosePhoto => '選擇照片';

  @override
  String get banner_cityWiseSlides => '按城市 · 輪播位 9–11';

  @override
  String get banner_claimRefund => '申請退款';

  @override
  String get banner_claimRefundMessage =>
      '這將為您被拒絕的橫幅廣告發起 Razorpay 退款並釋放已預訂的廣告位。';

  @override
  String get banner_claimRefundTitle => '申請退款？';

  @override
  String get banner_confirmAndPayArrow => '確認並支付 →';

  @override
  String get banner_confirmAndPayTitle => '確認並支付';

  @override
  String banner_confirmLocationsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '確認 $count 個位置',
      one: '確認 1 個位置',
    );
    return '$_temp0';
  }

  @override
  String get banner_confirmRefund => '確認退款';

  @override
  String get banner_constituencyRequiredMessage => '必須填寫選舉 / 選區名稱';

  @override
  String get banner_constituencyRequiredTitle => '需要填寫選區';

  @override
  String get banner_continueToBannerArrow => '繼續設定橫幅 →';

  @override
  String get banner_continueToPay => '繼續支付';

  @override
  String get banner_couldNotClearDraftsTitle => '無法清除草稿';

  @override
  String banner_couponAppliedMessage(String code, String amount) {
    return '已套用優惠券 $code！您節省了 $amount。';
  }

  @override
  String banner_couponAppliedSaved(String code, String amount) {
    return '已套用 $code • 節省 $amount';
  }

  @override
  String get banner_couponAppliedTitle => '優惠券已套用';

  @override
  String get banner_couponNotApplicableTitle => '優惠券不適用';

  @override
  String get banner_couponRequiredMessage => '請輸入要使用的優惠券代碼。';

  @override
  String get banner_couponRequiredTitle => '需要優惠券';

  @override
  String get banner_cropBannerTitle => '裁剪橫幅 (2:1)';

  @override
  String get banner_customSubtitle => '上傳你自己的照片或公司橫幅，僅在你的手機上顯示！';

  @override
  String get banner_customTitle => '自訂橫幅';

  @override
  String banner_dateRange(String start, String end) {
    return '$start 至 $end';
  }

  @override
  String banner_daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天',
      one: '1 天',
    );
    return '$_temp0';
  }

  @override
  String get banner_daysUpper => '天';

  @override
  String banner_designBannerForPlan(int days) {
    return '為您的 $days 天方案設計橫幅';
  }

  @override
  String get banner_digilockerAadhaarTitle => 'DigiLocker Aadhaar 驗證';

  @override
  String get banner_digilockerKycTitle => 'DigiLocker KYC (PAN / Aadhaar)';

  @override
  String get banner_digilockerLaunchFailed => 'DigiLocker 啟動失敗';

  @override
  String get banner_digilockerNotCompleted => 'DigiLocker 驗證尚未完成';

  @override
  String get banner_digilockerRequiredMessage => '請先透過 DigiLocker 驗證您的 Aadhaar';

  @override
  String get banner_digilockerRequiredTitle => '需要 DigiLocker 驗證';

  @override
  String get banner_digilockerUrlFailed => '取得 DigiLocker 連結失敗';

  @override
  String get banner_displayOnlyInfo => '您的橫幅將不帶按鈕顯示，適合公告和品牌推廣。';

  @override
  String banner_docVerifiedDigilocker(String docType) {
    return '✓ 已透過 DigiLocker 驗證 $docType';
  }

  @override
  String banner_docVerifiedDigilockerMasked(String docType, String masked) {
    return '✓ 已透過 DigiLocker 驗證 $docType（$masked）';
  }

  @override
  String get banner_documentRequiredMessage => '請上傳您的身分證件或企業文件';

  @override
  String get banner_documentRequiredTitle => '需要上傳文件';

  @override
  String banner_doneCount(int count) {
    return '完成 ($count)';
  }

  @override
  String get banner_draftCancelledMessage => '未付款的橫幅廣告草稿已取消，廣告位已釋放。';

  @override
  String get banner_draftCancelledTitle => '草稿已取消';

  @override
  String get banner_editAndResubmit => '編輯並重新提交';

  @override
  String get banner_editResubmitFree => '編輯並重新提交（免費）';

  @override
  String get banner_enter15DigitGstin => '太好了！請輸入您的 15 位 GSTIN。';

  @override
  String get banner_enterBannerTitleError => '請輸入橫幅標題';

  @override
  String get banner_enterBusinessNameOptional => '請輸入您的企業名稱（選填）。';

  @override
  String get banner_enterConstituencyPrompt => '請輸入選舉 / 選區名稱。';

  @override
  String get banner_enterConstituencyResubmit => '請輸入選舉 / 選區名稱以重新提交 MCMC。';

  @override
  String get banner_enterCouponCode => '輸入優惠券代碼';

  @override
  String get banner_enterFullNamePrompt => '請輸入您的全名。';

  @override
  String get banner_enterPartyPrompt => '請輸入政黨名稱（或點擊「無黨籍」）。';

  @override
  String get banner_enterPhoneNumber => '輸入電話號碼';

  @override
  String get banner_enterTitleToContinue => '請輸入橫幅標題以繼續';

  @override
  String get banner_enterValid10DigitNumber => '請輸入有效的 10 位號碼';

  @override
  String get banner_enterValid15Gstin => '請輸入有效的 15 位 GSTIN';

  @override
  String get banner_enterValidPhoneNumber => '請輸入有效的電話號碼';

  @override
  String get banner_enterWebsiteLink => '請輸入您的網站連結';

  @override
  String get banner_enterWhatsappNumber => '請輸入您的 WhatsApp 號碼';

  @override
  String get banner_filterAll => '全部';

  @override
  String banner_foundWithName(String name) {
    return '✓ 已找到\n$name';
  }

  @override
  String banner_freeOnDate(String date) {
    return '$date 空閒';
  }

  @override
  String get banner_fullNameRequiredMessage => '必須填寫全名';

  @override
  String get banner_fullNameRequiredTitle => '需要填寫全名';

  @override
  String get banner_globalAllUsers => '全球（所有用戶）';

  @override
  String get banner_globalSlides => '全球 · 輪播位 1–5';

  @override
  String banner_gstPercentLabel(String percent) {
    return 'GST ($percent%)';
  }

  @override
  String get banner_gstinVerificationFailed => 'GSTIN 驗證失敗';

  @override
  String get banner_gstinVerified => '✓ GSTIN 已驗證';

  @override
  String get banner_hintAttachFile => '附加檔案…';

  @override
  String get banner_hintChooseOption => '請在上方選擇一個選項…';

  @override
  String get banner_hintEnterBusinessName => '輸入企業名稱…';

  @override
  String get banner_hintEnterConstituency => '輸入選區…';

  @override
  String get banner_hintEnterFullName => '輸入全名…';

  @override
  String get banner_hintEnterGstin => '輸入 15 位 GSTIN…';

  @override
  String get banner_hintEnterPan => '輸入 10 位 PAN…';

  @override
  String get banner_hintEnterParty => '輸入政黨名稱…';

  @override
  String get banner_hintUseDigilocker => '請使用上方的 DigiLocker 按鈕…';

  @override
  String get banner_hintVerificationComplete => '驗證完成';

  @override
  String get banner_homeScreenPreview => '主畫面預覽';

  @override
  String get banner_homeSlideLabel => '首頁輪播位';

  @override
  String get banner_howBannerLooks => '這是您的橫幅在主畫面上的顯示效果。';

  @override
  String banner_inclGst(String amount) {
    return '含 $amount GST';
  }

  @override
  String banner_incompleteAddressMessage(String scope) {
    return '此圖釘位置未偵測到$scope。請稍微移動地圖圖釘。';
  }

  @override
  String get banner_incompleteAddressTitle => '地址不完整';

  @override
  String get banner_independent => '無黨籍';

  @override
  String get banner_instantCheckGstin => '使用 GSTIN 即時驗證';

  @override
  String get banner_internationalBusiness => '國際企業';

  @override
  String get banner_invalidGstinMessage => '它以 2 位數的邦代碼開頭，例如 27。';

  @override
  String get banner_invalidGstinTitle => '此 GSTIN 格式似乎不正確';

  @override
  String get banner_invalidPanMessage => '請輸入有效的 10 位 PAN（例如 ABCDE1234F）';

  @override
  String get banner_invalidPanTitle => '此 PAN 格式似乎不正確';

  @override
  String get banner_keep => '保留';

  @override
  String get banner_kycHeaderSubtitle => '由 Cashfree 提供安全保障';

  @override
  String get banner_kycHeaderTitle => 'FG Verify';

  @override
  String get banner_kycSubmittedAdminPending => '您的 KYC 資訊已提交，正在等待管理員核准。';

  @override
  String get banner_kycSubmittedPending => 'KYC 已提交 · 等待審核';

  @override
  String get banner_livePreviewTapToChange => '即時預覽。點擊橫幅可更換圖片。';

  @override
  String get banner_locationDisabledMessage => '請開啟 GPS / 定位服務以跳轉至目前位置。';

  @override
  String get banner_locationDisabledTitle => '定位未開啟';

  @override
  String banner_locationLimitMessage(int count, String scope) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此方案最多允許選擇 $count 個$scope位置。',
      one: '此方案最多允許選擇 1 個$scope位置。',
    );
    return '$_temp0';
  }

  @override
  String get banner_locationLimitTitle => '已達位置數量上限';

  @override
  String get banner_locationNotFoundMessage => '無法解析該地點的座標。';

  @override
  String get banner_locationNotFoundTitle => '找不到位置';

  @override
  String get banner_locationPermissionDeniedMessage =>
      '定位權限已被拒絕。請在應用程式設定中開啟以使用 GPS。';

  @override
  String get banner_locationRequiredMessage => '請從 Google 即時地圖中至少選擇 1 個位置。';

  @override
  String get banner_locationRequiredTitle => '需要位置';

  @override
  String get banner_locationWise => '按區域';

  @override
  String get banner_locked => '已鎖定';

  @override
  String get banner_longerPlansCostLess => '時長越長的方案，日均費用越低。';

  @override
  String get banner_longerPlansSaveMore => '時長越長的方案每日更省錢，且能提升曝光度。';

  @override
  String get banner_manageTitle => '管理自訂橫幅';

  @override
  String get banner_mcmcRequiredMessage => '請上傳 MCMC 預認證文件';

  @override
  String get banner_mcmcRequiredTitle => '需要 MCMC 證書';

  @override
  String banner_metaPaidInReview(String details) {
    return '$details。已付款。我們會在橫幅上線前進行審核。';
  }

  @override
  String get banner_moveMapToSelect => '移動地圖以選擇位置';

  @override
  String get banner_myAds => '我的廣告';

  @override
  String get banner_myBanner => '我的橫幅';

  @override
  String get banner_myBannerAds => '我的橫幅廣告';

  @override
  String get banner_myBusinessGstin => '我的企業（GSTIN）';

  @override
  String get banner_myShort => '我的';

  @override
  String get banner_myselfPanAadhaar => '本人（PAN / Aadhaar）';

  @override
  String get banner_newBadge => '新';

  @override
  String get banner_newImageSelected => '已選擇新圖片';

  @override
  String get banner_noAdsYet => '這裡還沒有廣告';

  @override
  String get banner_noPlansAvailable => '目前沒有可用的橫幅廣告方案。';

  @override
  String banner_noResultsForQuery(String query) {
    return '找不到與「$query」相符的位置。請嘗試附近的城市或郵遞區號。';
  }

  @override
  String get banner_noResultsTitle => '無結果';

  @override
  String get banner_noSlide => '未選擇';

  @override
  String get banner_notEligibleForPlan => '不適用於此方案';

  @override
  String get banner_notInPlan => '不在方案內';

  @override
  String get banner_noticeTitle => '提示';

  @override
  String get banner_openDigilocker => '開啟 DigiLocker';

  @override
  String get banner_panVerificationFailed => 'PAN 驗證失敗';

  @override
  String get banner_panVerified => '✓ PAN 已驗證';

  @override
  String banner_payAndSubmit(String amount) {
    return '支付 $amount 並提交';
  }

  @override
  String get banner_paymentCancelledOrFailed => '支付已取消或失敗';

  @override
  String get banner_paymentSuccessSubtitle => '您的橫幅廣告已提交\n管理員核准。上線後我們\n會立即通知您。';

  @override
  String get banner_paymentSuccessTitle => '付款成功！';

  @override
  String get banner_pendingAdminApprovalTitle => '等待管理員核准';

  @override
  String banner_perDayPrice(String price) {
    return '$price/天';
  }

  @override
  String get banner_permissionRequiredTitle => '需要權限';

  @override
  String banner_personalDocType(String docType) {
    return '個人（$docType）';
  }

  @override
  String get banner_personalIndividual => '個人';

  @override
  String get banner_personalLabel => '個人';

  @override
  String get banner_personalPan => '個人（PAN）';

  @override
  String banner_personalPanWithName(String name) {
    return '個人（PAN）· $name';
  }

  @override
  String get banner_phoneNumberLabel => '電話號碼';

  @override
  String get banner_pickLocationsOnMap => '在 Google 即時地圖上選擇位置';

  @override
  String banner_pickScopeOnMap(String scope) {
    return '在 Google 地圖上選擇$scope';
  }

  @override
  String get banner_pincodeWiseSlides => '按郵遞區號 · 輪播位 12–14';

  @override
  String banner_planNameAndDays(String name, int days) {
    return '$name · $days 天';
  }

  @override
  String get banner_planSubtotal => '方案小計';

  @override
  String get banner_politicalAdsClosedMessage => '政治 / 選舉類廣告目前已關閉，僅在有效選舉期間開放。';

  @override
  String get banner_politicalAdsClosedTitle => '政治廣告已關閉';

  @override
  String get banner_politicianOrParty => '政治人物或政黨';

  @override
  String get banner_politicianPartyLabel => '政治人物 / 政黨';

  @override
  String get banner_previousKycRejected => '先前的 KYC 已被拒絕';

  @override
  String banner_pricesExcludeGst(String percent) {
    return '價格不含 $percent% GST。';
  }

  @override
  String get banner_readyMessageHint => '您好，我想了解您的優惠活動';

  @override
  String get banner_readyMessageLabel => '預設訊息';

  @override
  String get banner_refreshStatus => '重新整理狀態';

  @override
  String get banner_refundFailedTitle => '退款失敗';

  @override
  String get banner_refundInitiatedMessage => '您的退款已發起，該廣告位現已釋放。';

  @override
  String get banner_refundInitiatedTitle => '退款已發起';

  @override
  String get banner_removeSubtitle => '恢復為預設上傳卡片';

  @override
  String get banner_removeTitle => '移除橫幅';

  @override
  String get banner_renewAd => '續期廣告';

  @override
  String get banner_renewAndSelectSlot => '續費並選擇位置';

  @override
  String get banner_renewBannerAd => '續期橫幅廣告';

  @override
  String get banner_replaceSubtitle => '從相簿或相機選擇新照片';

  @override
  String get banner_replaceTitle => '更換橫幅';

  @override
  String get banner_resolvingAddress => '正在解析 Google 地圖地址...';

  @override
  String get banner_resubmitFailedTitle => '重新提交失敗';

  @override
  String get banner_resubmitValidDetails => '請重新提交有效資訊';

  @override
  String get banner_resubmittedMessage => '您更新後的橫幅廣告已提交管理員核准。';

  @override
  String get banner_resubmittedTitle => '已重新提交';

  @override
  String get banner_reviewPending => '等待審核';

  @override
  String get banner_reviewStillPending => '仍在審核中';

  @override
  String get banner_reviewTag => '審核';

  @override
  String get banner_runsLabel => '投放時間';

  @override
  String banner_saveOnPlan(String amount) {
    return '此方案現省 $amount';
  }

  @override
  String get banner_scopeCityWise => '按城市';

  @override
  String get banner_scopeGlobal => '全球';

  @override
  String get banner_scopePincodeWise => '按郵遞區號';

  @override
  String get banner_scopeStateWise => '按省份/邦';

  @override
  String banner_scopeWise(String scope) {
    return '按$scope';
  }

  @override
  String get banner_searchCountryOrCode => '搜尋國家或區號';

  @override
  String get banner_searchErrorMessage => '無法定位所選地點，請嘗試其他搜尋詞。';

  @override
  String get banner_searchErrorTitle => '搜尋錯誤';

  @override
  String get banner_searchLocationHint => '搜尋郵遞區號、城市或省份/邦...';

  @override
  String get banner_securePaymentTrackMyAds => '安全支付 · 在我的廣告中追蹤';

  @override
  String banner_selectAtLeastOneScope(String scope) {
    return '請從地圖上至少選擇 1 個$scope以繼續。';
  }

  @override
  String get banner_selectPhotoSubtitle => '僅在你的手機上顯示';

  @override
  String get banner_selectPhotoTitle => '選擇橫幅照片';

  @override
  String get banner_selectPlanToRenew => '選擇要續期的方案';

  @override
  String get banner_selectSlot => '選擇廣告位';

  @override
  String banner_selectedLocationsCount(int count, int max) {
    return '已選位置 ($count / 最多 $max)';
  }

  @override
  String get banner_shortDescriptionHint => '用一句話介紹您的優惠';

  @override
  String get banner_shortDescriptionLabel => '簡短描述';

  @override
  String get banner_skip => '略過';

  @override
  String banner_slideEnds(int slot, String date) {
    return '輪播位 $slot，$date 結束';
  }

  @override
  String banner_slideOnly(int slot) {
    return '輪播位 $slot';
  }

  @override
  String banner_slideOnlyLabel(int slot) {
    return '僅輪播位 $slot';
  }

  @override
  String get banner_slideRequiredMessage => '請選擇一個可用的輪播位。';

  @override
  String get banner_slideRequiredTitle => '需要選擇輪播位';

  @override
  String banner_slideWithTier(int slot, String tier) {
    return '輪播位 $slot · $tier';
  }

  @override
  String get banner_slotAvailabilityErrorTitle => '廣告位可用性錯誤';

  @override
  String banner_slotsAvailableCount(int available, int total) {
    return '可用 $available / $total';
  }

  @override
  String get banner_somethingWentWrongTitle => '出錯了';

  @override
  String get banner_sponsoredBadge => '贊助';

  @override
  String get banner_startDateLabel => '開始日期';

  @override
  String banner_startsOn(String date) {
    return '$date 開始';
  }

  @override
  String get banner_statClicks => '點擊數';

  @override
  String get banner_statTaps => '輕觸次數';

  @override
  String get banner_statViews => '瀏覽次數';

  @override
  String get banner_stateWiseSlides => '按省份/邦 · 輪播位 6–8';

  @override
  String get banner_statusCheckFailed => '狀態檢查失敗';

  @override
  String get banner_statusExpired => '已過期';

  @override
  String get banner_statusInReview => '審核中';

  @override
  String get banner_statusLive => '已上線';

  @override
  String get banner_statusPaymentDue => '待付款';

  @override
  String get banner_statusPendingReview => '狀態：待審核';

  @override
  String get banner_statusRefunded => '已退款';

  @override
  String get banner_statusRejected => '已拒絕';

  @override
  String get banner_statusViewsClicks => '狀態、瀏覽次數和點擊數';

  @override
  String get banner_stepBanner => '橫幅';

  @override
  String get banner_stepPlan => '方案';

  @override
  String get banner_stepSlot => '位置';

  @override
  String get banner_submissionFailed => '提交失敗';

  @override
  String get banner_submitForApproval => '提交核准';

  @override
  String get banner_submittedForReview => '已提交審核';

  @override
  String get banner_takePhoto => '拍照';

  @override
  String get banner_takesAboutOneMin => '在聊天中大約需要 1 分鐘';

  @override
  String banner_tapAboveSelectLocations(String scope) {
    return '點擊上方從 Google 即時地圖中選擇一個或多個 $scope 位置。';
  }

  @override
  String get banner_tapAddToSelect => '點擊「新增」以選擇 1 個或多個位置';

  @override
  String get banner_tapAvailableSlideBelow => '點擊下方可用的輪播位';

  @override
  String get banner_targetUrlOptional => '目標網址（選填）';

  @override
  String get banner_titleLabel => '標題';

  @override
  String get banner_totalPayable => '應付總額';

  @override
  String get banner_unableToLoadBanners => '無法載入橫幅廣告';

  @override
  String get banner_unpaidDraftsLimitMessage =>
      '您有 2 個未支付的舊橫幅草稿佔用了廣告位。是否取消這些草稿並繼續目前橫幅？';

  @override
  String get banner_unpaidDraftsLimitTitle => '未支付草稿已達上限';

  @override
  String get banner_uploadCertificate => '上傳證書';

  @override
  String get banner_usePersonalDigilocker => '改用個人 DigiLocker';

  @override
  String get banner_verifiedAdvertiser => '已驗證廣告主';

  @override
  String get banner_verifiedAdvertiserTitle => '已驗證廣告主';

  @override
  String get banner_verifiedViaChat => '✓ 已透過聊天驗證';

  @override
  String get banner_verifyAadhaarDigilocker =>
      '透過 DigiLocker 驗證您的 Aadhaar。點擊下方的「Verify with DigiLocker」——完成後我們將自動繼續。';

  @override
  String get banner_verifyFirst => '先進行驗證';

  @override
  String get banner_verifyInChat => '在聊天中驗證';

  @override
  String get banner_verifyPanAadhaarDigilocker =>
      '透過 DigiLocker 驗證您的 PAN 或 Aadhaar。點擊下方的「Verify with DigiLocker」——完成後我們將自動驗證您的帳號。';

  @override
  String get banner_verifyPromptIntro => '您好！在預訂橫幅廣告之前，我將先問您 2–3 個簡單問題。';

  @override
  String get banner_verifyWithDigilocker => '使用 DigiLocker 驗證';

  @override
  String get banner_viewInMyAds => '在「我的廣告」中查看';

  @override
  String get banner_viewPlans => '查看方案';

  @override
  String get banner_weAddHttps => '我們會自動為您加上 https://。';

  @override
  String get banner_websiteLinkLabel => '網站連結';

  @override
  String get banner_whatsappNumberLabel => 'WhatsApp 號碼';

  @override
  String get banner_whenSomeoneTaps => '當有人點擊橫幅時';

  @override
  String get banner_whoIsRunningAd => '您好！誰在投放此廣告？';

  @override
  String banner_yourBannerHomeSlide(int slot) {
    return '您的橫幅 · 首頁第 $slot 位';
  }

  @override
  String get call_accept => '接受';

  @override
  String get call_addParticipantSubtitle => '選擇聯絡人以切換為群組通話';

  @override
  String get call_addParticipantTitle => '新增至通話';

  @override
  String get call_addPerson => '新增成員';

  @override
  String get call_allContacts => '所有聯絡人';

  @override
  String get call_allowAccess => '允許訪問';

  @override
  String get call_alreadyInCall => '您已在通話中';

  @override
  String get call_answer => '回答';

  @override
  String get call_audioCallBrand => 'FG TRACKER 語音通話';

  @override
  String get call_audioOutput => '音訊輸出';

  @override
  String get call_callAgain => '重新撥打';

  @override
  String get call_callBack => '回撥';

  @override
  String get call_callFrom => '呼叫來源';

  @override
  String get call_callIdNotFound => '未找到呼叫 ID';

  @override
  String get call_callInformation => '通話訊息';

  @override
  String get call_callLinkReady => '您的通話連結已就緒';

  @override
  String get call_callSummary => '通話摘要';

  @override
  String get call_caller => '呼叫者';

  @override
  String call_callerAndOthers(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name 和 $count 其他',
      one: '$name 和另外 1 名',
      zero: '$name',
    );
    return '$_temp0';
  }

  @override
  String call_callsDeleteFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '無法刪除 $count 通話。再試一次。',
      one: '無法刪除 1 通通話。再試一次。',
    );
    return '$_temp0';
  }

  @override
  String call_callsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 通話已刪除',
      one: '1 通通話已刪除',
    );
    return '$_temp0';
  }

  @override
  String get call_camera => '相機';

  @override
  String get call_cameraMicRequired => '需要相機或麥克風權限';

  @override
  String get call_cameraOff => '相機關閉';

  @override
  String get call_cameraOn => '相機開啟';

  @override
  String get call_cameraUnavailable => '抱歉，目前無法存取相機。請稍後重試。';

  @override
  String get call_cannotReachCallServer => '無法連線到呼叫伺服器。請檢查您的網路。';

  @override
  String get call_chatFallback => '聊天';

  @override
  String get call_closeFullScreen => '關閉全螢幕';

  @override
  String get call_communicationUnavailable => '無法與該用戶通信';

  @override
  String get call_connectingProgress => '正在連線…';

  @override
  String get call_connectionTimeout => '連線逾時';

  @override
  String get call_contactInformation => '聯絡資訊';

  @override
  String get call_contactsAccessBannerMessage => '輕鬆尋找並致電您的團隊成員。';

  @override
  String get call_contactsAccessBannerTitle => '讓我們訪問您的聯絡人';

  @override
  String get call_contactsAccessMessage =>
      '我們需要存取您的聯絡人，以顯示誰在使用 FG Tracker，並讓您致電給他們或傳送邀請。';

  @override
  String get call_contactsAccessTitle => '允許聯絡人訪問';

  @override
  String get call_copyCallLinkAction => '複製連結';

  @override
  String get call_createCallLinkSubtitle => '分享連結讓任何人加入此通話';

  @override
  String get call_createCallLinkTitle => '建立通話連結';

  @override
  String get call_decline => '衰退';

  @override
  String get call_deleteCallsMessage => '這些通話將從您的通話記錄中刪除。';

  @override
  String call_deleteCallsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '刪除 $count 呼叫？',
      one: '刪除 1 通通話？',
    );
    return '$_temp0';
  }

  @override
  String get call_deleteHistoryMessage => '您確定要刪除此通話記錄嗎？';

  @override
  String get call_deleteHistoryTitle => '刪除通話記錄';

  @override
  String call_deleteSelectedMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '您確定要刪除這些 $count 選定的通話記錄項目嗎？',
      one: '您確定要刪除此選定的通話記錄嗎？',
    );
    return '$_temp0';
  }

  @override
  String get call_deleteSelectedTitle => '刪除選取的通話';

  @override
  String call_deleteWithCount(int count) {
    return '刪除 ($count)';
  }

  @override
  String call_durHr(int hours) {
    return '$hours 小時';
  }

  @override
  String call_durHrMin(int hours, int minutes) {
    return '$hours 小時 $minutes 分鐘';
  }

  @override
  String call_durMin(int minutes) {
    return '$minutes 分鐘';
  }

  @override
  String call_durMinSec(int minutes, int seconds) {
    return '$minutes 分 $seconds 秒';
  }

  @override
  String call_durSec(int seconds) {
    return '$seconds 秒';
  }

  @override
  String call_durShortHr(int hours) {
    return '${hours}h';
  }

  @override
  String call_durShortHrMin(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String call_durShortMin(int minutes) {
    return '$minutes米';
  }

  @override
  String call_durShortMinSec(int minutes, int seconds) {
    return '${minutes}m ${seconds}s';
  }

  @override
  String call_durShortSec(int seconds) {
    return '${seconds}s';
  }

  @override
  String get call_duration => '期間';

  @override
  String call_durationValue(String duration) {
    return '持續時間：$duration';
  }

  @override
  String get call_e2eeDialogBody => '此通話中的音訊與視訊在參與者之間透過 DTLS-SRTP 加密保護。';

  @override
  String get call_e2eeDialogTitle => '端對端加密';

  @override
  String get call_earpiece => '聽筒';

  @override
  String get call_end => '結束';

  @override
  String get call_endAndAccept => '結束並接聽';

  @override
  String get call_endCall => '結束通話';

  @override
  String get call_endConnectionLost => '連線已中斷';

  @override
  String get call_endDeclined => '通話被拒絕';

  @override
  String get call_endNoAnswer => '無人接聽';

  @override
  String get call_endUnavailable => '無法接通';

  @override
  String get call_ended => '結束';

  @override
  String get call_enterNumber => '輸入號碼';

  @override
  String get call_enterPhoneNumber => '請輸入電話號碼';

  @override
  String get call_entryDeleteFailed => '刪除通話記錄失敗';

  @override
  String call_entryDeleteFailedError(String error) {
    return ' $error';
  }

  @override
  String get call_entryDeleted => '通話記錄已刪除';

  @override
  String get call_everyoneInCall => '每個人都已經在通話中';

  @override
  String get call_failedTitle => '呼叫失敗';

  @override
  String get call_feedbackSubmitted => '感謝您的意見回饋';

  @override
  String get call_goodConnection => '連線良好';

  @override
  String get call_groupBadge => '團體';

  @override
  String get call_groupCallComingSoon => '群組通話即將推出';

  @override
  String get call_groupCallInitFailed => '無法初始化組呼';

  @override
  String get call_groupCallStartFailed => '無法發起群組通話。請再試一次。';

  @override
  String get call_groupInformation => '集團資訊';

  @override
  String call_groupWithId(String id) {
    return '組 $id';
  }

  @override
  String get call_headphones => '耳機';

  @override
  String call_historyCancelled(String callType) {
    return ' $callType';
  }

  @override
  String get call_historyClearFailed => '清除通話記錄失敗';

  @override
  String call_historyClearFailedError(String error) {
    return '清除通話記錄失敗：$error';
  }

  @override
  String get call_historyCleared => '所有通話記錄已清除';

  @override
  String call_historyIncoming(String callType) {
    return '傳入 $callType';
  }

  @override
  String call_historyMissed(String callType) {
    return '漏了 $callType';
  }

  @override
  String call_historyOutgoing(String callType) {
    return '傳出 $callType';
  }

  @override
  String call_historyRejected(String callType) {
    return '已拒絕 $callType';
  }

  @override
  String get call_inCall => '通話中';

  @override
  String call_inCallWithGroup(String groupName) {
    return '通話中 · $groupName';
  }

  @override
  String call_inThisCall(int count) {
    return '在這次通話中 ($count)';
  }

  @override
  String get call_incomingAudio => '來電音訊呼叫';

  @override
  String get call_incomingCallChannelName => '來電';

  @override
  String get call_incomingGroupAudio => '傳入群組音訊呼叫';

  @override
  String get call_incomingGroupVideo => '傳入群組視訊通話';

  @override
  String get call_incomingVideo => '來電視訊通話';

  @override
  String get call_infoDescription => '描述';

  @override
  String get call_infoEmail => '電子郵件';

  @override
  String get call_infoGroupCode => '集團程式碼';

  @override
  String get call_infoGroupName => '群組名稱';

  @override
  String get call_infoMobile => '移動的';

  @override
  String get call_infoTotalMembers => '會員總數';

  @override
  String get call_invite => '邀請';

  @override
  String call_inviteSelected(int count) {
    return '新增 ($count)';
  }

  @override
  String get call_inviteToApp => '邀請加入 FG Tracker';

  @override
  String get call_isCallingYou => '正在呼叫你…';

  @override
  String get call_isVideoCallingYou => '正在邀請你視訊通話…';

  @override
  String get call_join => '加入';

  @override
  String get call_joinCallLinkAction => '加入通話';

  @override
  String get call_joinOnAnswer => '回復後即可加入';

  @override
  String get call_kindAudio => '音訊通話';

  @override
  String get call_kindCall => '稱呼';

  @override
  String get call_kindGroupAudio => '群組音訊通話';

  @override
  String get call_kindGroupCall => '群組通話';

  @override
  String call_kindGroupOther(String kind) {
    return '$kind 群組呼叫';
  }

  @override
  String get call_kindGroupVideo => '群組視訊通話';

  @override
  String call_kindOther(String kind) {
    return '$kind 通話';
  }

  @override
  String get call_kindVideo => '視訊通話';

  @override
  String get call_loadDetailFailed => '無法加載通話詳細信息';

  @override
  String get call_loadMore => '加載更多';

  @override
  String get call_loadRecentFailed => '無法加載最近通話';

  @override
  String get call_loginToCall => '請登入後撥打電話';

  @override
  String call_membersInCall(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '本次通話中有 $count 位成員',
      one: '本次通話中有 1 位成員',
    );
    return '$_temp0';
  }

  @override
  String get call_message => '訊息';

  @override
  String get call_micActive => '麥克風處於活動狀態';

  @override
  String get call_missedCall => '未接來電';

  @override
  String get call_missedCallChannelName => '未接來電';

  @override
  String get call_missedCallNotification => '未接來電';

  @override
  String get call_more => '更多的';

  @override
  String get call_mute => '沉默的';

  @override
  String get call_muted => '靜音';

  @override
  String call_nameYou(String name) {
    return '$name（你）';
  }

  @override
  String get call_noActiveParticipants => '沒有活躍參與者';

  @override
  String get call_noContactsMatch => '沒有符合您搜尋條件的聯絡人';

  @override
  String get call_noContactsToAdd => '沒有可新增的聯絡人';

  @override
  String get call_noGroupsFound => '未找到群組';

  @override
  String get call_noGroupsYet => '還沒有群組';

  @override
  String get call_noNameGroup => '未命名組';

  @override
  String get call_noRecentCalls => '最近沒有通話';

  @override
  String get call_noRecentMatch => '最近的通話沒有與您的搜尋相符';

  @override
  String get call_noRecentYet => '最近還沒有通話';

  @override
  String get call_noRegisteredContacts => '未找到已註冊的聯絡人';

  @override
  String get call_notInContacts => '此號碼不在您的通訊錄中';

  @override
  String call_notInThisCall(int count) {
    return '不在本次通話中 ($count)';
  }

  @override
  String get call_notReady => '呼叫未準備好';

  @override
  String get call_notificationPermissionRationale => '需要顯示來電。';

  @override
  String get call_notificationPermissionSettings => '在「設定」中啟用通知。';

  @override
  String get call_notificationPermissionTitle => '通知權限';

  @override
  String get call_notify => '通知';

  @override
  String get call_notifyFailed => '通知失敗';

  @override
  String get call_notifySent => '通知成功';

  @override
  String get call_onAnotherCall => '正在通話中';

  @override
  String get call_onHold => '通話保留中';

  @override
  String get call_ongoingChannelDescription => '保持通話和螢幕分享';

  @override
  String get call_ongoingChannelName => '正在進行的通話';

  @override
  String get call_otherAlreadySharing => '其他人已經在共享螢幕';

  @override
  String get call_otherStartingVideo => '對方正在開始視頻';

  @override
  String get call_participant => '參加者';

  @override
  String get call_participants => '參加者';

  @override
  String get call_permAnswerReadyBody => '現在允許使用麥克風，這樣即使在鎖定畫面也能接聽電話。';

  @override
  String get call_permAnswerReadyTitle => '隨時準備接聽電話';

  @override
  String get call_permCameraBlockedBody =>
      'FG Tracker 的相機權限已關閉。現在發起語音通話，或在設定中開啟相機。';

  @override
  String get call_permCameraMidCallBody => '相機權限已關閉。請在設定中開啟相機以分享視訊。通話將繼續。';

  @override
  String get call_permCameraOffChip => '相機已關閉 · 允許';

  @override
  String get call_permCameraTitle => '相機已關閉';

  @override
  String get call_permMicBlockedBody =>
      'FG Tracker 的麥克風權限已關閉。請開啟設定，開啟麥克風，然後返回繼續。';

  @override
  String get call_permMicBody => '對方需要聽到你的聲音。請允許使用麥克風以撥打和接聽電話。';

  @override
  String get call_permMicNeededToAnswer => '接聽電話需要麥克風權限';

  @override
  String get call_permMicTitle => '允許使用麥克風';

  @override
  String get call_permRingBanner => '來電可能不會響鈴';

  @override
  String get call_permVoiceInstead => '改為發起語音通話';

  @override
  String call_personIsSharing(String name) {
    return '$name 正在共享';
  }

  @override
  String call_personSharingScreen(String name) {
    return '$name 正在分享螢幕';
  }

  @override
  String get call_phone => '電話';

  @override
  String get call_pleaseWait => '請稍等';

  @override
  String get call_poorConnection => '網路連線不佳';

  @override
  String get call_poorConnectionTip => '網路連線不佳。關閉相機可讓聲音更清楚。';

  @override
  String get call_privacyTitle => '通話隱私';

  @override
  String get call_protectIpSubtitle => '透過 FG Tracker 伺服器中繼通話以隱藏您的 IP 位址';

  @override
  String get call_protectIpTitle => '在通話中保護 IP 位址';

  @override
  String get call_rateCallQuality => '通話品質如何？';

  @override
  String get call_recentCalls => '最近通話';

  @override
  String call_remoteMuted(String name) {
    return '$name 已靜音';
  }

  @override
  String get call_remoteOnHold => '通話保留中';

  @override
  String get call_resetZoom => '重設變焦';

  @override
  String get call_returnToCall => '返回通話';

  @override
  String get call_screenBeingShared => '螢幕正在分享';

  @override
  String get call_screenShareChannelDescription => '活動螢幕分享會話通知';

  @override
  String get call_screenShareChannelName => '螢幕分享服務';

  @override
  String get call_screenSharePermissionDenied => '螢幕分享權限被拒絕';

  @override
  String get call_screenShareStartFailed => '無法啟動螢幕分享';

  @override
  String get call_screenShareStopped => '螢幕分享已停止';

  @override
  String get call_screenSharingTitle => '螢幕分享';

  @override
  String call_screenVisibleToName(String name) {
    return '$name 可以看到您的螢幕';
  }

  @override
  String get call_screenVisibleToOther => '其他人可以看到您的螢幕';

  @override
  String get call_searchContactsHint => '搜尋聯絡人';

  @override
  String get call_searchHint => '搜尋聯絡人或群組';

  @override
  String get call_sectionLastWeek => '上個星期';

  @override
  String get call_sectionOlder => '年長的';

  @override
  String get call_sectionThisWeek => '本星期';

  @override
  String get call_secureCallLabel => 'FG Tracker 通話';

  @override
  String get call_selectAll => '選擇全部';

  @override
  String call_selectedCount(int count) {
    return '$count 已選擇';
  }

  @override
  String get call_selectedDeleteFailed => '無法刪除選取的通話';

  @override
  String call_selectedDeleteFailedError(String error) {
    return '無法刪除選取的通話：$error';
  }

  @override
  String get call_selectedDeleted => '選取的通話已刪除';

  @override
  String get call_selfCallWarning => '您無法撥打自己的號碼。';

  @override
  String get call_sessionConnectFailed => '無法連線至通話工作階段';

  @override
  String get call_shareCallLinkAction => '分享連結';

  @override
  String get call_shareScreen => '共享螢幕';

  @override
  String get call_shareScreenShort => '分享';

  @override
  String call_sharingInGroupTapReturn(String groupName) {
    return '在 $groupName 中分享 • 點選即可返回通話';
  }

  @override
  String get call_sharingYourScreen => '分享您的螢幕';

  @override
  String get call_silenceUnknownSubtitle => '將聯絡人和群組之外的來電靜音';

  @override
  String get call_silenceUnknownTitle => '將未知來電靜音';

  @override
  String get call_someone => '有人';

  @override
  String get call_speaker => '揚聲器';

  @override
  String get call_started => '開始';

  @override
  String get call_startingScreenShare => '開始螢幕分享...';

  @override
  String get call_statusBusy => '忙碌的';

  @override
  String get call_statusCalling => '呼喚';

  @override
  String get call_statusCancelled => '取消';

  @override
  String get call_statusCompleted => '完全的';

  @override
  String get call_statusConnected => '已連接';

  @override
  String get call_statusConnecting => '正在連接';

  @override
  String get call_statusDeclined => '拒絕';

  @override
  String get call_statusJoined => '已加入';

  @override
  String get call_statusMissed => '錯過了';

  @override
  String get call_statusReconnecting => '重新連接';

  @override
  String get call_statusRinging => '鈴聲';

  @override
  String get call_statusVideoConnecting => '視訊連線';

  @override
  String get call_stop => '停止';

  @override
  String get call_stopSharing => '停止分享';

  @override
  String get call_subtitle => '音訊/視訊通話';

  @override
  String get call_swipeUpToAnswer => '向上滑動即可接聽';

  @override
  String get call_switch => '轉變';

  @override
  String get call_switchCameraFailed => '無法切換相機';

  @override
  String get call_switchToVideoToShare => '切換到視訊通話以分享您的螢幕';

  @override
  String get call_tabContacts => '聯絡方式';

  @override
  String get call_tabGroups => '團體';

  @override
  String get call_tabRecent => '最近的';

  @override
  String get call_tapNotifyToInvite => '點擊通知即可邀請';

  @override
  String get call_tapStartBroadcastHint => '如果出現系統提示，請點選開始廣播';

  @override
  String get call_title => '稱呼';

  @override
  String call_todayAt(String value) {
    return '今天，$value';
  }

  @override
  String get call_total => '全部的';

  @override
  String get call_turnOnVideo => '打開你的視頻';

  @override
  String get call_unableToCallContact => '無法呼叫此聯絡人';

  @override
  String get call_unableToMakeCall => '無法撥打電話';

  @override
  String get call_unableToOpenChat => '無法開啟此聯絡人的聊天';

  @override
  String get call_unableToShareScreen => '無法分享螢幕';

  @override
  String get call_unavailableTitle => '無法通話';

  @override
  String get call_unexpectedResponse => '來自伺服器的意外回應';

  @override
  String get call_unknown => '未知';

  @override
  String get call_unknownGroup => '未知組';

  @override
  String get call_unknownUser => '未知用戶';

  @override
  String get call_unmute => '取消靜音';

  @override
  String get call_unselectAll => '取消選擇全部';

  @override
  String get call_user => '使用者';

  @override
  String get call_userNotFound => '未找到用戶';

  @override
  String call_userWithId(String id) {
    return '使用者 $id';
  }

  @override
  String get call_video => '影片';

  @override
  String get call_videoCallBrand => 'FG TRACKER 視訊通話';

  @override
  String get call_videoPaused => '視訊已暫停';

  @override
  String call_videoUpgradeRequestTitle(String name) {
    return '$name 想要切換至視訊通話';
  }

  @override
  String get call_videoUpgradeSwitchAction => '切換';

  @override
  String call_waitingCall(String name) {
    return '$name 來電…';
  }

  @override
  String get call_waitingForBroadcast => '等待開始廣播';

  @override
  String get call_waitingForBroadcastMessage =>
      '點擊系統對話方塊中的「開始直播」即可分享您的螢幕。共享僅在此之後才開始。';

  @override
  String get call_waitingForMedia => '正在等待媒體串流...';

  @override
  String get call_wired => '有線';

  @override
  String get call_yesDelete => '是的，刪除';

  @override
  String call_yesterdayAt(String value) {
    return '昨天，$value';
  }

  @override
  String get call_youAreSharing => '你正在分享';

  @override
  String get call_youAreSharingScreen => '您正在分享您的螢幕';

  @override
  String get call_zoomIn => '放大';

  @override
  String get call_zoomOut => '縮小';

  @override
  String get chatList_allChats => '所有聊天';

  @override
  String get chatList_allContacts => '所有聯絡人';

  @override
  String get chatList_allowAccess => '允許訪問';

  @override
  String get chatList_allowContactsBody =>
      '我們需要存取您的聯絡人，以顯示誰在 FG Tracker 上，並讓您開始聊天或發送邀請。';

  @override
  String get chatList_allowContactsTitle => '允許聯絡人訪問';

  @override
  String get chatList_archiveChat => '存檔聊天';

  @override
  String get chatList_archived => '已存檔';

  @override
  String get chatList_archivedChatsSubtitle => '你的隱藏對話';

  @override
  String get chatList_archivedChatsTitle => '存檔的聊天記錄';

  @override
  String chatList_archivedCount(int count) {
    return '已存檔 ($count)';
  }

  @override
  String get chatList_block => '堵塞';

  @override
  String get chatList_blockFailed => '無法封鎖用戶';

  @override
  String chatList_blockName(String name) {
    return '區塊 $name';
  }

  @override
  String get chatList_blockUser => '封鎖用戶';

  @override
  String get chatList_blockUserConfirm => '您確定要封鎖該使用者嗎？';

  @override
  String get chatList_blocked => '被阻止';

  @override
  String get chatList_chatCleared => '聊天已清除';

  @override
  String get chatList_chooseContactToShare => '選擇要在聊天中共享的聯絡人。';

  @override
  String get chatList_clear => '清除';

  @override
  String get chatList_clearChat => '清除聊天';

  @override
  String get chatList_clearChatConfirm => '刪除與該用戶的所有訊息？';

  @override
  String get chatList_clearChatFailed => '無法清除聊天記錄';

  @override
  String get chatList_clearSearch => '清除搜尋';

  @override
  String get chatList_contactAndInfo => '聯絡方式和訊息';

  @override
  String get chatList_contactPermissionNeededMsg => '需要聯絡人權限才能在聊天中共享聯絡人。';

  @override
  String chatList_contactsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 聯絡人',
      one: '1 個聯絡人',
    );
    return '$_temp0';
  }

  @override
  String chatList_contactsLoadFailed(String error) {
    return '無法載入聯絡人：$error';
  }

  @override
  String get chatList_contactsPermissionNeeded => '需要聯絡人權限';

  @override
  String get chatList_contactsWillAppear => '您的聯絡人將在可用時顯示在此。';

  @override
  String chatList_daysShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天',
      one: '1天',
    );
    return '$_temp0';
  }

  @override
  String get chatList_deactivated => '已停用';

  @override
  String get chatList_defaultAbout => '嘿！我正在使用 FG 追蹤器';

  @override
  String get chatList_deleteChat => '刪除聊天記錄';

  @override
  String get chatList_deleteChatConfirm => '從您的聊天清單中刪除此對話嗎？';

  @override
  String get chatList_forwardFailed => '無法轉發訊息。';

  @override
  String get chatList_forwardListLoadFailed => '無法載入轉發列表。';

  @override
  String get chatList_forwardTo => '轉發至...';

  @override
  String get chatList_forwarded => '轉發';

  @override
  String get chatList_groupChatFallback => '群聊';

  @override
  String get chatList_groupDeactivatedBanner => '該群組已被管理員停用';

  @override
  String get chatList_groupFallback => '團體';

  @override
  String get chatList_howToAllow => '如何允許';

  @override
  String get chatList_howToAllowStep1 => '點選「允許存取」開啟設定';

  @override
  String get chatList_howToAllowStep2 => '點選“權限”';

  @override
  String get chatList_howToAllowStep3 => '選擇“聯絡人”';

  @override
  String get chatList_howToAllowStep4 => '選擇“允許”，然後返回應用程式';

  @override
  String get chatList_invite => '邀請';

  @override
  String get chatList_inviteChooseHow => '選擇您想要發送邀請的方式';

  @override
  String chatList_inviteMessage(
      String name, String playStoreLink, String appStoreLink) {
    return '嘿$name！加入我的 FG Tracker。\n\nAndroid 版下載：$playStoreLink\n\niOS 下載：$appStoreLink';
  }

  @override
  String get chatList_inviteMoreApps => '更多應用';

  @override
  String chatList_inviteName(String name) {
    return '邀請$name';
  }

  @override
  String get chatList_inviteViaMessage => '訊息';

  @override
  String get chatList_locationHidden => '地點隱藏';

  @override
  String chatList_manyTyping(String name1, String name2, int count) {
    return '$name1、$name2 +$count 正在輸入...';
  }

  @override
  String get chatList_markAsRead => '標記為已讀';

  @override
  String get chatList_markAsUnread => '標記為未讀';

  @override
  String get chatList_mediaLinksDocs => '媒體、連結和文檔';

  @override
  String get chatList_memberFallback => '成員';

  @override
  String get chatList_messageDeleted => '此訊息已被刪除';

  @override
  String get chatList_messageForwarded => '訊息已轉發';

  @override
  String get chatList_messageIdMissing => '訊息 ID 遺失。';

  @override
  String chatList_minutesShort(int count) {
    return '$count 分鐘';
  }

  @override
  String get chatList_mute1Hour => '1小時';

  @override
  String get chatList_mute8Hours => '8小時';

  @override
  String get chatList_muteAlways => '直到我重新打開它';

  @override
  String get chatList_muteSubtitle => '選擇您想要暫停通知的時間。';

  @override
  String get chatList_muteTitle => '靜音通知';

  @override
  String get chatList_muteUntilTomorrow => '直到明天';

  @override
  String get chatList_newChat => '新聊天';

  @override
  String get chatList_newChatSectionContacts => '開始新聊天（聯絡人）';

  @override
  String get chatList_newChatSectionInvite => '邀請聊天（未註冊的聯絡人）';

  @override
  String get chatList_noArchivedChats => '沒有存檔的聊天記錄';

  @override
  String get chatList_noArchivedChatsSubtitle => '存檔的對話將顯示在此。';

  @override
  String get chatList_noChatsFound => '沒有找到聊天記錄';

  @override
  String get chatList_noChatsSubtitle => '您的私人聊天將顯示在這裡。';

  @override
  String get chatList_noContactsAvailable => '沒有可用的聯絡人';

  @override
  String get chatList_noContactsFound => '未找到聯絡人';

  @override
  String get chatList_noGroupsAvailable => '沒有可用的群組';

  @override
  String get chatList_noGroupsFound => '未找到群組';

  @override
  String get chatList_noMediaYet => '尚未分享任何媒體';

  @override
  String get chatList_noMessagesYet => '還沒有消息';

  @override
  String get chatList_noPeopleOrGroups => '未找到人員或團體';

  @override
  String chatList_noResultsFor(String query) {
    return '未找到「$query」的結果';
  }

  @override
  String chatList_noResultsForQuery(String query) {
    return '沒有「$query」的結果';
  }

  @override
  String get chatList_noTrackerContacts => '未找到活動的追蹤器聯絡人';

  @override
  String get chatList_offlineNotSaved => '你離線了。更改未儲存，請重試。';

  @override
  String chatList_oneTyping(String name) {
    return '$name 正在輸入...';
  }

  @override
  String get chatList_openSettings => '開啟設定';

  @override
  String get chatList_pinChat => '固定聊天';

  @override
  String get chatList_pinnedChats => '固定聊天';

  @override
  String get chatList_pleaseTryAgain => '請再試一次。';

  @override
  String get chatList_profileCall => '稱呼';

  @override
  String get chatList_profileMessage => '訊息';

  @override
  String get chatList_profileNotFound => '未找到個人資料詳細信息';

  @override
  String get chatList_profileVideoCall => '視訊通話';

  @override
  String get chatList_quickCommSubtitle => '立即與您的團隊聯繫';

  @override
  String get chatList_quickCommTitle => '快速溝通';

  @override
  String get chatList_quickGroups => '團體';

  @override
  String get chatList_quickGroupsSub => '團隊聊天';

  @override
  String get chatList_quickSafeZone => '安全區';

  @override
  String get chatList_quickSafeZoneSub => '安全與警報';

  @override
  String get chatList_quickTracking => '追蹤';

  @override
  String get chatList_quickTrackingSub => '居住地點';

  @override
  String get chatList_quickWalkie => '對講機';

  @override
  String get chatList_quickWalkieSub => '一鍵通';

  @override
  String get chatList_searchByNameOrNumber => '按姓名或號碼搜尋...';

  @override
  String get chatList_searchGroupsHint => '搜尋組...';

  @override
  String get chatList_searchHint => '搜尋聊天或訊息...';

  @override
  String get chatList_searchHintShort => '搜尋...';

  @override
  String get chatList_searchNameOrNumber => '搜尋姓名或號碼';

  @override
  String get chatList_searchResults => '搜尋結果';

  @override
  String get chatList_sectionGroups => '團體';

  @override
  String get chatList_sectionMyContacts => '我的聯絡人';

  @override
  String get chatList_sectionOtherContacts => '其他聯絡方式';

  @override
  String get chatList_sectionRecentChats => '最近的聊天記錄';

  @override
  String get chatList_selectDestination => '選擇目的地';

  @override
  String get chatList_selectDestinationMsg => '請至少選擇一個人或一組。';

  @override
  String chatList_selectedCount(int count) {
    return '已選擇 $count';
  }

  @override
  String get chatList_shareContactTitle => '分享聯絡方式';

  @override
  String chatList_shareMenuFailed(String error) {
    return '無法開啟共享選單：$error';
  }

  @override
  String get chatList_smsOpenFailed => '無法打開訊息應用程式';

  @override
  String get chatList_someone => '有人';

  @override
  String get chatList_startConversation => '開始對話';

  @override
  String get chatList_subtitle => '與您的團隊保持聯繫';

  @override
  String get chatList_telegramOpenFailed => '電報無法打開';

  @override
  String get chatList_title => '聊天';

  @override
  String get chatList_tryAnotherNameOrNumber => '嘗試其他姓名或電話號碼。';

  @override
  String get chatList_tryDifferentSearch => '嘗試使用不同的名稱或訊息進行搜尋。';

  @override
  String chatList_twoTyping(String name1, String name2) {
    return '$name1、$name2 正在輸入...';
  }

  @override
  String get chatList_typing => '打字...';

  @override
  String get chatList_unableToCallContact => '無法呼叫此聯絡人';

  @override
  String get chatList_unableToLoadContacts => '無法載入聯絡人';

  @override
  String get chatList_unarchiveChat => '取消存檔聊天';

  @override
  String get chatList_unblock => '解鎖';

  @override
  String get chatList_unblockFailed => '無法解鎖用戶';

  @override
  String chatList_unblockName(String name) {
    return '解鎖 $name';
  }

  @override
  String get chatList_unblockUser => '解除封鎖用戶';

  @override
  String get chatList_unblockUserConfirm => '您確定要取消封鎖該使用者嗎？';

  @override
  String get chatList_unknown => '未知';

  @override
  String get chatList_unknownUser => '未知用戶';

  @override
  String get chatList_unnamedContact => '未透露姓名的聯絡人';

  @override
  String get chatList_unpinChat => '取消固定聊天';

  @override
  String chatList_unreadMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 未讀訊息',
      one: '1 條未讀訊息',
    );
    return '$_temp0';
  }

  @override
  String get chatList_updateFailed => '無法更新聊天。請再試一次。';

  @override
  String get chatList_userFallback => '使用者';

  @override
  String get chatList_userNotFound => '未找到用戶';

  @override
  String get chatList_viewArchived => '查看存檔的對話';

  @override
  String get chatList_whatsappOpenFailed => 'WhatsApp 無法開啟';

  @override
  String get chatList_yourContacts => '您的聯絡人';

  @override
  String chatSys_actorAdded(String actor, String target) {
    return '$actor 加入了 $target';
  }

  @override
  String chatSys_actorAddedTo(String actor, String group, String target) {
    return '$actor 將 $target 加入 $group';
  }

  @override
  String chatSys_actorAddedYou(String actor) {
    return '$actor 加入了你';
  }

  @override
  String chatSys_actorChangedDesc(String actor) {
    return '$actor 變更了群組簡介';
  }

  @override
  String chatSys_actorChangedIcon(String actor) {
    return '$actor 變更了此群組的圖示';
  }

  @override
  String chatSys_actorDismissedAdmin(String actor, String target) {
    return '$actor 取消了 $target 的管理員身分';
  }

  @override
  String chatSys_actorDismissedAdminIn(
      String actor, String group, String target) {
    return '$actor 取消了 $target 在 $group 的管理員身分';
  }

  @override
  String chatSys_actorMadeAdmin(String actor, String target) {
    return '$actor 將 $target 設為管理員';
  }

  @override
  String chatSys_actorMadeAdminIn(String actor, String group, String target) {
    return '$actor 將 $target 設為 $group 的管理員';
  }

  @override
  String chatSys_actorRemoved(String actor, String target) {
    return '$actor 移除了 $target';
  }

  @override
  String chatSys_actorRemovedFrom(String actor, String group, String target) {
    return '$actor 將 $target 移出 $group';
  }

  @override
  String chatSys_actorRenamed(String actor) {
    return '$actor 變更了群組名稱';
  }

  @override
  String chatSys_actorRenamedTo(String actor, String name) {
    return '$actor 將群組名稱改為\"$name\"';
  }

  @override
  String chatSys_actorSetAdminsOnly(String actor) {
    return '$actor 變更了群組設定：僅管理員可在此群組傳送訊息';
  }

  @override
  String chatSys_actorSetAllCanSend(String actor) {
    return '$actor 變更了群組設定：所有成員均可在此群組傳送訊息';
  }

  @override
  String get chatSys_callBack => '回撥';

  @override
  String get chatSys_delivered => '已送達';

  @override
  String chatSys_joinedViaLink(String target) {
    return '$target 透過此群組的邀請連結加入';
  }

  @override
  String chatSys_left(String target) {
    return '$target 已退出';
  }

  @override
  String get chatSys_notDeliveredYet => '尚未送達';

  @override
  String get chatSys_unreadDivider => '未讀訊息';

  @override
  String chatSys_unreadDividerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 則未讀訊息',
    );
    return '$_temp0';
  }

  @override
  String chatSys_youAdded(String target) {
    return '你加入了 $target';
  }

  @override
  String get chatSys_youAddedMembers => '你加入了成員';

  @override
  String chatSys_youAddedTo(String group, String target) {
    return '你將 $target 加入 $group';
  }

  @override
  String get chatSys_youAreAdmin => '你現在是管理員';

  @override
  String chatSys_youAreAdminIn(String group) {
    return '你現在是 $group 的管理員';
  }

  @override
  String get chatSys_youChangedDesc => '你變更了群組簡介';

  @override
  String get chatSys_youChangedIcon => '你變更了此群組的圖示';

  @override
  String chatSys_youDismissedAdmin(String target) {
    return '你取消了 $target 的管理員身分';
  }

  @override
  String chatSys_youDismissedAdminIn(String group, String target) {
    return '你取消了 $target 在 $group 的管理員身分';
  }

  @override
  String get chatSys_youJoinedViaLink => '你透過此群組的邀請連結加入';

  @override
  String get chatSys_youLeft => '你已退出';

  @override
  String chatSys_youMadeAdmin(String target) {
    return '你將 $target 設為管理員';
  }

  @override
  String chatSys_youMadeAdminIn(String group, String target) {
    return '你將 $target 設為 $group 的管理員';
  }

  @override
  String get chatSys_youNoLongerAdmin => '你已不再是管理員';

  @override
  String chatSys_youNoLongerAdminIn(String group) {
    return '你已不再是 $group 的管理員';
  }

  @override
  String chatSys_youRemoved(String target) {
    return '你移除了 $target';
  }

  @override
  String chatSys_youRemovedFrom(String group, String target) {
    return '你將 $target 移出 $group';
  }

  @override
  String get chatSys_youRenamed => '你變更了群組名稱';

  @override
  String chatSys_youRenamedTo(String name) {
    return '你將群組名稱改為\"$name\"';
  }

  @override
  String get chatSys_youSetAdminsOnly => '你變更了群組設定：僅管理員可在此群組傳送訊息';

  @override
  String get chatSys_youSetAllCanSend => '你變更了群組設定：所有成員均可在此群組傳送訊息';

  @override
  String chatSys_youWereAddedTo(String actor, String group) {
    return '$actor 將你加入 $group';
  }

  @override
  String get chatSys_youWereRemoved => '你已被移出群組';

  @override
  String chatSys_youWereRemovedFrom(String group) {
    return '你已被移出 $group';
  }

  @override
  String get chat_addCaptionHint => '新增標題...';

  @override
  String get chat_audioUnavailable => '該音訊不再可用';

  @override
  String get chat_blockFailed => '無法封鎖用戶';

  @override
  String get chat_call => '稱呼';

  @override
  String get chat_cameraAccessNeeded => '需要使用相機權限才能在聊天中拍攝照片和影片。';

  @override
  String get chat_cameraModePhoto => '照片';

  @override
  String get chat_cameraModePortrait => '肖像';

  @override
  String get chat_cameraModeVideo => '影片';

  @override
  String get chat_cameraStartFailed => '無法啟動相機。';

  @override
  String get chat_cantMessageUser => '您無法向該用戶發送訊息';

  @override
  String get chat_chatActionsSubtitle => '管理您的聊天';

  @override
  String get chat_chatActionsTitle => '聊天操作';

  @override
  String get chat_chooseFutureTime => '請選擇未來的時間';

  @override
  String get chat_clear => '清除';

  @override
  String get chat_clearChat => '清除聊天';

  @override
  String get chat_clearChatConfirm => '清除此聊天中的所有訊息嗎？';

  @override
  String get chat_clearGroupChatFailed => '清除群組聊天失敗';

  @override
  String get chat_contactBlockedYou => '此聯絡人已封鎖您';

  @override
  String get chat_contactUnavailable => '無法聯繫';

  @override
  String get chat_deleteForEveryone => '為所有人刪除';

  @override
  String get chat_deleteForEveryoneConfirm => '您確定要為所有人刪除此訊息嗎？';

  @override
  String get chat_deleteForMe => '幫我刪除';

  @override
  String get chat_deleteForMeConfirm => '您確定要為您刪除此訊息嗎？';

  @override
  String get chat_deleteMember => '刪除會員';

  @override
  String get chat_deleteMemberSubtitle => '從該群組中刪除成員';

  @override
  String get chat_deleteMessageTitle => '刪除訊息？';

  @override
  String get chat_deleteScheduledMessageTitle => '刪除排程訊息？';

  @override
  String get chat_directions => '路線導航';

  @override
  String get chat_documentAvailable => '文件可用';

  @override
  String get chat_documentDownloadFailed => '無法下載該文檔。';

  @override
  String get chat_documentOpenFailed => '無法開啟文檔。請再試一次。';

  @override
  String get chat_documentPreviewUnavailable => '此文件類型無法預覽。使用您安裝的應用程式開啟文件。';

  @override
  String get chat_documentUnavailable => '該文件不再可用';

  @override
  String get chat_downloadFailed => '下載失敗';

  @override
  String get chat_edited => '已編輯';

  @override
  String get chat_emptySubtitle => '打個招呼👋開始對話';

  @override
  String get chat_emptyTitle => '這裡還沒有消息';

  @override
  String get chat_fetchingLocation => '正在獲取位置...';

  @override
  String get chat_finishVoiceRecordingFirst => '先完成或取消錄音';

  @override
  String get chat_forwarded => '轉發';

  @override
  String chat_galleryCounter(int current, int total) {
    return '$total 的 $current';
  }

  @override
  String get chat_groupActionsSubtitle => '管理您的群組設置';

  @override
  String get chat_groupActionsTitle => '團體行動';

  @override
  String get chat_groupChatCleared => '群聊清除成功';

  @override
  String get chat_groupDeactivated => '該群組已被管理員停用';

  @override
  String get chat_imageFailed => '圖片失敗';

  @override
  String get chat_listen => '聽';

  @override
  String get chat_listenEnglish => '聽（英語）';

  @override
  String get chat_listenHindi => '聽（印地語）';

  @override
  String get chat_liveLocation => '即時位置';

  @override
  String get chat_liveLocationActive => '即時位置分享中';

  @override
  String get chat_liveLocationEnded => '即時位置分享已結束';

  @override
  String get chat_loadFailedSubtitle => '檢查您的連線並重試。';

  @override
  String get chat_loadFailedTitle => '無法載入訊息';

  @override
  String get chat_locationFetchFailed => '無法取得您的位置。請再試一次。';

  @override
  String get chat_locationPermissionNeeded => '需要位置權限才能共享您的位置。';

  @override
  String get chat_locationPermissionOff => '此應用程式的位置權限已關閉。在“設定”中啟用它以共享您的位置。';

  @override
  String get chat_locationServicesOff => '開啟定位服務以共享您的位置。';

  @override
  String get chat_locationUnavailable => '位置不可用';

  @override
  String get chat_mediaMissing => '媒體缺失';

  @override
  String get chat_mediaMissingToast => '媒體缺失。該文件不再可用。';

  @override
  String get chat_mediaUnavailable => '該媒體不再可用';

  @override
  String get chat_menuForward => '向前';

  @override
  String get chat_menuMessageInfo => '留言訊息';

  @override
  String get chat_menuPin => 'PIN 訊息';

  @override
  String get chat_menuReply => '回覆';

  @override
  String get chat_menuUnpin => '取消固定訊息';

  @override
  String get chat_messageCopied => '訊息已複製';

  @override
  String get chat_messageDeleted => '此訊息已被刪除';

  @override
  String get chat_messageNotAvailable => '訊息不可用';

  @override
  String get chat_messageNotSent => '訊息未發送。請再試一次。';

  @override
  String get chat_noCameraFound => '在此裝置上找不到相機。';

  @override
  String get chat_noLongerMember => '您不再是該群組的成員';

  @override
  String get chat_noMediaAvailable => '沒有可用的媒體';

  @override
  String chat_noScheduledMessagesFor(String name) {
    return '沒有傳給 $name 的排程訊息';
  }

  @override
  String get chat_offlineNotSent => '你離線了。訊息未發送。';

  @override
  String get chat_openDocument => '開啟文件';

  @override
  String get chat_openInGoogleMaps => '在 Google 地圖中開啟';

  @override
  String get chat_openSettings => '開啟設定';

  @override
  String chat_peopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 人',
      one: '1人',
    );
    return '$_temp0';
  }

  @override
  String get chat_photoUnavailable => '這張照片不再可用';

  @override
  String get chat_previewAttendancePoll => '出席率調查';

  @override
  String get chat_previewAudio => '聲音的';

  @override
  String get chat_previewContact => '接觸';

  @override
  String get chat_previewDocument => '文件';

  @override
  String get chat_previewLocation => '地點';

  @override
  String get chat_previewMessage => '訊息';

  @override
  String get chat_previewNewMessage => '新消息';

  @override
  String get chat_previewOwnDeleted => '你刪除了這則訊息';

  @override
  String get chat_previewPhoto => '照片';

  @override
  String chat_previewPhotosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 照片',
      one: '1 張照片',
    );
    return '$_temp0';
  }

  @override
  String get chat_previewPoll => '輪詢';

  @override
  String get chat_previewSticker => '貼紙';

  @override
  String get chat_previewVideo => '影片';

  @override
  String chat_previewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 視頻',
      one: '1 影片',
    );
    return '$_temp0';
  }

  @override
  String get chat_previewVoiceMessage => '語音留言';

  @override
  String chat_previewVoiceMessageDuration(String duration) {
    return '語音留言 ($duration)';
  }

  @override
  String get chat_recordingFailed => '錄音失敗';

  @override
  String get chat_refreshFailed => '無法重新整理';

  @override
  String get chat_removeMember => '刪除會員';

  @override
  String get chat_removeMemberConfirm => '您確定要從群組中刪除該成員嗎？';

  @override
  String get chat_replyHint => '回覆訊息...';

  @override
  String get chat_scheduleMessage => '排程傳送訊息';

  @override
  String chat_scheduledHeader(int count) {
    return '已排程 ($count)';
  }

  @override
  String get chat_scheduledMessages => '排程訊息';

  @override
  String get chat_searchMessages => '搜尋訊息';

  @override
  String get chat_searchMessagesHint => '搜尋訊息...';

  @override
  String get chat_searchMessagesSubtitle => '按關鍵字找訊息';

  @override
  String chat_sendAtTime(String day, String time) {
    return '將於 $day $time 傳送';
  }

  @override
  String get chat_sendLocation => '發送位置';

  @override
  String get chat_sendNow => '立即傳送';

  @override
  String chat_sentAtTime(String time) {
    return '已傳送 · $time';
  }

  @override
  String chat_sentHeader(int count) {
    return '已傳送 ($count)';
  }

  @override
  String get chat_shareLocation => '分享位置';

  @override
  String get chat_shareVideoFailed => '無法分享影片';

  @override
  String get chat_sharedFromApp => '分享自 FG Tracker';

  @override
  String get chat_sharedLocation => '共享位置';

  @override
  String get chat_showOriginal => '顯示原件';

  @override
  String get chat_someone => '有人';

  @override
  String get chat_statusLabel => '地位';

  @override
  String get chat_statusUnavailable => '此狀態更新不再可用';

  @override
  String get chat_stop => '停止';

  @override
  String get chat_stopEnglish => '停止（英語）';

  @override
  String get chat_stopHindi => '停止（印地語）';

  @override
  String get chat_stopSharing => '停止分享';

  @override
  String get chat_takePhotoFailed => '拍照失敗';

  @override
  String chat_tomorrowAt(String time) {
    return '明天 $time';
  }

  @override
  String get chat_translatedToEnglish => '翻譯成英文';

  @override
  String get chat_translatedToHindi => '翻譯成印地語';

  @override
  String get chat_translating => '翻譯...';

  @override
  String get chat_tryAgain => '再試一次';

  @override
  String get chat_typeMessageHint => '輸入訊息...';

  @override
  String get chat_typing => '打字...';

  @override
  String chat_typingMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 人們正在輸入...',
      one: '1 人正在打字...',
    );
    return '$_temp0';
  }

  @override
  String chat_typingOne(String name) {
    return '$name 正在輸入...';
  }

  @override
  String chat_typingTwo(String name1, String name2) {
    return '$name1、$name2 正在輸入...';
  }

  @override
  String get chat_unableToOpen => '無法打開';

  @override
  String get chat_unableToOpenGoogleMaps => '無法開啟Google地圖';

  @override
  String get chat_unblock => '解鎖';

  @override
  String get chat_unblockContact => '取消阻止聯繫';

  @override
  String get chat_unblockContactConfirm => '您確定要取消封鎖此聯絡人嗎？';

  @override
  String get chat_unblockFailed => '無法解鎖用戶';

  @override
  String get chat_unknown => '未知';

  @override
  String get chat_unknownLocation => '未知地點';

  @override
  String get chat_unsupportedMessage => '此版本的應用程式不支援此訊息';

  @override
  String get chat_updateGroup => '更新群組';

  @override
  String get chat_updateGroupSubtitle => '更改當前組詳細信息';

  @override
  String chat_uploadFileFailed(String path) {
    return '上傳$path失敗';
  }

  @override
  String get chat_userBlocked => '用戶被成功封鎖';

  @override
  String get chat_userUnblocked => '用戶解封成功';

  @override
  String get chat_videoDownloaded => '影片下載成功';

  @override
  String get chat_videoThumbnailFailed => '生成影片縮圖失敗';

  @override
  String get chat_videoUnavailable => '該視頻不再可用';

  @override
  String get chat_videoUploadFailed => '影片上傳失敗';

  @override
  String get chat_voicePlayFailed => '無法播放語音留言';

  @override
  String get chat_voiceUploadFailed => '語音留言上傳失敗。請再試一次。';

  @override
  String get chat_youBlockedContact => '您封鎖了此聯絡人';

  @override
  String get common_add => '添加';

  @override
  String get common_allow => '允許';

  @override
  String get common_back => '後退';

  @override
  String get common_cancel => '取消';

  @override
  String get common_close => '關閉';

  @override
  String get common_comingSoon => '即將推出';

  @override
  String get common_confirm => '確認';

  @override
  String get common_continue => '繼續';

  @override
  String get common_copied => '已複製';

  @override
  String get common_copy => '複製';

  @override
  String common_daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天前',
      one: '1 天前',
    );
    return '$_temp0';
  }

  @override
  String get common_delete => '刪除';

  @override
  String get common_dismiss => '解僱';

  @override
  String get common_done => '完畢';

  @override
  String get common_edit => '編輯';

  @override
  String get common_error => '錯誤';

  @override
  String get common_exit => '出口';

  @override
  String get common_gotIt => '知道了';

  @override
  String common_hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 小時前',
      one: '1 小時前',
    );
    return '$_temp0';
  }

  @override
  String get common_justNow => '現在';

  @override
  String common_lastSeen(String time) {
    return '最後上線時間：$time';
  }

  @override
  String get common_loading => '載入中…';

  @override
  String common_membersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 成員',
      one: '1 名成員',
    );
    return '$_temp0';
  }

  @override
  String common_minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 分鐘前',
      one: '1 分鐘前',
    );
    return '$_temp0';
  }

  @override
  String get common_next => '下一個';

  @override
  String get common_no => '不';

  @override
  String get common_noData => '沒有找到數據';

  @override
  String get common_noInternet => '沒有網路連線';

  @override
  String get common_notNow => '現在不要';

  @override
  String get common_offline => '離線';

  @override
  String get common_ok => '好的';

  @override
  String get common_online => '在線的';

  @override
  String get common_open => '打開';

  @override
  String get common_permissionDenied => '沒有權限';

  @override
  String get common_remove => '消除';

  @override
  String get common_retry => '重試';

  @override
  String get common_save => '儲存';

  @override
  String get common_search => '搜尋';

  @override
  String get common_send => '傳送';

  @override
  String get common_settings => '設定';

  @override
  String get common_share => '分享';

  @override
  String get common_somethingWentWrong => '出了點問題。請再試一次。';

  @override
  String get common_submit => '提交';

  @override
  String get common_success => '成功';

  @override
  String get common_today => '今天';

  @override
  String common_todayAt(String time) {
    return '今天，$time';
  }

  @override
  String get common_tryAgain => '再試一次';

  @override
  String get common_viewAll => '看全部';

  @override
  String get common_yes => '是的';

  @override
  String get common_yesterday => '昨天';

  @override
  String get common_you => '你';

  @override
  String get dialog_allowLocationAccess => '允許位置訪問';

  @override
  String get dialog_anErrorOccurred => '發生錯誤！';

  @override
  String get dialog_important => '重要的！';

  @override
  String get dialog_locationPermissionRequired => '需要位置許可';

  @override
  String get dialog_locationPurposeBody =>
      '為了提高服務效率，我們的應用程式會要求存取您的位置的權限以進行保存。這使我們的工人能夠準確導航到您指定的工作地點。';

  @override
  String get dialog_locationSettingsAndroid =>
      '如果沒有位置存取權限，我們將無法偵測您目前的位置。請點擊“設定”，然後點擊“權限”，然後允許位置存取。';

  @override
  String get dialog_locationSettingsIos =>
      '此應用程式需要存取您的位置才能提供基於位置的服務。請前往“設定”並啟用位置權限。';

  @override
  String get dialog_loggedInElsewhere => '您已從其他裝置登入。';

  @override
  String get dialog_loggedInElsewhereLogInAgain => '您已從其他裝置登入。請重新登入。';

  @override
  String get dialog_logoutConfirm => '您想退出嗎？';

  @override
  String get dialog_selectAllowAllTheTime => '在下一個彈出視窗中，請選擇\n「一直允許」。';

  @override
  String get dialog_sessionExpiredTitle => '會話已過期';

  @override
  String get editProfile_fullNameLabel => '姓名';

  @override
  String get editProfile_personalInfo => '個人資訊';

  @override
  String get editProfile_phoneLabel => '電話號碼';

  @override
  String get editProfile_saveButton => '儲存變更';

  @override
  String get editProfile_tapPhotoHint => '點擊照片即可更改';

  @override
  String get editProfile_title => '編輯個人資料';

  @override
  String get forceUpdate_currentInstalled => '目前安裝';

  @override
  String get forceUpdate_defaultMessage => '新版本的 FG Tracker 現已推出。請更新以繼續。';

  @override
  String get forceUpdate_defaultTitle => '需要更新';

  @override
  String get forceUpdate_fallbackMessage =>
      '新版本的 FG Tracker 現已推出，並進行了重大改進。請更新以繼續使用該應用程式。';

  @override
  String get forceUpdate_footer => '需要更新才能繼續使用 FG Tracker';

  @override
  String get forceUpdate_requiredVersion => '所需版本';

  @override
  String forceUpdate_updateOnStore(String storeName) {
    return '$storeName 更新';
  }

  @override
  String groupAdmin_addMemberConfirm(String group, String name) {
    return '將 $name 新增到 $group？';
  }

  @override
  String get groupAdmin_addMembersSubtitle => '將聯絡人新增到此群組';

  @override
  String get groupAdmin_addMembersTitle => '新增成員';

  @override
  String get groupAdmin_allMembersCanSend => '所有成員皆可傳送訊息';

  @override
  String get groupAdmin_allParticipantsNowToast => '現在所有成員皆可傳送訊息';

  @override
  String get groupAdmin_candidatesHint => '只能新增已存聯絡人和你其他群組中的成員。';

  @override
  String get groupAdmin_contactsPermissionOff => '通訊錄權限已關閉，僅顯示你所在群組的成員。';

  @override
  String get groupAdmin_dismissAction => '撤銷';

  @override
  String groupAdmin_dismissAdminConfirm(String name) {
    return '撤銷 $name 的群組管理員身分？';
  }

  @override
  String get groupAdmin_dismissAdminTitle => '撤銷管理員';

  @override
  String get groupAdmin_enable => '開啟';

  @override
  String get groupAdmin_loadFailedBody => '請檢查網路後重試。';

  @override
  String get groupAdmin_loadFailedTitle => '無法載入成員';

  @override
  String get groupAdmin_makeAdminAction => '設為管理員';

  @override
  String groupAdmin_makeAdminConfirm(String name) {
    return '將 $name 設為群組管理員？';
  }

  @override
  String get groupAdmin_makeAdminTitle => '設為群組管理員';

  @override
  String get groupAdmin_memberAdded => '成員已成功新增';

  @override
  String get groupAdmin_menuDismissAdmin => '撤銷管理員';

  @override
  String get groupAdmin_menuMakeAdmin => '設為群組管理員';

  @override
  String get groupAdmin_noCandidates => '沒有可新增的聯絡人或群組成員';

  @override
  String get groupAdmin_noMatchingContacts => '找不到相符的聯絡人';

  @override
  String get groupAdmin_onlyAdminsCanSend => '僅管理員可傳送訊息';

  @override
  String get groupAdmin_onlyAdminsNowToast => '現在僅管理員可傳送訊息';

  @override
  String get groupAdmin_searchHint => '搜尋姓名或電話號碼...';

  @override
  String get groupAdmin_selectContactSubtitle => '選擇要新增到群組的聯絡人';

  @override
  String get groupAdmin_sendMessagesTitle => '傳送訊息';

  @override
  String get groupAdmin_tagContactAndGroup => '聯絡人 • 群組';

  @override
  String get groupAdmin_tagSavedContact => '已存聯絡人';

  @override
  String get groupAdmin_tagYourGroups => '你的群組';

  @override
  String get groupAdmin_updateSettingFailed => '無法更新群組設定';

  @override
  String get groupDialog_audioCall => '音訊通話';

  @override
  String get groupDialog_audioCallSubtitle => '開始語音對話';

  @override
  String get groupDialog_call => '稱呼';

  @override
  String get groupDialog_chat => '聊天';

  @override
  String get groupDialog_codeEmpty => '群組代碼不能為空';

  @override
  String get groupDialog_codeLabel => '集團程式碼';

  @override
  String get groupDialog_createButton => '建立群組';

  @override
  String get groupDialog_createTitle => '建立新群組';

  @override
  String get groupDialog_descHint => '輸入組描述';

  @override
  String get groupDialog_descLabel => '組描述（可選）';

  @override
  String groupDialog_distance(String distance) {
    return ' $distance';
  }

  @override
  String get groupDialog_enterCodeManually => '手動輸入群組代碼';

  @override
  String get groupDialog_enterCodeTitle => '輸入團體代碼';

  @override
  String get groupDialog_fillDetails => '填寫以下詳細資訊';

  @override
  String get groupDialog_getDirections => '獲取路線';

  @override
  String get groupDialog_join => '加入群組';

  @override
  String groupDialog_lastSeen(String time) {
    return '最後上線時間：$time';
  }

  @override
  String get groupDialog_locationHidden => '地點隱藏';

  @override
  String get groupDialog_locationUnavailable => '位置不可用';

  @override
  String get groupDialog_member => '成員';

  @override
  String get groupDialog_memberInfo => '會員資訊';

  @override
  String get groupDialog_nameHint => '輸入群組名稱';

  @override
  String get groupDialog_nameLabel => '群組名稱';

  @override
  String get groupDialog_noQrInImage => '在所選影像中找不到 QR 程式碼。';

  @override
  String get groupDialog_noValidQr => '找不到有效的 QR 碼。';

  @override
  String groupDialog_qrDecodeError(String error) {
    return ' $error';
  }

  @override
  String get groupDialog_scanCamera => '從相機掃描';

  @override
  String get groupDialog_selectCallType => '選擇通話類型';

  @override
  String get groupDialog_update => '更新';

  @override
  String get groupDialog_updateTitle => '更新群組';

  @override
  String get groupDialog_uploadGallery => '從圖庫上傳';

  @override
  String get groupDialog_videoCall => '視訊通話';

  @override
  String get groupDialog_videoCallSubtitle => '開始視訊對話';

  @override
  String get groupDialog_yourLocation => '您目前的位置';

  @override
  String get groupInfo_active => '積極的';

  @override
  String get groupInfo_admin => '行政';

  @override
  String get groupInfo_allGroups => '所有團體';

  @override
  String get groupInfo_allGroupsSubtitle => '與您的團隊保持聯繫';

  @override
  String get groupInfo_areYouSure => '你確定嗎？';

  @override
  String get groupInfo_audioCall => '音訊通話';

  @override
  String get groupInfo_clearChatConfirm => '刪除該裝置上的所有訊息？';

  @override
  String get groupInfo_createdBy => '創建者';

  @override
  String get groupInfo_detailsNotFound => '未找到群組詳細信息';

  @override
  String get groupInfo_exitGroup => '退出組';

  @override
  String groupInfo_exitGroupConfirm(String groupName) {
    return '您確定要退出「$groupName」嗎？';
  }

  @override
  String get groupInfo_exitGroupQuestion => '您要退出該群組嗎？';

  @override
  String get groupInfo_group => '團體';

  @override
  String get groupInfo_groupAdmin => '群組管理員';

  @override
  String get groupInfo_groupCallFailed => '無法發起群組通話。請再試一次。';

  @override
  String get groupInfo_groupCodeCopied => '群組代碼已複製！';

  @override
  String get groupInfo_groupSettings => '群組設定';

  @override
  String get groupInfo_groupSettingsSubtitle => '編輯群組資訊、隱私等';

  @override
  String get groupInfo_inactive => '不活躍';

  @override
  String get groupInfo_inviteCopied => '邀請文字已複製';

  @override
  String groupInfo_inviteText(String groupName) {
    return ' $groupName';
  }

  @override
  String groupInfo_inviteTextWithCode(String groupName, String code) {
    return '加入我在 FG Tracker 上的群組「$groupName」。代碼：$code';
  }

  @override
  String get groupInfo_inviteViaLink => '透過連結邀請';

  @override
  String get groupInfo_mediaLinksDocs => '媒體、連結和文檔';

  @override
  String get groupInfo_member => '成員';

  @override
  String get groupInfo_members => '會員';

  @override
  String get groupInfo_messageAction => '訊息';

  @override
  String groupInfo_nameYou(String name) {
    return '$name（你）';
  }

  @override
  String groupInfo_noGroupFound(String query) {
    return '未找到「$query」的群組';
  }

  @override
  String get groupInfo_noGroupsYet => '您尚未加入或建立任何群組。\n現在就開始探索吧！';

  @override
  String get groupInfo_noMediaYet => '尚未分享任何媒體';

  @override
  String get groupInfo_removeFromGroup => '從群組中刪除';

  @override
  String groupInfo_removeMemberConfirm(String name) {
    return '您確定要從群組中刪除 $name 嗎？';
  }

  @override
  String get groupInfo_searchGroupsHint => '搜尋組...';

  @override
  String get groupInfo_showLess => '顯示較少';

  @override
  String get groupInfo_teamCode => '團隊程式碼';

  @override
  String groupInfo_totalCount(int count) {
    return '$count 總計';
  }

  @override
  String get groupInfo_unknownGroup => '未知組';

  @override
  String get groupInfo_unnamedGroup => '未命名團體';

  @override
  String get groupInfo_videoCall => '視訊通話';

  @override
  String get groupInfo_viewAllMembers => '看全部會員';

  @override
  String get group_activatedSuccess => '群組啟動成功';

  @override
  String get group_addMember => '新增會員';

  @override
  String get group_alignQr => '將 QR 對齊到框架內';

  @override
  String get group_areYouSure => '你確定嗎？';

  @override
  String get group_chatWithMembers => '與群組中的成員聊天';

  @override
  String get group_codeCopied => '群組代碼已複製！';

  @override
  String group_codeShareInfo(String code) {
    return '群組代碼：$code — 分享以便其他人可以加入';
  }

  @override
  String get group_copyCode => '複製程式碼';

  @override
  String get group_created => '已創建';

  @override
  String get group_createdJustNow => '剛剛創建';

  @override
  String get group_deactivatedSuccess => '群組停用成功';

  @override
  String get group_defaultName => '團體';

  @override
  String get group_deleteGroup => '群組刪除';

  @override
  String get group_deleteGroupConfirm => '您要刪除該群組嗎？';

  @override
  String get group_deletedSuccess => '群組刪除成功';

  @override
  String get group_download => '下載';

  @override
  String get group_downloadChannelDescription => '下載二維碼時發出通知';

  @override
  String get group_downloadChannelName => '下載通知';

  @override
  String get group_enableLocationToJoin => '請啟用定位服務才能加入群組。';

  @override
  String get group_exitGroup => '退出組';

  @override
  String get group_exitGroupConfirm => '您要退出該群組嗎？';

  @override
  String group_exitGroupNamedConfirm(String groupName) {
    return '您確定要退出「$groupName」嗎？您需要一個群組代碼才能重新加入。';
  }

  @override
  String get group_exitedSuccess => '群組退出成功';

  @override
  String get group_goToGroups => '前往群組 →';

  @override
  String get group_groupMessage => '群組留言';

  @override
  String get group_invalidResponseFormat => '格式無效';

  @override
  String get group_joinedJustNow => '剛剛加入';

  @override
  String get group_joinedRecently => '最近的';

  @override
  String get group_leftJustNow => '剛離開';

  @override
  String get group_locationNoLongerShared => '您的位置不再與此群組共享';

  @override
  String get group_locationPermissionToJoin => '加入群組需要位置權限。';

  @override
  String get group_locationShared => '您的位置已與此群組共享';

  @override
  String get group_memberFallbackName => '成員';

  @override
  String group_membersMeta(int count, String when) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 成員 · $when',
      one: '1 名成員 · $when',
    );
    return '$_temp0';
  }

  @override
  String get group_noContactsFound => '未找到聯絡人';

  @override
  String get group_noGroupCode => '沒有可用的團體代碼';

  @override
  String get group_noNewMessages => '您不會收到該群組的新訊息';

  @override
  String get group_noNumber => '沒有號碼';

  @override
  String get group_openGroup => '公開組 →';

  @override
  String get group_other => '其他';

  @override
  String get group_qrSavedBody => '點擊打開您的二維碼';

  @override
  String get group_qrSavedTitle => 'QR 圖碼已儲存';

  @override
  String group_qrShareMessage(String groupCode, String appLink) {
    return '📌 團體代碼：$groupCode\n\n使用二維碼或上面的程式碼立即加入我的群組。\n\n📲 下載應用程式以保持聯繫：\n$appLink';
  }

  @override
  String get group_scanToJoin => '掃描此二維碼即可加入群組';

  @override
  String get group_searchMemberHint => '搜尋會員...';

  @override
  String get group_shareCodeInfo => '分享群組代碼以便其他人可以加入';

  @override
  String get group_shareQr => '分享二維碼';

  @override
  String get group_shareQrToInvite => '分享二維碼邀請會員';

  @override
  String get group_sheetCreatedSubtitle => '你的小組已經準備好了。分享程式碼以便成員可以加入。';

  @override
  String group_sheetCreatedSubtitleNamed(String name) {
    return '$name，您的小組已準備好。分享程式碼以便成員可以加入。';
  }

  @override
  String get group_sheetCreatedTitle => '群組已建立！';

  @override
  String get group_sheetJoinedSubtitle => '歡迎，您現在已經是該群組的成員了。';

  @override
  String group_sheetJoinedSubtitleNamed(String name) {
    return '歡迎$name，您現在是該群組的成員。';
  }

  @override
  String get group_sheetJoinedTitle => '加入成功！';

  @override
  String get group_sheetLeftSubtitle => '您不再是該群組的成員。';

  @override
  String group_sheetLeftSubtitleNamed(String name) {
    return '$name，您不再是該群組的成員。';
  }

  @override
  String get group_sheetLeftTitle => '你離開了群組';

  @override
  String get group_showQrCode => '顯示二維碼';

  @override
  String get group_startConversation => '隨意開始對話';

  @override
  String get group_statusUpdateFailed => '無法更新群組狀態';

  @override
  String get group_teamCode => '團隊程式碼';

  @override
  String get group_teamCodeLabel => '團隊代碼：';

  @override
  String get group_track => '追蹤';

  @override
  String get group_unnamedMember => '未命名會員';

  @override
  String get group_unnamedTrip => '無名旅行';

  @override
  String get group_updateGroupConfirm => '您確定要更新群組詳細資訊嗎？';

  @override
  String get group_updateGroupTitle => '更新群組';

  @override
  String get group_youAreAdmin => '您是該群組的管理員';

  @override
  String get home_actionAllContacts => '所有聯絡人';

  @override
  String get home_actionAudioVideoCall => '音訊視訊通話';

  @override
  String get home_actionChatting => '聊天';

  @override
  String get home_actionSafeZone => '安全區';

  @override
  String get home_actionTracking => '追蹤';

  @override
  String get home_actionWalkieTalkie => '對講機';

  @override
  String get home_active => '積極的';

  @override
  String get home_activeSessions => '活躍會話';

  @override
  String home_activeSessionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 活躍會話',
      one: '1 個活動會話',
    );
    return '$_temp0';
  }

  @override
  String get home_allMembers => '所有會員';

  @override
  String get home_createGroup => '建立群組';

  @override
  String get home_createGroupSubtitle => '建立新群組';

  @override
  String get home_goodToSeeYou => '很高興再次見到您 👋';

  @override
  String home_groupsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 組',
      one: '1組',
    );
    return '$_temp0';
  }

  @override
  String home_helloName(String name) {
    return '你好$name';
  }

  @override
  String get home_inactive => '不活躍';

  @override
  String get home_joinGroup => '加入群組';

  @override
  String get home_joinGroupSubtitle => '加入現有群組';

  @override
  String home_lastSeen(String time) {
    return '最後一次見到 $time';
  }

  @override
  String get home_newThisMonth => '本月新品';

  @override
  String get home_noActivePrivateSessions => '沒有活躍的私人會話';

  @override
  String get home_noGroupsAvailable => '沒有可用的群組';

  @override
  String get home_noGroupsFound => '未找到群組';

  @override
  String get home_noMembersFound => '沒有找到會員';

  @override
  String home_noMembersMatch(String query) {
    return ' $query';
  }

  @override
  String get home_noMembersOnline => '目前沒有會員在線';

  @override
  String get home_noNameGroup => '無名組';

  @override
  String get home_noRecentlyActiveMembers => '最近沒有活躍會員';

  @override
  String get home_onlineNow => '現已上線';

  @override
  String get home_peopleOnline => '人們在線';

  @override
  String get home_peopleOnlineSubtitle => '這些成員現在在應用程式中處於活動狀態並且可以連線。';

  @override
  String get home_privateMode => '私人模式';

  @override
  String get home_privateModeIsOn => '私人模式已開啟';

  @override
  String get home_privateModeOffHint => '當私人模式關閉時，其他人可以看到您的位置。';

  @override
  String get home_privateModeOnHint => '當隱私模式開啟時，其他人無法看到您的位置。';

  @override
  String get home_quickActionsSubtitle => '您需要的一切，一鍵搞定。';

  @override
  String get home_quickActionsTitle => '快速行動';

  @override
  String get home_recentlyOnline => '最近在線';

  @override
  String get home_searchGroupsHint => '搜尋組...';

  @override
  String get home_searchMembersHint => '搜尋會員...';

  @override
  String get home_showLess => '顯示較少';

  @override
  String get home_sortNameAsc => '排序： 名稱 (A-Z)';

  @override
  String get home_sortNameDesc => '排序： 名稱 (Z-A)';

  @override
  String home_startedAt(String time) {
    return '開始於 $time';
  }

  @override
  String get home_statGroups => '團體';

  @override
  String get home_statMembers => '會員';

  @override
  String get home_statNow => '現在';

  @override
  String get home_statTotal => '全部的';

  @override
  String get home_totalMembers => '會員總數';

  @override
  String home_totalMembersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 會員總數',
      one: '共有 1 位會員',
    );
    return '$_temp0';
  }

  @override
  String get home_unableToFetchGroups => '無法取得群組';

  @override
  String get home_unknownMember => '未知會員';

  @override
  String get home_upgradeSubtitle => '為您的團隊解鎖進階功能';

  @override
  String get home_upgradeToPremium => '升級至高級版';

  @override
  String get home_viewPlans => '查看計劃';

  @override
  String get home_walkieExpired => '已到期';

  @override
  String get home_walkieOneHourFree => '1小時免費';

  @override
  String get home_walkieRenew => '更新';

  @override
  String get home_walkieSubscribed => '已訂閱';

  @override
  String get home_youAreInvisible => '你是隱形的';

  @override
  String get home_youAreVisible => '你是可見的';

  @override
  String get http_networkError => '發生錯誤。請再試一次！';

  @override
  String get http_sessionExpired => '會話已過期。請重新登入。';

  @override
  String get http_unexpectedError => '發生意外錯誤。請再試一次。';

  @override
  String get imagePicker_camera => '相機';

  @override
  String get imagePicker_cancel => '取消';

  @override
  String get imagePicker_cropTitle => '裁切影像';

  @override
  String get imagePicker_gallery => '畫廊';

  @override
  String get imagePicker_title => '選擇一個選項';

  @override
  String get intro_realTimeTrackingSubtitle => '立即在地圖上查看朋友、家人或團隊成員的即時位置。';

  @override
  String get intro_realTimeTrackingTitle => '即時追蹤';

  @override
  String get intro_secureSubtitle => '與以下人員分享您的即時位置\n安全地選擇聯絡人\n私下裡。';

  @override
  String get intro_secureTitle => '安全且簡單';

  @override
  String get intro_skip => '跳過';

  @override
  String get intro_walkieSubtitle => '無訊號。沒問題。住宿\n任何地方都可以連接。';

  @override
  String get intro_walkieTitle => '對講機\n特徵';

  @override
  String get legal_dpaSubtitle => '我們如何處理客戶資料';

  @override
  String get legal_dpaTitle => '資料處理協議';

  @override
  String get legal_draftNotice => '這些文件為草稿，可能會有變動。';

  @override
  String get legal_emptyDocument => '此文件暫時無法使用。';

  @override
  String get legal_enterpriseSubtitle => '適用於企業客戶';

  @override
  String get legal_enterpriseTitle => '企業服務協議';

  @override
  String get legal_loadError => '無法開啟此文件。';

  @override
  String get legal_menuSubtitle => '政策與協議';

  @override
  String get legal_privacySubtitle => '我們如何收集和使用您的資料';

  @override
  String get legal_privacyTitle => '隱私權政策';

  @override
  String get legal_retentionSubtitle => '我們保留資料的時間';

  @override
  String get legal_retentionTitle => '資料保留與刪除政策';

  @override
  String get legal_securitySubtitle => '我們如何保護資料';

  @override
  String get legal_securityTitle => '資料保護與資訊安全政策';

  @override
  String get legal_termsSubtitle => 'FG Tracker 使用規則';

  @override
  String get legal_termsTitle => '條款及條件（EULA）';

  @override
  String get legal_title => '法律資訊';

  @override
  String login_dataSecure(String percent) {
    return '您的資料 $percent 安全';
  }

  @override
  String get login_enterMobileNumber => '輸入手機號碼';

  @override
  String get media_cannotOpen => '打不開';

  @override
  String get media_documentNotFound => '未找到文檔';

  @override
  String get media_invalidLink => '連結無效';

  @override
  String get media_noDocuments => '沒有找到文件';

  @override
  String get media_noLinks => '沒有找到連結';

  @override
  String get media_noMedia => '未找到媒體';

  @override
  String get media_tabDocs => '文件';

  @override
  String media_tabDocsCount(int count) {
    return '文檔 ($count)';
  }

  @override
  String get media_tabLinks => '連結';

  @override
  String media_tabLinksCount(int count) {
    return '連結 ($count)';
  }

  @override
  String get media_tabMedia => '媒體';

  @override
  String media_tabMediaCount(int count) {
    return '媒體 ($count)';
  }

  @override
  String get media_title => '媒體、連結和文檔';

  @override
  String get media_videoNotFound => '找不到視頻';

  @override
  String get menu_contactUsSubtitle => '了解更多關於我們的信息';

  @override
  String get menu_editProfile => '編輯個人資料';

  @override
  String get menu_editProfileSubtitle => '更新您的訊息';

  @override
  String get menu_followUsOn => '關注我們';

  @override
  String get menu_logOut => '退出';

  @override
  String get menu_logOutConfirmMessage => '您真的要退出嗎？';

  @override
  String get menu_logOutSubtitle => '從應用程式退出';

  @override
  String get menu_profileImageUpdateFailed => '更新個人資料圖片失敗';

  @override
  String get menu_profileImageUpdated => '個人資料圖片更新成功';

  @override
  String get msgInfo_deliveredTo => '已送達';

  @override
  String get msgInfo_readBy => '已讀';

  @override
  String msgInfo_remainingCount(int count) {
    return '還剩 $count 人';
  }

  @override
  String get notif_accept => '接受';

  @override
  String get notif_channelHighImportanceDesc => '高重要性通知的預設管道';

  @override
  String get notif_channelHighImportanceName => '高重要性通知';

  @override
  String get notif_channelWalkieAudioDesc => '保持即時語音通訊和背景麥克風捕獲';

  @override
  String get notif_channelWalkieAudioName => '對講機現場音頻';

  @override
  String get notif_channelWalkieCallsDesc => '對講機來電';

  @override
  String get notif_channelWalkieCallsName => '對講機通話';

  @override
  String get notif_channelWalkieDesc => '群組對講通話和語音更新';

  @override
  String get notif_channelWalkieLiveDesc => '活動對講機頻道的通知';

  @override
  String get notif_channelWalkieLiveName => '對講機直播頻道';

  @override
  String get notif_channelWalkieName => '對講機';

  @override
  String notif_connectedIn(String group) {
    return '連接至 $group • 即時音訊串流';
  }

  @override
  String get notif_goToWalkie => '轉到對講機螢幕';

  @override
  String get notif_incomingWalkieTitle => '傳入對講機';

  @override
  String notif_isTalking(String name) {
    return '$name 正在說話';
  }

  @override
  String get notif_leave => '離開';

  @override
  String get notif_openWalkie => '打開對講機';

  @override
  String get notif_reject => '拒絕';

  @override
  String notif_stoppedTalking(String name) {
    return '$name 停止說話';
  }

  @override
  String get notif_walkieActiveConversation => '主動對講機通話';

  @override
  String get notif_walkieActiveTitle => '對講機活動';

  @override
  String notif_wantsToTalk(String name) {
    return '$name 想說話';
  }

  @override
  String get notifications_clearAll => '清除所有通知';

  @override
  String get notifications_clearedSuccess => '所有通知已成功清除';

  @override
  String get notifications_emptySubtitle => '您目前沒有新的警報。';

  @override
  String get notifications_emptyTitle => '還沒有通知';

  @override
  String get notifications_filterAll => '全部';

  @override
  String get notifications_filterCalls => '通話';

  @override
  String get notifications_filterChats => '聊天記錄';

  @override
  String get notifications_filterUnread => '未讀';

  @override
  String get notifications_loadingDetails => '正在加載通知詳細信息';

  @override
  String get notifications_recentCalls => '最近通話';

  @override
  String get notifications_title => '通知';

  @override
  String get otpCharges_chargedNotice =>
      '從現在開始，您的號碼每次登入 OTP 都會收費。重新發送 OTP 是免費的（最多嘗試 3 次）。';

  @override
  String get otpCharges_chargesApplyTo => '收費適用於';

  @override
  String get otpCharges_eachOtpCosts => '每個 OTP 成本';

  @override
  String otpCharges_eachOtpCostsSpoken(String amount) {
    return '每 OTP 成本 $amount';
  }

  @override
  String otpCharges_eachOtpCostsSpokenGst(String amount, String percent) {
    return ' $amount $percent';
  }

  @override
  String get otpCharges_firstLoginFree => '您的首次登入是免費的。';

  @override
  String get otpCharges_freeBody => '發送至此號碼的登入 OTP 不收費。';

  @override
  String get otpCharges_freeTitle => '您的號碼的 OTP 是免費的';

  @override
  String otpCharges_gstTitle(String percent) {
    return '商品及服務稅 ($percent%)';
  }

  @override
  String otpCharges_includingGst(String percent) {
    return '包括 $percent% 商品及服務稅';
  }

  @override
  String otpCharges_includingTax(String percent) {
    return '包括 $percent% 稅';
  }

  @override
  String get otpCharges_noInternet => '沒有網路連線。檢查您的網路並重試。';

  @override
  String get otpCharges_otpCharge => '一次性密碼費用';

  @override
  String otpCharges_pay(String amount) {
    return '支付$amount';
  }

  @override
  String get otpCharges_paymentCancelled => '付款已取消。您取消了付款。沒有扣錢。';

  @override
  String get otpCharges_paymentFailed => '付款失敗。若已扣款，將在 5-7 個工作天內退還。';

  @override
  String otpCharges_paymentPausedButton(String amount) {
    return '付款已暫停 ($amount)';
  }

  @override
  String get otpCharges_paymentReceived => '付款已收到。您的 OTP 可能需要一些時間才能到達。';

  @override
  String get otpCharges_paymentStartFailed => '無法開始付款。請再試一次。';

  @override
  String get otpCharges_paymentsPaused => '管理員暫時暫停 OTP 付款。點擊下方了解詳情。';

  @override
  String get otpCharges_paymentsUnavailable => 'OTP 付款暫時無法使用。請稍後重試。';

  @override
  String get otpCharges_sessionExpired => '會話已過期。請重新開始。';

  @override
  String get otpCharges_title => '一次性密碼費用';

  @override
  String get otpCharges_totalPerOtp => '每個 OTP 總計';

  @override
  String get otpCharges_tryAgainMoment => '出了點問題。請稍後重試。';

  @override
  String get otpCharges_unknownBody =>
      '印度號碼的登入 OTP 是免費的。對於其他國家/地區，準確的價格會在您登入付款之前顯示。';

  @override
  String get otpCharges_unknownTitle => 'OTP 費用取決於您所在的國家/地區';

  @override
  String get otpCharges_updateApp => '付款無法開始。請更新應用程式並重試。';

  @override
  String otpCharges_vatTitle(String percent) {
    return '增值稅/稅 ($percent%)';
  }

  @override
  String get otpCharges_verificationFailed => '付款驗證失敗。若已扣款，將在 5-7 個工作天內退還。';

  @override
  String get otpCharges_yourNumber => '您的號碼';

  @override
  String get package_bannerAdsBadge => '可用';

  @override
  String get package_bannerAdsHighlight1 => '固定 7 個展示位（按日期與版位）';

  @override
  String get package_bannerAdsHighlight2 => '即時檔期可用性';

  @override
  String get package_bannerAdsHighlight3 => '展示與點擊數據分析';

  @override
  String get package_bannerAdsTagline => '在首頁輪播圖第 1–7 頁推廣您的業務';

  @override
  String get package_bannerAdsTitle => '付費橫幅廣告';

  @override
  String get package_noPackages => '目前沒有可用的軟體包。';

  @override
  String package_plansComingSoon(String title) {
    return '$title 計畫即將推出';
  }

  @override
  String get package_subtitle => '選擇一個模組以查看其計劃';

  @override
  String get package_title => '套餐及定價';

  @override
  String get package_viewPlans => '查看計劃';

  @override
  String get perm_alwaysLocationBody =>
      '若要在背景即時追蹤您的群組，請在應用程式設定中將位置存取權限設定為「始終允許」。';

  @override
  String get perm_alwaysLocationTitle => '啟用“始終”位置權限';

  @override
  String get perm_chooseAllowAllTime => '請在即將出現的彈出視窗中選擇“始終允許”。';

  @override
  String get perm_collectsLocationBody =>
      '該應用程式收集位置數據，以確保工作順利進行並提供高效的跟踪，即使應用程式關閉或未使用時也是如此。';

  @override
  String get perm_enableDeviceGpsBody => '請啟用您裝置的 GPS（Google 位置）。';

  @override
  String get perm_enableGpsTitle => '啟用 GPS';

  @override
  String get perm_exitBody => '您想退出應用程式嗎？';

  @override
  String get perm_exitTitle => '你確定嗎？';

  @override
  String get perm_gpsRequiredBody => '需要 GPS 來即時追蹤您的團隊。';

  @override
  String get perm_locationTitle => '位置許可';

  @override
  String get perm_trackingPermissionBody => 'FG 合作夥伴應用程式需要您的許可才能在您登入時追蹤位置。';

  @override
  String get permission_allowAllTheTime => '允許所有時間';

  @override
  String get permission_allowLocation => '允許位置';

  @override
  String get permission_allowLocationFirst => '請先允許位置。';

  @override
  String permission_allowNamed(String permission) {
    return '允許 $permission';
  }

  @override
  String get permission_allowNotifications => '允許通知';

  @override
  String get permission_appPermissionsSubtitle => '查看所需的權限。';

  @override
  String get permission_appPermissionsTitle => '應用程式權限';

  @override
  String get permission_badgeGranted => '的確';

  @override
  String get permission_badgeOptional => '選修的';

  @override
  String get permission_badgeRecommended => '受到推崇的';

  @override
  String get permission_badgeRequired => '必需的';

  @override
  String get permission_camera => '相機';

  @override
  String get permission_cameraDescription => '由捕捉照片或影片的應用程式功能使用。';

  @override
  String get permission_cameraSettingsMessage => '拍攝照片和影片需要相機許可。請從應用程式設定中啟用它。';

  @override
  String get permission_cameraWhy => '允許您拍攝支援的個人資料、聊天和其他應用程式功能的照片和影片。';

  @override
  String get permission_contacts => '聯絡方式';

  @override
  String get permission_contactsDescription => '用於發現或選擇聯絡人以獲得與聯絡人相關的應用程式功能。';

  @override
  String get permission_contactsSettingsMessage =>
      '需要聯絡人權限才能尋找和選擇聯絡人。請從應用程式設定中啟用它。';

  @override
  String get permission_contactsWhy => '在使用受支援的聯絡人相關功能時協助您尋找並選擇聯絡人。';

  @override
  String get permission_gateCheckFailed => '我們無法檢查您的權限。請再試一次。';

  @override
  String get permission_gateSubtitle =>
      'FG Tracker 需要這些權限來接收呼叫和警報以及運行考勤、即時追蹤和安全區。';

  @override
  String get permission_gateTitle => '所需權限';

  @override
  String get permission_genericSettingsMessage => '需要此許可。請從應用程式設定中啟用它。';

  @override
  String get permission_iosLocationServicesOff =>
      '定位服務已關閉。開啟「設定」→「隱私與安全」→「位置服務」並將其打開，然後返回。';

  @override
  String get permission_location => '地點';

  @override
  String get permission_locationAndNotificationRequired => '需要位置和通知權限才能繼續。';

  @override
  String get permission_locationAndNotificationsRequiredHint => '需要位置和通知才能繼續。';

  @override
  String get permission_locationDescription => '出勤、即時追蹤和安全區所需 - 包括當應用程式位於背景時。';

  @override
  String get permission_locationRequiredToContinue => '需要位置許可才能繼續。';

  @override
  String get permission_locationStatusApproximate => '僅允許大致位置。需要精確。';

  @override
  String get permission_locationStatusBlocked => '位置被封鎖。從“設定”中啟用它。';

  @override
  String get permission_locationStatusDone => '始終允許 · 精確 · GPS 開啟';

  @override
  String get permission_locationStatusGpsOff => '設備定位 (GPS) 已關閉。';

  @override
  String get permission_locationStatusNeedAlways => '需要「允許所有時間」。';

  @override
  String get permission_locationStatusNotAllowed => '尚未允許位置許可。';

  @override
  String get permission_locationWhyExtra => '請選擇“始終允許”並保持精確位置開啟。';

  @override
  String get permission_logout => '退出';

  @override
  String get permission_microphone => '麥克風/音訊';

  @override
  String get permission_microphoneDescription => '用於語音、對講機和通話功能（如果適用）。';

  @override
  String get permission_microphoneSettingsMessage =>
      '语音、对讲机和通话需要麦克风许可。請從應用程式設定中啟用它。';

  @override
  String get permission_microphoneWhy => '使用這些功能時允許語音通訊、對講機傳輸和通話。';

  @override
  String permission_notGrantedNamed(String permission) {
    return '未授予 $permission 權限。請再試一次。';
  }

  @override
  String get permission_notificationRequiredToContinue => '需要通知許可才能繼續。';

  @override
  String get permission_notificationSettingsText =>
      'FG Tracker 的通知已關閉。開啟設定 → 通知並允許它們。';

  @override
  String get permission_notificationStatusBlocked => '通知被阻止。從“設定”中啟用它們。';

  @override
  String get permission_notificationStatusDone => '允許';

  @override
  String get permission_notificationStatusNotAllowed => '尚未允許通知權限。';

  @override
  String get permission_notifications => '通知';

  @override
  String get permission_notificationsDescription => '需要接收來電、聊天訊息和出勤/安全區警報。';

  @override
  String get permission_notificationsWhyExtra => '如果沒有此權限，來電無法響鈴。';

  @override
  String get permission_openSettings => '開啟設定';

  @override
  String get permission_preciseLocation => '精確定位';

  @override
  String get permission_pushNotifications => '推播通知';

  @override
  String get permission_reasonLocation => '出勤、即時追蹤和安全區警報需要位置。';

  @override
  String get permission_reasonLocationAlways =>
      '選擇“始終允許”，以便當應用程式在背景時即時追蹤和安全區繼續工作。';

  @override
  String get permission_reasonNotification => '需要通知來接收來電、聊天訊息、出勤和安全區警報。';

  @override
  String get permission_reasonPrecise => '準確的出勤、即時追蹤和安全區域警報需要精確的位置。';

  @override
  String get permission_required => '需要許可';

  @override
  String get permission_selectAllowAllTheTime => '請選擇“始終允許”以繼續。';

  @override
  String get permission_settingsAndroidAlways => '開啟設定→權限→位置並選擇「始終允許」。';

  @override
  String get permission_settingsAndroidBlocked =>
      'FG Tracker 的位置存取被封鎖。開啟設定→權限→位置並選擇「始終允許」。';

  @override
  String get permission_settingsAndroidPrecise => '開啟設定→權限→位置並開啟「使用精確位置」。';

  @override
  String get permission_settingsIosAlways => '開啟“設定”→“位置”並選擇“始終”。';

  @override
  String get permission_settingsIosBlocked =>
      'FG Tracker 的位置存取已關閉。開啟“設定”→“位置”並選擇“始終”。';

  @override
  String get permission_settingsIosPrecise => '開啟“設定”→“位置”，然後開啟“精確位置”。';

  @override
  String get permission_skipAndContinue => '跳過並繼續';

  @override
  String get permission_turnOnLocation => '打開位置';

  @override
  String get permission_turnOnPreciseLocation => '開啟精確定位';

  @override
  String get permission_unableToRequest => '無法請求許可。';

  @override
  String get permission_whyWeNeedThis => '為什麼我們需要這個？';

  @override
  String pkg_goToModule(String title) {
    return '前往 $title';
  }

  @override
  String get pkg_whatYouGet => '包含權益';

  @override
  String get registration_contactNumberHint => '輸入聯絡電話';

  @override
  String get registration_contactNumberLabel => '聯絡電話';

  @override
  String get registration_doneButton => '完畢';

  @override
  String get registration_emailHint => '輸入電子郵件地址';

  @override
  String get registration_emailLabel => '電子郵件';

  @override
  String get registration_genderFemale => '女性';

  @override
  String get registration_genderLabel => '選擇性別';

  @override
  String get registration_genderMale => '男性';

  @override
  String get registration_genderOther => '其他';

  @override
  String get registration_selectGenderError => '請選擇您的性別';

  @override
  String get registration_userNameHint => '輸入使用者名稱';

  @override
  String get registration_userNameLabel => '使用者名稱';

  @override
  String get repo_allCallsCleared => '所有通話記錄已成功清除';

  @override
  String get repo_callDeleted => '通話記錄刪除成功';

  @override
  String get repo_invalidResponse => '回應格式無效';

  @override
  String get repo_loadLocationsFailed => '無法載入群組位置';

  @override
  String get repo_pkgConflict => '該計劃已啟動或付款正在進行中。';

  @override
  String get repo_pkgNotFound => '目前無法提供計劃。請稍後重試。';

  @override
  String get repo_pkgOffline => '沒有網路連線。檢查您的網路並重試。';

  @override
  String get repo_pkgSessionExpired => '您的會話已過期。請重新登入。';

  @override
  String get repo_pkgTimeout => '伺服器回應時間過長。請再試一次。';

  @override
  String get repo_selectedCallsDeleted => '所選通話已成功刪除';

  @override
  String get repo_unnamedGroup => '未命名團體';

  @override
  String safeRoute_activatedSummary(
      String target, String route, String deviation) {
    return '$target • $route • 允許偏離 $deviation';
  }

  @override
  String get safeRoute_activatedTitle => '安全路線已啟用';

  @override
  String safeRoute_activeDetails(String distance, String deviation) {
    return '總距離：$distance • 允許偏差：$deviation';
  }

  @override
  String get safeRoute_activeTitle => '主動安全路線';

  @override
  String get safeRoute_alertSettingsDesc => '管理安全路線警報、偏差限制和通知首選項。';

  @override
  String get safeRoute_alertSheetDesc => '當團隊成員偏離安全路線時即時警報';

  @override
  String get safeRoute_alertTitle => '安全路線警報';

  @override
  String get safeRoute_allowedCorridor => '沿路線的允許走廊';

  @override
  String get safeRoute_allowedDeviation => '允許偏離';

  @override
  String get safeRoute_appBarSubtitle => '為您的團隊成員設定安全路線。';

  @override
  String get safeRoute_best => '最佳';

  @override
  String get safeRoute_clear => '清除';

  @override
  String safeRoute_corridorAlertDesc(String deviation) {
    return '如果成員偏離所選路線超過 $deviation，系統將發送警報。';
  }

  @override
  String get safeRoute_createSubtitle => '4步引導式路線設定';

  @override
  String get safeRoute_createTitle => '建立安全路線';

  @override
  String get safeRoute_destination => '目的地';

  @override
  String get safeRoute_deviated => '偏離安全路線';

  @override
  String safeRoute_deviationAlertNote(String distance) {
    return '如果會員偏離安全路線超過$distance，則會觸發警報。';
  }

  @override
  String safeRoute_deviationAt(String place, String distance) {
    return '$place（偏差：$distance）';
  }

  @override
  String get safeRoute_deviationLimit => '偏差極限';

  @override
  String get safeRoute_deviationSubtitle => '設定允許偏離所選路線的程度。';

  @override
  String get safeRoute_distance => '距離';

  @override
  String safeRoute_distanceEta(String distance, int minutes) {
    return '$distance 公里 • $minutes 分鐘';
  }

  @override
  String get safeRoute_edit => '編輯安全路線';

  @override
  String get safeRoute_end => '結尾';

  @override
  String safeRoute_estTime(int minutes) {
    return '預計。時間：$minutes 分鐘';
  }

  @override
  String safeRoute_failedToLoad(String error) {
    return '載入失敗：$error';
  }

  @override
  String get safeRoute_featureDesc => '為您的團隊成員設定預定義路線。如果有人偏離安全路線，則會收到警報。';

  @override
  String get safeRoute_findingBestRoutes => '正在搜尋最佳路線...';

  @override
  String get safeRoute_fitRoute => '適配路線';

  @override
  String get safeRoute_group => '群組';

  @override
  String safeRoute_groupWithCount(String group, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 成員',
      one: '1 名會員',
    );
    return '$group ($_temp0)';
  }

  @override
  String get safeRoute_helpDeviationBody => '設置成員可以遠離所選路線的允許距離。如果超出此限制，您將收到警報。';

  @override
  String get safeRoute_helpDeviationTitle => '什麼是偏差極限？';

  @override
  String get safeRoute_helpHowBody => '選擇成員，選擇起點和目的地位置，選擇最佳路線並設定偏差限制。';

  @override
  String get safeRoute_helpHowTitle => '如何打造安全路線？';

  @override
  String get safeRoute_helpTitle => '安全路線幫助';

  @override
  String get safeRoute_helpWhatBody => '設定起點和目的地，為您的團隊成員建立安全的旅行路線。';

  @override
  String get safeRoute_helpWhatTitle => '什麼是安全路線？';

  @override
  String get safeRoute_hide => '隱藏';

  @override
  String get safeRoute_livePreviewSummaryCaps => '即時預覽摘要';

  @override
  String safeRoute_memberDeviated(String name) {
    return '$name 已偏離安全路線';
  }

  @override
  String get safeRoute_modeBike => '機車';

  @override
  String get safeRoute_modeCustom => '自訂';

  @override
  String get safeRoute_modeCycling => '騎行';

  @override
  String get safeRoute_modeDriving => '開車';

  @override
  String get safeRoute_modeWalking => '步行';

  @override
  String get safeRoute_noAdminGroups => '找不到管理的群組。請先建立群組。';

  @override
  String get safeRoute_noMembersFound => '找不到成員。';

  @override
  String get safeRoute_recommended => '受到推崇的';

  @override
  String safeRoute_recommendedRoute(String name) {
    return '$name（建議）';
  }

  @override
  String safeRoute_routeFor(String name) {
    return '路線 ($name)';
  }

  @override
  String get safeRoute_saveActivate => '保存並啟動安全路線';

  @override
  String get safeRoute_saveActivateGroup => '保存並啟動團體安全路線';

  @override
  String get safeRoute_saving => '正在儲存...';

  @override
  String get safeRoute_searchPlaceEmpty => '按地區、城市、省份、國家或郵遞區號搜尋';

  @override
  String get safeRoute_searchPlaceHint => '搜尋地區、城市、省份、國家或郵遞區號...';

  @override
  String get safeRoute_selectDestination => '選擇目的地';

  @override
  String get safeRoute_selectGroupCaps => '選擇路線的群組';

  @override
  String get safeRoute_selectGroupMsg => '請選擇您擔任管理員的群組。';

  @override
  String get safeRoute_selectGroupTitle => '選擇群組';

  @override
  String get safeRoute_selectMemberCaps => '選擇路線的成員';

  @override
  String get safeRoute_selectMemberMsg => '請選擇要監控的成員。';

  @override
  String get safeRoute_selectMemberTitle => '選擇成員';

  @override
  String safeRoute_selectMembersInGroupCaps(int count) {
    return '選擇群組成員（已選 $count 人）';
  }

  @override
  String get safeRoute_selectRoute => '選擇路線';

  @override
  String get safeRoute_selectStartLocation => '選擇起點';

  @override
  String get safeRoute_selectedRoute => '所選路線';

  @override
  String get safeRoute_setRoutesSubtitle => '為所有團體成員建立和管理安全路線。';

  @override
  String get safeRoute_single => '個人';

  @override
  String get safeRoute_singleUser => '單一使用者';

  @override
  String get safeRoute_start => '開始';

  @override
  String get safeRoute_startLocation => '起始位置';

  @override
  String get safeRoute_step2Of4 => '第 2 步（共 4 步）';

  @override
  String get safeRoute_stepAction => '操作';

  @override
  String get safeRoute_stepCorridor => '走廊';

  @override
  String safeRoute_stepDeviation(int step) {
    return '$step。設定偏差限制';
  }

  @override
  String safeRoute_stepPreviewApply(int step) {
    return '$step。預覽並應用';
  }

  @override
  String safeRoute_stepPreviewRoute(int step) {
    return '$step。預覽路線';
  }

  @override
  String get safeRoute_stepRoute => '路線';

  @override
  String safeRoute_stepSelectRoute(int step) {
    return '$step。選擇路線';
  }

  @override
  String safeRoute_stepSetRoutesForMembers(int step) {
    return '$step。為會員設定路線';
  }

  @override
  String safeRoute_stepStartDest(int step) {
    return '$step。設定起點和目的地';
  }

  @override
  String get safeRoute_stepTarget => '目標';

  @override
  String get safeRoute_subtitle => '路由保護';

  @override
  String get safeRoute_summaryAlertTrigger => '警報觸發器';

  @override
  String get safeRoute_summaryAlertTriggerDesc => '成員偏離路線時通知管理員';

  @override
  String get safeRoute_summaryMode => '模式';

  @override
  String safeRoute_summaryModeValue(String mode, String distance, int minutes) {
    return '$mode • $distance 公里 • $minutes 分鐘';
  }

  @override
  String get safeRoute_summaryRoute => '路線';

  @override
  String get safeRoute_summaryTarget => '目標';

  @override
  String safeRoute_summaryTargetValue(String type, String target) {
    return '$type：$target';
  }

  @override
  String safeRoute_tapMapWaypoints(int count) {
    return '點擊地圖新增途經點 ($count)';
  }

  @override
  String get safeRoute_tapToSelectDestination => '點擊選擇目的地';

  @override
  String get safeRoute_tapToSelectGroupMembers => '點擊選擇並在下方選擇成員';

  @override
  String get safeRoute_tapToSelectStart => '點擊選擇起點';

  @override
  String get safeRoute_title => '安全路線';

  @override
  String get safeRoute_undo => '復原';

  @override
  String get safeRoute_useCurrentLocation => '使用目前位置';

  @override
  String get safeRoute_zoomIn => '放大';

  @override
  String get safeRoute_zoomOut => '縮小';

  @override
  String safeZone_activatedStatusMsg(String name) {
    return '$name 已啟用。';
  }

  @override
  String get safeZone_activatedTitle => '安全區已啟用';

  @override
  String get safeZone_activeAlways247 => '24/7 全天候生效（始終）';

  @override
  String safeZone_activeDetails(String radius, String center) {
    return '半徑：$radius • 中心：$center';
  }

  @override
  String get safeZone_activeDuringHours => '於選定時段內生效';

  @override
  String get safeZone_activePreview => '活動（預覽）';

  @override
  String get safeZone_activeTimeSchedule => '生效時間排程';

  @override
  String get safeZone_activeTitle => '主動安全區';

  @override
  String get safeZone_alertSettingsDesc => '管理安全區、警報距離和通知首選項';

  @override
  String get safeZone_alertSheetDesc => '團隊成員離開安全區時即時警報';

  @override
  String get safeZone_alertTitle => '安全區警報';

  @override
  String safeZone_allMonitored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '所有 $count 成员都将受到监控\n在這個安全區內。',
      one: '1 名成員將受到監控\n在這個安全區內。',
    );
    return '$_temp0';
  }

  @override
  String get safeZone_alwaysActive247 => '24/7 全天候生效';

  @override
  String get safeZone_appBarSubtitle => '定義一個安全區域。如果有人\n走出安全區。';

  @override
  String safeZone_appliedToGroup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此安全區將套用於所選群組中的所有 $count 成員。',
      one: '此安全區將應用於所選群組中的 1 名成員。',
    );
    return '$_temp0';
  }

  @override
  String get safeZone_areaProtection => '安全區（區域防護）';

  @override
  String safeZone_assignedBy(String admin) {
    return '由 $admin 指派的安全區';
  }

  @override
  String get safeZone_assignedYou => '為您指派了一個安全區';

  @override
  String get safeZone_badgeCaps => '安全區';

  @override
  String get safeZone_centerDragTitle => '區域中心（拖動移動）';

  @override
  String get safeZone_changeLocationLabel => '變更位置';

  @override
  String get safeZone_circle => '圓形';

  @override
  String safeZone_circleRadius(String radius) {
    return '圓形（$radius）';
  }

  @override
  String safeZone_circleSummary(String radius) {
    return '圓形 • $radius';
  }

  @override
  String safeZone_cornerDragTitle(int number) {
    return '頂點 $number（拖動移動）';
  }

  @override
  String safeZone_cornerLabel(int number) {
    return '頂點 $number';
  }

  @override
  String get safeZone_createTitle => '建立安全區';

  @override
  String get safeZone_current => '目前';

  @override
  String safeZone_deleteConfirmMsg(String name) {
    return '確定要刪除「$name」嗎？即時監控將立即停止。';
  }

  @override
  String get safeZone_deleteTitle => '刪除安全區？';

  @override
  String safeZone_deletedMsg(String name) {
    return '$name 已刪除。';
  }

  @override
  String get safeZone_deletedTitle => '安全區已刪除';

  @override
  String get safeZone_dragPinToMove => '• 拖動圖釘以移動';

  @override
  String get safeZone_edit => '編輯安全區';

  @override
  String safeZone_endTimeValue(String time) {
    return '結束 $time';
  }

  @override
  String get safeZone_errorTitle => '安全區錯誤';

  @override
  String get safeZone_exited => '退出安全區';

  @override
  String get safeZone_featureCirclePolygonDesc =>
      '繪製 50 公尺以上的圓形區域或自訂多邊形範圍，並支援選用的生效時間排程。';

  @override
  String get safeZone_featureCirclePolygonTitle => '安全區（圓形與多邊形）';

  @override
  String get safeZone_featureDesc => '為您的團隊定義一個安全的地理區域。如果有人走出安全區，您會立即收到警報。';

  @override
  String get safeZone_helpHowBody => '選擇一個成員，在地圖上選擇一個位置並設定半徑。';

  @override
  String get safeZone_helpHowTitle => '如何建立安全區？';

  @override
  String get safeZone_helpRadiusBody => '根據需要設定區域半徑（500 m、1 km、2 km 或 5 km）。';

  @override
  String get safeZone_helpRadiusTitle => '什麼是安全區半徑？';

  @override
  String get safeZone_helpTitle => '安全區幫助';

  @override
  String get safeZone_helpWhatBody => '在地圖上設定特定區域，如果成員走出安全區域，則會收到警報。';

  @override
  String get safeZone_helpWhatTitle => '什麼是安全區？';

  @override
  String get safeZone_liveAlert => '安全區即時警報';

  @override
  String get safeZone_locationErrorTitle => '定位錯誤';

  @override
  String get safeZone_locationPermissionMessage => '請允許存取位置資訊以使用您的目前位置。';

  @override
  String safeZone_memberLeft(String name) {
    return '$name 已離開安全區';
  }

  @override
  String get safeZone_membersMonitored => '成員將在該安全區內受到監控。';

  @override
  String get safeZone_monitoringCaps => '監控中';

  @override
  String safeZone_nearOutsideZone(String place, String zone) {
    return '$place 附近（$zone 以外）';
  }

  @override
  String get safeZone_noMembersRefresh => '找不到成員。下拉重新整理或檢查您的群組。';

  @override
  String get safeZone_noneForFilter => '此篩選條件下找不到安全區。';

  @override
  String safeZone_outsideZone(String place, String zone) {
    return '$place（$zone 之外）';
  }

  @override
  String safeZone_pausedStatusMsg(String name) {
    return '$name 已暫停。';
  }

  @override
  String get safeZone_polygon => '多邊形';

  @override
  String get safeZone_polygonBoundaryTitle => '多邊形邊界';

  @override
  String safeZone_polygonCorners(int count) {
    return '多邊形（$count 個頂點）';
  }

  @override
  String safeZone_polygonCornersSummary(int count) {
    return '多邊形 • $count 個頂點';
  }

  @override
  String safeZone_polygonCount(int count) {
    return '多邊形（$count）';
  }

  @override
  String get safeZone_polygonIncompleteMessage => '請在地圖上至少點擊 3 個角以使用多邊形模式。';

  @override
  String get safeZone_polygonIncompleteTitle => '多邊形不完整';

  @override
  String get safeZone_polygonMinCornersMsg => '請在地圖上至少點擊 3 個頂點。';

  @override
  String safeZone_polygonPts(int count) {
    return '多邊形（$count 個點）';
  }

  @override
  String get safeZone_radiusMetersLabel => '半徑（公尺）';

  @override
  String get safeZone_saveActivate => '保存並啟動安全區';

  @override
  String get safeZone_saveActivateGroup => '保存並啟動群組安全區';

  @override
  String get safeZone_scheduleEnabledLabel => '已啟用排程';

  @override
  String get safeZone_scheduleOptionalHint => '選填。關閉則保持該區域 24/7 全天候生效。';

  @override
  String get safeZone_searchAddressHint => '搜尋地區、地址、城市或郵遞區號...';

  @override
  String get safeZone_searchAreaHint => '搜尋地區、城市或郵遞區號';

  @override
  String get safeZone_searchLocation => '搜尋位置...';

  @override
  String get safeZone_selectGroupAdminError => '儲存前請選擇一個您擔任管理員的群組。';

  @override
  String get safeZone_selectGroupCaps => '選擇群組';

  @override
  String get safeZone_selectMemberCaps => '選擇成員';

  @override
  String get safeZone_setZone => '設定區域';

  @override
  String safeZone_startTimeValue(String time) {
    return '開始 $time';
  }

  @override
  String get safeZone_statusInside => '在安全區內';

  @override
  String get safeZone_statusLabel => '地位：';

  @override
  String get safeZone_statusOutside => '在安全區外';

  @override
  String safeZone_stepPreview(int step) {
    return '$step。預覽安全區';
  }

  @override
  String safeZone_stepRadius(int step) {
    return '$step。設定安全區半徑';
  }

  @override
  String get safeZone_stepReview => '檢視';

  @override
  String get safeZone_stepSchedule => '排程';

  @override
  String safeZone_stepSelectLocation(int step) {
    return '$step。在地圖上選擇位置';
  }

  @override
  String get safeZone_stepZone => '區域';

  @override
  String get safeZone_subtitle => '區域保護';

  @override
  String get safeZone_summaryAlertTriggerDesc => '成員離開區域時通知管理員';

  @override
  String get safeZone_summaryBoundary => '邊界';

  @override
  String get safeZone_summaryLocation => '位置';

  @override
  String safeZone_tabZonesCount(int count) {
    return '區域 ($count)';
  }

  @override
  String get safeZone_tapMapAddCorners => '點擊地圖新增頂點 • 拖動標記以移動';

  @override
  String get safeZone_title => '安全區';

  @override
  String safeZone_totalMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '共有 $count 名成員',
      one: '共有 1 位會員',
    );
    return '$_temp0';
  }

  @override
  String get safeZone_updatedSuccessMsg => '安全區更新成功。';

  @override
  String get safeZone_updatedTitle => '安全區已更新';

  @override
  String get safeZone_zoneActiveLabel => '區域已啟用';

  @override
  String get safeZone_zoneDetailsCaps => '區域詳情';

  @override
  String get safeZone_zoneNameHint => '例如：台北辦公室、家';

  @override
  String get safeZone_zoneNameLabel => '區域名稱';

  @override
  String get safeZone_zoneNameOptional => '區域名稱（選填）';

  @override
  String get safeZone_zoneRadius => '區域半徑';

  @override
  String get safety_accept => '接受';

  @override
  String get safety_acceptedTitle => '已接受';

  @override
  String safety_acceptedTrackingMsg(String name) {
    return '已啟用「$name」的即時追蹤。';
  }

  @override
  String get safety_activating => '正在啟用...';

  @override
  String get safety_activatingTrial => '正在啟用 7 天免費試用...';

  @override
  String get safety_active => '積極的';

  @override
  String safety_activeDaysLeft(int days) {
    return '生效中（剩餘 $days 天）';
  }

  @override
  String get safety_admin => '管理員';

  @override
  String get safety_alertSettings => '警報設定';

  @override
  String get safety_alerts => '警報';

  @override
  String get safety_alertsDesc => '需要立即關注';

  @override
  String safety_amountSaved(String amount) {
    return '已省 $amount';
  }

  @override
  String get safety_apply => '套用';

  @override
  String safety_assignedByCaps(String admin) {
    return '由 $admin 指派';
  }

  @override
  String safety_assignedMonitorsDesc(int count) {
    return '您有 $count 個被指派的監控任務。點擊「檢視全部」查看詳情。';
  }

  @override
  String get safety_assignedRouteYou => '為您指派了一條安全路線';

  @override
  String safety_assignedToYouCount(int count) {
    return '指派給您 ($count)';
  }

  @override
  String get safety_bannerBody => '透過智慧安全功能監控和保護您的團隊。';

  @override
  String get safety_bannerTitle => '您的安全，我們的首要任務';

  @override
  String get safety_buyNow => '立即購買';

  @override
  String get safety_cancelRouteBtn => '取消路線';

  @override
  String safety_cancelRouteConfirmMsg(String name) {
    return '確定要取消「$name」嗎？即時路線監控將停止。';
  }

  @override
  String get safety_cancelRouteTitle => '取消安全路線？';

  @override
  String get safety_centerMapOnMember => '將地圖置中至成員位置';

  @override
  String get safety_checkout => '結帳';

  @override
  String get safety_chooseFeature => '選擇安全功能';

  @override
  String get safety_comingSoonBody => '保護您團隊的智慧安全功能即將推出。';

  @override
  String get safety_compareAdminLiveView => '管理員即時檢視';

  @override
  String get safety_compareAll => '全部比較';

  @override
  String get safety_compareDeviationAlerts => '偏離警報';

  @override
  String get safety_compareEntryExitAlerts => '進出區域警報';

  @override
  String get safety_compareFeature => '功能';

  @override
  String get safety_compareGroupWide => '全群組';

  @override
  String get safety_compareMembers => '成員';

  @override
  String get safety_comparePersonal => '個人';

  @override
  String safety_comparePriceInterval(String interval) {
    return '價格 / $interval';
  }

  @override
  String get safety_compareSafeRoutes => '安全路線';

  @override
  String get safety_compareSafeZones => '安全區';

  @override
  String get safety_completeBtn => '完成';

  @override
  String safety_consentStatus(String status) {
    return '同意狀態：$status';
  }

  @override
  String get safety_contactSupport => '聯繫支援人員';

  @override
  String get safety_coordinatesLabel => '座標';

  @override
  String safety_corridorMeters(int meters) {
    return '走廊 $meters 公尺';
  }

  @override
  String safety_couponApplied(String code) {
    return '已套用 $code';
  }

  @override
  String safety_couponLabel(String code) {
    return '優惠券 $code';
  }

  @override
  String get safety_createdByYouCaps => '由您建立';

  @override
  String safety_daysAgoShort(int count) {
    return '$count 天前';
  }

  @override
  String safety_declinedItemMsg(String name) {
    return '您已拒絕「$name」。';
  }

  @override
  String get safety_declinedTitle => '已拒絕';

  @override
  String safety_declinedTrackingMsg(String name) {
    return '您已拒絕「$name」的追蹤。';
  }

  @override
  String get safety_defaultFeatureAlerts => '即時警報';

  @override
  String get safety_defaultFeatureMonitoring => '即時監控';

  @override
  String get safety_deviationLimitMetersLabel => '偏離限制（公尺，最少 50）';

  @override
  String get safety_dismiss => '關閉';

  @override
  String get safety_editAnytime => '您可以稍後隨時編輯或停用。';

  @override
  String get safety_enterCouponError => '請輸入優惠碼';

  @override
  String get safety_expired => '已過期';

  @override
  String get safety_faqGroupSeats => '之後可以增加更多席位嗎？可以，您隨時可以在訂閱中管理席位。';

  @override
  String get safety_faqSinglePlan => '單人方案適合誰？適合在單一帳號上進行個人安全監控。';

  @override
  String get safety_faqTaxes => '價格是否含稅？適用的 GST 稅費將於付款前的結帳頁面計算。';

  @override
  String get safety_featureConsentDesc => '成員可接受或拒絕請求；3 次定位防抖過濾有效防止誤報。';

  @override
  String get safety_featureConsentTitle => '同意機制與智慧警報';

  @override
  String get safety_featureLiveMapDesc =>
      '在地圖上即時查看移動軌跡與狀態（區域內、區域外、路線中、已偏離、已抵達）。';

  @override
  String get safety_featureLiveMapTitle => '即時追蹤地圖';

  @override
  String get safety_featureRouteModesDesc => '支援開車、機車、步行、騎行或自訂途經點走廊追蹤，並提供偏離警報。';

  @override
  String get safety_featureRouteModesTitle => '安全路線（5 種模式 + 自訂）';

  @override
  String get safety_filterAll => '全部';

  @override
  String get safety_filterAssignedToMe => '指派給我的';

  @override
  String get safety_filterCreatedByMe => '我建立的';

  @override
  String get safety_freeTrialDetails => '免費試用詳情';

  @override
  String get safety_freeTrialTitle => '免費試用';

  @override
  String get safety_geofencesSubtitle => '地理圍欄、即時路線走廊與即時警報';

  @override
  String get safety_getGroup => '取得群組版';

  @override
  String get safety_getSingle => '取得單人版';

  @override
  String get safety_groupMembersSeats => '群組成員（席位）';

  @override
  String get safety_groupPlan => '群組方案';

  @override
  String get safety_groupPlanCaps => '群組方案';

  @override
  String get safety_gstIncluded => '已含 GST';

  @override
  String safety_gstPercent(String percent) {
    return 'GST ($percent%)';
  }

  @override
  String get safety_heroDesc => '透過即時地圖追蹤、自訂邊界與基於同意的監控，保護員工、外勤人員及家人的安全。';

  @override
  String safety_hoursAgoShort(int count) {
    return '$count 小時前';
  }

  @override
  String get safety_howManyMembers => '需要追蹤多少名成員？';

  @override
  String get safety_howRoute1 => '1. 在地圖上設定起點和終點路線。';

  @override
  String get safety_howRoute2 => '2. 為您自己或群組成員指派席位。';

  @override
  String get safety_howRoute3 => '3. 當有人偏離路線時，立即接收偏離警報。';

  @override
  String get safety_howZone1 => '1. 在地圖上繪製或選擇安全區地理圍欄。';

  @override
  String get safety_howZone3 => '3. 立即接收進入和離開通知。';

  @override
  String get safety_keepBtn => '保留';

  @override
  String get safety_liveMemberRouteStatus => '成員即時路線狀態';

  @override
  String get safety_liveMemberStatusCaps => '成員即時狀態';

  @override
  String get safety_liveTrackingCaps => '即時追蹤';

  @override
  String safety_liveTrackingNowEnabledMsg(String name) {
    return '現已為「$name」啟用即時追蹤。';
  }

  @override
  String get safety_manageSafety => '管理安全';

  @override
  String get safety_mapCityPark => '城市公園';

  @override
  String get safety_mapMainRoad => '主幹道';

  @override
  String get safety_mapMarketLane => '市場巷';

  @override
  String get safety_mapRiver => '河';

  @override
  String get safety_mapStationRoad => '車站路';

  @override
  String get safety_markAsRead => '標為已讀';

  @override
  String safety_memberNumber(int id) {
    return '成員 #$id';
  }

  @override
  String safety_minutesAgoShort(int count) {
    return '$count 分鐘前';
  }

  @override
  String safety_monitoredMembersCount(int count) {
    return '受監控成員 ($count)';
  }

  @override
  String get safety_needHelpBody => '請聯絡支援團隊以獲得任何與安全相關的協助。';

  @override
  String get safety_nextReviewPay => '下一步：檢視與付款';

  @override
  String get safety_noAlertLogs => '尚無警報紀錄。';

  @override
  String get safety_noAlertsYet => '尚無警報。建立安全區或安全路線即可開始監控。';

  @override
  String get safety_noCoordinatesYet => '尚無座標';

  @override
  String get safety_noPingYet => '尚無定位訊號';

  @override
  String get safety_noPlansAvailable => '目前選擇尚無可用方案。';

  @override
  String get safety_noRoutesForFilter => '此篩選條件下找不到安全路線。';

  @override
  String get safety_now => '剛剛';

  @override
  String get safety_openZoneAndRoute => '開啟安全區與路線';

  @override
  String get safety_openingPayment => '正在開啟付款頁面...';

  @override
  String get safety_orderSummaryTitle => '訂單摘要';

  @override
  String get safety_origin => '起點';

  @override
  String get safety_paidPlansDesc => '需要更多席位或無限監控？比較方案與價格';

  @override
  String get safety_paidPlansTitle => '單人與群組付費方案';

  @override
  String get safety_paused => '已暫停';

  @override
  String safety_payAmount(String amount) {
    return '支付 $amount';
  }

  @override
  String get safety_paymentCancelledMsg => '付款在完成前已取消。';

  @override
  String get safety_paymentErrorTitle => '付款錯誤';

  @override
  String get safety_paymentFailedMsg => '無法完成付款，請重試。';

  @override
  String get safety_paymentNetworkMsg => '付款過程中發生網路問題，請重試。';

  @override
  String get safety_perSeatPlusGst => '每席位 · + GST';

  @override
  String safety_perSeatPrice(String price) {
    return '$price/席位';
  }

  @override
  String get safety_plansSubtitle => '比較並選擇您的方案';

  @override
  String get safety_plansTitle => '安全方案與價格';

  @override
  String get safety_plusGst => '+ GST';

  @override
  String safety_privateModeMobile(String mobile) {
    return '$mobile • 隱私模式';
  }

  @override
  String get safety_promoCodeHint => '有優惠碼？在此輸入';

  @override
  String get safety_quickOverview => '快速概覽';

  @override
  String get safety_realTimeMonitoring => '即時安全監控';

  @override
  String get safety_recentAlerts => '最近的警報';

  @override
  String get safety_recenter => '重新居中';

  @override
  String get safety_reconnectingCaps => '正在重新連線...';

  @override
  String get safety_refreshLiveLocation => '重新整理即時位置';

  @override
  String get safety_reject => '拒絕';

  @override
  String get safety_removing => '正在移除';

  @override
  String safety_routeAssignedBy(String admin) {
    return '由 $admin 指派的安全路線';
  }

  @override
  String get safety_routeBadgeCaps => '安全路線';

  @override
  String get safety_routeDetailsEditTitle => '安全路線詳情與編輯';

  @override
  String get safety_routeLiveAlert => '安全路線即時警報';

  @override
  String safety_routeMarkedAsMsg(String name, String status) {
    return '已將 $name 標記為$status。';
  }

  @override
  String get safety_routeNameLabel => '路線名稱';

  @override
  String get safety_routeUpdatedSuccessMsg => '安全路線更新成功。';

  @override
  String get safety_routeUpdatedTitle => '安全路線已更新';

  @override
  String get safety_safeMonitor => '安全監控';

  @override
  String get safety_safeNow => '現在安全';

  @override
  String get safety_safeNowDesc => '成員位於安全區域/路線內';

  @override
  String get safety_safeRouteProtection => '安全路線（路線防護）';

  @override
  String get safety_saveChanges => '儲存變更';

  @override
  String get safety_savedItemsSubtitle => '管理已建立的安全區、安全路線與警報';

  @override
  String get safety_savedItemsTitle => '區域、路線與警報紀錄';

  @override
  String get safety_searchLocalityHint => '搜尋地區、街道、城市、省份、郵遞區號...';

  @override
  String safety_seatsCount(int count) {
    return '$count 個席位';
  }

  @override
  String safety_seatsEdit(int count) {
    return '$count 個席位 · 編輯';
  }

  @override
  String safety_secondsAgo(int count) {
    return '$count 秒前';
  }

  @override
  String get safety_securedAppleIap => '由 Apple 應用程式內購買提供安全保障';

  @override
  String get safety_securedRazorpay => 'UPI、銀行卡與網路銀行 · 由 Razorpay 提供安全保障';

  @override
  String get safety_selectNewRoute => '選擇新路線';

  @override
  String get safety_selectPlan => '選擇方案';

  @override
  String get safety_selectStart => '選擇起點';

  @override
  String safety_selectedLocation(String location) {
    return '已選：$location';
  }

  @override
  String get safety_sevenDayFreeTrialCta => '7 天免費試用 ›';

  @override
  String get safety_sevenDaysFree => '7 天免費';

  @override
  String get safety_singleUserCaps => '單一使用者';

  @override
  String get safety_startFreeTrial => '開始免費試用';

  @override
  String get safety_startSevenDayTrial => '開始 7 天免費試用';

  @override
  String get safety_statusArrived => '已抵達目的地';

  @override
  String get safety_statusCancelled => '已取消';

  @override
  String get safety_statusCompleted => '已完成';

  @override
  String safety_statusDeviatedMeters(int meters) {
    return '已偏離（偏離路線 $meters 公尺）';
  }

  @override
  String get safety_statusLabel => '狀態';

  @override
  String get safety_statusOffRoute => '已偏離路線';

  @override
  String get safety_statusOnRoute => '在路線上';

  @override
  String get safety_statusWaitingGps => '正在等待 GPS 訊號';

  @override
  String get safety_stepPlan => '方案';

  @override
  String get safety_stepReviewAndPay => '檢視與付款';

  @override
  String get safety_stepSeats => '席位';

  @override
  String safety_stepSelectGroup(int step) {
    return '$step。選擇組';
  }

  @override
  String safety_stepSelectMember(int step) {
    return '$step。選擇會員';
  }

  @override
  String safety_subtotalSeats(int count) {
    return '小計（$count 個席位）';
  }

  @override
  String get safety_subtotalSingle => '小計（1 位使用者）';

  @override
  String safety_tabAlertsCount(int count) {
    return '警報 ($count)';
  }

  @override
  String get safety_tabFaq => '常見問題';

  @override
  String get safety_tabFeatures => '功能特點';

  @override
  String get safety_tabHowItWorks => '運作方式';

  @override
  String get safety_tabIndividual => '個人';

  @override
  String safety_tabRoutesCount(int count) {
    return '路線 ($count)';
  }

  @override
  String get safety_tagline => '保持受到保護。保持聯繫。';

  @override
  String get safety_tapForLiveMap => '點擊查看即時地圖';

  @override
  String get safety_tapToFocus => '點擊聚焦';

  @override
  String get safety_timeLabel => '時間';

  @override
  String get safety_title => '安全';

  @override
  String get safety_total => '總計';

  @override
  String get safety_totalPayable => '應付總額';

  @override
  String get safety_trackingDeclinedByUser => '使用者已拒絕追蹤';

  @override
  String safety_trackingDeclinedDesc(String feature) {
    return '使用者已拒絕此$feature的追蹤請求。';
  }

  @override
  String get safety_trialActivatedMsg => '您的 7 天安全區與安全路線免費試用現已啟用。';

  @override
  String get safety_trialActivatedTitle => '免費試用已啟用';

  @override
  String safety_trialActiveDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '7 天免費試用生效中（剩餘 $days 天）',
      one: '7 天免費試用生效中（剩餘 1 天）',
    );
    return '$_temp0';
  }

  @override
  String get safety_trialBullet1 => '7 天免費使用安全區與安全路線功能';

  @override
  String get safety_trialBullet2 => '最多建立 2 個有效監控並追蹤最多 2 名成員';

  @override
  String get safety_trialBullet3 => '包含即時地圖追蹤、接受/拒絕同意機制與推播警報';

  @override
  String get safety_trialOverviewSubtitle => '7 天免費試用與功能概覽';

  @override
  String safety_trialStartedMsg(String feature) {
    return '已為 $feature 啟用 7 天免費試用。';
  }

  @override
  String get safety_trialStartedTitle => '試用已開始';

  @override
  String get safety_trialUsed => '7 天免費試用已用完 — 請在下方選擇方案';

  @override
  String get safety_unreadCaps => '未讀';

  @override
  String safety_updatedAgo(String time) {
    return '$time前更新';
  }

  @override
  String get safety_viewAllMembers => '看全部會員';

  @override
  String get safety_viewDetails => '查看詳情';

  @override
  String get safety_viewLiveMap => '查看即時地圖';

  @override
  String get safety_viewPlansBanner => '查看個人與團隊方案 / 開始 7 天免費試用';

  @override
  String get safety_viewPlansUpgrade => '查看方案與升級';

  @override
  String get safety_waitingAcceptanceDesc => '一旦使用者接受此請求，即時位置將自動顯示。';

  @override
  String get safety_waitingInitialGps => '正在等待受監控成員的初始 GPS 資料...';

  @override
  String get safety_waitingUserAcceptance => '等待使用者接受';

  @override
  String get safety_whatYouGet => '包含權益';

  @override
  String get safety_zoneAndRouteTitle => '安全區與安全路線';

  @override
  String get scanText_autoDetect => '自動偵測';

  @override
  String get scanText_cameraNotReady => '相機尚未就緒';

  @override
  String get scanText_cameraPermissionDenied => '相機權限被拒絕。請允許存取相機以掃描文字。';

  @override
  String get scanText_cameraPermissionDeniedSettings =>
      '相機權限被拒絕。請在「設定」中允許使用相機。';

  @override
  String get scanText_cameraPermissionPermanentlyDenied =>
      '相機權限已被永久拒絕。請在「設定」中允許。';

  @override
  String get scanText_cameraPermissionPermanentlyDeniedLong =>
      '相機權限已被永久拒絕。請在「設定」中允許使用相機。';

  @override
  String get scanText_cameraPreviewFailed => '相機預覽啟動失敗，請重試。';

  @override
  String get scanText_chooseGallerySubtitle => '從裝置中選擇任意現有相片';

  @override
  String get scanText_chooseGalleryTitle => '從相簿選擇';

  @override
  String get scanText_clearText => '清除文字';

  @override
  String get scanText_copyText => '複製文字';

  @override
  String get scanText_editableScannedText => '可編輯的掃描文字';

  @override
  String get scanText_enableCameraAccess => '請開啟相機權限。';

  @override
  String get scanText_extractingText => '正在從圖片擷取文字...';

  @override
  String get scanText_failedStartPreview => '啟動相機預覽失敗。';

  @override
  String get scanText_insert => '插入';

  @override
  String get scanText_noTextFound => '未辨識到文字，請使用清晰的照片重試';

  @override
  String get scanText_noTextToCopy => '沒有可複製的文字';

  @override
  String get scanText_noTextToSend => '沒有可傳送的文字';

  @override
  String get scanText_noTextToShare => '沒有可分享的文字';

  @override
  String get scanText_permissionRequired => '需要權限';

  @override
  String get scanText_rescan => '重新掃描';

  @override
  String get scanText_resultHint => '掃描出的文字將顯示在這裡。點擊任意位置進行編輯...';

  @override
  String get scanText_resultTitle => '掃描結果';

  @override
  String get scanText_scanningAndInserting => '正在掃描並插入...';

  @override
  String get scanText_scanningTitle => '正在掃描...';

  @override
  String get scanText_selectPhotoSource => '選擇圖片來源以掃描文字';

  @override
  String get scanText_startingCamera => '正在啟動相機...';

  @override
  String get scanText_takePhotoSubtitle => '拍攝文件、紙張、書籍或螢幕照片';

  @override
  String get scanText_takePhotoTitle => '使用相機拍照';

  @override
  String get scanText_title => '掃描文字';

  @override
  String scanText_wordCharCount(int words, int chars) {
    return '$words 詞 • $chars 字元';
  }

  @override
  String share_appMessage(String playStoreUrl, String appStoreUrl) {
    return '在 FG Tracker 上追蹤您的團隊並保持聯繫！\n\nAndroid 下載：$playStoreUrl\n\niOS 下載：$appStoreUrl';
  }

  @override
  String get share_appSubtitle => '透過任何應用程式邀請好友和團隊';

  @override
  String get share_appTitle => '分享 FG Tracker';

  @override
  String get share_failed => '暫時無法分享，請重試。';

  @override
  String get share_fileNotAvailable => '所選檔案無法使用或無法讀取。';

  @override
  String share_fileTooLarge(String fileName, String limitMb) {
    return '$fileName 超過 $limitMb MB 大小限制。';
  }

  @override
  String get share_locationNotReady => '正在取得目前位置，請稍後再試。';

  @override
  String get share_loginRequiredToComplete => '請先登入以完成分享。';

  @override
  String get share_noInternet => '無網路連線。請連線後重試。';

  @override
  String get share_nothingToShare => '沒有可分享的內容。';

  @override
  String get share_permissionDenied => '存取分享檔案時權限遭拒。';

  @override
  String get share_sentSuccess => '分享成功';

  @override
  String get share_toTitle => '分享給';

  @override
  String get share_viaApps => '透過應用程式分享';

  @override
  String get sheet_addGroupMember => '新增群組成員';

  @override
  String get sheet_admin => '行政';

  @override
  String get sheet_attachSubtitle => '與您的團隊分享文件和媒體';

  @override
  String get sheet_attachUpload => '附加/上傳';

  @override
  String get sheet_attendance => '出席率';

  @override
  String get sheet_callOptions => '買權';

  @override
  String get sheet_cantRemoveSelf => '您無法將自己從群組中刪除。';

  @override
  String get sheet_contact => '接觸';

  @override
  String get sheet_contactsNotOnApp => '您的聯絡人尚未使用 FG Tracker。';

  @override
  String get sheet_document => '文件';

  @override
  String get sheet_groupMembers => '團體成員';

  @override
  String get sheet_location => '地點';

  @override
  String get sheet_memberRemoved => '會員刪除成功';

  @override
  String get sheet_noMembers => '沒有找到會員';

  @override
  String get sheet_noRegisteredContacts => '沒有註冊聯絡人';

  @override
  String get sheet_noUserFound => '未找到用戶';

  @override
  String get sheet_normalAudioCall => '正常音訊通話';

  @override
  String get sheet_normalAudioCallSubtitle => '標準清晰的語音質量';

  @override
  String sheet_registeredContacts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 註冊聯絡人',
      one: '1 註冊聯絡人',
    );
    return '$_temp0';
  }

  @override
  String sheet_removeMemberConfirm(String name) {
    return '您確定要從群組中刪除 $name 嗎？';
  }

  @override
  String get sheet_removeMemberTitle => '刪除會員';

  @override
  String get sheet_searchContacts => '搜尋聯絡人';

  @override
  String get sheet_walkieCall => '對講機通話';

  @override
  String get sheet_walkieCallSubtitle => '一鍵通通訊';

  @override
  String get sos_addDetailsMandatory => '新增詳細資訊（必填）';

  @override
  String get sos_addDetailsOptional => '新增詳細資訊（可選）';

  @override
  String get sos_addFamilyMember => '新增家庭成員';

  @override
  String get sos_addFamilyMemberRequired => '新增至少 1 名家庭成員以發送 SOS 警報';

  @override
  String get sos_addPhotoHint => '附上照片以幫助其他人更好地理解。';

  @override
  String get sos_addPhotoOptional => '新增照片（可選）';

  @override
  String get sos_alertSent => 'SOS 警報已發送！';

  @override
  String get sos_alertSentToNearby => '您的警報已發送給附近的人。';

  @override
  String get sos_alertWillBeSent => '警報將發送給附近的人';

  @override
  String get sos_alertWillBeSentFamily => '您的警報將發送給附近的人和您的家人。';

  @override
  String sos_availableUsers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 可用用戶',
      one: '1 個可用用戶',
    );
    return '$_temp0';
  }

  @override
  String get sos_detailsHint => '輸入任何其他詳細資訊...';

  @override
  String get sos_detailsMandatoryForOther => '選擇“其他”原因時，必須添加詳細信息';

  @override
  String get sos_howItWorks => '它是如何運作的';

  @override
  String get sos_howItWorksIntro => 'SOS 警報可協助您在緊急情況下通知附近的人和您的家人。';

  @override
  String get sos_howItWorksTitle => 'SOS 警報如何運作？';

  @override
  String get sos_liveTrackingStarted => '即時追蹤開始';

  @override
  String sos_locationSharedWithFamily(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '您的位置正在與 $count 家庭成員共享',
      one: '您的位置正在與 1 位家庭成員共享',
    );
    return '$_temp0';
  }

  @override
  String sos_membersSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '選定 $count 成員',
      one: '已選定 1 名成員',
    );
    return '$_temp0';
  }

  @override
  String get sos_needHelp => '需要幫助嗎？';

  @override
  String get sos_needHelpBody => '向附近的人發送 SOS 警報。\n他們將收到通知並可以為您提供幫助。';

  @override
  String get sos_noMatchFound => '未找到匹配項';

  @override
  String get sos_noUsersFound => '未找到用戶';

  @override
  String get sos_notifyFamilyTitle => '通知您的家人（需要 1 至 5）';

  @override
  String get sos_notifyUpdates => '如有任何更新，我們將通知您';

  @override
  String get sos_okGotIt => '好的，明白了';

  @override
  String get sos_peopleWithinRadius => '半徑2公里以內的人';

  @override
  String get sos_privacyNote => '您的隱私很重要。仅在 SOS 警报有效期间才会共享您的位置。';

  @override
  String get sos_reasonAccident => '意外事故';

  @override
  String get sos_reasonMedical => '醫療的';

  @override
  String get sos_reasonOther => '其他';

  @override
  String get sos_reasonSafety => '安全';

  @override
  String get sos_reasonThreat => '威脅';

  @override
  String get sos_required => '必需的';

  @override
  String get sos_searchUsers => '搜尋用戶';

  @override
  String get sos_selectReason => '選擇原因';

  @override
  String get sos_sendSosAlert => '發送 SOS 警報';

  @override
  String get sos_stayCalm => '保持冷靜，幫助正在路上';

  @override
  String get sos_step1Body => '點擊 SOS 按鈕並向附近的人發送警報。';

  @override
  String get sos_step1Title => '1. 發送SOS警報';

  @override
  String get sos_step2Body => '附近的人將收到您的警報以及您的位置。';

  @override
  String get sos_step2Title => '2. 通知附近的人';

  @override
  String get sos_step3Body => '附近的人可以查看您的警報並為您提供協助。';

  @override
  String get sos_step3Title => '3.更快獲得協助';

  @override
  String get sos_step4Body => '您的家人將立即收到有關您的 SOS 的通知。';

  @override
  String get sos_step4Title => '4. 家人收到通知';

  @override
  String get sos_subtitle => '向附近的人發送警報';

  @override
  String get sos_title => 'SOS警報';

  @override
  String get sos_willBeNotified => '將被通知';

  @override
  String status_activeCount(int count) {
    return '$count 活躍';
  }

  @override
  String get status_addToMyStatus => '新增到我的狀態';

  @override
  String get status_allContacts => '所有聯絡人';

  @override
  String get status_cameraAccessFailed => '無法存取相機';

  @override
  String get status_captionHint => '新增標題...';

  @override
  String get status_changeMedia => '改變媒體';

  @override
  String status_dayAtTime(String day, String time) {
    return '$day，$time';
  }

  @override
  String get status_deleted => '狀態已刪除';

  @override
  String get status_deletedByOwner => '此狀態已被擁有者刪除';

  @override
  String get status_exceptContacts => '聯絡人除外';

  @override
  String get status_exceptSelected => '已選除外';

  @override
  String get status_flip => '翻動';

  @override
  String get status_gallery => '畫廊';

  @override
  String get status_modePhoto => '照片';

  @override
  String get status_modeText => '文字';

  @override
  String get status_modeVideo => '影片';

  @override
  String get status_myStatus => '我的狀態';

  @override
  String get status_new => '新的';

  @override
  String get status_noCamera => '沒有可用的相機';

  @override
  String get status_noLongerAvailable => '此狀態不再可用';

  @override
  String get status_noViewsYet => '還沒有瀏覽';

  @override
  String get status_onlyShareWith => '只分享給';

  @override
  String get status_pause => '暫停';

  @override
  String get status_pinchZoomHint => '捏合縮放照片';

  @override
  String get status_play => '玩';

  @override
  String get status_postStatus => '貼文狀態';

  @override
  String get status_previewStatus => '預覽狀態';

  @override
  String get status_privacy => '隱私';

  @override
  String get status_privacyTitle => '狀態隱私';

  @override
  String get status_publishFailed => '無法發布狀態';

  @override
  String get status_replyHint => '回覆狀態...';

  @override
  String get status_retake => '重拍';

  @override
  String get status_selectPhotoFirst => '請先拍攝或選擇一張照片';

  @override
  String get status_selectVideoFirst => '請先拍攝或選擇一個視頻';

  @override
  String get status_shareUpdatesHint => '與您的團隊分享最新動態';

  @override
  String get status_tapVideoHint => '點擊影片即可播放/暫停';

  @override
  String get status_textRequired => '文字狀態需要文字內容';

  @override
  String get status_title => '地位';

  @override
  String get status_typeHint => '輸入狀態...';

  @override
  String get status_uploadFailed => '上傳失敗';

  @override
  String get status_viewMyStatus => '查看我的狀態';

  @override
  String get status_viewed => '已查看';

  @override
  String status_viewedBy(int count) {
    return '查看者：$count';
  }

  @override
  String status_viewsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 觀看次數',
      one: '1 視圖',
    );
    return '$_temp0';
  }

  @override
  String get status_whoCanSee => '誰能看見？';

  @override
  String get support_changeTopic => '變更';

  @override
  String get support_composerHint => '請輸入您的回饋或訊息…';

  @override
  String support_describePrompt(Object topic, Object type) {
    return '請在下方詳細描述您關於「$topic」的「$type」，以便我們更快為您提供協助。';
  }

  @override
  String get support_emptyMessageError => '請簡短描述您的回饋或問題。';

  @override
  String get support_headerSubtitle => '協助與意見回饋助理';

  @override
  String get support_headerTitle => 'FG 支援';

  @override
  String get support_hintChooseRelated => '請在上方選擇具體項目…';

  @override
  String get support_hintChooseTopic => '請選擇上方功能…';

  @override
  String get support_hintChooseType => '請選擇上方選項…';

  @override
  String get support_hintCompleted => '已準備好傳送 — 請在下方選擇電子郵件或 WhatsApp';

  @override
  String get support_menuSubtitle => '分享回饋或回報問題';

  @override
  String get support_menuTitle => '協助與回饋';

  @override
  String support_selectRelatedPrompt(String topic) {
    return '這與「$topic」的哪一項有關？';
  }

  @override
  String support_selectTypePrompt(Object topic) {
    return '了解 — $topic。您需要哪種支援或回饋？';
  }

  @override
  String get support_sendEmail => '透過電子郵件傳送';

  @override
  String get support_sendWhatsApp => '透過 WhatsApp 傳送';

  @override
  String get support_sentConfirmed => '回饋內容已在您選擇的應用程式中準備就緒，感謝您協助改進 FG Tracker！';

  @override
  String get support_skipDetails => '略過並繼續';

  @override
  String get support_startOver => '重新開始';

  @override
  String get support_subAttCamera => '相機/自拍驗證';

  @override
  String get support_subAttPunch => '打卡簽到/簽退';

  @override
  String get support_subAttReport => '位置/考勤報表';

  @override
  String get support_subBannerAnalytics => '點擊/曝光統計';

  @override
  String get support_subBannerKyc => '廣告主KYC驗證';

  @override
  String get support_subBannerUpload => '廣告上傳/審核狀態';

  @override
  String get support_subCallDrop => '通話中斷/連線問題';

  @override
  String get support_subCallQuality => '通話音視訊品質';

  @override
  String get support_subCallRinging => '來電鈴聲/通知';

  @override
  String get support_subChatDelivery => '訊息傳送/接收';

  @override
  String get support_subChatGroup => '群聊/管理員設定';

  @override
  String get support_subChatMedia => '媒體/位置分享';

  @override
  String get support_subOtherAccount => '帳號/個人資料/登入';

  @override
  String get support_subOtherCrash => '應用程式卡頓/閃退';

  @override
  String get support_subOtherFeature => '新功能建議';

  @override
  String get support_subPayActivation => '方案啟用/續訂';

  @override
  String get support_subPayCoupon => '優惠券/價格詢問';

  @override
  String get support_subPayFailed => '扣款/付款失敗';

  @override
  String get support_subRouteCreate => '建立路線/途經點';

  @override
  String get support_subRouteDeviation => '偏離路線提醒';

  @override
  String get support_subRouteLive => '即時路線追蹤';

  @override
  String get support_subTrackAccuracy => '定位不準/地圖顯示';

  @override
  String get support_subTrackBackground => '背景/電量同步';

  @override
  String get support_subTrackUpdate => '位置未更新';

  @override
  String get support_subWalkieAudio => '音訊/語音延遲';

  @override
  String get support_subWalkieChannel => '頻道/麥克風問題';

  @override
  String get support_subWalkieSeats => '成員席位/指派';

  @override
  String get support_subZoneAlert => '進出區域提醒異常';

  @override
  String get support_subZoneMembers => '成員指派';

  @override
  String get support_subZoneSetup => '建立/編輯安全區';

  @override
  String get support_summaryMessageLabel => '詳情';

  @override
  String get support_summaryModuleLabel => '功能模組';

  @override
  String get support_summaryRelatedLabel => '相關項目';

  @override
  String get support_summaryTitle => '支援請求摘要';

  @override
  String get support_summaryTypeLabel => '類別';

  @override
  String get support_topicAttendance => '考勤';

  @override
  String get support_topicBannerAds => '橫幅廣告';

  @override
  String get support_topicCalls => '通話';

  @override
  String get support_topicChat => '聊天';

  @override
  String get support_topicChatCalls => '聊天與通話';

  @override
  String get support_topicOther => '其他';

  @override
  String get support_topicPlansPayments => '方案與付款';

  @override
  String get support_topicSafeRoute => '安全路線';

  @override
  String get support_topicSafeZone => '安全區域';

  @override
  String get support_topicTracking => '即時追蹤';

  @override
  String get support_topicWalkie => '對講機';

  @override
  String get support_typeAccountBilling => '方案/付款協助';

  @override
  String get support_typeFeedback => '意見回饋 / 建議';

  @override
  String get support_typeIssue => '回報問題';

  @override
  String get support_typeOther => '其他詢問';

  @override
  String get support_welcomePrompt => '您好！請選擇您需要支援或回饋的功能：';

  @override
  String get track_admin => '行政';

  @override
  String get track_applyRadius => '應用半徑';

  @override
  String get track_checkNetworkConnection => '請檢查您的網路連線並重試。';

  @override
  String get track_checkNetworkMembers => '請檢查您的網路並再次嘗試查看附近的成員。';

  @override
  String get track_currentLocation => '目前位置';

  @override
  String get track_custom => '風俗';

  @override
  String track_customWithValue(String radius) {
    return '自訂 ($radius)';
  }

  @override
  String track_distanceAway(String distance) {
    return '$distance 遠';
  }

  @override
  String get track_enable => '使能夠';

  @override
  String get track_enableGpsBody => '若要即時追蹤您的團隊，請開啟您的 GPS。';

  @override
  String get track_enableGpsTitle => '啟用 GPS';

  @override
  String get track_errorFailedLoadGroups => '載入組失敗';

  @override
  String get track_errorLoadGroupLocations => '載入群組位置失敗，請重試。';

  @override
  String get track_errorLoadGroups => '無法載入群組。請再試一次。';

  @override
  String get track_errorLoadMembers => '無法載入附近的成員。請再試一次。';

  @override
  String get track_errorNoInternet => '沒有網路連線。請檢查您的網路。';

  @override
  String get track_errorServer => '無法連接到伺服器。請再試一次。';

  @override
  String track_groupCode(String code) {
    return '代碼：$code';
  }

  @override
  String get track_groupMembers => '團體成員';

  @override
  String track_groupMembersAndCode(int count, String code) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 成員 • 代碼：$code',
      one: '1 名成員 • 代碼：$code',
    );
    return '$_temp0';
  }

  @override
  String get track_groupTab => '團體';

  @override
  String track_groupsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 組',
      one: '1組',
    );
    return '$_temp0';
  }

  @override
  String track_groupsHeader(int count) {
    return '團體 ($count)';
  }

  @override
  String get track_helpGroupBody => '建立一個群組來追蹤多個成員。';

  @override
  String get track_helpGroupTitle => '如何新增群組？';

  @override
  String get track_helpLiveBody => '追蹤團隊在地圖上的即時位置。';

  @override
  String get track_helpLiveTitle => '什麼是即時追蹤？';

  @override
  String get track_helpRadiusBody => '設定區域以在地圖上尋找附近的成員。';

  @override
  String get track_helpRadiusTitle => '什麼是跟踪半徑？';

  @override
  String get track_helpTitle => '追蹤幫助';

  @override
  String track_lastSeen(String time) {
    return '最後上線時間：$time';
  }

  @override
  String track_liveCount(int count) {
    return '$count 直播';
  }

  @override
  String get track_liveMembers => '現場會員';

  @override
  String get track_liveTracking => '即時追蹤';

  @override
  String get track_locating => '正在定位...';

  @override
  String get track_locationHidden => '地點隱藏';

  @override
  String get track_locationUnavailable => '位置不可用';

  @override
  String get track_mapOfflineBody => '需要網路連線來載入即時地圖資料和即時會員位置。';

  @override
  String get track_mapTheme => '地圖主題';

  @override
  String get track_mapUnavailableOffline => '地圖無法離線使用';

  @override
  String get track_member => '成員';

  @override
  String track_memberPausedSharing(String name) {
    return '$name 已暫停位置共用。即時位置不可用。';
  }

  @override
  String track_membersHeader(int count) {
    return '會員 ($count)';
  }

  @override
  String track_membersLive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 會員直播',
      one: '1 位會員直播',
    );
    return '$_temp0';
  }

  @override
  String get track_menuMembers => '會員';

  @override
  String get track_menuRefreshMap => '刷新地圖';

  @override
  String get track_menuTheme => '主題';

  @override
  String get track_nearbyYou => '在你附近';

  @override
  String get track_noActiveMembers => '沒有活躍會員';

  @override
  String track_noActiveMembersWithin(String radius) {
    return '在 $radius 中找不到活躍成員';
  }

  @override
  String get track_noDescription => '無描述';

  @override
  String get track_noGroupsFound => '未找到群組';

  @override
  String get track_noGroupsMatch => '沒有分組匹配';

  @override
  String track_noGroupsMatchQuery(String query) {
    return '沒有組別匹配“$query”';
  }

  @override
  String get track_noGroupsYet => '您尚未加入或建立任何群組。';

  @override
  String get track_noInternetPrivateMode => '無網路連線，無法更新隱私模式。';

  @override
  String get track_noInternetTitle => '無網路連線';

  @override
  String get track_noMembersFound => '未找到會員';

  @override
  String get track_noMembersFoundPlain => '沒有找到會員';

  @override
  String get track_noMembersInGroup => '該群組中未找到任何成員';

  @override
  String track_noMembersMatch(String query) {
    return ' $query';
  }

  @override
  String track_noSearchMatches(String query) {
    return '沒有符合的成員或群組';
  }

  @override
  String track_noSearchResults(String query) {
    return '未找到「$query」的成員或群組';
  }

  @override
  String track_noUserWithId(String userId) {
    return '找不到 ID 為「$userId」的使用者。';
  }

  @override
  String get track_notAvailable => '不適用';

  @override
  String get track_offlineBanner => '沒有網路連線。地圖和追蹤處於離線狀態。';

  @override
  String get track_private => '私人的';

  @override
  String get track_radius => '半徑';

  @override
  String get track_refresh => '重新整理';

  @override
  String get track_refreshing => '清爽...';

  @override
  String get track_retryConnection => '重試連接';

  @override
  String get track_searchHint => '搜尋成員或群組...';

  @override
  String get track_searchMembersHint => '搜尋會員...';

  @override
  String get track_selectedLocation => '選定地點';

  @override
  String get track_setRadiusSubtitle => '滑動選擇區域半徑';

  @override
  String get track_setRadiusTitle => '設定跟踪半徑';

  @override
  String get track_themeDark => '深色';

  @override
  String get track_themeHybrid => '混合';

  @override
  String get track_themeLight => '淺色';

  @override
  String get track_themeSatellite => '衛星';

  @override
  String get track_themeTerrain => '地形';

  @override
  String get track_unableToLoadGroups => '無法載入群組';

  @override
  String get track_unableToLoadMembers => '無法載入會員';

  @override
  String get track_unableToUpdatePrivateMode => '無法更新隱私模式';

  @override
  String get track_unnamedGroup => '未命名團體';

  @override
  String get track_unnamedMember => '未命名會員';

  @override
  String get track_userNotFound => '找不到使用者';

  @override
  String get track_yourGroups => '您的群組';

  @override
  String get track_yourLocationPaused => '您的即時位置共享已暫停且私密。';

  @override
  String get util_previewContact => '👤 聯絡方式';

  @override
  String get util_previewDocument => '📄 文檔';

  @override
  String get util_previewLocation => '📍地點';

  @override
  String get util_previewPhoto => '📷 照片';

  @override
  String get util_previewVideo => '🎥 視頻';

  @override
  String get util_previewVoice => '🎤 語音留言';

  @override
  String util_spokenEur(String amount) {
    return '$amount 歐元';
  }

  @override
  String util_spokenGbp(String amount) {
    return '$amount 磅';
  }

  @override
  String util_spokenRupees(int rupees) {
    String _temp0 = intl.Intl.pluralLogic(
      rupees,
      locale: localeName,
      other: '$rupees 盧比',
      one: '1盧比',
    );
    return '$_temp0';
  }

  @override
  String util_spokenRupeesPaise(int rupees, int paise) {
    return '$rupees 盧比 $paise 派薩';
  }

  @override
  String util_spokenUsd(String amount) {
    return '$amount 美元';
  }

  @override
  String get util_unableToCallContact => '無法呼叫此聯絡人';

  @override
  String get util_unableToStartGroupCall => '無法發起群組通話';

  @override
  String get validation_emailEmpty => '電子郵件地址不能為空';

  @override
  String get validation_emailInvalid => '請輸入有效的電子郵件地址。';

  @override
  String validation_required(String field) {
    return '$field 為必填項';
  }

  @override
  String get voice_appLanguage => '應用語言';

  @override
  String get voice_audioChip => '聲音的';

  @override
  String get voice_captionReady => '字幕已準備好';

  @override
  String get voice_chooseSpeechLanguage => '選擇語音語言';

  @override
  String get voice_couldntPlay => '無法播放語音留言';

  @override
  String get voice_didntCatch => '沒聽清楚。輕按麥克風並大聲說話。';

  @override
  String get voice_language => '語言';

  @override
  String get voice_listenBack => '回聽';

  @override
  String get voice_listenBeforeSending => '在發送語音訊息之前先聽一下。';

  @override
  String get voice_listening => '正在聽…';

  @override
  String get voice_micPermissionNeeded => '使用語音需要麥克風許可。';

  @override
  String get voice_micUnavailable => '麥克風不可用。請檢查設定。';

  @override
  String get voice_noTextCaptured => '未捕獲任何文字 - 嘗試重新錄製。';

  @override
  String get voice_openSettings => '開啟設定';

  @override
  String get voice_permissionRequired => '需要許可';

  @override
  String get voice_reRecord => '重新錄製';

  @override
  String get voice_readyToSend => '準備發送';

  @override
  String get voice_recordVoice => '錄音';

  @override
  String get voice_recordVoiceSubtitle => '錄製並作為音訊訊息發送';

  @override
  String get voice_recordingYourVoice => '錄製你的聲音...';

  @override
  String get voice_replyReady => '回覆已準備好';

  @override
  String get voice_reviewTextHint => '聆聽上面的聲音，或在發送前編輯訊息框中的文字。';

  @override
  String get voice_sendMessage => '發送訊息';

  @override
  String get voice_sendVoiceMessage => '傳送語音訊息';

  @override
  String get voice_speakNowCaption => '現在說話 – 我們正在輸入您的標題';

  @override
  String get voice_speakNowMessage => '現在說話 – 您的話會出現在訊息框中';

  @override
  String get voice_speakNowReply => '現在說話 – 我們正在輸入您的回复';

  @override
  String get voice_speakPlaceholder => '說…您的文字將出現在此處';

  @override
  String get voice_speechPermissionNeeded => '需要語音辨識權限才能將語音轉換為文字。';

  @override
  String get voice_tapToStop => '點擊停止';

  @override
  String get voice_textReady => '文字準備好';

  @override
  String get voice_tooMuchNoise => '噪音太大 – 將手機拿近並清晰說話';

  @override
  String get voice_type => '類型';

  @override
  String get voice_voiceToText => '語音轉文字';

  @override
  String get voice_voiceToTextSubtitle => '說話並在訊息框中輸入內容';

  @override
  String get voice_willSendAudioMessage => '您的聲音將作為音訊訊息發送';

  @override
  String get voice_willSendAudioReply => '您的聲音將作為音頻回復發送';

  @override
  String get voice_willSendWithFile => '您的聲音將與文件一起作為音訊發送';

  @override
  String get voice_yourMessage => '您的留言';

  @override
  String get voice_yourVoiceMessage => '你的語音留言';

  @override
  String get walkiePlan_appleIap => 'Apple App 內購買';

  @override
  String get walkiePlan_appleIapDisclaimer => '確認購買時，款項將從您的 Apple ID 帳戶中扣除。';

  @override
  String get walkiePlan_availableIndividualPlans => '個人計劃';

  @override
  String get walkiePlan_availablePerMonth => '/ 月';

  @override
  String get walkiePlan_availablePerSeat => '/ 座位';

  @override
  String get walkiePlan_availableSingleMember => '單一會員（個人瀏覽）';

  @override
  String get walkiePlan_availableSubtitle => '選擇一個計劃來啟動或升級您的訂閱';

  @override
  String get walkiePlan_availableTeamPlans => '團隊計劃';

  @override
  String walkiePlan_availableTeamSeats(int min, int max) {
    return '$min-$max 席次 • 小組合作';
  }

  @override
  String get walkiePlan_availableTitle => '可用計劃';

  @override
  String get walkiePlan_bottomBarAfterTrial => '免費試用後';

  @override
  String get walkiePlan_bottomBarChoosePlan => '選擇一個計劃';

  @override
  String get walkiePlan_bottomBarContinue => '繼續使用對講機';

  @override
  String walkiePlan_bottomBarPricePer(String price, String period) {
    return '$price / $period';
  }

  @override
  String walkiePlan_bottomBarPurchaseFor(String price) {
    return '購買價格為 $price';
  }

  @override
  String get walkiePlan_cardActive => '積極的';

  @override
  String walkiePlan_cardActiveSince(String date) {
    return '自 $date 起活躍';
  }

  @override
  String get walkiePlan_cardAssigned => '已分配';

  @override
  String walkiePlan_cardAssignedBy(String name) {
    return '由 $name 分配';
  }

  @override
  String get walkiePlan_cardAssignedToYou => '分配給您';

  @override
  String get walkiePlan_cardAvailable => '可用的';

  @override
  String get walkiePlan_cardManageMembers => '管理會員';

  @override
  String get walkiePlan_cardNoActiveIndividual => '沒有有效的個人訂閱';

  @override
  String get walkiePlan_cardNoActiveTeam => '沒有有效的團隊計劃或分配的席位';

  @override
  String get walkiePlan_cardOneSeatSelf => '1個座位（自備）';

  @override
  String get walkiePlan_cardPersonal => '個人的';

  @override
  String get walkiePlan_cardPurchased => '已購買';

  @override
  String get walkiePlan_cardPurchasedByYou => '由您購買';

  @override
  String get walkiePlan_cardPurchasedOn => '購買於';

  @override
  String get walkiePlan_cardSeatsMembers => '席位/會員';

  @override
  String get walkiePlan_cardSubscribedByYou => '您已訂閱';

  @override
  String get walkiePlan_cardTeamAdministrator => '團隊管理員';

  @override
  String get walkiePlan_cardValidUntil => '有效期限至';

  @override
  String get walkiePlan_cardView => '看法';

  @override
  String get walkiePlan_cardViewPlan => '查看計劃';

  @override
  String walkiePlan_couponDiscount(String value) {
    return '$value 折扣';
  }

  @override
  String get walkiePlan_couponExpired => '優惠券已過期';

  @override
  String walkiePlan_couponFlatOff(String amount) {
    return '平 $amount 關閉';
  }

  @override
  String get walkiePlan_couponMinOrderNotMet => '未達最低訂購量';

  @override
  String get walkiePlan_couponNotEligible => '不符合當前計劃的資格';

  @override
  String get walkiePlan_couponNotStarted => '優惠券優惠尚未激活';

  @override
  String walkiePlan_couponPercentOff(int percent) {
    return '$percent% 折扣';
  }

  @override
  String get walkiePlan_couponPlanNotApplicable => '不適用於此計劃';

  @override
  String walkiePlan_couponValidTill(String date) {
    return '有效期限至 $date';
  }

  @override
  String get walkiePlan_ctrlContinueToPayment => '繼續付款';

  @override
  String walkiePlan_ctrlContinueWith(String plan) {
    return '繼續 $plan';
  }

  @override
  String get walkiePlan_ctrlCouponApplied => '優惠券申請成功！';

  @override
  String walkiePlan_ctrlCouponAppliedSave(String amount) {
    return '優惠券已應用！您儲存 $amount';
  }

  @override
  String get walkiePlan_ctrlCouponFailed => '優惠券申請失敗';

  @override
  String get walkiePlan_ctrlCouponRemoved => '優惠券已移除';

  @override
  String walkiePlan_ctrlGatewayError(String code) {
    return '無現金錯誤 ($code)';
  }

  @override
  String get walkiePlan_ctrlGatewayInitFailed => '付款發起失敗。';

  @override
  String walkiePlan_ctrlGatewaySessionFailed(String error) {
    return '建立支付會話失敗：$error';
  }

  @override
  String walkiePlan_ctrlGatewayUnableToProcess(String error) {
    return '無法處理付款：$error';
  }

  @override
  String get walkiePlan_ctrlLoadingPlans => '正在加載計劃...';

  @override
  String get walkiePlan_ctrlUnableToLoadPlans => '無法載入計劃。請再試一次。';

  @override
  String get walkiePlan_detailsAllBanks => '所有印度銀行均受支持';

  @override
  String get walkiePlan_detailsApplied => '應用';

  @override
  String get walkiePlan_detailsApply => '申請';

  @override
  String get walkiePlan_detailsApplyCaps => '申請';

  @override
  String get walkiePlan_detailsAvailableCoupons => '可用優惠券';

  @override
  String get walkiePlan_detailsCard => '信用卡/金融卡';

  @override
  String get walkiePlan_detailsChooseTitle => '選擇一個計劃';

  @override
  String walkiePlan_detailsCodeLabel(String code) {
    return '代碼：$code';
  }

  @override
  String get walkiePlan_detailsCouponsOffers => '優惠券和優惠';

  @override
  String get walkiePlan_detailsEnterCouponHint => '輸入優惠券代碼';

  @override
  String get walkiePlan_detailsEnterValidCoupon => '請輸入有效的優惠券代碼';

  @override
  String get walkiePlan_detailsFeatGroupComm => '團體交流';

  @override
  String get walkiePlan_detailsFeatHqVoice => '高品質語音';

  @override
  String get walkiePlan_detailsFeatPrioritySupport => '優先支持';

  @override
  String get walkiePlan_detailsFeatUnlimitedRange => '無限範圍';

  @override
  String get walkiePlan_detailsFeatUnlimitedWalkie => '無限對講機';

  @override
  String get walkiePlan_detailsHavePromoCode => '有促銷代碼嗎？';

  @override
  String get walkiePlan_detailsIndividualSubtitle =>
      '根據適合您團隊的計劃繼續使用 Walkie Talkie';

  @override
  String get walkiePlan_detailsLockedCaps => '鎖定';

  @override
  String walkiePlan_detailsMaxMembersReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已達到 $count 成員的最大限制',
      one: '已達 1 位會員的最大限制',
    );
    return '$_temp0';
  }

  @override
  String get walkiePlan_detailsMemberPlural => '會員';

  @override
  String get walkiePlan_detailsMemberSingular => '成員';

  @override
  String walkiePlan_detailsMembersTimesRate(int count, String rate) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' $count $rate',
      one: '1 位會員 × $rate',
    );
    return '$_temp0';
  }

  @override
  String walkiePlan_detailsMinTeamSize(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' $count',
      one: '最小團隊規模為 1 名成員',
    );
    return '$_temp0';
  }

  @override
  String get walkiePlan_detailsMoreMembersBody => '隨時新增或刪除成員。';

  @override
  String get walkiePlan_detailsMoreMembersTitle => '更多會員？';

  @override
  String get walkiePlan_detailsMostPopular => '最受歡迎';

  @override
  String get walkiePlan_detailsNetBanking => '網路銀行';

  @override
  String get walkiePlan_detailsNoCouponsBody => '目前該計劃沒有有效的優惠券。';

  @override
  String get walkiePlan_detailsNoCouponsTitle => '沒有可用優惠券';

  @override
  String get walkiePlan_detailsNoIndividualPlans => '目前沒有單獨的對講機計劃。請稍後再回來查看或重試。';

  @override
  String get walkiePlan_detailsNoPlansTitle => '沒有可用的計劃';

  @override
  String get walkiePlan_detailsNoTeamPlans => '目前沒有可用的團隊對講機計劃。請稍後再回來查看或重試。';

  @override
  String walkiePlan_detailsOriginalTotal(String amount) {
    return '$amount 總計';
  }

  @override
  String get walkiePlan_detailsPayActivate => '付款並啟動計劃';

  @override
  String get walkiePlan_detailsPerPerson => '/ 人';

  @override
  String get walkiePlan_detailsPillAllSizes => '各種尺寸';

  @override
  String get walkiePlan_detailsPillCommunication => '溝通';

  @override
  String get walkiePlan_detailsPillForTeams => '對於團隊';

  @override
  String get walkiePlan_detailsPillInstant => '立即的';

  @override
  String get walkiePlan_detailsPillPriority => '優先事項';

  @override
  String get walkiePlan_detailsPillReliable => '可靠的 ＆';

  @override
  String get walkiePlan_detailsPillSecure => '安全的';

  @override
  String get walkiePlan_detailsPillSupport => '支援';

  @override
  String get walkiePlan_detailsPillUnlimited => '無限';

  @override
  String get walkiePlan_detailsPillWalkieTalkie => '對講機';

  @override
  String get walkiePlan_detailsPlanActivated => '計劃啟動成功！';

  @override
  String get walkiePlan_detailsPlanActiveBody => '您的對講機計劃現已啟用。享受不間斷的即時語音通訊。';

  @override
  String get walkiePlan_detailsPlanSummary => '計劃概要';

  @override
  String walkiePlan_detailsPromoApplied(String code) {
    return '已套用促銷 ($code)';
  }

  @override
  String get walkiePlan_detailsRemoveCaps => '消除';

  @override
  String get walkiePlan_detailsSelectPaymentMethod => '選擇付款方式';

  @override
  String get walkiePlan_detailsSkeletonCouponNote => '所有計劃均有效 • 即將到期';

  @override
  String get walkiePlan_detailsStep1Subtitle => '選擇您要新增的團隊成員數量';

  @override
  String get walkiePlan_detailsStep1Title => '選擇會員人數';

  @override
  String get walkiePlan_detailsStep2Subtitle => '選擇適合您的計畫期限';

  @override
  String get walkiePlan_detailsStep2Title => '選擇計劃持續時間';

  @override
  String get walkiePlan_detailsSubtitleDefault => '即時對講機語音訪問';

  @override
  String get walkiePlan_detailsSubtitleGrowingTeams => '對成長中的團隊來說物超所值';

  @override
  String get walkiePlan_detailsSubtitleLongTerm => '最適合長期使用';

  @override
  String get walkiePlan_detailsSubtitleShortTerm => '非常適合短期使用';

  @override
  String get walkiePlan_detailsTabIndividual => '個人';

  @override
  String get walkiePlan_detailsTabMultipleMembers => '對於多名會員';

  @override
  String get walkiePlan_detailsTabPerPerson => '每人';

  @override
  String get walkiePlan_detailsTeamSubtitle =>
      '新增團隊成員並讓每個人透過 Walkie Talkie 保持聯繫';

  @override
  String get walkiePlan_detailsUpiQr => 'UPI / 二維碼';

  @override
  String walkiePlan_detailsYouSaveWithCoupon(String amount) {
    return '使用此優惠券您可以節省 $amount！';
  }

  @override
  String get walkiePlan_durationFallback => '期間';

  @override
  String get walkiePlan_durationMonthly => '每月';

  @override
  String walkiePlan_durationMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 月',
      one: '1個月',
    );
    return '$_temp0';
  }

  @override
  String get walkiePlan_durationQuarterly => '季刊';

  @override
  String get walkiePlan_durationYearly => '每年';

  @override
  String get walkiePlan_individualPlan => '個人計劃';

  @override
  String walkiePlan_intervalPlan(String interval) {
    return '$interval 計劃';
  }

  @override
  String get walkiePlan_monthlyPlan => '每月計劃';

  @override
  String get walkiePlan_noInternetCheckNetwork => '沒有網路連線。請檢查您的網路。';

  @override
  String get walkiePlan_order100Secure => '100% 安全';

  @override
  String get walkiePlan_order3ds2Secure => '3DS2 安全';

  @override
  String get walkiePlan_orderAgreePrefix => '繼續操作即表示您同意我們的';

  @override
  String get walkiePlan_orderAmountAfterDiscount => '折扣後金額';

  @override
  String get walkiePlan_orderCards => '牌';

  @override
  String get walkiePlan_orderChangeMethod => '變更方法';

  @override
  String get walkiePlan_orderCouldNotStart => '無法開始付款。請再試一次。';

  @override
  String get walkiePlan_orderCouponApplied => '優惠券申請成功！';

  @override
  String walkiePlan_orderCouponAppliedSaved(String amount) {
    return '優惠券已應用！您儲存了 $amount';
  }

  @override
  String get walkiePlan_orderCouponRemoved => '優惠券刪除成功';

  @override
  String get walkiePlan_orderCreateFailed => '建立付款訂單失敗。請再試一次。';

  @override
  String get walkiePlan_orderDiscount => '折扣';

  @override
  String walkiePlan_orderDiscountWithCode(String code) {
    return '折扣 ($code)';
  }

  @override
  String get walkiePlan_orderDomesticHint =>
      '下一步從 GPay、PhonePe、卡、NetBanking 或錢包中進行選擇。';

  @override
  String get walkiePlan_orderEncryptedPayment => '加密支付';

  @override
  String get walkiePlan_orderEnterValidCoupon => '請輸入有效的優惠券代碼';

  @override
  String get walkiePlan_orderForMultipleMembers => '對於多名會員';

  @override
  String get walkiePlan_orderForSingleMember => '對於單一會員';

  @override
  String walkiePlan_orderGstTitle(String percent) {
    return '商品及服務稅 ($percent%)';
  }

  @override
  String get walkiePlan_orderIntlHint =>
      '使用國際信用卡/金融卡（Visa、Mastercard、Amex）安全支付。';

  @override
  String get walkiePlan_orderIntlHintPaypal =>
      '使用國際信用卡/金融卡（Visa、Mastercard、Amex）或 PayPal 安全付款。';

  @override
  String get walkiePlan_orderInvalidCoupon => '優惠券代碼無效或過期';

  @override
  String walkiePlan_orderMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 成員',
      one: '1 名會員',
    );
    return '$_temp0';
  }

  @override
  String get walkiePlan_orderMembersLabel => '會員';

  @override
  String walkiePlan_orderMembersTimesRate(int count, String rate) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' $count $rate',
      one: '1 位會員 × $rate',
    );
    return '$_temp0';
  }

  @override
  String get walkiePlan_orderNetBanking => '網路銀行';

  @override
  String get walkiePlan_orderOnlineViaRazorpay => '透過 Razorpay 線上支付';

  @override
  String get walkiePlan_orderOpeningCheckout => '開啟 Razorpay 付款結帳...';

  @override
  String get walkiePlan_orderPaymentDetails => '付款詳情';

  @override
  String get walkiePlan_orderPaymentMethod => '付款方式';

  @override
  String get walkiePlan_orderPricePerMember => '每位會員價格';

  @override
  String walkiePlan_orderProceedToPay(String amount) {
    return '繼續付款 • $amount';
  }

  @override
  String get walkiePlan_orderProcessingPayment => '正在處理付款...';

  @override
  String get walkiePlan_orderRetryPay => '重試付款';

  @override
  String get walkiePlan_orderSecureBadge => '安全的';

  @override
  String get walkiePlan_orderSubtitle => '查看您的計劃詳細資訊並繼續付款';

  @override
  String get walkiePlan_orderSubtotal => '小計';

  @override
  String get walkiePlan_orderTaxExport => '稅（0% 出口）';

  @override
  String get walkiePlan_orderTermsConditions => '條款及條件';

  @override
  String get walkiePlan_orderTitle => '訂單摘要';

  @override
  String get walkiePlan_orderTotalAmount => '總金額';

  @override
  String get walkiePlan_orderTotalPayable => '應付總額';

  @override
  String get walkiePlan_orderUnableToLoad => '無法載入訂單摘要。';

  @override
  String get walkiePlan_orderUpiQr => '統一支付介面/二維碼';

  @override
  String walkiePlan_orderVatTitle(String percent) {
    return '增值稅/稅 ($percent%)';
  }

  @override
  String get walkiePlan_orderWallets => '錢包';

  @override
  String walkiePlan_orderYouSaved(String amount) {
    return ' $amount';
  }

  @override
  String get walkiePlan_otherPaymentMethods => '其他付款方式';

  @override
  String get walkiePlan_payAnnualPlan => '年度計劃';

  @override
  String get walkiePlan_payBadgeCompleted => '完全的';

  @override
  String get walkiePlan_payBadgeInProgress => '進行中';

  @override
  String get walkiePlan_payBadgePending => '待辦的';

  @override
  String get walkiePlan_payCancelledByUser => '用戶取消付款。尚未從您的帳戶中扣除任何金額。';

  @override
  String get walkiePlan_payCouldNotBeProcessed => '付款無法處理';

  @override
  String get walkiePlan_payFailedContactSupport => '聯繫支援人員';

  @override
  String walkiePlan_payFailedOn(String time) {
    return '$time 付款失敗';
  }

  @override
  String get walkiePlan_payFailedSubtitleLong => '我們無法完成您的付款。\n請重試或使用其他付款方式。';

  @override
  String get walkiePlan_payFailedSubtitleShort => '我們無法完成您的付款';

  @override
  String get walkiePlan_payFailedSupportHelp =>
      '需要付款方面的協助嗎？我們的團隊 24/7 全天候為您提供協助。';

  @override
  String get walkiePlan_payFailedTitle => '付款失敗';

  @override
  String get walkiePlan_payIndividualFeatures => '即時監控•即時警報';

  @override
  String walkiePlan_payInitiatedOn(String time) {
    return '付款於 $time 開始';
  }

  @override
  String get walkiePlan_payIntervalMonth => '月';

  @override
  String get walkiePlan_payIntervalPlan => '計劃';

  @override
  String get walkiePlan_payIntervalQuarter => '四分之一';

  @override
  String get walkiePlan_payIntervalYear => '年';

  @override
  String get walkiePlan_payMethodBhimUpi => 'BHIM UPI';

  @override
  String walkiePlan_payMethodCreditCard(String network) {
    return '信用卡 ($network)';
  }

  @override
  String walkiePlan_payMethodDebitCard(String network) {
    return '金融卡 ($network)';
  }

  @override
  String get walkiePlan_payMethodInternational => '國際卡/PayPal';

  @override
  String walkiePlan_payMethodNetBanking(String bank) {
    return '網路銀行 ($bank)';
  }

  @override
  String get walkiePlan_payMethodRazorpay => '支付寶支付';

  @override
  String get walkiePlan_payMethodRazorpayCheckout => 'Razorpay 結帳';

  @override
  String get walkiePlan_payMethodRazorpayUpiCard => 'Razorpay（UPI/卡）';

  @override
  String get walkiePlan_payMethodUpi => '銀聯支付';

  @override
  String walkiePlan_payMethodUpiApp(String app) {
    return '$app (UPI)';
  }

  @override
  String walkiePlan_payMethodWallet(String wallet) {
    return '錢包 ($wallet)';
  }

  @override
  String get walkiePlan_payNetworkIssue => '支付時網路連線問題。請檢查您的網路並重試。';

  @override
  String get walkiePlan_payNotCompleted => '您的付款尚未完成。尚未從您的帳戶中扣除任何金額。';

  @override
  String get walkiePlan_payOtpCharge => '一次性密碼費用';

  @override
  String get walkiePlan_payOtpChargeDetails => 'OTP 收費詳情';

  @override
  String get walkiePlan_payOtpChargedPerLogin => '按每次登入收費。重新發送 OTP 是免費的';

  @override
  String get walkiePlan_payOtpCharges => '一次性密碼費用';

  @override
  String get walkiePlan_payPendingDoNotClose =>
      '請不要關閉該應用程式。一旦付款被確認並且您的計劃被激活，我們將通知您。';

  @override
  String get walkiePlan_payPendingStillInProgress => '付款仍在進行中。確認後我們會更新。';

  @override
  String get walkiePlan_payPendingStillProcessing => '付款狀態仍在處理中。請稍等。';

  @override
  String get walkiePlan_payPendingSubtitleLong => '您的付款正在由付款提供者處理。\n這可能需要幾分鐘。';

  @override
  String get walkiePlan_payPendingSubtitleShort => '您的付款正在處理中';

  @override
  String get walkiePlan_payPendingTitle => '待付款';

  @override
  String get walkiePlan_payPlanDetails => '計劃詳情';

  @override
  String get walkiePlan_payRefreshStatus => '刷新狀態';

  @override
  String get walkiePlan_payStatusTitle => '付款狀態';

  @override
  String get walkiePlan_payStepActivate => '啟動計劃';

  @override
  String get walkiePlan_payStepActivateSub => '您的計劃將自動激活';

  @override
  String get walkiePlan_payStepInitiated => '付款已啟動';

  @override
  String get walkiePlan_payStepProcessing => '處理付款';

  @override
  String get walkiePlan_payStepProcessingSub => '正在確認您的付款';

  @override
  String get walkiePlan_payTeamFeatures => '多成員存取 • 即時警報';

  @override
  String get walkiePlan_payTotalPerOtp => '每個 OTP 總計';

  @override
  String get walkiePlan_payTryAgain => '再試一次';

  @override
  String get walkiePlan_payViaDebitCreditCard => '簽帳卡 / 信用卡';

  @override
  String get walkiePlan_payViaDigitalWallet => '透過數位錢包支付';

  @override
  String walkiePlan_payViaNetBankingBank(String bank) {
    return '透過網路銀行 ($bank) 支付';
  }

  @override
  String get walkiePlan_payViaUpiQr => '透過 UPI / 二維碼支付';

  @override
  String get walkiePlan_payViewPlanDetails => '查看計劃詳情';

  @override
  String get walkiePlan_perMember => '每個成員';

  @override
  String get walkiePlan_planFallback => '計劃';

  @override
  String get walkiePlan_quarterlyPlan => '季度計劃';

  @override
  String get walkiePlan_razorpayCompleteInWindow => '請在 Razorpay 付款視窗中完成交易。';

  @override
  String get walkiePlan_razorpayCompletePayment => '完成付款';

  @override
  String get walkiePlan_razorpayConfirmingWithBank => '付款已開始。我們正在與銀行確認。';

  @override
  String get walkiePlan_razorpayConnecting => '正在連接到 Razorpay...';

  @override
  String get walkiePlan_razorpayCouldNotProcess => '無法處理付款。請再試一次。';

  @override
  String get walkiePlan_razorpayFailedTryAgain => '付款失敗。請再試一次。';

  @override
  String get walkiePlan_razorpayOneMonthActive => '1 個月活躍';

  @override
  String walkiePlan_razorpayPayAmountVia(String amount) {
    return '透過 Razorpay 支付 $amount';
  }

  @override
  String get walkiePlan_razorpayPaymentCancelled => '付款已取消';

  @override
  String get walkiePlan_razorpayPaymentIdCopied => '付款 ID 已複製到剪貼簿！';

  @override
  String get walkiePlan_razorpayPciCompliant => '100% 安全且符合 PCI-DSS';

  @override
  String get walkiePlan_razorpayPendingConfirmation => '付款正在等待確認。';

  @override
  String get walkiePlan_razorpayProcessing => '使用 Razorpay 處理...';

  @override
  String walkiePlan_razorpayReceiptAmount(String amount) {
    return '金額：$amount';
  }

  @override
  String get walkiePlan_razorpayReceiptCopied => '收據詳細資料已複製到剪貼簿！';

  @override
  String walkiePlan_razorpayReceiptDate(String date) {
    return '日期：$date';
  }

  @override
  String walkiePlan_razorpayReceiptMode(String mode) {
    return '付款方式：$mode';
  }

  @override
  String walkiePlan_razorpayReceiptOrderId(String id) {
    return '訂單 ID：$id';
  }

  @override
  String walkiePlan_razorpayReceiptPaymentId(String id) {
    return '付款 ID：$id';
  }

  @override
  String walkiePlan_razorpayReceiptPlan(String plan) {
    return '計劃：$plan';
  }

  @override
  String get walkiePlan_razorpayReceiptStatusCompleted => '狀態：已完成';

  @override
  String get walkiePlan_razorpayReceiptTitle => 'FG Tracker 付款收據';

  @override
  String get walkiePlan_razorpayRetryPayment => '重試付款';

  @override
  String get walkiePlan_razorpaySecureCheckout => '由 Razorpay 提供支援的安全結帳';

  @override
  String get walkiePlan_razorpaySslEncrypted => '交易採用端對端 256 位元 SSL 安全加密。';

  @override
  String get walkiePlan_razorpaySubscriptionDesc => '對講機訂閱';

  @override
  String get walkiePlan_razorpaySupportedModes => '支援的支付方式';

  @override
  String get walkiePlan_razorpayTotalPayableAmount => '應付總額';

  @override
  String walkiePlan_razorpayUnableToLaunch(String error) {
    return '無法啟動支付網關：$error';
  }

  @override
  String get walkiePlan_razorpayVerifyFailed => '付款驗證失敗。';

  @override
  String get walkiePlan_restorePurchases => '恢復購買';

  @override
  String get walkiePlan_safeRoutePlanFallback => '安全路線方案';

  @override
  String get walkiePlan_seatAssignedSeat => '指定座位';

  @override
  String get walkiePlan_seatAssignment => '座位分配';

  @override
  String get walkiePlan_seatTeamAccess => '團隊訪問';

  @override
  String get walkiePlan_seatTeamMember => '隊員';

  @override
  String get walkiePlan_secureEncryptedPayment => '安全加密的支付';

  @override
  String get walkiePlan_successAccessActivated => '訪問已激活';

  @override
  String get walkiePlan_successAccessActivatedDesc => '您的個人對講機存取現已啟用。';

  @override
  String get walkiePlan_successAmountPaid => '支付金額';

  @override
  String get walkiePlan_successAssignLaterNote =>
      '您可以稍後隨時從「團隊設定」指派 Walkie 存取權限。';

  @override
  String get walkiePlan_successAssignMembers => '分配成員';

  @override
  String get walkiePlan_successAssignWalkieAccess => '分配對講機存取權限';

  @override
  String get walkiePlan_successChooseMembersDesc => '選擇哪些會員可以使用對講機。';

  @override
  String get walkiePlan_successContinueHome => '繼續首頁';

  @override
  String get walkiePlan_successDateTime => '日期和時間';

  @override
  String get walkiePlan_successDefaultPaymentMethod => 'Razorpay（UPI/卡）';

  @override
  String get walkiePlan_successIndividualActive => '您的個人計畫現已生效';

  @override
  String get walkiePlan_successIndividualActiveDesc => '您的個人計劃已啟動。回家並開始交談。';

  @override
  String get walkiePlan_successIndividualLinkedNote => '您的個人訂閱已啟用並直接連結到您的帳戶。';

  @override
  String get walkiePlan_successManageAccessNote =>
      '您可以隨時從「團隊設定」管理或變更 Walkie 存取權限。';

  @override
  String get walkiePlan_successMaybeLater => '也許稍後';

  @override
  String get walkiePlan_successNoAccessUntilAssigned =>
      '您的計劃已啟動。在您指派團隊成員之前，他們將沒有 Walkie 存取權限。';

  @override
  String get walkiePlan_successNotNow => '現在不要？';

  @override
  String get walkiePlan_successPaid => '有薪資的';

  @override
  String get walkiePlan_successPaymentId => '付款ID';

  @override
  String get walkiePlan_successPaymentIdCopied => '付款 ID 已複製到剪貼簿！';

  @override
  String get walkiePlan_successPaymentMode => '付款方式';

  @override
  String get walkiePlan_successPaymentReceipt => '付款收據';

  @override
  String get walkiePlan_successPushToTalkDesc => '一鍵通話並立即與您的團隊聯繫。';

  @override
  String get walkiePlan_successRazorpayVerified => '已驗證';

  @override
  String walkiePlan_successReceiptAmount(String amount) {
    return '金額：$amount';
  }

  @override
  String get walkiePlan_successReceiptCopied => '收據詳細資料已複製到剪貼簿！';

  @override
  String walkiePlan_successReceiptDate(String date) {
    return '日期：$date';
  }

  @override
  String get walkiePlan_successReceiptHeader => 'FG Tracker 付款收據';

  @override
  String walkiePlan_successReceiptOrderId(String id) {
    return '訂單 ID：$id';
  }

  @override
  String walkiePlan_successReceiptPaymentId(String id) {
    return '付款 ID：$id';
  }

  @override
  String walkiePlan_successReceiptPaymentMode(String mode) {
    return '付款方式：$mode';
  }

  @override
  String walkiePlan_successReceiptPlan(String plan) {
    return '計劃：$plan';
  }

  @override
  String get walkiePlan_successReceiptStatusCompleted => '狀態：已完成';

  @override
  String get walkiePlan_successSelectChannel => '選擇頻道';

  @override
  String get walkiePlan_successSelectChannelDesc => '加入任何群組或頻道以與會員聯繫。';

  @override
  String get walkiePlan_successSelectMembersDesc => '選擇將使用對講機的團隊成員。';

  @override
  String get walkiePlan_successSetUpTeam => '組建團隊';

  @override
  String get walkiePlan_successSetUpTeamDesc => '邀請成員、管理角色和權限。';

  @override
  String get walkiePlan_successShareReceipt => '分享收據';

  @override
  String get walkiePlan_successStartCommunicating => '開始溝通';

  @override
  String get walkiePlan_successStatus => '地位';

  @override
  String get walkiePlan_successSuccessful => '成功的';

  @override
  String get walkiePlan_successTeamActive => '您的團隊計劃現已生效';

  @override
  String get walkiePlan_successTeamReady => '您的團隊已準備好出發！';

  @override
  String get walkiePlan_successTitle => '購買成功！';

  @override
  String walkiePlan_successValidTill(String date) {
    return '有效期限至 $date';
  }

  @override
  String get walkiePlan_successVisitHome => '存取主螢幕';

  @override
  String get walkiePlan_successWhatsNext => '接下來是什麼？';

  @override
  String get walkiePlan_teamPlan => '團隊計劃';

  @override
  String walkiePlan_teamPlanWithDuration(String duration) {
    return '團隊計劃 ($duration)';
  }

  @override
  String get walkiePlan_trial7DaysPeriod => '7 天試用期';

  @override
  String get walkiePlan_trialActiveLabel => '試用活動中';

  @override
  String get walkiePlan_trialActiveSubscription => '活躍訂閱';

  @override
  String get walkiePlan_trialActiveSubscriptions => '活躍訂閱數';

  @override
  String get walkiePlan_trialAvailableToStart => '可以開始使用';

  @override
  String get walkiePlan_trialCheckConnectionRetry => '請檢查您的網路連接，然後重試。';

  @override
  String get walkiePlan_trialChoosePlanBelow => '選擇下面的計劃以開始使用 Walkie Talkie。';

  @override
  String get walkiePlan_trialChooseSubscription => '選擇訂閱以繼續使用 Walkie Talkie。';

  @override
  String get walkiePlan_trialCompleted => '試用完成';

  @override
  String walkiePlan_trialDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '剩 $count 天',
      one: '還剩 1 天',
    );
    return '$_temp0';
  }

  @override
  String walkiePlan_trialDurationFree(String duration) {
    return '$duration 免費';
  }

  @override
  String walkiePlan_trialEndedOn(String date) {
    return '結束於 $date';
  }

  @override
  String walkiePlan_trialEnjoyAllFeatures(String duration) {
    return '$duration 免費享受 Walkie Talkie 的所有功能。\n無需付款。';
  }

  @override
  String get walkiePlan_trialEnjoyDuringActive => '在有效試用期內享受 Walkie Talkie。';

  @override
  String get walkiePlan_trialErrAccessMissing => '缺少對講機存取資訊。';

  @override
  String get walkiePlan_trialErrFetchDetails => '無法取得對講機詳細資料。';

  @override
  String get walkiePlan_trialErrInvalidResponse => '從伺服器收到的回應無效。';

  @override
  String get walkiePlan_trialErrNoInternetRetry => '沒有網路連線。請檢查您的網路並重試。';

  @override
  String get walkiePlan_trialErrOverviewMissing => '對講機概述資料遺失。';

  @override
  String get walkiePlan_trialErrTimeout => '請求超時。請再試一次。';

  @override
  String get walkiePlan_trialErrUnableToLoad => '無法載入對講機詳細資料。請檢查您的連線。';

  @override
  String get walkiePlan_trialExpired => '試用期已過';

  @override
  String get walkiePlan_trialExpiredLabel => '試用期已過期';

  @override
  String get walkiePlan_trialExpiringSoon => '即將到期';

  @override
  String get walkiePlan_trialFeatClearAudio => '清晰的音訊';

  @override
  String get walkiePlan_trialFeatClearAudioDesc => '高品質語音';

  @override
  String get walkiePlan_trialFeatGroupComm => '團體交流';

  @override
  String get walkiePlan_trialFeatGroupCommDesc => '與您的團隊聯繫';

  @override
  String get walkiePlan_trialFeatPtt => '一鍵通';

  @override
  String get walkiePlan_trialFeatPttDesc => '即時語音通訊';

  @override
  String get walkiePlan_trialFeatUnlimited => '無限使用';

  @override
  String get walkiePlan_trialFeatUnlimitedDesc => '使用無任何限制';

  @override
  String get walkiePlan_trialFreeAvailable => '提供免費試用';

  @override
  String get walkiePlan_trialFreeTrialLabel => '免費試用';

  @override
  String get walkiePlan_trialFreeTrialRunning => '免費試運行';

  @override
  String get walkiePlan_trialFullAccess => '完全存取所有功能';

  @override
  String get walkiePlan_trialFullyConsumed => '您的免費試用已完全用完。';

  @override
  String get walkiePlan_trialHasEnded => '您的試用期已結束';

  @override
  String get walkiePlan_trialHeaderInstant => '即時與您的團隊溝通';

  @override
  String get walkiePlan_trialHeaderPlanStatus => '您的方案和訂閱狀態';

  @override
  String walkiePlan_trialHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 小時',
      one: '1小時',
    );
    return '$_temp0';
  }

  @override
  String walkiePlan_trialHoursLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '剩 $count 小時',
      one: '還剩 1 小時',
    );
    return '$_temp0';
  }

  @override
  String walkiePlan_trialHr(int count) {
    return '$count 小時';
  }

  @override
  String walkiePlan_trialHrMin(int hours, int minutes) {
    return '$hours 小時 $minutes 分鐘';
  }

  @override
  String get walkiePlan_trialIsActive => '您的試用正在進行中';

  @override
  String walkiePlan_trialMin(int count) {
    return '$count 分鐘';
  }

  @override
  String walkiePlan_trialMinSec(int minutes, int seconds) {
    return '$minutes 分 $seconds 秒';
  }

  @override
  String walkiePlan_trialMinsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '剩 $count 分鐘',
      one: '還剩 1 分鐘',
    );
    return '$_temp0';
  }

  @override
  String walkiePlan_trialMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 分鐘',
      one: '1分鐘',
    );
    return '$_temp0';
  }

  @override
  String get walkiePlan_trialNoActivePlan => '沒有積極的計劃';

  @override
  String get walkiePlan_trialNoCardRequired => '7 天內隨時使用 • 無信用卡';

  @override
  String get walkiePlan_trialNoInternetTitle => '無網路連線';

  @override
  String walkiePlan_trialNoPaymentNow(String price) {
    return '現在不需要付款。試用後，如果您願意，可以選擇繼續付費方案（$price/人）。';
  }

  @override
  String get walkiePlan_trialPeriodMonth => '月';

  @override
  String get walkiePlan_trialRetrying => '正在重試...';

  @override
  String walkiePlan_trialSec(int count) {
    return '$count 秒';
  }

  @override
  String walkiePlan_trialStartFreeTrial(String duration) {
    return '開始 $duration 免費試用';
  }

  @override
  String get walkiePlan_trialStartYourFreeTrial => '開始免費試用';

  @override
  String get walkiePlan_trialStatusCompleted => '完全的';

  @override
  String get walkiePlan_trialStatusExpired => '已到期';

  @override
  String get walkiePlan_trialSubscriptionActive => '訂閱活躍';

  @override
  String get walkiePlan_trialSubscriptionEndedMsg =>
      '您的對講機訂閱已結束。更新計劃以繼續與您的團隊交談。';

  @override
  String get walkiePlan_trialSubscriptionExpired => '訂閱已過期';

  @override
  String get walkiePlan_trialTalkFree => '與您的小組自由交談。';

  @override
  String walkiePlan_trialTalkFreeTill(String date) {
    return '與您的小組自由交談直至 $date。';
  }

  @override
  String get walkiePlan_trialTeamAccessMsg => '您可以透過團隊計劃造訪 Walkie Talkie。';

  @override
  String walkiePlan_trialTimeLeft(String time) {
    return '$time 左';
  }

  @override
  String get walkiePlan_trialTimeRemaining => '剩餘試用時間';

  @override
  String get walkiePlan_trialTimeUsedUp => '試用時間已用完';

  @override
  String get walkiePlan_trialTryAgain => '再試一次';

  @override
  String get walkiePlan_trialUnableToLoadTitle => '無法載入對講機';

  @override
  String get walkiePlan_trialUsage => '試用使用';

  @override
  String get walkiePlan_trialUseAnytime7Days => '7天內隨時試用';

  @override
  String walkiePlan_trialUseWithin7Days(String duration) {
    return '7 天內隨時使用您的 $duration 試用版。';
  }

  @override
  String get walkiePlan_trialUsed => '試用';

  @override
  String get walkiePlan_trialValidityPeriod => '試用有效期限';

  @override
  String get walkiePlan_trialWalkieTalkieTitle => '對講機';

  @override
  String get walkiePlan_trialWhatYouCanDo => '試用期間您可以做什麼';

  @override
  String get walkiePlan_unableToConnect => '無法連接到伺服器。請再試一次。';

  @override
  String get walkiePlan_yearlyPlan => '年度計劃';

  @override
  String get walkie_aMember => '會員';

  @override
  String get walkie_accept => '接受';

  @override
  String get walkie_activeAccess => '主動訪問';

  @override
  String get walkie_activeBadge => '積極的';

  @override
  String walkie_activeInWalkie(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 在 Walkie 活躍',
      one: '1 活躍於 Walkie',
    );
    return '$_temp0';
  }

  @override
  String get walkie_activeMember => '活躍會員';

  @override
  String get walkie_admin => '行政';

  @override
  String get walkie_adminMuted => '管理員 • 靜音';

  @override
  String get walkie_adminOnlyAction => '限管理員操作';

  @override
  String get walkie_adminOnlyActionMessage => '只有群組管理員可以向成員發送通知警報。';

  @override
  String walkie_alertSentMessage(String name) {
    return '通知已發送至 $name。 10 秒後可重試。';
  }

  @override
  String get walkie_alertSentTitle => '警報已發送';

  @override
  String get walkie_assignMembersToCommunicate => '指定成員在該群組中進行交流';

  @override
  String get walkie_assignedByYou => '由您分配';

  @override
  String walkie_assignedCount(int count) {
    return '已分配 ($count)';
  }

  @override
  String get walkie_assignedSeats => '指定座位';

  @override
  String get walkie_audioBluetooth => '藍牙';

  @override
  String get walkie_audioHeadset => '耳機';

  @override
  String get walkie_audioOutput => '音訊輸出';

  @override
  String get walkie_audioPhone => '電話';

  @override
  String get walkie_audioSpeaker => '揚聲器';

  @override
  String get walkie_audioWiredHeadphones => '有線耳機';

  @override
  String walkie_autoUnlockIn(int seconds) {
    return '在 ${seconds}s 內自動解鎖';
  }

  @override
  String get walkie_availableMembers => '可用會員';

  @override
  String walkie_canAssignUpTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '您最多可以在此群組中指派 $count 名成員',
      one: '',
    );
    return '$_temp0';
  }

  @override
  String get walkie_cannotRemoveOtherAdminSeat => '無法刪除其他管理員分配的席位';

  @override
  String get walkie_cannotSpeak => '無法在此頻道上發言';

  @override
  String get walkie_channelBusy => '頻道繁忙';

  @override
  String get walkie_channelLocked => '頻道鎖定';

  @override
  String get walkie_channelSpeaking => '頻道講...';

  @override
  String walkie_channelSwitchErrorMessage(String group) {
    return '無法將 $group 設定為活動發言頻道。';
  }

  @override
  String get walkie_channelSwitchErrorTitle => '通道切換錯誤';

  @override
  String get walkie_channelUnlocked => '頻道已解鎖';

  @override
  String get walkie_chat => '聊天';

  @override
  String get walkie_checkNetworkTryAgain => '請檢查您的網路連線並重試。';

  @override
  String get walkie_chooseAPlan => '選擇一個計劃';

  @override
  String get walkie_connected => '已連接';

  @override
  String get walkie_connectedWaiting => '已連接至頻道 • 等待其他人加入';

  @override
  String get walkie_connectingChannel => '正在連接至頻道...';

  @override
  String get walkie_consumingTrial => '消費試用...';

  @override
  String get walkie_continueListenOnly => '繼續以僅監聽模式';

  @override
  String walkie_currentlyAssigned(int count) {
    return '目前已分配 ($count)';
  }

  @override
  String get walkie_defaultGroupName => '對講機組';

  @override
  String get walkie_description => '描述';

  @override
  String get walkie_disconnected => '已斷開連接';

  @override
  String get walkie_editAssignedMembers => '編輯分配的成員';

  @override
  String get walkie_enable => '使能夠';

  @override
  String walkie_errorWithDetails(String details) {
    return '錯誤：$details';
  }

  @override
  String get walkie_exitWalkie => '退出對講機';

  @override
  String get walkie_exitWalkieMessage => '您將中斷與此便攜式頻道的連線。您仍將是該群組的成員。';

  @override
  String get walkie_exitWalkieTitle => '退出對講機？';

  @override
  String get walkie_fairConnection => '公平連接';

  @override
  String walkie_fairConnectionMs(int ms) {
    return '公平連結（${ms}ms）';
  }

  @override
  String get walkie_featureAllDevices => '在所有設備上使用';

  @override
  String get walkie_featureEasyCoordination => '易組\n協調';

  @override
  String get walkie_featureHoldToTalk => '按住說話';

  @override
  String get walkie_featurePtt => '一鍵通\n溝通';

  @override
  String get walkie_featureQuickGroup => '快速組\n溝通';

  @override
  String get walkie_featureRealtime => '即時連線';

  @override
  String get walkie_featureSafeReliable => '安全可靠';

  @override
  String get walkie_featureStayConnected => '始終保持聯繫';

  @override
  String get walkie_featureTeamCommunication => '團隊溝通';

  @override
  String get walkie_featureUnlimited => '無限';

  @override
  String get walkie_fieldTeam => '現場團隊';

  @override
  String get walkie_freeTrialEnded => '免費試用結束';

  @override
  String get walkie_freeTrialEndedMessage =>
      '您的 Walkie Talkie 1 小時免費試用期已結束。\n立即升級以繼續使用群組通訊\n與你的團隊。';

  @override
  String get walkie_freeTrialEndedTitle => '免費試用已結束';

  @override
  String get walkie_genericError => '對講機錯誤';

  @override
  String get walkie_getPlan => '獲取計劃';

  @override
  String walkie_goodConnectionMs(int ms) {
    return '連接良好（${ms}ms）';
  }

  @override
  String walkie_groupCode(String code) {
    return '團體代碼：$code';
  }

  @override
  String get walkie_groupCommunication => '團體交流';

  @override
  String get walkie_groupFallback => '團體';

  @override
  String get walkie_groupMembers => '團體成員';

  @override
  String get walkie_heroSubtitle => '使用一鍵通語音與您的團隊進行通信\n無需撥打電話。';

  @override
  String get walkie_heroTitle => '保持聯繫，即時通話';

  @override
  String get walkie_holdToTalk => '按住通話';

  @override
  String get walkie_holdToTalkSlideLock => '按住通話，向上滑動鎖定';

  @override
  String get walkie_inWalkieChannel => '在對講頻道中';

  @override
  String get walkie_individualActiveUpgrade =>
      '個人計畫處於活動狀態（僅限自助訪問） • 升級到團隊計畫以指派成員。';

  @override
  String get walkie_individualLimitMessage =>
      '您的个人计划仅允许 1 个会员席位。若要分配多個成員並連接整個團隊，請升級至團隊計畫。';

  @override
  String get walkie_individualPlan => '個人計劃';

  @override
  String walkie_individualSelectedCount(int count) {
    return '$count/1（個人）';
  }

  @override
  String get walkie_individualSelfOnlyUpgrade => '個人方案（僅限自行存取） • 升級至團隊以指派會員';

  @override
  String get walkie_individualSubscribedSelf => '個人方案•自行訂閱';

  @override
  String get walkie_info => '資訊';

  @override
  String walkie_isSpeaking(String name) {
    return '$name 在講話...';
  }

  @override
  String walkie_isTalking(String name) {
    return '$name 在說話...';
  }

  @override
  String walkie_joinedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 已加入',
      one: '',
    );
    return '$_temp0';
  }

  @override
  String walkie_lastSeen(String time) {
    return '最後一次見到 $time';
  }

  @override
  String get walkie_listenOnly => '只聽';

  @override
  String get walkie_listenOnlyTapPlan => '僅收聽 — 點擊查看計劃';

  @override
  String get walkie_listening => '聽力';

  @override
  String get walkie_listeningOnly => '只聽';

  @override
  String get walkie_live => '居住';

  @override
  String get walkie_lockTimeout => '鎖定逾時 — 麥克風已釋放';

  @override
  String get walkie_lockedTapMic => '鎖定 — 點擊麥克風即可停止';

  @override
  String get walkie_maybeLater => '也許稍後';

  @override
  String get walkie_member => '成員';

  @override
  String get walkie_membersInChannel => '頻道內的會員';

  @override
  String walkie_membersOnlineLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 會員線上',
      one: '會員線上',
    );
    return '$_temp0';
  }

  @override
  String get walkie_membersUpdateFailed => '無法更新已指派的成員';

  @override
  String get walkie_membersUpdated => '分配的成員已成功更新';

  @override
  String get walkie_micAccessRequired => '需要使用麥克風才能講話。';

  @override
  String get walkie_micDisabledMessage =>
      '設備設定中禁用了麥克風存取。若要在此群組中發言，請在「設定」中允許使用麥克風。\n\n您仍然可以聆聽其他成員的發言。';

  @override
  String get walkie_micPermissionRequired => '需要麥克風許可';

  @override
  String get walkie_micPermissionTitle => '麥克風權限';

  @override
  String get walkie_micRequiredMessage =>
      '在此對講機組中講話需要麥克風許可。\n\n您仍然可以在不啟用麥克風的情況下收聽其他人的講話。';

  @override
  String get walkie_muteMe => '將我靜音';

  @override
  String get walkie_muted => '靜音';

  @override
  String get walkie_mutedInWalkie => '靜音 • 在 Walkie 中';

  @override
  String get walkie_mutedListeningOnly => '您已靜音 — 僅可聆聽';

  @override
  String walkie_nameSpeaking(String name) {
    return '$name 講...';
  }

  @override
  String get walkie_noActivePlan => '沒有積極的計劃';

  @override
  String get walkie_noAvailableMembers => '沒有可用的會員';

  @override
  String get walkie_noBluetoothDevice => '未連接藍牙音訊設備。請在設定中配對您的藍牙耳機。';

  @override
  String get walkie_noGroupsFound => '未找到群組';

  @override
  String get walkie_noMembersAssigned => '目前沒有分配成員';

  @override
  String get walkie_noMembersFound => '沒有找到會員';

  @override
  String get walkie_noMembersFoundTitle => '未找到會員';

  @override
  String get walkie_noMembersMatch => '沒有會員匹配';

  @override
  String walkie_noMembersMatchQuery(String query) {
    return ' $query';
  }

  @override
  String get walkie_noMembersToAssign => '沒有可供分配的群組成員。';

  @override
  String get walkie_noNameGroup => '無名組';

  @override
  String get walkie_noPlanSubscribeAssign => '沒有活動計畫 • 訂閱以分配會員';

  @override
  String get walkie_noSeatMessage =>
      '您有一個有效的團隊計劃，但所有有效的語音席位目前已分配給其他團隊成員。\n\n您可以即時收聽群組對話，但要發言，您必須為自己分配座位或升級您的套餐。';

  @override
  String get walkie_noSeatTitle => '未分配語音席位';

  @override
  String get walkie_noSeatsRefreshing => '沒有可用的團隊座位。正在刷新會員清單...';

  @override
  String get walkie_noSubscriptionMessage =>
      '您沒有有效的 Walkie Talkie 訂閱。訂閱計劃以分配成員並開始即時語音通訊。';

  @override
  String get walkie_noTeamSubscription => '未找到有效的團隊訂閱';

  @override
  String get walkie_noValidMembers => '沒有選擇分配有效的成員';

  @override
  String get walkie_noVoiceSeatListenOnly => '未分配語音席位 — 您處於僅聽模式';

  @override
  String get walkie_noWiredDevice => '未連接有線耳機或耳麥。請將它們插入您的設備。';

  @override
  String get walkie_notConnected => '未連接';

  @override
  String get walkie_notifLeave => '離開';

  @override
  String get walkie_notifOpenWalkie => '打開對講機';

  @override
  String walkie_notifStoppedTalking(String name) {
    return '$name 停止說話';
  }

  @override
  String walkie_notifTalking(String name) {
    return '$name 正在說話';
  }

  @override
  String walkie_notificationSettingFailed(String group) {
    return '無法更新 $group 的通知設定。請再試一次。';
  }

  @override
  String get walkie_notificationSettingTitle => '通知設定';

  @override
  String get walkie_onlyAdminCanAlert => '只有群組管理員可以發送警報';

  @override
  String get walkie_openWalkieTalkie => '打開對講機';

  @override
  String get walkie_otherTeam => '其他團隊';

  @override
  String get walkie_othersWontHear => '其他人不會聽到你的聲音';

  @override
  String get walkie_planRequiredTitle => '需要對講機計劃';

  @override
  String get walkie_planRequiredToTalk => '談話需要計劃';

  @override
  String get walkie_planStartsOnFirstAssign => '計劃在分配第一個成員時開始。';

  @override
  String get walkie_poorConnection => '網路連線不良 — 音訊可能滯後';

  @override
  String get walkie_preparingAudio => '正在準備音訊...';

  @override
  String get walkie_purchaseTeamPlanToAssign => '購買團隊計劃以向成員分配對講機存取權。';

  @override
  String get walkie_purchaseUpgradePlan => '購買/升級計劃';

  @override
  String get walkie_ready => '準備好';

  @override
  String get walkie_reconnecting => '正在重新連接...';

  @override
  String get walkie_reconnectingServer => '正在重新連接對講機伺服器...';

  @override
  String get walkie_releaseToStop => '鬆開即可停止';

  @override
  String get walkie_removeAll => '全部刪除';

  @override
  String get walkie_searchGroups => '搜尋群組';

  @override
  String get walkie_searchMembers => '搜尋會員...';

  @override
  String walkie_seatsFraction(int assigned, int total) {
    return '$assigned/$total 座位';
  }

  @override
  String walkie_seatsSummary(int total, int assigned, int available) {
    return '$total 總席位數 • $assigned 已指派 • $available 可用';
  }

  @override
  String walkie_seatsUsed(String assigned, String total) {
    return '已使用 $assigned / $total 座位';
  }

  @override
  String walkie_secondsShort(int seconds) {
    return '${seconds}s';
  }

  @override
  String get walkie_selectAtLeastOne => '請至少選擇一名成員進行分配';

  @override
  String get walkie_selectGroupFirst => '請先選擇群組';

  @override
  String get walkie_selectGroupToConnect => '選擇要連接的群組';

  @override
  String get walkie_selected => '已選擇';

  @override
  String get walkie_selfAccess => '自助訪問';

  @override
  String get walkie_selfPlan => '自我計劃';

  @override
  String get walkie_slideUpToLock => '向上滑動即可鎖定';

  @override
  String get walkie_someone => '有人';

  @override
  String get walkie_someoneSpeaking => '有人在說話…';

  @override
  String get walkie_speaking => '請講...';

  @override
  String walkie_startFreeTrial(String duration) {
    return '開始 $duration 免費試用';
  }

  @override
  String get walkie_strongConnection => '強連接';

  @override
  String walkie_strongConnectionMs(int ms) {
    return '強連接（${ms}ms）';
  }

  @override
  String get walkie_subscribeToStartTalk => '訂閱以開始語音通話並分配會員';

  @override
  String get walkie_subscribed => '已訂閱';

  @override
  String get walkie_talking => '說...';

  @override
  String get walkie_tapToUnlock => '點擊解鎖';

  @override
  String get walkie_teamAssignedElsewhere => '團隊計劃• 分配到其他地方';

  @override
  String get walkie_teamPlan => '團隊計劃';

  @override
  String get walkie_teamPlanRequired => '需要團隊計劃';

  @override
  String get walkie_teamPlanRequiredToAssign => '分配成員需要團隊計劃';

  @override
  String get walkie_teamPlanStatus => '團隊計劃狀態';

  @override
  String get walkie_teamSeatMember => '團隊席位成員';

  @override
  String get walkie_title => '對講機';

  @override
  String walkie_totalCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 總計',
      one: '共 1 條',
    );
    return '$_temp0';
  }

  @override
  String get walkie_trialActive1hr => '1 小時試用有效';

  @override
  String get walkie_trialEndedSubscribe => '免費試用已結束 - 請訂閱以繼續';

  @override
  String get walkie_unableToConnectReconnecting => '無法連線至頻道 — 正在重新連線……';

  @override
  String get walkie_unavailable => '不可用';

  @override
  String walkie_updateMembers(int assigned, int total) {
    return '更新成員 ($assigned/$total)';
  }

  @override
  String get walkie_updatingMembers => '正在更新成員...';

  @override
  String get walkie_upgradeAddSeats => '升級和添加座位';

  @override
  String get walkie_upgradeNow => '立即升級';

  @override
  String get walkie_upgradeTeamAssign => '升級至團隊計畫（分配成員）';

  @override
  String get walkie_upgradeToTeamPlan => '升級至團隊計劃';

  @override
  String walkie_userCancelled(String name) {
    return '$name 已取消';
  }

  @override
  String walkie_userJoined(String name) {
    return '$name 加入';
  }

  @override
  String walkie_userLeft(String name) {
    return '$name 左';
  }

  @override
  String walkie_validTill(String date) {
    return '有效期限至 $date';
  }

  @override
  String get walkie_viewPlan => '查看計劃';

  @override
  String get walkie_voiceNotPermitted => '不允許語音傳輸';

  @override
  String get walkie_weakSignal => '訊號弱';

  @override
  String walkie_weakSignalMs(int ms) {
    return '弱訊號（${ms}ms）';
  }

  @override
  String get walkie_youAreConnected => '您已連線';

  @override
  String get walkie_yourVoiceAccess => '您的語音訪問';

  @override
  String widget_inviteDownloadLinks(String playStoreLink, String appStoreLink) {
    return 'Android 版下載：$playStoreLink\n\niOS 下載：$appStoreLink';
  }

  @override
  String get widget_live => '居住';

  @override
  String get widget_lostConnection => '失去連接';

  @override
  String get widget_manageGroups => '輕鬆管理您的群組';

  @override
  String get widget_noInternetBody => '哎呀...找不到網路連線。檢查你的連接';

  @override
  String get widget_notSeenYet => '還沒見過';

  @override
  String get widget_pinnedMessage => '置頂訊息';

  @override
  String get widget_private => '私人的';

  @override
  String get widget_refreshPage => '重新整理頁面';

  @override
  String get widget_seen => '見過';

  @override
  String widget_seenCount(int count) {
    return '($count)';
  }

  @override
  String widget_seenCountOfTotal(int count, int total) {
    return ' $count $total';
  }

  @override
  String get widget_somethingWentWrongTitle => '出了點問題';

  @override
  String get widget_userFallback => '使用者';

  @override
  String get comingSoon_attendanceTitle => '考勤';

  @override
  String get comingSoon_attendanceDescription =>
      '智慧 GPS 打卡、班次追蹤以及即時團隊考勤報告即將推出。';

  @override
  String get comingSoon_attendanceFeatureGpsTitle => 'GPS 打卡';

  @override
  String get comingSoon_attendanceFeatureGpsSubtitle => '已驗證的位置與班次紀錄';

  @override
  String get comingSoon_attendanceFeatureReportsTitle => '團隊報告';

  @override
  String get comingSoon_attendanceFeatureReportsSubtitle => '每日與每月摘要';

  @override
  String get comingSoon_bannerTitle => '付費橫幅';

  @override
  String get comingSoon_bannerDescription => '透過主畫面贊助橫幅、在地精準投放以及即時點擊洞察推廣您的業務。';

  @override
  String get comingSoon_bannerFeatureAdsTitle => '贊助廣告';

  @override
  String get comingSoon_bannerFeatureAdsSubtitle => '全球及按位置精準觸及';

  @override
  String get comingSoon_bannerFeatureAnalyticsTitle => '即時分析';

  @override
  String get comingSoon_bannerFeatureAnalyticsSubtitle => '曝光次數與 CTA 追蹤';

  @override
  String get comingSoon_safeKidsTitle => '兒童安全';

  @override
  String get comingSoon_safeKidsDescription =>
      '兒童位置簽到、學校與到家抵達通知以及可靠的家庭安全工具即將推出。';

  @override
  String get comingSoon_safeKidsFeatureAlertsTitle => '抵達警報';

  @override
  String get comingSoon_safeKidsFeatureAlertsSubtitle => '學校與到家簽到';

  @override
  String get comingSoon_safeKidsFeatureShieldTitle => '家庭守護';

  @override
  String get comingSoon_safeKidsFeatureShieldSubtitle => '兒童安全區保護';

  @override
  String get voiceTyping_micAccessTitle => '麥克風權限';

  @override
  String get voiceTyping_micPermissionMessage => '需要麥克風權限才能使用語音輸入。';

  @override
  String get voiceTyping_speakToTypeSemantics => '說話輸入';

  @override
  String get voiceTyping_didntCatchTitle => '沒聽清楚';

  @override
  String get voiceTyping_tryAgain => '再試一次';

  @override
  String get voiceTyping_somethingWentWrongTitle => '發生錯誤';

  @override
  String get voiceTyping_unavailableError => '此裝置不支援語音輸入。';

  @override
  String get voiceTyping_cancelSemantics => '取消語音輸入';

  @override
  String get voiceTyping_stopRecordingSemantics => '輕觸停止錄音';

  @override
  String get voiceTyping_toggleLanguageSemantics => '切換語音辨識語言';

  @override
  String get voiceTyping_yourVoiceTitle => '您的語音';

  @override
  String get voiceTyping_doneSemantics => '完成語音輸入';

  @override
  String get voiceTyping_pauseVoiceSemantics => '暫停語音';

  @override
  String get voiceTyping_playVoiceSemantics => '播放語音';

  @override
  String get voiceTyping_reviewHint => '再次聆聽您的語音。文字已填入訊息欄中，您可以在傳送前編輯。';

  @override
  String get voiceTyping_reRecordSemantics => '重新錄製語音訊息';

  @override
  String get voiceTyping_deleteSemantics => '刪除語音文字';

  @override
  String get payHistory_allPlans => '所有方案';

  @override
  String get payHistory_applyRange => '套用範圍';

  @override
  String get payHistory_clear => '清除';

  @override
  String get payHistory_clearAll => '全部清除';

  @override
  String get payHistory_clearFilters => '清除篩選';

  @override
  String get payHistory_contactSupport => '聯絡支援';

  @override
  String get payHistory_dateCustomRange => '自訂範圍';

  @override
  String get payHistory_dateLast30Days => '最近 30 天';

  @override
  String get payHistory_dateLast3Months => '最近 3 個月';

  @override
  String get payHistory_dateLast7Days => '最近 7 天';

  @override
  String get payHistory_dateThisYear => '今年';

  @override
  String payHistory_daysCount(int count) {
    return '$count 天';
  }

  @override
  String get payHistory_detailsTitle => '付款詳情';

  @override
  String get payHistory_download => '下載';

  @override
  String get payHistory_downloadPdf => '下載 PDF';

  @override
  String get payHistory_downloading => '正在下載...';

  @override
  String get payHistory_fieldAdTitle => '廣告標題';

  @override
  String get payHistory_fieldBilling => '帳單';

  @override
  String get payHistory_fieldCoupon => '優惠券';

  @override
  String get payHistory_fieldGroup => '群組';

  @override
  String payHistory_fieldGst(String percent) {
    return 'GST（$percent%）';
  }

  @override
  String get payHistory_fieldPaidVia => '付款方式';

  @override
  String get payHistory_fieldPaymentId => '付款 ID';

  @override
  String get payHistory_fieldPlan => '方案';

  @override
  String get payHistory_fieldPlanPrice => '方案價格';

  @override
  String get payHistory_fieldRuns => '有效期間';

  @override
  String get payHistory_fieldSeats => '席位';

  @override
  String get payHistory_fieldSlot => '版位';

  @override
  String get payHistory_fieldType => '類型';

  @override
  String get payHistory_fieldValid => '有效';

  @override
  String get payHistory_filter => '篩選';

  @override
  String payHistory_filterCount(int count) {
    return '篩選 · $count';
  }

  @override
  String get payHistory_from => '從';

  @override
  String get payHistory_fullDetails => '完整詳情';

  @override
  String get payHistory_generatingPdf => '正在產生 PDF...';

  @override
  String get payHistory_invoice => '發票';

  @override
  String get payHistory_invoiceDownloadError => '無法下載發票 PDF';

  @override
  String get payHistory_invoicePdf => '發票 PDF';

  @override
  String get payHistory_needHelp => '這筆付款需要協助嗎？';

  @override
  String get payHistory_noPaymentsFound => '找不到付款紀錄';

  @override
  String get payHistory_noPaymentsYet => '尚無付款紀錄';

  @override
  String get payHistory_otherMonth => '其他';

  @override
  String payHistory_paymentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 筆付款',
      one: '1 筆付款',
    );
    return '$_temp0';
  }

  @override
  String get payHistory_pdf => 'PDF';

  @override
  String get payHistory_pdfGenerateError => '無法產生 PDF';

  @override
  String get payHistory_pdfInvoicesSubtitle => '將個別收據合併為一個 PDF';

  @override
  String get payHistory_pdfInvoicesTitle => '所有發票';

  @override
  String get payHistory_pdfStatementSubtitle => '將列出的所有付款合併為一個 PDF';

  @override
  String get payHistory_pdfStatementTitle => '對帳單';

  @override
  String get payHistory_planAttendance => '考勤';

  @override
  String get payHistory_planBanner => '橫幅廣告';

  @override
  String get payHistory_planSafeRoute => '安全路線';

  @override
  String get payHistory_planSafeZone => '安全區';

  @override
  String get payHistory_planWalkieTalkie => '對講機';

  @override
  String get payHistory_planWalkieTalkieTeam => '對講機團隊';

  @override
  String get payHistory_searchHint => '搜尋方案、金額或 ID';

  @override
  String payHistory_seatsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個席位',
      one: '1 個席位',
    );
    return '$_temp0';
  }

  @override
  String get payHistory_sectionDate => '日期';

  @override
  String get payHistory_sectionPlan => '方案';

  @override
  String get payHistory_sectionStatus => '狀態';

  @override
  String get payHistory_selectDate => '選擇';

  @override
  String payHistory_shareAmount(String amount) {
    return '金額：$amount';
  }

  @override
  String payHistory_shareDate(String date) {
    return '日期：$date';
  }

  @override
  String payHistory_sharePlan(String plan) {
    return '方案：$plan';
  }

  @override
  String get payHistory_shareReceiptHeader => 'FG Tracker - 付款收據';

  @override
  String payHistory_shareStatus(String status) {
    return '狀態：$status';
  }

  @override
  String payHistory_showPaymentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 筆付款',
      one: '1 筆付款',
    );
    return '顯示 $_temp0';
  }

  @override
  String payHistory_slideNumber(String number) {
    return '投影片 $number';
  }

  @override
  String payHistory_slotNumber(String number) {
    return '版位 $number';
  }

  @override
  String get payHistory_sortAmountHighToLow => '金額：由高到低';

  @override
  String get payHistory_sortAmountLowToHigh => '金額：由低到高';

  @override
  String get payHistory_sortBy => '排序方式';

  @override
  String get payHistory_sortNewestFirst => '最新優先';

  @override
  String get payHistory_sortOldestFirst => '最舊優先';

  @override
  String get payHistory_sortPillHighLow => '高–低';

  @override
  String get payHistory_sortPillLowHigh => '低–高';

  @override
  String get payHistory_sortPillNewest => '最新';

  @override
  String get payHistory_sortPillOldest => '最舊';

  @override
  String get payHistory_statusAll => '全部';

  @override
  String get payHistory_statusFailed => '失敗';

  @override
  String get payHistory_statusPaid => '已付款';

  @override
  String get payHistory_statusPending => '待處理';

  @override
  String get payHistory_statusRefunded => '已退款';

  @override
  String get payHistory_title => '付款紀錄';

  @override
  String get payHistory_to => '至';

  @override
  String get payHistory_typeIndividual => '個人';

  @override
  String get payHistory_usesCurrentFilter => '套用您目前的篩選條件';

  @override
  String get payHistory_weekdayFri => '五';

  @override
  String get payHistory_weekdayMon => '一';

  @override
  String get payHistory_weekdaySat => '六';

  @override
  String get payHistory_weekdaySun => '日';

  @override
  String get payHistory_weekdayThu => '四';

  @override
  String get payHistory_weekdayTue => '二';

  @override
  String get payHistory_weekdayWed => '三';

  @override
  String get storage_title => '資料與儲存空間';

  @override
  String get storage_sectionCalls => '通話';

  @override
  String get storage_useLessDataForCalls => '通話時減少數據用量';

  @override
  String get storage_useLessDataOnSubtitle => '開啟（預設）— 針對低速網路最佳化';

  @override
  String get storage_useLessDataOffSubtitle => '關閉 — HD 音訊與視訊（會消耗更多行動數據）';

  @override
  String get storage_sectionMediaUploadQuality => '媒體上傳畫質';

  @override
  String get storage_photoUploadQuality => '照片上傳畫質';

  @override
  String get storage_videoUploadQuality => '影片上傳畫質';

  @override
  String get storage_sectionAutoDownloadMobile => '媒體自動下載（使用行動數據時）';

  @override
  String get storage_photosOnMobileData => '行動數據時自動下載照片';

  @override
  String get storage_videosOnMobileData => '行動數據時自動下載影片';

  @override
  String get storage_documentsOnMobileData => '行動數據時自動下載文件';

  @override
  String get storage_autoDownloadEnabled => '已啟用自動下載';

  @override
  String get storage_autoDownloadOffSubtitle => '關閉（預設）— 點擊下載';

  @override
  String get storage_sectionAutoDownloadWifi => '媒體自動下載（連線至 Wi-Fi 時）';

  @override
  String get storage_photosOnWifi => 'Wi-Fi 下自動下載照片';

  @override
  String get storage_videosOnWifi => 'Wi-Fi 下自動下載影片';

  @override
  String get storage_autoDownloadEnabledWifi => '已啟用 Wi-Fi 自動下載';

  @override
  String get storage_sectionLocationSync => '位置與背景同步';

  @override
  String get storage_liveLocationSyncFrequency => '即時位置同步頻率';

  @override
  String get storage_backgroundPreloading => '背景預先載入';

  @override
  String get storage_backgroundPreloadingOnSubtitle => '在背景預先載入聯絡人與動態';

  @override
  String get storage_backgroundPreloadingOffSubtitle => '關閉（預設）— 節省數據與電量';

  @override
  String get storage_restoredDefaultsToast => '已還原為低用量 / 數據節省預設值';

  @override
  String get storage_resetToDefaults => '重設為低用量 / 數據節省預設值';

  @override
  String get storage_qualityLow => '數據節省（低畫質 — 建議用於慢速網路）';

  @override
  String get storage_qualityStandard => '標準（平衡）';

  @override
  String get storage_qualityHigh => '最佳畫質（消耗更多行動數據）';

  @override
  String get storage_locationSuperSaver => '超級省流（每 1 分鐘 / 100 公尺）';

  @override
  String get storage_locationLow => '數據與電量節省（低 — 每 30 秒 / 50 公尺）';

  @override
  String get storage_locationBalanced => '平衡（每 15 秒 / 25 公尺）';

  @override
  String get storage_locationHigh => '即時（高 — 每 5 秒 / 10 公尺）';

  @override
  String get chat_unableToPlayVideo => '無法播放影片';

  @override
  String get chat_opening => '正在開啟...';

  @override
  String get chat_openInExternalPlayer => '在外部播放器中開啟';

  @override
  String get chat_optimizingVideo => '正在最佳化影片...';

  @override
  String get chat_editPhoto => '編輯照片';

  @override
  String get chat_typeSomethingHint => '輸入內容...';

  @override
  String chat_maxMediaLimit(int count) {
    return '最多只能分享 $count 個媒體項目';
  }

  @override
  String chat_sendingTo(String name) {
    return '正在傳送給 $name';
  }

  @override
  String get chat_tapToRetry => '點擊重試';

  @override
  String chat_uploadingProgress(int current, int total, int percent) {
    return '正在上傳第 $current / $total 個 • $percent%';
  }

  @override
  String get chat_translationLanguageTitle => '聊天翻譯語言';

  @override
  String get chat_translationLanguageSubtitle => '在任何訊息上向左滑動即可翻譯成此語言';

  @override
  String get chat_searchLanguageHint => '搜尋語言';

  @override
  String get chat_noLanguageFound => '找不到語言';

  @override
  String chat_languageDefaultToHindi(String language) {
    return '$language（預設 → 印地語）';
  }

  @override
  String get chat_tapToDownload => '點擊下載';

  @override
  String get chat_disappearingMessages => '限時訊息';

  @override
  String get chat_disappearingMessagesDesc =>
      '為了提升隱私保護與節省儲存空間，此聊天中的所有新訊息將在所選時間後自動消失。';

  @override
  String get chat_messageTimer => '訊息計時器';

  @override
  String get chat_disappearingOff => '已關閉限時訊息';

  @override
  String chat_disappearingSetTo(String duration) {
    return '限時訊息已設為 $duration';
  }

  @override
  String chat_disappearingBanner(String duration) {
    return '限時訊息已開啟 · 新訊息將於 $duration 後消失。點擊變更。';
  }

  @override
  String get chat_tapToDownloadVideo => '點擊下載影片';

  @override
  String get call_maxParticipantsToast => '通話最多支援 32 位參與者';

  @override
  String get call_selectAtLeastOne => '請至少選擇一人';

  @override
  String get call_newGroupCall => '發起群組通話';

  @override
  String get call_selectUpTo31 => '最多選擇 31 位聯絡人或群組成員';

  @override
  String call_selectedCountLower(int count) {
    return '已選 $count 人';
  }

  @override
  String get call_searchContactsOrGroupMembers => '搜尋聯絡人或群組成員';

  @override
  String get call_noContactsOrGroupMembers => '沒有可用的聯絡人或群組成員';

  @override
  String get call_voiceCall => '語音通話';

  @override
  String call_groupSyncDefaultTitle(String groupName) {
    return '$groupName 同步會議';
  }

  @override
  String get call_selectParticipants => '選擇參與者';

  @override
  String get call_scheduledCall => '排程通話';

  @override
  String get call_noLinkOrParticipants => '此通話未設定通話連結或參與者';

  @override
  String get call_enterCallTitle => '請輸入通話標題';

  @override
  String get call_callScheduled => '通話已排程';

  @override
  String get call_couldNotScheduleCall => '無法排程通話';

  @override
  String get call_scheduleCall => '排程通話';

  @override
  String get call_scheduleCallSubtitle => '規劃即將進行的群組通話並設定提醒';

  @override
  String get call_callTitleHint => '通話標題（例如：每日站會）';

  @override
  String get call_inviteParticipantsOptional => '邀請參與者（選填 · 或分享連結）';

  @override
  String call_participantsInvitedCount(int count) {
    return '已邀請 $count 位參與者';
  }

  @override
  String get call_voice => '語音';

  @override
  String get call_upcomingScheduledCalls => '即將開始的排程通話';

  @override
  String get call_noUpcomingScheduledCalls => '沒有即將開始的排程通話';

  @override
  String get call_start => '開始';

  @override
  String get call_scheduledCalls => '排程通話';

  @override
  String get call_incomingCall => '來電';

  @override
  String get call_resume => '繼續';

  @override
  String get call_hold => '保留';

  @override
  String get call_shareScreenAfterAnswer => '接聽通話後即可分享螢幕。';

  @override
  String get call_switchToVideoAfterAnswer => '接聽通話後即可切換至視訊通話。';

  @override
  String get att_activating => '正在啟用...';

  @override
  String att_activeDays(int days) {
    return '生效中（$days天）';
  }

  @override
  String get att_addSeat => '新增席位';

  @override
  String get att_assignAttendanceMembers => '指派考勤成員';

  @override
  String get att_assignManageMembers => '指派 / 管理成員';

  @override
  String get att_assignToAnyGroupMembersAfterPayment => '付款後可指派給任何群組成員';

  @override
  String get att_assigned => '已指派';

  @override
  String att_assignedBy(String name) {
    return '由 $name 指派';
  }

  @override
  String get att_assignedCanMark => '已指派 · 可打卡考勤';

  @override
  String att_assignedCount(int count) {
    return '已指派（$count）';
  }

  @override
  String get att_assignedToMe => '指派給我的';

  @override
  String get att_attendancePlanAndTrial => '考勤方案與試用';

  @override
  String get att_attendancePlans => '考勤方案';

  @override
  String get att_attendancePlusSafeZone => '考勤 + 安全區';

  @override
  String get att_attendanceSafeZoneBundle => '考勤 + 安全區組合方案';

  @override
  String get att_attendanceSafeZoneBundleDesc =>
      '包含 GPS 安全區地理圍欄，成員只能在核准的區域內打卡考勤。';

  @override
  String get att_attendanceWithoutSafeZone => '不含安全區的考勤';

  @override
  String get att_attendanceWithoutSafeZoneDesc => '最適合僅需隨時隨地記錄每日考勤的團隊。';

  @override
  String get att_basePlans => '基礎方案';

  @override
  String get att_buyPlanFirstToAssign => '請先購買方案再指派席位';

  @override
  String get att_buySeats => '購買席位';

  @override
  String get att_buySeatsToAddTeam => '購買席位以新增您的團隊';

  @override
  String get att_buySeatsToStart => '購買席位以開始使用';

  @override
  String get att_chooseSafeZoneGeofencing => '選擇是否包含安全區地理圍欄';

  @override
  String get att_daysUnit => '天';

  @override
  String get att_eachSeatLetsOnePerson => '每個席位可讓您群組中的一位成員進行考勤打卡。';

  @override
  String att_endedDate(String date) {
    return '結束於 $date';
  }

  @override
  String att_endsDate(String date) {
    return '截止至 $date';
  }

  @override
  String get att_expired => '已過期';

  @override
  String att_expiredOnDate(String date) {
    return '已於 $date 過期';
  }

  @override
  String att_expiringDays(int days) {
    return '即將到期（$days天）';
  }

  @override
  String get att_expiringSoon => '即將到期';

  @override
  String get att_featureCompulsorySafeZone => '強制安全區地理圍欄限制';

  @override
  String get att_featureCreateAsAdmin => '以管理員身分建立考勤';

  @override
  String get att_featureDailyCheckInOut => '每日簽到與簽退追蹤';

  @override
  String get att_featureDailyMonthlyReports => '每日與每月報告';

  @override
  String get att_featureEverythingInBase => '包含基礎考勤方案的所有功能';

  @override
  String get att_featureMembersCheckInOut => '成員簽到與簽退';

  @override
  String get att_featureNoSafeZoneRestriction => '無 GPS 安全區半徑限制';

  @override
  String get att_featureRealtimeBoundary => '即時位置邊界驗證';

  @override
  String get att_featureSheetsReports => '考勤表與可匯出報告';

  @override
  String att_firstMonthAtPrice(String price) {
    return '首月 $price';
  }

  @override
  String att_groupSeatsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個群組席位',
      one: '1 個群組席位',
    );
    return '$_temp0';
  }

  @override
  String get att_howMany => '需要多少個？';

  @override
  String get att_included => '已包含';

  @override
  String get att_manageSeatsAndSubscription => '管理席位與訂閱';

  @override
  String get att_manageTeamSeats => '管理團隊席位';

  @override
  String get att_memberSeatsTitle => '成員席位';

  @override
  String get att_membersFromAllGroupsAppear => '您所有群組的成員都會顯示在此處。';

  @override
  String att_monthsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個月',
      one: '1 個月',
    );
    return '$_temp0';
  }

  @override
  String get att_myPlans => '我的方案';

  @override
  String att_myPlansCount(int count) {
    return '我的方案（$count）';
  }

  @override
  String get att_myPurchasedSubscriptions => '我購買的訂閱';

  @override
  String get att_needMoreSeats => '需要更多席位？';

  @override
  String get att_noActivePlans => '目前沒有生效方案';

  @override
  String get att_noAssignedSeats => '沒有已指派的席位';

  @override
  String get att_noCoGroupMembersFound => '找不到同群組成員。';

  @override
  String get att_noMembersAvailable => '沒有可用成員';

  @override
  String get att_noPlansAssignedToYou => '沒有指派給您的方案';

  @override
  String get att_noPlansAssignedToYouDesc =>
      '當群組管理員為您指派考勤席位後，它將連同有效期限與群組詳情顯示在此處。';

  @override
  String att_noPlansConfiguredForCurrency(String currency) {
    return '未針對 $currency 設定考勤方案。';
  }

  @override
  String get att_noPurchasedSubscriptions => '沒有已購買的訂閱';

  @override
  String get att_noPurchasedSubscriptionsDesc =>
      '您尚未購買考勤方案。點擊下方的「查看方案並升級」為您的團隊選擇方案。';

  @override
  String get att_notAssignedNoAccess => '未指派 · 無考勤權限';

  @override
  String get att_numberOfMemberSeats => '成員席位數量';

  @override
  String get att_onlyAssignedCanMark => '僅已指派的成員可打卡考勤';

  @override
  String get att_overview => '總覽';

  @override
  String att_paidExpiredBody(String planName) {
    return '您的 $planName 已過期。立即續訂以恢復建立考勤與成員席位。';
  }

  @override
  String get att_perMemberSlash => '/ 成員';

  @override
  String att_planActive(String planName) {
    return '$planName 生效中';
  }

  @override
  String att_planExpired(String planName) {
    return '$planName 已過期';
  }

  @override
  String att_planExpiringSoon(String planName) {
    return '$planName 即將到期';
  }

  @override
  String att_planPricePerMemberSemantics(String planName, String price) {
    return '$planName 每位成員 $price';
  }

  @override
  String get att_plansAssignedToMe => '指派給我的方案';

  @override
  String get att_removeSeat => '移除席位';

  @override
  String get att_renewPlan => '續訂方案';

  @override
  String get att_revoked => '已撤銷';

  @override
  String get att_safeZone => '安全區';

  @override
  String get att_safeZoneIncludedLabel => '含安全區';

  @override
  String get att_safeZoneIncludedPricePerMember => '含安全區地理圍欄 · 按成員計價';

  @override
  String att_saveMembersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 位成員',
      one: '1 位成員',
    );
    return '儲存 $_temp0';
  }

  @override
  String get att_saveZeroRevokeAll => '儲存（0 位成員 • 全部撤銷）';

  @override
  String get att_seatUsage => '席位使用情況';

  @override
  String att_seatsAssignedFree(int used, int free) {
    return '已指派 $used · 空閒 $free';
  }

  @override
  String att_seatsAssignedSummary(int used, int total) {
    return '席位：已指派 $used / $total';
  }

  @override
  String att_seatsRange(int min, String max) {
    return '$min–$max 個席位';
  }

  @override
  String att_seatsUsedTotal(int used, int total) {
    return '$used / $total 個席位';
  }

  @override
  String get att_selectAttendancePlan => '選擇考勤方案';

  @override
  String att_selectPlanSemantics(String name, String price) {
    return '選擇 $name $price';
  }

  @override
  String get att_selected => '已選擇';

  @override
  String get att_sevenDayFreeTrial => '7 天免費試用';

  @override
  String get att_sevenDayFreeTrialActive => '7 天免費試用生效中';

  @override
  String get att_sevenDayFreeTrialExpired => '7 天免費試用已結束';

  @override
  String get att_startAtNine => '僅需 ₹9 開始';

  @override
  String att_startFirstMonthAtPrice(String price) {
    return '首月 $price 開始';
  }

  @override
  String get att_startSevenDayFreeTrial => '開始 7 天免費試用';

  @override
  String att_starterOfferBody(String price) {
    return '只需 $price 即可開始 1 個月考勤（1 個席位）。之後每月按原價自動續訂。';
  }

  @override
  String get att_startsOnlyWhenYouSubscribe => '僅在您訂閱後才開始計算';

  @override
  String get att_subscribe => '訂閱';

  @override
  String att_subscriptionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 項訂閱',
      one: '1 項訂閱',
    );
    return '$_temp0';
  }

  @override
  String att_thenRenewsMonthlyAt(String price) {
    return '之後每月按 $price 自動續訂';
  }

  @override
  String get att_trialActive => '試用生效中';

  @override
  String get att_trialActiveBody =>
      '在 7 天試用期間，您可以作為管理員建立考勤並作為成員打卡考勤。隨時為您的團隊升級。';

  @override
  String att_trialDays(int days) {
    return '試用（$days天）';
  }

  @override
  String get att_trialEndedBody => '您的 7 天試用已結束。請購買按成員計費的方案，或請群組管理員為您指派席位。';

  @override
  String att_trialEndedWithAssignedSeat(String groupName, int days) {
    return '您的 7 天試用已結束，但您在 $groupName 擁有有效的已指派席位（剩餘 $days 天）。';
  }

  @override
  String get att_trialNotStartedBody => '免費試用考勤功能 7 天！您可以作為管理員建立考勤並作為成員打卡。';

  @override
  String get att_unlimited => '無限制';

  @override
  String att_validTillDate(String date) {
    return '有效期限至 $date';
  }

  @override
  String get att_viewPackagesAndUpgrade => '查看方案並升級';

  @override
  String get att_withSafeZone => '含安全區';

  @override
  String get att_withoutSafeZonePricePerMember => '不含安全區 · 按成員計價';

  @override
  String get safeRoute_addEndLocation => '新增終點位置';

  @override
  String get safeRoute_alertEvery => '警報間隔';

  @override
  String safeRoute_alertIfOffRoute(String deviation) {
    return '若成員偏離路線 $deviation 則發出警報';
  }

  @override
  String get safeRoute_changeLocation => '變更位置';

  @override
  String get safeRoute_chooseGroup => '選擇群組';

  @override
  String get safeRoute_choosePerson => '選擇人員';

  @override
  String get safeRoute_confirmEndLocation => '確認終點位置';

  @override
  String get safeRoute_confirmLocation => '確認位置';

  @override
  String get safeRoute_confirmStartLocation => '確認起點位置';

  @override
  String safeRoute_continueMembersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 位成員',
      one: '1 位成員',
    );
    return '繼續 · $_temp0';
  }

  @override
  String safeRoute_continueWithName(String name) {
    return '繼續 · $name';
  }

  @override
  String safeRoute_countSelected(int count) {
    return '已選 $count 項';
  }

  @override
  String get safeRoute_createAnother => '再建立一條';

  @override
  String safeRoute_createStepOf4(int step) {
    return '建立安全路線 · 第 $step/4 步';
  }

  @override
  String get safeRoute_creating => '正在建立...';

  @override
  String get safeRoute_deviation => '偏離距離';

  @override
  String get safeRoute_dropEndHint => '下車點 / 終點（建築、地標、區域...）';

  @override
  String safeRoute_editStepOf4(int step) {
    return '編輯安全路線 · 第 $step/4 步';
  }

  @override
  String safeRoute_failedToLoadGroups(String error) {
    return '載入群組失敗：$error';
  }

  @override
  String safeRoute_groupNumber(int id) {
    return '群組 #$id';
  }

  @override
  String get safeRoute_liveGps => '即時 GPS';

  @override
  String get safeRoute_mapStyle => '地圖樣式';

  @override
  String safeRoute_membersSelectedSummary(int total, int selected) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total 位成員',
      one: '1 位成員',
    );
    return '$_temp0 · 已選 $selected 位';
  }

  @override
  String safeRoute_membersTapToView(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total 位成員',
      one: '1 位成員',
    );
    return '$_temp0 · 點擊查看';
  }

  @override
  String safeRoute_minutesShort(int minutes) {
    return '$minutes 分鐘';
  }

  @override
  String get safeRoute_modeCycleShort => '騎行';

  @override
  String get safeRoute_modeDriveShort => '開車';

  @override
  String get safeRoute_modeWalkShort => '步行';

  @override
  String get safeRoute_moveMapDropEndPin => '移動地圖或點擊以放置終點圖釘';

  @override
  String get safeRoute_moveMapDropStartPin => '移動地圖或點擊以放置起點圖釘';

  @override
  String get safeRoute_moveMapOrTapEndPin => '移動地圖或點擊以放置終點圖釘';

  @override
  String get safeRoute_myLocation => '我的位置';

  @override
  String get safeRoute_noMatchingGroups => '找不到符合的群組。';

  @override
  String get safeRoute_noMatchingMembers => '找不到符合的成員。';

  @override
  String get safeRoute_noMembersInGroup => '此群組中找不到成員。';

  @override
  String get safeRoute_onePerson => '單人';

  @override
  String get safeRoute_pickARoute => '選擇路線';

  @override
  String get safeRoute_pickupStartHint => '上車點 / 起點位置';

  @override
  String safeRoute_pinnedAddress(String address) {
    return '已標記：$address';
  }

  @override
  String get safeRoute_privateMode => '隱私模式';

  @override
  String get safeRoute_refresh => '重新整理';

  @override
  String get safeRoute_resolvingPinnedLocation => '正在解析標記的位置...';

  @override
  String get safeRoute_reviewAndAlerts => '檢視與警報';

  @override
  String get safeRoute_routeIsLive => '路線已啟用';

  @override
  String safeRoute_routeLiveSummary(
      String target, String startTime, String endTime, int minutes) {
    return '$target · $startTime–$endTime · 每 $minutes 分鐘警報一次';
  }

  @override
  String get safeRoute_routeUpdated => '路線已更新';

  @override
  String get safeRoute_saveChanges => '儲存變更';

  @override
  String get safeRoute_searchBuildingHint => '搜尋建築名稱、公寓、地標、區域、城市或郵遞區號';

  @override
  String get safeRoute_searchGroupOrMemberHint => '搜尋群組或成員...';

  @override
  String get safeRoute_searchPersonHint => '按姓名或電話搜尋人員...';

  @override
  String safeRoute_selectAllCount(int count) {
    return '全選（$count）';
  }

  @override
  String get safeRoute_selectMembers => '選擇成員';

  @override
  String get safeRoute_selectOnMap => '在地圖上選擇';

  @override
  String get safeRoute_selectPerson => '選擇人員';

  @override
  String get safeRoute_selectedPoint => '已選地點';

  @override
  String get safeRoute_setTheRoute => '設定路線';

  @override
  String get safeRoute_swapStartEnd => '互換起點與終點';

  @override
  String get safeRoute_tapMapDropEndPin => '點擊地圖任意位置以放置終點圖釘';

  @override
  String get safeRoute_tapMapDropStartPin => '點擊地圖任意位置以放置起點圖釘';

  @override
  String get safeRoute_verifyLocationBeforeSaving => '儲存前請確認此位置';

  @override
  String get safeRoute_whereShouldItEnd => '終點應該設在哪裡？';

  @override
  String get safeRoute_whoIsRouteFor => '這條路線是為誰設定的？';

  @override
  String safeRoute_wholeGroupSelected(int selected) {
    return '整個群組或成員 · 已選 $selected 位';
  }

  @override
  String safeRoute_wholeGroupWithCap(int selected, int cap) {
    return '整個群組或成員 · $selected/$cap 個席位';
  }

  @override
  String get home_quickActionsCoachMessage => '從這裡存取追蹤、安全區、通話、聊天等更多功能。';

  @override
  String get home_actionSafeKids => 'Safe Kids';

  @override
  String get home_actionAttendance => '考勤';

  @override
  String get home_coachSafeKidsMsg => '使用智慧家庭防護功能守護孩子的安全。';

  @override
  String get home_coachChattingMsg => '隨時與家人和群組成員傳送訊息。';

  @override
  String get home_coachTrackingMsg => '在地圖上查看即時位置與移動紀錄。';

  @override
  String get home_coachWalkieTalkieMsg => '透過一鍵通語音頻道即時對話。';

  @override
  String get home_coachAttendanceMsg => '輕鬆記錄並追蹤團隊每日考勤。';

  @override
  String get home_coachSafeZoneMsg => '設定安全區並即時接收進出提醒。';

  @override
  String get home_coachMenuTitle => '選單與個人資料';

  @override
  String get home_coachMenuMsg => '從這裡開啟您的個人資料、設定與帳號選項。';

  @override
  String get home_coachLocationTitle => '位置狀態';

  @override
  String get home_coachLocationMsg => '查看您的即時位置是否正在分享或處於隱私模式。';

  @override
  String get home_coachNotificationsTitle => '通知';

  @override
  String get home_coachNotificationsMsg => '在此查看提醒、邀請與未讀更新。';

  @override
  String get home_coachBannerTitle => '公告與橫幅';

  @override
  String get home_coachBannerMsg => '查看最新消息、優惠或自訂您的首頁橫幅。';

  @override
  String get home_coachStatsTitle => '即時概覽';

  @override
  String get home_coachStatsMsg => '追蹤您的群組、線上成員、總成員數與隱私模式統計。';

  @override
  String get home_coachUpgradeMsg => '解鎖進階方案與更多團隊進階功能。';

  @override
  String get home_coachJoinGroupMsg => '使用邀請碼或掃描 QR Code 加入現有群組。';

  @override
  String get home_coachCreateGroupMsg => '建立新群組並邀請您的團隊或家人。';

  @override
  String get home_coachSupportTitle => '支援與協助';

  @override
  String get home_coachSupportMsg => '需要協助嗎？隨時點擊這裡聯絡客服支援。';
}
