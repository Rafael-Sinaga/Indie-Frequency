# Onboarding and authentication

Splash/loading checks local onboarding completion; first-time users see Welcome. When Supabase initializes from Dart defines, registration and login use Supabase Auth email/password, registration sends `display_name` metadata, and Profile can sign out. When configuration is absent or initialization fails (including widget tests), login/register retain the local demo marker and guest navigation. Supabase session expiry and password recovery are not exposed in the UI.
