class RouteNames {
  RouteNames._();

  static const splash = '/splash';
  static const loading = '/loading';
  static const welcome = '/welcome';

  static const home = '/app/home';
  static const community = '/app/community';
  static const discover = '/app/discover';
  static const artistDetails = '/app/discover/artist';
  static const publicUserProfile = '/app/discover/person';
  static const chatRoom = '/app/chat/:conversationId';
  static const curatedStoryDetails = '/app/discover/story/:storyId';
  static const concerts = '/app/concerts';
  static const profile = '/app/profile';
  static const concertDetails = '/app/concerts/:concertId';
  static const ticketSelection = '/app/concerts/:concertId/tickets';
  static const orderSummary = '/app/concerts/:concertId/tickets/order';
  static const demoPayment = '/app/concerts/:concertId/tickets/payment';
  static const paymentResult = '/app/concerts/:concertId/tickets/result';
  static const ticketDetail = '/app/profile/tickets/:bookingId';
  static const invoice = '/app/profile/tickets/:bookingId/invoice';
  static const profileEdit = '/app/profile/edit';
  static const musicPreferences = '/app/profile/preferences';
  static const myTickets = '/app/profile/tickets';
  static const savedCollections = '/app/profile/collections';
  static const musicJournal = '/app/profile/journal';
  static const collectionDetail = '/app/profile/collection/:collectionId';

  static String concertDetailsPath(String id) => '/app/concerts/$id';
  static String curatedStoryDetailsPath(String id) =>
      '/app/discover/story/${Uri.encodeComponent(id)}';
  static String ticketSelectionPath(String id) => '/app/concerts/$id/tickets';
  static String collectionDetailPath(String id) =>
      '/app/profile/collection/$id';
  static String chatRoomPath(String conversationId) =>
      '/app/chat/${Uri.encodeComponent(conversationId)}';
  static String orderSummaryPath(String id, int quantity, String ticketType) =>
      '/app/concerts/$id/tickets/order?quantity=$quantity&ticketType=$ticketType';
  static String demoPaymentPath(String id, int quantity, String ticketType) =>
      '/app/concerts/$id/tickets/payment?quantity=$quantity&ticketType=$ticketType';
  static String paymentResultPath(String id, String bookingId) =>
      '/app/concerts/$id/tickets/result?bookingId=$bookingId';
  static String ticketDetailPath(String bookingId) =>
      '/app/profile/tickets/${Uri.encodeComponent(bookingId)}';
  static String invoicePath(String bookingId) =>
      '${ticketDetailPath(bookingId)}/invoice';

  static const login = '/auth/login';
  static const register = '/auth/register';

  static String loginPath(String redirectTo) =>
      '$login?from=${Uri.encodeQueryComponent(redirectTo)}';
  static String registerPath(String redirectTo) =>
      '$register?from=${Uri.encodeQueryComponent(redirectTo)}';
}
