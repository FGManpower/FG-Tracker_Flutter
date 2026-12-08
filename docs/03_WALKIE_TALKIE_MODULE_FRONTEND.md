# Walkie-Talkie (PTT) Module — Flutter Frontend Architecture & Implementation Guide

**Document Version:** `v1.9.1` · **Last updated:** 2026-12-01 · **Branch:** `46Solution`  
**Target Audience:** Flutter Frontend Developers  
**Covers:** Push-to-Talk (PTT) UI, Audio Stream & WebRTC, Active Channel Switcher, Notification Toggles, Group Info Sheet with Bell Indicators, Razorpay Plan Purchase & Seat Assignment, International Payments & PayPal  
**Status:** In Production / Stable  

---

## 0. Architecture & File Registry

| Layer | File Path | Core Responsibility |
|---|---|---|
| **Channel Repo** | `lib/app/Data/Repositories/walkie_channel_repo.dart` | Communicates with `walkie/channels`, notification toggles, active channel |
| **Plan / Payment Repo**| `lib/app/Data/Repositories/walkie_plan_repo.dart` | Plans, coupons, order summary, create order, verify, seat assignment |
| **Trial Overview** | `lib/app/Data/Repositories/walkie_talkie_trial_details_repository.dart`<br>`lib/app/Data/Services/walkie_talkie_trial_service.dart` | Manages subscription status, trial banners, seat availability checks |
| **Members Repo** | `lib/app/Data/Repositories/GroupRepo.dart` | Fetches group member list for Group Info bottom sheet |
| **Socket & WebRTC** | `lib/app/Data/Services/Socket/Socket_Walkie-Talkie-Service.dart` (`GroupWalkieService`) | Connects to `/groupWalkie` namespace, manages WebRTC voice tracks |
| **PTT State** | `lib/app/modules/Walkie-talkie/Controller/walkieController.dart` (`GroupWalkieController`) | Talking/listening states, floor control lock, 10s admin alert countdown |
| **Channel State** | `lib/app/modules/Walkie-talkie/Controller/walkie_channel_controller.dart` | Channel selection, notification toggle, optimistic updates |
| **Order Summary** | `lib/app/modules/Walkie-talkie/Controller/walkie_order_summary_controller.dart` | Discount coupon calculation, order creation, Razorpay initiation |
| **Razorpay Controller**| `lib/app/modules/Walkie-talkie/Razorpay/Controller/razorpay_payment_controller.dart` | Razorpay SDK callback routing: Success, Pending, or Failed screens |
| **Group Info Sheet** | `lib/app/modules/Walkie-talkie/widgets/group_info_bottom_sheet.dart` | Renders member roster, live notification bell (visible only if notifications OFF) |
| **Screens & Views** | `lib/app/modules/Walkie-talkie/Views/WalkieTalkieScreen.dart`<br>`lib/app/modules/Walkie-talkie/Views/walkie_group_select_screen.dart`<br>`lib/app/modules/Walkie-talkie/Views/walkie_order_summary_screen.dart` | Primary user interfaces |

---

## 1. PTT User Experience & State Machine

### 1.1 Press-to-Talk Interaction
Located in `WalkieTalkieScreen.dart`:
- **Idle State:** Microphone button is neutral blue/grey. User is listening to incoming floor transmissions.
- **Press & Hold (Floor Request):**
  - Triggers `onLongPressStart` / `onTapDown`.
  - Haptic feedback fires immediately.
  - Client emits `ptt_request` (`{groupId, userId}`).
  - State changes to `Requesting...`.
- **Floor Granted:**
  - Server confirms via `ptt_granted`.
  - PTT button pulses vivid green. Audio waveform animation activates.
  - Microphone unmutes; WebRTC audio track begins broadcasting.
- **Floor Denied (Busy Floor):**
  - Server responds with `ptt_denied` (`{reason: "Floor busy", currentSpeaker: "John"}`).
  - PTT button turns amber/red, triggers failure vibration, and displays "Channel Busy".
- **Release (Floor Release):**
  - Triggers `onLongPressEnd` / `onTapUp`.
  - Client emits `ptt_release`. Microphone mutes; button returns to idle state.
- **Hands-Free Lock Mode:**
  - Swiping the PTT button upward engages hands-free talk lock, allowing continuous transmission without holding the screen. Tap once to unlock.

---

## 2. Channel Selection & Single Notification Channel Rule

### 2.1 Single Active Notification Channel
A user can receive background Walkie-Talkie audio/alerts for **at most one active group** at a time:
- In `walkie_group_select_screen.dart`, each channel card has a notification bell toggle.
- When the user enables notifications for Group B:
  1. Optimistic Update: Group B bell turns ON; any previously enabled group immediately turns OFF in the local UI.
  2. Emits socket event `set_active_notification_channel` with `{groupId: B, enabled: true}`.
  3. Dispatches `PATCH walkie/channels/:groupId/notifications`.
  4. If request fails, state rolls back to snapshot and displays an error snackbar.

---

## 3. Group Info Sheet & Notification Bell (§13 Verification)

Managed by `group_info_bottom_sheet.dart`:
- **Bell Visibility Rule:** The notification bell icon is **only shown for members whose Walkie-Talkie notifications are currently turned OFF**.
  - If Member A has notifications OFF: Bell icon appears next to their name. Admins can tap the bell to trigger an alert pinging the member to enable notifications.
  - If Member A has notifications ON: No bell icon is shown (they are already receiving live audio).
- **Admin Alert & 10s Countdown:**
  - Tapping the bell emits socket events on `/groupWalkie` (`GroupWalkieController`): `admin_alert_walkie_member`, `walkie_alert_member`, `walkie_invite_member` and `walkie_invite`, with `{ groupId, groupName, targetUserId, adminId, adminName, speakerImage, timestamp }`. The socket is the primary channel (backend accepts `groupId` or `channelId`). The backend also has a REST fallback, `POST walkie/channels/:groupId/alert-member` `{ targetUserId }`, which the app does not call.
  - The UI button immediately transforms into a 10-second circular countdown timer to prevent repeated spamming.

---

## 4. Plans, Checkout & Razorpay Payment Integration

```
User Trial Expired / ptt_denied ──► Plans Screen (Weekly/Monthly/Yearly)
                                            │
                                            ▼
                                  Order Summary Screen
                       (POST walkie/orders/summary, apply coupon)
                                            │
                                            ▼
                                   Create Razorpay Order
                             (POST walkie/payment/create-order)
                                            │
                                            ▼
                                 Open Native Razorpay SDK
                                            │
                 ┌──────────────────────────┼──────────────────────────┐
                 ▼                          ▼                          ▼
          [ SUCCESS ]                  [ PENDING ]                 [ FAILED ]
                 │                          │                          │
        Verify Payment               Re-verify / Webhook          Retry Payment
      (POST walkie/payment/verify)          │                          │
                 │                          ▼                          ▼
                 ▼                 Payment Pending Screen      Payment Failed Screen
      Payment Success Screen
                 │
                 ▼
        Assign Team Seats
  (POST walkie/update-member-subscription)
```

All paths are relative to `ConstRes.aBaseUrl` (`.../api/`) and use `Authorization: Bearer <JWT>`.

| Step | Endpoint (as called by the app) | Repo method |
|---|---|---|
| Plans | `GET walkie/plans?planType=` | `WalkiePlanRepo.getPlans` |
| Coupons | `GET walkie/coupons/eligible`, `POST walkie/coupons/apply` | `getEligibleCoupons`, `applyCoupon` |
| Order summary | `POST walkie/orders/summary` | `getOrderSummary` |
| Create order | `POST walkie/payment/create-order` `{ planId, purchasedSeats, couponCode }` | `createOrder` |
| Verify | `POST walkie/payment/verify` `{ paymentId, razorpayOrderId, razorpayPaymentId, razorpaySignature }` | `verifyPayment` |
| Seats | `POST walkie/update-member-subscription` `{ subscriptionId, targetUserIds, replaceUserIds? }` or `{ subscriptionId, action: "remove", removeUserId }` | `updateMemberSubscription` |

1. **Order Summary Controller (`processPayment`):** Applies coupon codes via `WalkiePlanRepo.applyCoupon()`, calls create-order, then builds the checkout options:
   - **Amount:** `razorpay.amount` from create-order (minor units). Falls back to `totalPayable * 100`.
   - **Currency:** `razorpay.currency` from create-order. Falls back to `INR`.
   - **Key priority:** create-order `keyId` → `/initialize` `payment.razorpay.keyId` → `ConstRes.activePaymentKey`.
   - **Prefill:** `customer.contact` (E.164 e.g. `+14155552671`), `customer.email` and `customer.name` from the `customer` object returned by create-order, plus the method the user picked.
2. **Razorpay SDK Event Handlers (`RazorpayPaymentController`):**
   - `handlePaymentSuccess`: Sends `paymentId` (from create-order `data.payment.id`) plus `razorpay_order_id`, `razorpay_payment_id` and `razorpay_signature` to `walkie/payment/verify`. **`paymentId` is required.**
   - `handlePaymentError`: Routes to `walkie_talkie_payment_pending_screen.dart` (gateway says pending) or `walkie_talkie_payment_failed_screen.dart`. Verify is not called.
3. **Seat Allocation:** After successful verification, admin can distribute purchased seats among circle members using `WalkiePlanRepo.updateMemberSubscription()`.

---

## 5. International Payments & PayPal (Backend v2.0.0)

The backend has enabled international payments and PayPal through Razorpay. Source: the backend team's `03_WALKIE_TALKIE_MODULE_FRONTEND.md` v2.0.0, §5.

### 5.1 What the backend contract says
- **Currency comes from the backend.** Plans (`GET walkie/plans`) and create-order return `currency` (`INR`, `USD`, `EUR`, `AED` …). The client passes it straight into the Razorpay options.
- **PayPal needs no separate SDK.** When the order currency is `USD`, Razorpay Checkout shows PayPal inside the standard checkout sheet. PayPal is toggled in the live Razorpay Dashboard under **Settings > Payment Methods > International Payments > PayPal**.
- **Which orders are USD:** any Walkie plan stored with `currency: "USD"` returns `USD` from create-order. Domestic plans stay `INR`.
- **Prefill for international cards.** Visa / Mastercard / Amex require 3D Secure 2.0 and address checks. Always prefill `name`, `email` and `contact`. `contact` is provided by backend in `data.customer.contact` in E.164 format with the country code (`+14155552671`, `+919876543210`), preventing bank declines.
- **Amount is in minor units** (cents / paise), exactly as the backend created the order. `data.razorpay.amount` is **always** in minor units: never multiply it by 100. Only the fallback `pricing.finalAmount` is in major units.
- **create-order response (confirmed, revision 4):**
```json
{
  "status": true,
  "message": "Payment order created successfully",
  "data": {
    "payment":  { "id": 142, "orderId": "WALKIE_ORD_1731057891234", "status": "pending" },
    "razorpay": { "keyId": "rzp_live_xxxx", "orderId": "order_OG7289ABCxyz", "amount": 1050, "currency": "USD" },
    "customer": {
      "name": "John Smith",
      "email": "john@example.com",
      "contact": "+14155552671",
      "countryCode": "+1"
    },
    "plan":     { "id": 1, "name": "Walkie Individual Pro", "planType": "individual", "billingInterval": "monthly", "durationMonths": 1 },
    "subscription": { "purchasedSeats": 1 },
    "coupon":   { "applied": false, "details": null },
    "pricing":  { "subtotal": 10.50, "discountAmount": 0.00, "taxableAmount": 10.50, "gstPercent": 0, "gstAmount": 0.00, "finalAmount": 10.50 }
  }
}
```
  This matches the nested shape the app parses (`WalkieCreateOrderData`). `payment.id` is the `paymentId` sent to verify.

### 5.2 Client checklist

| # | Requirement | App today | Action |
|---|---|---|---|
| 1 | Pass backend `currency` into `_razorpay.open` | ✅ `'currency': rzp?.currency ?? 'INR'` | None |
| 2 | Use backend `amount` (minor units) | ✅ `razorpay.amount` used as is; fallback `pricing.finalAmount × 100`; stops with an error if the amount is 0 | None |
| 3 | `contact` prefill in E.164 | ✅ Use `data.customer.contact` (E.164, e.g. `+14155552671` or `+919876543210`) | App maps `data.customer.contact` to `prefill.contact` |
| 4 | `name` + `email` prefill | ✅ Sent from `data.customer.name` and `data.customer.email` | None |
| 5 | Show the order currency on screen | ✅ Order Summary and coupon toasts use `controller.money()` (`₹`, `$`, `€`, `£`, else the code); thousands grouping for non-INR | None |
| 6 | PayPal reachable in checkout | ✅ Non-INR orders send no `config` blocks and no `method` prefill, so Razorpay's default checkout (cards, PayPal) opens. INR orders are unchanged. | None |

Currency source (`WalkieOrderSummaryController.currencyCode`): create-order `razorpay.currency` → summary `plan.currency` → summary `currency` → chosen plan `currency` → `INR`. Shared helper: `lib/app/Core/util/currency_format.dart`.

### 5.3 Reference options for a non-INR order
```dart
final options = {
  'key': rzp.keyId,                 // key paired with the order
  'order_id': rzp.orderId,
  'amount': rzp.amount,             // minor units, from the backend
  'currency': rzp.currency,         // e.g. 'USD' → PayPal shown
  'name': 'FG MANPOWER LLP',
  'description': 'Walkie-Talkie Subscription',
  'prefill': {
    'name': customer.name,
    'email': customer.email,
    'contact': customer.contact,    // E.164 format: +14155552671 or +919876543210
  },
  'notes': {
    'purpose': 'walkie_subscription',
    'backendOrderId': payment.orderId,
  },
};
```

### 5.4 Review of the backend guide
**Revision 4 (07 Nov 2026):** All frontend requirements are implemented and verified in the backend.

| Item | Status | Backend Outcome |
|---|---|---|
| `customer` object (E.164 `contact`) in create-order | ✅ **Completed** | Returned in `data.customer` with `name`, `email`, `contact` (`+14155552671` / `+919876543210`), and `countryCode` (`+1` / `+91`). |
| User `countryCode` storage & backfill | ✅ **Completed** | `countryCode` column added to `users` table; Indian 10-digit users backfilled with `+91`; `v2/send-otp` and `v2/verify-otp` persist `countryCode` for every user. |
| PayPal toggle in live Razorpay Dashboard | ✅ **Confirmed** | Backend exports 0% GST and USD currency orders. Live Razorpay account toggle location: *Settings > Payment Methods > International Payments > PayPal*. |
| Seat assignment body | ✅ **Completed** | Backend accepts `targetUserIds` / `targetUserId`, `replaceUserIds`, and `action: "remove"` + `removeUserId` (or `targetUserIds`). |
| Notification toggle | ✅ **Completed** | `PATCH walkie/channels/:groupId/notifications`. |
| Admin alert | ✅ **Completed** | Socket `admin_alert_walkie_member` (alias `walkie_alert_member`) is primary; REST fallback is `alert-member`. |
| PTT events | ✅ **Completed** | `walkie_speaker_active` `{ userId, userName, groupId }`, `walkie_speaker_stopped` `{ userId, groupId }`. |
| Which orders are USD | ✅ **Completed** | Plans stored with `currency: "USD"`. |
| Payment endpoints & create-order shape | ✅ **Completed** | Matches app (`walkie/payment/create-order`, `walkie/payment/verify`). |
| Amount unit & paymentId | ✅ **Completed** | `razorpay.amount` is minor units. `paymentId` (`data.payment.id`) required on verify. |

### 5.5 Backend Request: Customer Details in Create-Order (Shipped)

**Status:** ✅ Implemented & Deployed (07 Nov 2026) · **Owner:** Backend · **Target:** Flutter App v1.5.0

#### 1. Added `customer` to create-order response
`POST walkie/payment/create-order` returns the `customer` object:
```json
{
  "status": true,
  "message": "Payment order created successfully",
  "data": {
    "payment":  { "id": 142, "orderId": "WALKIE_ORD_1731057891234", "status": "pending" },
    "razorpay": { "keyId": "rzp_live_xxxx", "orderId": "order_OG7289ABCxyz", "amount": 1050, "currency": "USD" },
    "customer": {
      "name": "John Smith",
      "email": "john@example.com",
      "contact": "+14155552671",
      "countryCode": "+1"
    },
    "plan":     { "...": "unchanged" },
    "pricing":  { "...": "unchanged" }
  }
}
```

| Field | Type | Behavior |
|---|---|---|
| `customer.name` | string \| null | The user's profile name. `null` if not set. |
| `customer.email` | string \| null | The user's email, unmasked. `null` if not set. |
| `customer.contact` | string \| null | **E.164:** `+`, dial code, then local number without spaces or leading zero (`+14155552671`, `+919876543210`). `null` if country code is unknown. |
| `customer.countryCode` | string \| null | Dial code with `+` (`+1`, `+91`). `null` if unknown. |

#### 2. User `countryCode` Storage & Migration
- Column `countryCode` added to the `users` table via migration `20261107200000-add-countrycode-to-users.js`.
- All existing Indian 10-digit mobile numbers are automatically backfilled with `+91`.
- `UserService.VeriefyOtp` stores `countryCode` upon login/registration for all new and returning users.

---

### 5.6 Country-to-Currency Resolution & Dynamic Plan Fallback
- GET /api/walkie/plans dynamically determines currency from the authenticated user's countryCode:
  * +966 -> SAR (Saudi Arabia)
  * +971 -> AED (United Arab Emirates)
  * +91 -> INR (India)
  * +44 -> GBP (UK), etc.
- **Resilient Fallback:** If a user logs in from a country with no custom local currency plans created in the database yet (e.g. +971 user when only SAR, INR, and USD plans exist), the backend automatically falls back to USD so plans are always available.
- **Frontend Display:** CurrencyFormat.symbol(plan.currency) formats the currency dynamically (SAR 20.99, AED 22.00, ₹500, $5.99). No client-side hardcoding needed.

---

## 6. Home Screen Quick Action State Machine & Condition Matrix

The Walkie-Talkie Quick Action tile on the Home Dashboard (`quick_actions_section.dart`) dynamically reflects the exact client-server state delivered by `/api/initialize` (`InitializeModel.data.walkie`):

| User State | Condition Trigger (`WalkieInitData`) | Subtitle Display | Subtitle Color | `isPremium` | Tap Route |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Active Subscriber** | `isSubscribed == true`<br>(Active individual or team plan) | **"Subscribed"** | Vivid Green (`0xFF16A34A`) | `true` | `Routes.WalkieGroupSelect`<br>(Channel selection) |
| **Expired Subscriber** | `isSubscriptionExpired == true`<br>(`actions.showRenew == true` or `accessType == 'expired_subscription'`) | **"Renew"** | Amber / Orange (`0xFFEA580C`) | `false` | `Routes.walkieTalkieTrialDetails`<br>(Plans screen to renew) |
| **Active 1-Hr Free Trial**| `isTrialActive == true`<br>(`trial.isActive == true`, remaining seconds > 0, not subscribed) | **"1 hr free"** | Brand Purple (`0xFF5338EE`) | `false` | `Routes.WalkieGroupSelect`<br>(Active trial allows PTT access) |
| **Expired Trial** | `isTrialExpired == true`<br>(`trial.isExpired == true`, or `accessType == 'expired_trial'`) | **"Expired"** | Crimson Red (`0xFFDC2626`) | `false` | `Routes.walkieTalkieTrialDetails`<br>(Catalog screen to subscribe) |
| **Fresh / Eligible User** | `trial == null` or `trial.status == 'not_started'` (Never activated) | **"1 hr free"** | Brand Purple (`0xFF5338EE`) | `false` | `Routes.walkieTalkieTrialDetails`<br>(Intro screen to start trial) |

### 6.1 Backend Contract (`/api/initialize`) Resolution
1. **Active Trial Filter Separation**: The backend preserves expired trial records rather than wiping `data.walkie.trial` to `null`. When expired, `trial` returns `{ isExpired: true, isActive: false, status: 'expired', hasReceivedTrial: true }`.
2. **Subscription Expiration Flagging**: When past subscriptions exist but none are active, `access.accessType` returns `"expired_subscription"`, `actions.showRenew` returns `true`, and `actions.showSubscribe` returns `false`.
3. **Zero-Flicker Persistence**: `HomeController` persists the resolved Walkie state in local storage (`cached_walkie_subtitle`, `cached_walkie_is_subscribed`, etc.), eliminating placeholder flicker on cold app boot.

---

### 6.9 Cache and access (v1.9.0)
- **Channel list cache:** encrypted app cache, area `walkie_channels`. Live state (speaking, speaker, online) is **never** saved; sockets fill it in. Shown at once, refreshed with a 10 s timeout, "Couldn't refresh · Retry" on failure. When the `walkie/channels` fallback (`get-all-group`) fails, it now throws instead of returning "0 channels", which wiped the list.
- **Access is never cached (fix):**
  - The Home walkie card used `cached_walkie_can_use` from SharedPreferences when `/initialize` had not answered. `canUseWalkie` / `isWalkieSubscribed` now come from the live answer only; the tap waits for `/initialize` (≤ 10 s), else opens the trial / plans screen.
  - The old key is removed. The subtitle and colours still use the last value, for display only.
- **Fail-closed (fix):** `_canAccessWalkie()` returned `true` on any error. It now returns "unknown": the channel does not open and the toast says "Check your connection and try again." (no upgrade prompt).
- Details: [07_APP_CACHE_FRONTEND.md](07_APP_CACHE_FRONTEND.md) §7.

## 7. Change log
| Version | Date | Change |
|---|---|---|
| v1.9.6 | 2026-12-08 | Reused the existing 3 payment status screens (`walkie_talkie_payment_failed_screen.dart`, `walkie_talkie_payment_pending_screen.dart`, `walkie_talkie_purchase_success_screen.dart`) for the Safe Zone / Safe Route subscription flow (`safe_order_summary_screen.dart`) via `source: 'safe_zone'`: renders Safe Zone / Route plan, protection type, seat count, currency, and order details; supports Pending `Refresh Status` via `SafeModuleRepo.verifyPayment` + `SafetyDashboardController.loadDashboardData()`; displays Safe Zone timeline steps on Success and pops `true` back to `SafeOrderSummaryScreen`. |
| v1.9.5 | 2026-12-03 | **Bottom Sheet / Keyboard / SafeArea fixes (Section 3):** Wrapped `showPaymentStatusModal` (`walkie_order_summary_controller.dart`), `_showPromoCodeBottomSheet` (`walkie_talkie_plan_details.dart`), `_showUpgradePrompt` & `_showEditAssignedMembersBottomSheet` (`walkie_group_select_screen.dart`), `_showNotNowBottomSheet` (`walkie_talkie_purchase_success_screen.dart`), and `GroupInfoBottomSheet` (`group_info_bottom_sheet.dart`) in `SafeArea(top: false)` / `useSafeArea: true` with `Align(alignment: Alignment.bottomCenter)` + tablet `maxWidth` constraints (`480–560`). Fixed reactive `MediaQuery.of(ctx).viewInsets.bottom` keyboard inset handling + `AnimatedPadding` + clamped dynamic `maxHeight` on `_showPromoCodeBottomSheet` and `_showEditAssignedMembersBottomSheet`, and changed wide-screen `Center` to `Align(alignment: Alignment.bottomCenter)` on `_showNotNowBottomSheet`. |
| v1.9.4 | 2026-12-03 | **Walkie-Talkie & View Plans l10n + Responsiveness fixes (Sections 1 & 2):** Translated remaining hardcoded strings (`PackageListController` Banner Ads fallback card via `package_bannerAds*`, `WalkieOrderSummaryController` Razorpay description/UPI labels/checkout config via `walkiePlan_razorpaySubscriptionDesc`/`walkiePlan_payMethodUpiApp`/`walkiePlan_payMethodBhimUpi`/`walkiePlan_payVia*`/`walkiePlan_otherPaymentMethods`, `walkie_group_select_screen.dart` offline network error via `walkiePlan_noInternetCheckNetwork`, and `walkie_plan_l10n.dart` `'Safe Route Plan'` via `walkiePlan_safeRoutePlanFallback`). Fixed double `.sp` scaling in `walkie_purchase_bottom_bar.dart`, `walkie_trial_card.dart`, and `walkie_group_select_screen.dart`; scaled unscaled `showPaymentStatusModal` spacing/sizes in `walkie_order_summary_controller.dart`; fixed `Row` horizontal overflow risks (`Expanded`/`Flexible`/`Wrap`) across `walkie_order_summary_screen.dart`, `walkie_talkie_plan_details.dart`, `walkie_talkie_trial_details.dart`, `walkie_available_plans_section.dart`, `walkie_talkie_purchase_success_screen.dart`, and `walkie_talkie_payment_pending_screen.dart`; added `maxWidth: 420` constraint on `walkie_talkie_payment_failed_screen.dart` `_showSupportDialog`. |
| v1.9.3 | 2026-12-01 | Unified missing member profile picture fallback in `walkie_group_select_screen.dart`, `Walkie_Talkie.dart`, and `group_info_bottom_sheet.dart` to `DefaultProfileAvatar` (`Colors.grey.shade200` + `Icons.person` in `Colors.grey.shade500`). |
| v1.9.2 | 2026-12-01 | Added Attendance-style `PaymentProcessingOverlay` (`payment_processing_overlay.dart`) to `WalkieOrderSummaryScreen` during `isProcessingPayment` and preserved purple button styling (`disabledBackgroundColor` / `disabledForegroundColor`) while spinner + processing text are shown. |
| v1.9.1 | 2026-12-01 | Reused the existing 3 payment status screens (`walkie_talkie_payment_failed_screen.dart`, `walkie_talkie_payment_pending_screen.dart`, `walkie_talkie_purchase_success_screen.dart`) for the Attendance subscription flow (`attendance_order_summary_screen.dart`) via `source: 'attendance'`: renders Attendance plan/seat/currency/order details, supports Pending `Refresh Status` via `AttendanceSubscriptionRepo.verifyPayment` / `getPaymentStatus`, routes Success CTA to `AttendanceAssignMemberScreen`, and propagates `bool` / `'retry'` results cleanly back to `AttendanceOrderSummaryScreen`. Walkie-Talkie and OTP payment flows remain unchanged. |
| v1.9.0 | 2026-11-17 | §6.9 Channel list cache (no live state); walkie access from the live `/initialize` only (cached `can_use` fallback removed); `_canAccessWalkie()` fails closed; failed channel fallback no longer wipes the list. |
| v1.8.0 | 2026-11-10 | Resolved Quick Action Walkie-Talkie state machine bug: properly handles expired trial ("Expired" in Red) and expired subscription ("Renew" in Amber); eliminated "1 hr free" fallback for expired users; updated Node.js backend `/api/initialize` to serialize expired trial and subscription records; added zero-flicker client-side persistence in `HomeController`. |
| Version | Date | Change |
|---|---|---|
| v1.7.0 | 2026-11-09 | Production International Payment Gateway readiness verified: Flutter models (WalkiePlanItem, WalkiePaymentOrderModel, plan controller) updated to num for decimal pricing (.99 / .99 / .99); dynamic CurrencyFormat integrated across all screens; razorpay_payment_screen passes plan currency to Razorpay SDK. |
| v1.6.0 | 2026-11-08 | Multi-currency Walkie plans shipped: `GET walkie/plans` auto-detects international users by `countryCode` and serves USD plans ($5.99 / $9.99 / $19.99); zero-rated 0% export GST applied under LUT RFD-11; verified with Argentina (`+54`) & USA (`+1`). |
| v1.5.0 | 2026-11-07 | Backend shipped §5.5: added `customer` object (E.164 `contact`, `countryCode`, `name`, `email`) to create-order response, added `countryCode` column to `users`, and backfilled Indian 10-digit users. |
| v1.4.0 | 2026-11-07 | Client fixes (§5.2): Order Summary shows the order currency; non-INR orders open the default checkout (PayPal visible, no UPI forcing, no wrong phone); amount fallback uses `pricing.finalAmount` and never charges a placeholder. |
| v1.3.0 | 2026-11-07 | Backend guide revision 3: seat body, notification toggle, admin alert (socket primary, REST `alert-member` fallback), PTT events and USD plans all confirmed (§3, §5.1, §5.4). Only open item: PayPal toggle confirmation. |
| v1.2.0 | 2026-11-07 | Reviewed backend guide revision 2: payment endpoints, create-order shape, amount unit and `paymentId` confirmed (§5.1, §5.4). New open items: seat body key, alert endpoint, PTT event names. §3 corrected: the admin alert is sent over the socket, not REST. §4 seats body added. |
| v1.1.0 | 2026-11-07 | §4 endpoints corrected to match the app (`walkie/payment/create-order`, `walkie/payment/verify`, `walkie/update-member-subscription`). New §5: international payments & PayPal from backend guide v2.0.0, client checklist, reference options, and open items for the backend team. |
| v1.0.0 | — | First version: PTT, channels, Group Info sheet, plans and Razorpay checkout. |
