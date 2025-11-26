export const checkAuthorCredentials = (token, email) => {
    const requiredScopes = [
      "OnlineMeetingArtifact.Read.All",
      "OnlineMeetings.ReadWrite",
      "User.Read.All"
    ];
  
    // Check if the authenticated user's email matches
    if (token?.account?.username?.toLowerCase() !== email.toLowerCase()) {
      return { result: false, errorCode: 1 };
    }
  
    // // Check if all required scopes are present
    const tokenScopes = token?.scopes || [];

    // Find missing scopes
    const missingScopes = requiredScopes.filter(scope => !tokenScopes.includes(scope));

    if (missingScopes.length > 0) {
      return {
        result: false,
        errorCode: 2,
        missingScopes
      };
    }
  
    return { result: true };
  };

  export const AuthErrorTypes = Object.freeze({
    EMAIL_MISMATCH: 1,
    SCOPE_NOT_MET: 2,
  });

  export const SyncStatuses =  Object.freeze({
    INITIATED : 1,
    REPORT_RECEIVED : 2,
    SYNC_COMPLETED : 3,
    ERROR_ON_MS_TEAMS : 4,
    ERROR : 4,
    EMPTY_REPORT_FROM_MS_TEAMS : 5,
    SYNC_PENDING_ERROR : 6,
    AUTH_ERROR : 7
  });

  export const SyncTypes =  Object.freeze({
    MANUAL : 1,
    LIVE_PROVIDER : 2
  });