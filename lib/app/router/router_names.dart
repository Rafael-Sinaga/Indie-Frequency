class RouteNames {
  RouteNames._();

  static const splash = '/splash';
  static const loading = '/loading';
  static const welcome = '/welcome';

  static const home = '/app/home';
  static const discover = '/app/discover';
  static const concerts = '/app/concerts';
  static const profile = '/app/profile';
  static const concertDetails = '/app/concerts/:concertId';
  static const ticketSelection = '/app/concerts/:concertId/tickets';
  static const profileEdit = '/app/profile/edit';
  static const musicPreferences = '/app/profile/preferences';
  static const myTickets = '/app/profile/tickets';
  static const savedCollections = '/app/profile/collections';

  static String concertDetailsPath(String id) => '/app/concerts/$id';
  static String ticketSelectionPath(String id) => '/app/concerts/$id/tickets';

  static const login = '/auth/login';
  static const register = '/auth/register';
}
