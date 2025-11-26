import { getErrorMessages as commonErrorCode } from './commonErrorCode';
import { getErrorMessages as moduleAnalyticsErrorCode} from './moduleAnalyticsErrorCode';
import { getErrorMessages as quizErrorCode } from './quizErrorCode';
import { getErrorMessages as certificateErrorCode } from './certificateErrorCode';
import { getErrorMessages as fileUploadErrorCode } from './fileUploadErrorCode';
import { getErrorMessages as activityErrorCode } from './activityErrorCode';
import { getErrorMessages as  liveErrorCode } from './liveErrorCode';
import { getErrorMessages as  userErrorCode } from './userErrorCode';
import { getErrorMessages as customNotificationErrorCode } from '../views/customNotification/error/customNotificationErrorCode';

export default function getErrorMessage(errorCode, args) {
  const errorMessages = {
    ...commonErrorCode(),
    ...moduleAnalyticsErrorCode(),
    ...quizErrorCode(),
    ...certificateErrorCode(),
    ...fileUploadErrorCode(),
    ...liveErrorCode(),
    ...activityErrorCode(),
    ...customNotificationErrorCode(),
    ...userErrorCode()
  }
  if (!args?.length) {
      return errorMessages[errorCode]?.format(args)   
  }
  return errorMessages[errorCode]?.format(...args);
}
