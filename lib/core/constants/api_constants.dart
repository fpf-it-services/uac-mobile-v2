abstract final class ApiConstants {
  static const String baseUrl = 'https://partnership.uac.bj/api/v1/';
  static const String staticBaseUrl = 'https://partnership.uac.bj';
  static const int timeoutSeconds = 30;
  static const int maxRetries = 3;

  // Storage keys
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userRoleKey = 'user_role';
  static const String cooperationScopeKey = 'cooperation_scope';

  // Auth
  static const String login = 'auth/login/';
  static const String logout = 'auth/logout/';
  static const String refresh = 'auth/refresh/';
  static const String otpVerifyLogin = 'auth/otp-verify-login/';
  static const String resendOtpLogin = 'auth/resend-otp-login/';
  static const String forgotPassword = 'auth/forgot-password/';
  static const String resetPasswordWithOtp = 'auth/reset-password-with-otp/';
  static const String profile = 'auth/profile/';
  static const String updateProfile = 'auth/profile/update/';
  static const String changePassword = 'auth/change-password/';
  static const String verifyEmailOtp = 'auth/verify-email-otp/';

  // Partnerships
  static const String partnerships = 'partnerships/';
  static const String partnershipStats = 'partnerships/stats/';
  static const String partnershipFilterData = 'partnerships/filter-data/';
  static const String agreementModels = 'agreements/agreement-models/';
  // Referentials
  static const String domains = 'partnerships/domains/';
  static const String partnershipObjects = 'partnerships/objects/';
  static const String partnershipTypes = 'partnerships/types/';
  static const String continents = 'partnerships/continents/';
  static const String countries = 'partnerships/countries/';
  static const String partnershipsOverTime =
      'partnerships/analytics/partnerships-over-time/';
  static const String aiPredictions =
      'partnerships/analytics/ai-predictions/';
  static const String budgetAnalysis =
      'partnerships/analytics/budget-analysis/';
  static const String partnershipsByType =
      'partnerships/analytics/partnerships-by-type/';
  static const String partnershipsByRegion =
      'partnerships/analytics/partnerships-by-region/';
  static const String partnershipsByPartnerCategory =
      'partnerships/analytics/partnerships-by-partner-category/';
  static const String partnerCollectionForms =
      'partnerships/partner-collection-forms/';
  static const String partnerCollectionReferenceData =
      'partnerships/partner-collection-forms/reference-data/';

  // Projects
  static const String projects = 'projects/projects/';
  static const String publicProjects = 'projects/public/';
  static const String publicProjectStats = 'projects/public/stats/';
  static const String projectSuccessRate =
      'projects/projects/analytics/success-rate/';
  static const String activities = 'projects/activities/';
  static const String tags = 'projects/tags/';
  static const String comments = 'projects/comments/';

  // Notifications
  static const String notifications = 'notifications/';
  static const String notificationStream = 'notifications/stream/';
  static const String notificationPreferences =
      'notifications/preferences/my_preferences/';
  static const String updateNotificationPreferences =
      'notifications/preferences/update_preferences/';

  // Stats
  static const String appStats = 'stats/app/';
  static const String dashboardStats = 'stats/dashboard/';
  static const String partnershipStatsDetailed = 'stats/partnerships/';
  static const String activityTimeline = 'stats/activity/';

  // Organizations
  static const String entities = 'organizations/entities/';
  static const String partners = 'organizations/partners/';
  static const String partnerCategories =
      'organizations/partner-categories/';
  static const String uacStructures = 'organizations/structures/';
  static const String researchUnits = 'organizations/research-units/';

  // Agreements
  static const String agreementCategories = 'agreements/categories/';
  static const String agreements = 'agreements/agreements/';
  static const String agreementModelsList = 'agreements/agreement-models/';

  // Users (management)
  static const String users = 'users/';
  static const String adminUsers = 'auth/users/';
  static const String adminSendInvitation = 'auth/send-invitation/';

  // Audit
  static const String auditLogs = 'audit/logs/';
  static const String auditLogsSummary = 'audit/logs/summary/';

  // Admin stats
  static const String userStats = 'stats/users/';
  static const String downloadStats = 'stats/downloads/';

  // AI
  static const String aiConversations = 'ai/conversations/';
  static const String aiRecommendations = 'ai/recommendations/';
  static const String aiInsights = 'ai/insights/';

  // Update config (super_admin)
  static const String updateConfig = 'download/config/';

  // Annual reports
  static const String annualReports = 'content/annual-reports/';
  static const String annualReportReminderConfig = 'content/annual-report-reminder-config/';
  static const String emailConfig = 'content/email-config/';

  // Content
  static const String testimonials = 'content/testimonials/';
  static const String successStories = 'content/success-stories/';
}

abstract final class AppConstants {
  static const int defaultPageSize = 20;
  static const int minPasswordLength = 6;
  static const int maxPasswordLength = 128;
  static const String dateFormat = 'yyyy-MM-dd';
  static const String displayDateFormat = 'dd/MM/yyyy';
  static const String displayDateTimeFormat = 'dd/MM/yyyy HH:mm';
}
