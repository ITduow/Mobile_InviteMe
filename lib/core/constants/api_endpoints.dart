abstract final class ApiEndpoints {
  // Mobile Authentication (JSON Bearer + rotating refreshToken)
  static const String login = '/mobile/auth/login';
  static const String googleLogin = '/mobile/auth/google';
  static const String refreshToken = '/mobile/auth/refresh';
  static const String logout = '/mobile/auth/logout';
  static const String register = '/auth/register';
  static const String currentUser = '/auth/me';

  // Public Wedding Guest (no login required — invitation token scoped)
  static String guestInvitation(String token) =>
      '/guest-invitations/${Uri.encodeComponent(token)}';
  static String guestQrPng(String token) =>
      '/guest-invitations/${Uri.encodeComponent(token)}/qr?format=png';
  static String guestSeats(String token) =>
      '/guest-invitations/${Uri.encodeComponent(token)}/seats';
  static String guestSeatingMap(String token) =>
      '/guest-invitations/${Uri.encodeComponent(token)}/seating-map';
  static String guestRsvp(String token) =>
      '/rsvp/${Uri.encodeComponent(token)}';
  static String guestRsvpHub(String token) =>
      '/rsvp/${Uri.encodeComponent(token)}/hub';
  static String guestHubReceptionRsvp(
    String token,
    String receptionInvitationId,
  ) =>
      '/rsvp/${Uri.encodeComponent(token)}/receptions/${Uri.encodeComponent(receptionInvitationId)}';
  static String guestGifts(String token) =>
      '/gifts/${Uri.encodeComponent(token)}';
  static String guestGiftClaim(String token, String giftId) =>
      '/gifts/${Uri.encodeComponent(token)}/${Uri.encodeComponent(giftId)}/claim';
  static String guestGiftItems(String token) =>
      '/gifts/${Uri.encodeComponent(token)}/items';
  static String publicWishes(String slug) =>
      '/public/weddings/${Uri.encodeComponent(slug)}/wishes';
  static String publicAnnouncement(String slug) =>
      '/public/weddings/${Uri.encodeComponent(slug)}/announcement';
  static String publicAnnouncementWishes(String slug) =>
      '/public/weddings/${Uri.encodeComponent(slug)}/announcement/wishes';
  static String guestThankYou(String token) =>
      '/guest-thank-you/${Uri.encodeComponent(token)}';

  // Weddings, Access & Receptions (Co-host & Couple)
  static const String weddings = '/weddings';
  static String weddingCoverImage(String weddingId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/cover-image';
  static String weddingAccess(String weddingId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/access';
  static String receptions(String weddingId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/receptions';
  static String receptionAccess(String weddingId, String receptionId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/receptions/${Uri.encodeComponent(receptionId)}/access';
  static String startReception(String weddingId, String receptionId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/receptions/${Uri.encodeComponent(receptionId)}/start-reception';
  static String finalizationPreview(String weddingId, String receptionId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/receptions/${Uri.encodeComponent(receptionId)}/finalization-preview';
  static String finalizeReception(String weddingId, String receptionId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/receptions/${Uri.encodeComponent(receptionId)}/finalize';
  static String receptionSummary(String weddingId, String receptionId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/receptions/${Uri.encodeComponent(receptionId)}/summary';
  static String invitationResolvedPreview(
    String weddingId,
    String? receptionId,
  ) =>
      receptionId != null && receptionId.isNotEmpty
          ? '/weddings/${Uri.encodeComponent(weddingId)}/receptions/${Uri.encodeComponent(receptionId)}/invitation-design/resolved-preview'
          : '/weddings/${Uri.encodeComponent(weddingId)}/invitation-design/resolved-preview';

  // Co-host management & invitation acceptance
  static String coHosts(String weddingId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/co-hosts';
  static String coHost(String weddingId, String userId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/co-hosts/${Uri.encodeComponent(userId)}';
  static String coHostInvitations(String weddingId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/co-host-invitations';
  static String coHostInvitation(String weddingId, String invitationId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/co-host-invitations/${Uri.encodeComponent(invitationId)}';
  static const String coHostInvitationPreview = '/co-host-invitations/preview';
  static const String coHostInvitationAccept = '/co-host-invitations/accept';

  // Scoped RSVP Approval Queue
  static String _rsvpBase(String weddingId, String? receptionId) =>
      receptionId != null && receptionId.isNotEmpty
          ? '/weddings/${Uri.encodeComponent(weddingId)}/receptions/${Uri.encodeComponent(receptionId)}/rsvps'
          : '/weddings/${Uri.encodeComponent(weddingId)}/rsvps';
  static String rsvpRequests(String weddingId, String? receptionId) =>
      '${_rsvpBase(weddingId, receptionId)}/requests';
  static String approveRsvpRequest(
    String weddingId,
    String? receptionId,
    String requestId,
  ) =>
      '${_rsvpBase(weddingId, receptionId)}/requests/${Uri.encodeComponent(requestId)}/approve';
  static String rejectRsvpRequest(
    String weddingId,
    String? receptionId,
    String requestId,
  ) =>
      '${_rsvpBase(weddingId, receptionId)}/requests/${Uri.encodeComponent(requestId)}/reject';
  static String rsvpDashboard(String weddingId, String? receptionId) =>
      '${_rsvpBase(weddingId, receptionId)}/dashboard';
  static String rsvpLocks(String weddingId, String? receptionId) =>
      '${_rsvpBase(weddingId, receptionId)}/locks';
  static String rsvpReminderSummary(String weddingId, String? receptionId) =>
      '${_rsvpBase(weddingId, receptionId)}/reminders/summary';
  static String rsvpReminderPreview(String weddingId, String? receptionId) =>
      '${_rsvpBase(weddingId, receptionId)}/reminders/preview';
  static String rsvpReminderSend(String weddingId, String? receptionId) =>
      '${_rsvpBase(weddingId, receptionId)}/reminders/send';

  // Scoped Check-in, Walk-in & Seating (Co-host & Couple)
  static String _planningBase(String weddingId, String? receptionId) =>
      receptionId != null && receptionId.isNotEmpty
          ? '/weddings/${Uri.encodeComponent(weddingId)}/receptions/${Uri.encodeComponent(receptionId)}/guest-planning'
          : '/weddings/${Uri.encodeComponent(weddingId)}/guest-planning';

  static String planningGuests(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/guests';
  static String planningGuestDetail(
    String weddingId,
    String? receptionId,
    String guestId,
  ) =>
      '${_planningBase(weddingId, receptionId)}/guests/${Uri.encodeComponent(guestId)}';
  static String deliverySummary(String weddingId, String receptionId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/receptions/${Uri.encodeComponent(receptionId)}/invitations/delivery-summary';
  static String handDelivery(String weddingId, String receptionId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/receptions/${Uri.encodeComponent(receptionId)}/invitations/hand-delivery';
  static String seatLookup(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/seat-lookup';
  static String receptionSearch(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/reception/search';
  static String checkIns(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/check-ins';
  static String voidCheckIn(
    String weddingId,
    String? receptionId,
    String placeId,
  ) =>
      '${_planningBase(weddingId, receptionId)}/check-ins/${Uri.encodeComponent(placeId)}/void';
  static String releaseGuestSeats(
    String weddingId,
    String? receptionId,
    String guestId,
  ) =>
      '${_planningBase(weddingId, receptionId)}/guests/${Uri.encodeComponent(guestId)}/release-seats';
  static String arrivals(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/arrivals';
  static String walkIns(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/walk-ins';
  static String admitWalkIn(
    String weddingId,
    String? receptionId,
    String arrivalId,
  ) =>
      '${_planningBase(weddingId, receptionId)}/arrivals/${Uri.encodeComponent(arrivalId)}/admit-walk-in';
  static String assignArrivalTable(
    String weddingId,
    String? receptionId,
    String arrivalId,
  ) =>
      '${_planningBase(weddingId, receptionId)}/arrivals/${Uri.encodeComponent(arrivalId)}/table';
  static String openReserveTable(
    String weddingId,
    String? receptionId,
    String tableId,
  ) =>
      '${_planningBase(weddingId, receptionId)}/reserve-tables/${Uri.encodeComponent(tableId)}/open';
  static String seatingPlan(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/seating-plan';
  static String seatingBaseline(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/seating-plan/baseline';
  static String seatingComparison(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/seating-plan/comparison';
  static String seatingArrangePreview(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/seating-plan/arrange-preview';
  static String seatingArrangeApply(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/seating-plan/arrange-apply';
  static String seatingGeneratePreview(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/seating-plan/generate-preview';
  static String seatingGenerateApply(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/seating-plan/generate-apply';
  static String seatingPublication(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/seating-plan/publication';
  static String seatingPublish(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/seating-plan/publish';

  // Gifts & Notifications
  static String gifts(String weddingId, String? receptionId) =>
      receptionId != null && receptionId.isNotEmpty
          ? '/weddings/${Uri.encodeComponent(weddingId)}/receptions/${Uri.encodeComponent(receptionId)}/gifts'
          : '/weddings/${Uri.encodeComponent(weddingId)}/gifts';
  static String weddingGifts(String weddingId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/gifts';
  static String giftSummary(String weddingId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/gifts/summary';
  static String giftTransactions(String weddingId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/gifts/transactions';
  static String confirmGift(String weddingId, String giftId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/gifts/${Uri.encodeComponent(giftId)}/confirm';
  static String receiveGift(String weddingId, String giftId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/gifts/${Uri.encodeComponent(giftId)}/receive';
  static String cancelGift(String weddingId, String giftId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/gifts/${Uri.encodeComponent(giftId)}/cancel';
  static String assignGiftTransaction(String weddingId, String txId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/gifts/transactions/${Uri.encodeComponent(txId)}/assign';
  static String dismissGiftTransaction(String weddingId, String txId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/gifts/transactions/${Uri.encodeComponent(txId)}/dismiss';
  static String thankYouTemplates(String weddingId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/ai/thank-you-templates';
  static String thankYouRecipients(String weddingId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/ai/thank-you-messages/recipients';
  static String thankYouSend(String weddingId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/ai/thank-you-messages/send';
  static String thankYouBatches(String weddingId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/ai/thank-you-messages/batches';
  static const String notifications = '/notifications';
  static const String unreadNotifications = '/notifications/unread-count';
  static String markNotificationRead(String id) =>
      '/notifications/${Uri.encodeComponent(id)}/read';
}
