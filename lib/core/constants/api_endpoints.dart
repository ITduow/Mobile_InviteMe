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

  // Weddings, Access & Receptions (Co-host & Couple)
  static const String weddings = '/weddings';
  static String weddingAccess(String weddingId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/access';
  static String receptions(String weddingId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/receptions';
  static String receptionAccess(String weddingId, String receptionId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/receptions/${Uri.encodeComponent(receptionId)}/access';
  static String startReception(String weddingId, String receptionId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/receptions/${Uri.encodeComponent(receptionId)}/start-reception';
  static String finalizeReception(String weddingId, String receptionId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/receptions/${Uri.encodeComponent(receptionId)}/finalize';
  static String receptionSummary(String weddingId, String receptionId) =>
      '/weddings/${Uri.encodeComponent(weddingId)}/receptions/${Uri.encodeComponent(receptionId)}/summary';

  // Scoped Check-in, Walk-in & Seating (Co-host & Couple)
  static String _planningBase(String weddingId, String? receptionId) =>
      receptionId != null && receptionId.isNotEmpty
          ? '/weddings/${Uri.encodeComponent(weddingId)}/receptions/${Uri.encodeComponent(receptionId)}/guest-planning'
          : '/weddings/${Uri.encodeComponent(weddingId)}/guest-planning';

  static String seatLookup(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/seat-lookup';
  static String receptionSearch(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/reception/search';
  static String checkIns(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/check-ins';
  static String arrivals(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/arrivals';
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
  static String seatingPublication(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/seating-plan/publication';
  static String seatingPublish(String weddingId, String? receptionId) =>
      '${_planningBase(weddingId, receptionId)}/seating-plan/publish';

  // Gifts & Notifications
  static String gifts(String weddingId, String? receptionId) =>
      receptionId != null && receptionId.isNotEmpty
          ? '/weddings/${Uri.encodeComponent(weddingId)}/receptions/${Uri.encodeComponent(receptionId)}/gifts'
          : '/weddings/${Uri.encodeComponent(weddingId)}/gifts';
  static const String notifications = '/notifications';
  static const String unreadNotifications = '/notifications/unread-count';
  static String markNotificationRead(String id) =>
      '/notifications/${Uri.encodeComponent(id)}/read';
}
