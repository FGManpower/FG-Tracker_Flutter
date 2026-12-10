import 'package:get/get.dart';

import '../../../Data/Repositories/GetMessageRepo.dart';
import '../../../Model/profile_details_model.dart';

class UserProfileDetailsController extends GetxController {
  RxBool isLoading = true.obs;
  Rx<ProfileDetailsData?> profileData = Rx<ProfileDetailsData?>(null);

  final RxBool isBlocked = false.obs;
  final RxBool isBlocking = false.obs;
  final RxBool isUnblocking = false.obs;

  /// [silent] = refresh without the skeleton loader and keep the current
  /// data on failure (used after "Clear chat").
  Future<void> fetchProfileDetails(int chatId, {bool silent = false}) async {
    try {
      if (!silent) isLoading.value = true;

      final response = await MessageRepo.getProfileDetails(chatId: chatId);

      if (response.status == true) {
        profileData.value = response.data;
        final bs = response.data?.blockStatus;
        if (bs != null) {
          isBlocked.value = bs.isBlocked == true || bs.blockedByMe == true;
        }
      } else if (!silent) {
        profileData.value = null;
      }
    } catch (e) {
      if (!silent) profileData.value = null;
    } finally {
      isLoading.value = false;
    }
  }

  /// Resolves the private `chatId` for [peerUserId] when opened from Group Chat
  /// without a cached `chatId`, then loads full profile details.
  Future<void> fetchProfileDetailsByPeer(String peerUserId) async {
    try {
      isLoading.value = true;

      // 1. Try direct peer profile-details endpoint if supported.
      try {
        final direct = await MessageRepo.getProfileDetailsByPeer(
          peerUserId: peerUserId,
        );
        if (direct.status == true && direct.data?.user != null) {
          profileData.value = direct.data;
          final bs = direct.data?.blockStatus;
          if (bs != null) {
            isBlocked.value = bs.isBlocked == true || bs.blockedByMe == true;
          }
          isLoading.value = false;
          return;
        }
      } catch (_) {}

      // 2. Resolve chatId from peer history (top-level or first message).
      int resolvedChatId = 0;
      try {
        final history = await MessageRepo.privateChatHistoryByPeer(
          peerUserId: peerUserId,
          page: 1,
          limit: 1,
        );
        resolvedChatId = int.tryParse(
              (history.chatId ?? history.conversationId ?? '').toString(),
            ) ??
            0;
      } catch (_) {}

      // 3. Fallback: search private chat list on server for matching userId.
      if (resolvedChatId <= 0) {
        try {
          final listRes = await MessageRepo.getChatList(
            page: 1,
            limit: 50,
            type: "private",
            includeArchived: true,
          );
          for (final c in listRes.data ?? const []) {
            if (c.userId?.toString() == peerUserId) {
              final id = int.tryParse(
                    (c.chatId ?? c.conversationId ?? c.id ?? '').toString(),
                  ) ??
                  0;
              if (id > 0) {
                resolvedChatId = id;
                break;
              }
            }
          }
        } catch (_) {}
      }

      if (resolvedChatId > 0) {
        await fetchProfileDetails(resolvedChatId);
        return;
      }
    } catch (_) {}
    isLoading.value = false;
  }

  /// Direct API block user call (used when MessageController is not registered, e.g. from Group Chat)
  Future<String?> blockUser(int blockedUserId) async {
    if (isBlocking.value) return null;
    isBlocking.value = true;

    try {
      final response = await MessageRepo.blockUser(
        blockedUserId: blockedUserId,
      );

      if (response is Map && response["status"] == true) {
        isBlocked.value = true;
        final current = profileData.value;
        if (current != null) {
          current.blockStatus = BlockStatus(
            isBlocked: true,
            blockedByMe: true,
            canMessage: false,
          );
          profileData.refresh();
        }
        return response["message"]?.toString() ?? "User blocked successfully";
      }

      return response is Map ? response["message"]?.toString() : null;
    } catch (e) {
      return null;
    } finally {
      isBlocking.value = false;
    }
  }

  /// Direct API unblock user call (used when MessageController is not registered, e.g. from Group Chat)
  Future<String?> unblockUser(int blockedUserId) async {
    if (isUnblocking.value) return null;
    isUnblocking.value = true;

    try {
      final response = await MessageRepo.unblockUser(
        blockedUserId: blockedUserId,
      );

      if (response is Map && response["status"] == true) {
        isBlocked.value = false;
        final current = profileData.value;
        if (current != null) {
          current.blockStatus = BlockStatus(
            isBlocked: false,
            blockedByMe: false,
            canMessage: true,
          );
          profileData.refresh();
        }
        return response["message"]?.toString() ?? "User unblocked successfully";
      }

      return response is Map ? response["message"]?.toString() : null;
    } catch (e) {
      return null;
    } finally {
      isUnblocking.value = false;
    }
  }

  /// After "Clear chat": the Media / Links / Docs card must not keep showing
  /// the cleared files until the screen is reopened.
  void clearMediaLocally() {
    final data = profileData.value;
    if (data == null) return;
    data.media = null;
    data.mediaSummary = null;
    profileData.refresh();
  }
}
