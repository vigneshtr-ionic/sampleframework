using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Constants
{
    public static class CloudEventTypes
    {
        public const string MODULE_COMPLETION_EVENT_TYPE = "com.skilltronapi.module.completed";
        public const string ARTIFACT_COMPLETION_EVENT_TYPE = "com.skilltronapi.artifact.completed";
        public const string MODULE_ENROLLED_EVENT_TYPE = "com.skilltronapi.module.enrolled";
        public const string MODULE_UNENROLLED_EVENT_TYPE = "com.skilltronapi.module.unenrolled";
        public const string MODULE_PROGRESS_EVENT_TYPE = "com.skilltronapi.module.progress";
        public const string JOURNEY_COMPLETION_EVENT_TYPE = "com.skilltronapi.journey.completed";

        //New Events
        public const string EVENT_GRID_SELFPACED_MODULE_COMPLETION = "com.skilltronapi.selfpaced.module.completed";
        public const string EVENT_GRID_CLASSROOM_MODULE_COMPLETION = "com.skilltronapi.classroom.module.completed";
        public const string EVENT_GRID_LIVE_MODULE_COMPLETION = "com.skilltronapi.live.module.completed";
        public const string EVENT_GRID_MOOC_MODULE_COMPLETION = "com.skilltronapi.mooc.module.completed";
        public const string EVENT_GRID_QUIZ_SUBMISSION = "com.skilltronapi.quiz.submitted";

        /// <summary>
        /// event for when module is moved to new skill
        /// </summary>
        public const string MODULE_MOVED_TO_NEW_SKILL = "com.skilltronapi.module.move";

        //Event Type for E_Signatures
        /// <summary>
        /// Delete the E_Signature
        /// </summary>
        public const string E_SIGNATURE_AUDIT_DELETE = "com.selfpacedapi.e_signature.audit.action.delete";
        /// <summary>
        /// Reset the signature
        /// </summary>
        public const string E_SIGNATURE_AUDIT_RESET = "com.selfpacedapi.e_signature.audit.action.reset";
        /// <summary>
        /// Enroll the user to audit log
        /// </summary>
        public const string E_SIGNATURE_AUDIT_ENROLL = "com.selfpacedapi.e_signature.audit.action.enroll";

        /// <summary>
        /// remove leaderboardPoints on Module and activity reset
        /// </summary>
        public const string ONMODULE_ACTIVITY_RESET_REMOVE_REWARDS_TYPE = "com.modularapi.onmodule.reset.rewards";

        /// <summary>
        /// remove leaderboardPoints on Module and activity reset task for modularAPi
        /// </summary>
        public const string ONMODULE_ACTIVITY_RESET_REMOVE_REWARDS_TASK = "module-activity-reset-rewards";
        /// <summary>
        /// event for when batch is published
        /// </summary>
        public const string CLASSROOM_MODULE_PUBISHED = "com.skilltronapi.ilt.module.publish";
        /// <summary>
        /// Email sending event for when batch is updated
        /// </summary>
        public const string CLASSROOM_BATCH_UPDATE_NOTIFICATION = "com.skilltronapi.classroom.batch-update.send-notification";
        /// <summary>
        /// event for when a manager is changed
        /// </summary>
        public const string USER_MANAGERS_UPDATE_BULK = "com.skilltronapi.usermanager.update.bulk";

        #region Customer
        /// <summary>
        /// event for when approval status is changed
        /// </summary>
        public const string APPROVAL_STATUS_CHANGE = "com.skilltronapi.custom.approval.status-change";
        #endregion
    }
}