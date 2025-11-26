import ClassroomPostMessageType from "../../model/classroom/ClassroomPostMessageType";
import ClassroomExternalPageView from "../corporate/classroom/ClassroomExternalPageView";
import UserReporteesView from "../users/UserReporteesView";
import React from "react";
import ApprovalWorkflowExternalPageView from '../corporate/approvalWorkflow/ApprovalWorkflowExternalPageView';
import { ApprovalWorkflowWidgetType } from '../../model/enum/ApprovalWorkflowEnum'
import ApprovalWorkflowPostMessageType from '../../model/approvalWorkflow/ApprovalWorkFlowPostMessageType';

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.notification");

SkilltronUI.view.notification.NotificationView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    deletionProgressBar: null,

    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number.isRequired,
        onDismiss: React.PropTypes.func,
        onClose: React.PropTypes.func,
        ctrCls: React.PropTypes.string,
        liveModuleLessonIds: React.PropTypes.array,
        onNotificationDeleteCompletion: React.PropTypes.func,
        onOpenNotifications: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onDismiss: Utils.emptyFn,
            ctrCls: "",
            onClose: Utils.emptyFn,
            liveModuleLessonIds: [],
            onOpenNotifications: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            loadingNotificationId: 0,
            isOfflineMode: true,
            notifications: [],
            skipCount: 0,
            takeCount: 10,
            loadedAll: false,
            loadingMore: false, // Used for CORP flow
            continuationToken: "",
            isNotificationDeleting: false,
            currentMessageId: null,
            messageExpanded: false,
            selectedNotification: null,
            isOpenJourneyCompletionModal: false,
            isOpenOjtCompletionModal: false,
            isOpenClassroomBulkCreateModal: false,
            isApprovalWorkflowRequestOpen: false
        };
    },

    componentWillReceiveProps: function (receivedProps) {
        var newLiveSessions = [];
        var existingLiveSessions = this.props.liveModuleLessonIds;
        var receivedLiveSessions = receivedProps.liveModuleLessonIds;
        if (receivedLiveSessions.length > 0) {
            receivedLiveSessions.forEach(function (receivedLiveSession) {
                if (!existingLiveSessions.contains(receivedLiveSession)) {
                    newLiveSessions.push(receivedLiveSession);
                }
            });
            this.getStartedLiveClassesNotification(newLiveSessions);
        }
    },

    componentDidMount: function () {
        this.getNotifications();
        if (this.props.liveModuleLessonIds.length > 0) {
            this.getStartedLiveClassesNotification(this.props.liveModuleLessonIds);
        }
        if (Skilltron.model.User.isLearner(this.props.userContext) && !this.props.user.isK12Segment()) {
            Skilltron.app.ConnectivityHelper.bind("liveclass:ended", this.removeClassInProgress, this);
        }
    },

    componentWillUnmount: function () {
        if (this.deletionProgressBar) {
            this.deletionProgressBar.destroy();
            this.deletionProgressBar = null;
        }
        if (Skilltron.model.User.isLearner(this.props.userContext) && !this.props.user.isK12Segment()) {
            Skilltron.app.ConnectivityHelper.unbind("liveclass:ended", this.removeClassInProgress, this);
        }
    },


    removeClassInProgress: function (lessonIdsOfOffliveSessions) {
        lessonIdsOfOffliveSessions = lessonIdsOfOffliveSessions || [];
        if (lessonIdsOfOffliveSessions.length > 0) {
            var notifications = this.state.notifications;
            lessonIdsOfOffliveSessions.forEach(function (lessonIdToRemove) {
                notifications.findAndRemove(function (notification) {
                    return notification.eventData.lessonId === lessonIdToRemove;
                });
            }, this);
            this.setState({
                notifications: notifications
            });
        }
    },

    showData: function () {
        if (this.state.isOfflineMode) {
            return (
                <SkilltronUI.util.EmptyDataView ctrCls="light-background notification-container"
                                                iconCls="icon-not-allowed"
                                                displayMsg={S.getLocaleText("notificationView.notAvailableOffline")}
                                                displayAddBtn={true}
                                                btnLabel={S.getLocaleText("common.closeButton")}
                                                btnIconCls="icon-close-delete"
                                                onAdd={this.props.onClose}/>);
        }

        var notificationContainer = "", loadMore = "";
        if (!this.state.notifications || this.state.notifications.length === 0) {
            notificationContainer = (
                <div className="notification-container">
                    <div className="text-center center-message">
                        {S.getLocaleText("notificationView.emptyMessage")}
                    </div>
                </div>
            );
        } else {
            var notificationList = [], EventTypes = Skilltron.model.notification.NotificationEntity.EventTypes;
            this.state.notifications.forEach(function (notification, index) {
                var notificationItem = "", position = notificationList.length;
                switch (notification.eventType) {
                    case EventTypes.LEARNER_ADDED_TO_SKILL:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.navigateToSkill.bind(this, notification), iconCls : "icon-skill-loading", showSkillImage : true});
                        break;
                    case EventTypes.SELF_PACED_MODULE_PUBLISHED:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.routeUserAndToggleNotifications.bind(this, notification), iconCls : "icon-self-paced", showSkillImage : true});
                        break;
                    case EventTypes.LIVE_MODULE_SCHEDULED:
                        notificationItem = this.renderNotification({notification, iconCls : "icon-live-interaction", showSkillImage : true});
                        break;
                    case EventTypes.BUZZ_POST_CREATED:
                        notificationItem = this.renderNotification({notification, onClickHandler :(e) => {
                            this.dismissNotificationHandler(notification, e, () => {
                                this.routeUserAndToggleNotificationsWithDismiss(notification);
                            })
                        }, iconCls : "icon-buzz-bubbles", showSkillImage : true});
                        break;
                    case EventTypes.BUZZ_POST_COMMENT_RECEIVED:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.routeUserAndToggleNotificationsWithDismiss.bind(this, notification), iconCls : "icon-buzz-bubbles", showSkillImage : true});
                        break;
                    case EventTypes.BUZZ_POST_REPLY_RECEIVED:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.routeUserAndToggleNotificationsWithDismiss.bind(this, notification), iconCls : "icon-buzz-bubbles", showSkillImage : true});
                        break;
                    case EventTypes.LESSON_SHARED:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.routeUserAndToggleNotifications.bind(this, notification), iconCls : "icon-lessons", showSkillImage : true});
                        break;
                    case EventTypes.HOME_ACTIVITY_LAUNCHED:
                        var activityIcon = "icon-activities";
                        if (notification.eventData.activityType > 0) {
                            var activityObject = new Skilltron.model.Activity({
                                activityId: notification.entityId,
                                activityType: notification.eventData.activityType
                            });
                            var displayMeta = activityObject.getActivityTypeDisplayMeta();
                            activityIcon = displayMeta.iconCls;
                        }
                        notificationItem = this.renderNotification({notification,onClickHandler : this.routeUserAndToggleNotifications.bind(this, notification), iconCls : activityIcon, showSkillImage : true});
                        break;
                    case EventTypes.LIVE_MODULE_STARTED:
                        position = 0;
                        notificationItem = this.renderNotification({notification,onClickHandler : this.joinLiveModuleAndToggleNotifications.bind(this, notification), iconCls : "icon-class-in-progress", iconCtrCls: "class-in-progress", showSkillImage : true});
                        break;
                    case EventTypes.CLASSROOM_INVITED:
                    case EventTypes.CLASSROOM_BATCH_COMPLETED:
                    case EventTypes.CLASSROOM_INSTRUCTOR_BATCH_DELETED:
                    case EventTypes.CLASSROOM_LEARNER_BATCH_DELETED:
                    case EventTypes.CLASSROOM_INSTRUCTOR_INVITED:
                    case EventTypes.CLASSROOM_INSTRUCTOR_BATCH_DETAIL_CHANGED:
                    case EventTypes.CLASSROOM_LEARNER_BATCH_DETAIL_CHANGED:
                    case EventTypes.CLASSROOM_ENROLLMENT_CHANGED:
                    case EventTypes.CLASSROOM_BATCH_SPACE_AVAILABLE:
                    case EventTypes.CLASSROOM_PUBLISHED_IN_SKILL:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.navigateToJourney.bind(this, notification), iconCls : "icon-whiteboard", showSkillImage : true});
                        break;
                    case EventTypes.ASSIGNMENT_SUBMITTED:
                    case EventTypes.ASSIGNMENT_REOPENED:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.routeUserAndToggleNotifications.bind(this, notification), iconCls : "icon-assignment"});
                        break;
                    case EventTypes.ASSIGNMENT_GRADED:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.dismissNotificationAndNavigate.bind(this, notification), iconCls : "icon-assignment"});
                        break;
                    case EventTypes.INVITED_TO_TEAM:
                    case EventTypes.REQUESTED_TO_JOIN_TEAM:
                    case EventTypes.MEMBER_ACCEPTED_TO_TEAM:
                    case EventTypes.MEMBER_REJECTED_TO_TEAM:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.navigateToTeams.bind(this, notification), iconCls : "icon-participants"});
                        break;
                    case EventTypes.JOURNEY_STATUS_UPDATED:
                    case EventTypes.JOURNEY_SUBMITTED:
                    case EventTypes.JOURNEY_UPDATED:
                    case EventTypes.JOURNEY_ASSIGNED:
                        notificationItem = this.renderNotification({notification,onClickHandler : (event) => this.onClickJourneyNotification(notification, event), iconCls : "icon-module2"});
                        break;
                    case EventTypes.IDAP_SUBMITTED:
                    case EventTypes.IDAP_APPROVED:
                    case EventTypes.IDAP_JOURNEY_STATUS_UPDATED:
                    case EventTypes.CLASSROOM_NOMINATION_PUBLISHED:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.navigateToJourney.bind(this, notification), iconCls : "icon-module2"});
                        break;
                    case EventTypes.MODULE_DUEDATE_CHANGE:
                    case EventTypes.MODULE_PROGRESS_RESET:
                    case EventTypes.MODULE_UNENROLL:
                    case EventTypes.MOOC_MODULE_PUBLISHED:
                    case EventTypes.LIVEMODULE_RECORDED_INVITE:
                    case EventTypes.MOOC_MODULE_REMINDER:
                    case EventTypes.OJT_MENTOR_ALLOCATION:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.dismissNotificationAndNavigate.bind(this, notification), iconCls : "icon-module2"});
                        break;
                    case EventTypes.ASSIGN_MANAGER_LEVEL_EVALUATION:
                    case EventTypes.ASSIGN_PEER_LEVEL_EVALUATION:
                    case EventTypes.ASSIGN_REPORTEE_EVALUATION:
                    case EventTypes.ASSIGN_SELF_EVALUATION:
                    case EventTypes.ASSIGN_SURVEY:
                    case EventTypes.REMINDER_MANAGER_LEVEL_EVALUATION:
                    case EventTypes.REMINDER_PEER_LEVEL_EVALUATION:
                    case EventTypes.REMINDER_REPORTEE_EVALUATION:
                    case EventTypes.REMINDER_SELF_EVALUATION:
                    case EventTypes.REMINDER_STANDALONE_SURVEY:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.navigateToSurveyAndEvaluations.bind(this, notification), iconCls : "icon-module2"});
                        break;
                    case EventTypes.REVOKE_JOURNEY_COMPLETION_POINTS:
                    case EventTypes.JOURNEY_COMPLETED:
                    case EventTypes.JOURNEY_UNASSIGNED:
                        notificationItem = this.renderNotification({notification,onClickHandler : (event) => this.onClickJourneyNotification(notification, event), iconCls : "icon-module2"});
                        break;
                    case EventTypes.RANK_BASED_BADGES_EARNED:
                    case EventTypes.RANK_BASED_BADGES_LOST:
                    case EventTypes.EVENT_BASED_BADGES_EARNED:
                        notificationItem = this.renderNotification({notification, iconCls : "icon-notification-badges", isNewIcon : true});
                        break;
                    case EventTypes.QUIZ_RESULT_UPDATED:
                    case EventTypes.PROCTORED_IDENTITY_VERIFICATION_STATUS_PENDING_CAPTURE:
                    case EventTypes.PROCTORED_IDENTITY_VERIFICATION_STATUS_REJECTED:
                    case EventTypes.PROCTORED_IDENTITY_VERIFICATION_STATUS_UPDATE_REQUESTED:
                    case EventTypes.PROCTORED_IDENTITY_VERIFICATION_STATUS_APPROVED:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.dismissNotificationAndNavigate.bind(this, notification), iconCls : "icon-module2"});
                        break;
                    case EventTypes.MODULE_REMINDER:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.routeUserAndToggleNotifications.bind(this, notification), iconCls : "icon-self-paced", showSkillImage : true});
                        break;
                    case EventTypes.COACHING_UPDATED:
                    case EventTypes.COACHING_CREATED:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.showCoachingPopup, iconCls : "icon-module2"});
                        break;
                    case EventTypes.KPI_METRIC_CREATED:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.navigateToReportees, iconCls : "icon-module2"});
                        break;
                    case EventTypes.OJT_COMPLETE:
                    case EventTypes.OJT_CONCLUDED:
                    case EventTypes.OJT_STARTED:
                    case EventTypes.OJT_ASSIGNMENT_EVALUATEE:
                    case EventTypes.OJT_ASSIGNMENT_EVALUATOR:
                    case EventTypes.OJT_READY_REATTEMPT_EVALUATEE:
                    case EventTypes.OJT_READY_REATTEMPT_EVALUATOR:
                        notificationItem = this.renderNotification({notification,onClickHandler : (event) => this.onClickOjtNotification(notification, event), iconCls : "icon-module2"});
                        break;
                    case EventTypes.CAREER_PROGRESSION_REJECTION:
                    case EventTypes.CAREER_PROGRESSION_APPROVAL:
                    case EventTypes.CAREER_PROGRESSION_REQUEST:
                        notificationItem = this.renderNotification({notification,onClickHandler : (event) => this.onClickCareerProgressionNotification(notification, event), iconCls : "icon-module2"});
                        break;
                    case EventTypes.ILT_BULK_UPLOAD_SUCCESS:
                    case EventTypes.ILT_BULK_UPLOAD_ERROR:
                    case EventTypes.ILT_BULK_USER_MAP_ERROR:
                    case EventTypes.ILT_BULK_USER_MAP_SUCCESS:
                        notificationItem = this.renderNotification({notification,onClickHandler : () => this.onClickClassroomBulkUploadNotification(notification), iconCls : "icon-module2"});
                        break;
                    case EventTypes.REPORTEE_ENROLLED_UNDER_MANAGER:
                        notificationItem = this.renderReporteeEnrolledNotification(notification);
                        break;
                    case EventTypes.INTERACTIVE_PPT_TO_HTML_CONVERSION_COMPLETED:
                        notificationItem = this.renderNotification({notification,onClickHandler : () => this.navigateToInteractiveActivity(notification), iconCls : "icon-module2"});
                        break;
                    case EventTypes.MANAGER_ASSESSMENT_REQUEST:
                    case EventTypes.MANAGER_ASSESSMENT_COMPLETED:
                        notificationItem = this.renderNotification({notification, onClickHandler : (event) => this.onClickManagerAssessmentNotification(notification, event), iconCls : "icon-manager-assessment"});
                        break;
                    case EventTypes.LEARNER_REQUEST_DENIED:
                        notificationItem = this.renderNotification({notification, iconCls: "icon-notification-approval-workflow", iconCtrCls: "workflow-icon-cls", isNewIcon: true});
                        break;
                    case EventTypes.APPROVER_REQUEST_NOTIFY:
                        notificationItem = this.renderNotification({notification, onClickHandler: () => this.openApprovalWorkflowRequest(notification), iconCls: "icon-notification-approval-workflow", iconCtrCls: "workflow-icon-cls", isNewIcon: true});
                        break;
                    case EventTypes.LEARNER_REPORT_NSFWCONTENT:
                        notificationItem = this.renderNotification({notification, onClickHandler: (e) => {this.onClickNSFWReportNotification(notification,e)}, iconCls: "icon-nsfw-report",isNewIcon: true});
                        break;
                    case EventTypes.LEARNER_CONTENT_RETIREMENT_ALERT:
                    case EventTypes.ADMIN_CONTENT_RETIREMENT_ALERT:
                        notificationItem = this.renderNotification({notification, onClickHandler: (e) => {
                            this.dismissNotificationHandler(notification, e, () => {
                                this.routeUserAndToggleNotificationsWithDismiss(notification);
                            })
                        }, iconCls: "icon-nsfw-report",isNewIcon: true});
                        break;
					case EventTypes.CREATOR_CONTENT_PUBLISHED:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.routeUserAndToggleNotificationsWithDismiss.bind(this, notification), iconCls : "creator-content-published", isNewIcon : true});
                        break;
                    case EventTypes.FOLLOWED_CREATOR_CONTENT_PUBLISHED:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.routeUserAndToggleNotificationsWithDismiss.bind(this, notification), iconCls : "followed-creator-content-published", isNewIcon : true});
                        break;
                    case EventTypes.FOLLOW_CREATOR:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.routeUserAndToggleNotificationsWithDismiss.bind(this, notification), iconCls : "follow-creator", isNewIcon : true});
                        break;
                    case EventTypes.REPORT_HUB_EXPORT_READY_FOR_DOWNLOAD:
                    case EventTypes.REPORT_HUB_EXPORT_FAILED:
                        notificationItem = this.renderNotification({notification,onClickHandler : this.routeUserAndToggleNotificationsWithDismiss.bind(this, notification), iconCls : "icon-module2"});
                        break;
                }
                notificationList.splice(position, 0,
                    <li key={index}>
                        {notificationItem}
                    </li>);
            }, this);

            if (!this.state.loadedAll) {
                loadMore = <div className="load-more-container text-center">
                    <AppButton buttonCls="load-more-btn cta-button" buttonIconCls="icon-reupload"
                               disabled={this.state.loadedAll}
                               buttonLabel={S.getLocaleText("common.loadMore")}
                               clickHandler={this.loadMoreBuzz}/>
                </div>;

                if (this.state.loadingMore) {
                    loadMore = <div className="load-more-container text-center">
                        <div className="loading-spinner"/>
                    </div>;
                }

            }

            notificationContainer = (
                <div className={"{0} notification-container".format(this.props.ctrCls)} ref="notificationlist">
                    <div className="notification-heading">
                        {S.getLocaleText("notificationView.viewNotificationsLabel")}
                        <span className="dismiss-notification-button text-center"
                              onClick={this.renderNewDeleteConfirmation}>
                            {S.getLocaleText("notificationView.dismissAllNotification")}
                        </span>
                    </div>
                    {this.state.isNotificationDeleting ? (
                            <div className="notification-container-overlay text-center center-message">
                                <div className="notification-deletion-progress ">
                                    <div id="notification-deletion-progress"/>
                                    {S.getLocaleText("notificationView.deletingProgress")}
                                </div>
                            </div>)
                        : ""}
                    <Scrollbars className="notifications-scroll">
                        <ul className="notification-list">
                            {notificationList}
                            {loadMore}
                        </ul>
                    </Scrollbars>
                </div>);
        }

        if (this.state.isOpenJourneyCompletionModal) {
            return this.renderJourneyCompletionPointsModal()
        }

        if (this.state.isOpenOjtCompletionModal) {
            return this.renderOjtCompletionModal()
        }

        if (this.state.isOpenClassroomBulkCreateModal) {
            return this.renderClassroomBulkCreateModal();
        }

        if(this.state.isApprovalWorkflowRequestOpen) {
            return this.renderApprovalWorkflowRequest();
        }

        return notificationContainer;
    },

    dismissAllNotification: function () {

        this.hideDeleteConfirmation();
        var me = this;
        var deleteAllNotfication = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/deleteNotifications"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,

            callback: function (deleteResponseMessage) {
                var responseMessage = JSON.parse(deleteResponseMessage);
                me.getNotificationDeletionStatus(responseMessage);
                me.setState({
                        isNotificationDeleting: true,
                    }, function () {
                        var progressBar = new ProgressBar.Circle("#notification-deletion-progress", {
                            color: "#000000",
                            strokeWidth: 10,
                            trailWidth: 10,
                            duration: 1500,
                            svgStyle: {
                                "height": "75px",
                            }
                        })
                        this.deletionProgressBar = progressBar;
                        this.animateProgressBar(0);
                    }
                )
            }
        })
        deleteAllNotfication.submitRequest();
    },

    onClickCareerProgressionNotification : function (notification,e) {
        this.props.onClose();
        this.props.onDismiss();

        if (notification.eventType === Skilltron.model.notification.NotificationEntity.EventTypes.CAREER_PROGRESSION_REQUEST) {
            Skilltron.app.AppHelper.navigateToUrl(notification.actionUrl);
        } else {
            setTimeout(() => {
                const widgetToScroll = document.getElementById("personalizedSkillsView");
                Skilltron.app.AppHelper.autoScrollToWidget(widgetToScroll);
            }, 1000);
            this.dismissNotificationHandler(notification, e);
        }
    },

    redirectToManagerAssessmentView: function (notification, event, managerAssessmentScreenRedirectCb) {
        var me = this;

        me.setState({
            loadingNotificationId: notification.notificationId,
        });

        var getAssessmentDataForReportee = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl(`v1/skill-assessments/reportees?skillAssessmentGroupIds=${notification.eventData.skillAssessmentGroupId}`),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callback: function (data) {
                var reporteeDetails = JSON.parse(data);
                me.dismissNotificationHandler(notification,event);
                me.props.onClose();
                me.props.onDismiss();

                if(reporteeDetails?.items?.length > 0) {
                    managerAssessmentScreenRedirectCb();
                    return;
                }

                Skilltron.app.AppHelper.showUserAlert({
                    messageText: (
                        <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                            <div className="invalid-notification-pop-container">
                                <AppIcon iconCls={'icon-error-bell'} ctrCls={"error-bell"} isNewIcon={true} />
                                <div className="header-text">{S.getLocaleText("common.oops")}</div>
                                <div className="desc">{S.getLocaleText("notificationView.invalidNotificationDescText")}</div>
                                <AppButton
                                    buttonCls="popup-close-button"
                                    buttonLabel={S.getLocaleText("common.closeButton")}
                                    clickHandler={() => Skilltron.app.AppHelper.hideUserAlert()}
                                />
                                <AppButton
                                    buttonCls="close-icon-button"
                                    buttonIconCls="icon-close"
                                    isNewIcon={true}
                                    clickHandler={() => Skilltron.app.AppHelper.hideUserAlert()}
                                />
                            </div>
                        </SkilltronUI.util.LocalizedOverlay>
                    )
                });
            }
        });
        getAssessmentDataForReportee.submitRequest();
    },

    onClickManagerAssessmentNotification: function (notification, e) {
        if(notification.eventType !== Skilltron.model.notification.NotificationEntity.EventTypes.MANAGER_ASSESSMENT_REQUEST)
        {
            this.dismissNotificationHandler(notification,e);
            this.props.onClose();
            this.props.onDismiss();
            setTimeout(() => {
                const widgetToScroll = document.getElementById("personalizedSkillsView");
                Skilltron.app.AppHelper.autoScrollToWidget(widgetToScroll);
            }, 1000);
            return;
        }

        this.redirectToManagerAssessmentView(notification, e, () =>
            Skilltron.app.AppHelper.navigateToUrl(notification.actionUrl.replace(':id', notification.eventData.skillAssessmentGroupId ))
        );
    },

    renderJourneyCompletionPointsModal: function () {
        const {eventData} = this.state.selectedNotification;
        return <SkilltronUI.view.corporate.developmentjourney.JourneyCompletionPointsModal journey={eventData}
                                                                                           onClose={this.onClickJourneyCompletionModal}/>
    },

    renderOjtCompletionModal: function () {
        const {eventData} = this.state.selectedNotification;
        return <SkilltronUI.views.corporate.microExperience.OjtMenteeCompletedModal
            ojt={eventData}
            onClose={this.onCloseOjtCompletionModal}
            onClickViewDetails={(e) => {
                this.onCloseOjtCompletionModal(e);
                this.navigateToOjt(this.state.selectedNotification, e, false, true)
            }}/>
    },

    renderClassroomBulkCreateModal: function () {
        const {user, userContext} = this.props;
        return <ClassroomExternalPageView
            onCloseIframe={this.onCloseClassroomBulkCreateModal}
            initialPostMessageType={ClassroomPostMessageType.BULK_CREATE}
            user={user}
            userContext={userContext}/>
    },


    renderApprovalWorkflowRequest: function () {
        const { user, userContext} = this.props;
        return <div className={"approver-list-container view-on-top"}>
                <ApprovalWorkflowExternalPageView
                    user={user}
                    userContext={userContext}
                    initialPostMessageType={ApprovalWorkflowPostMessageType.APPROVAL_WORKFLOW_WEB_DATA_REQUEST}
                    page={ApprovalWorkflowWidgetType.APPROVER}
                    onCloseIframe={this.onCloseApprovalWorkflowRequest}
                    />
            </div>
    },

    onClickJourneyCompletionModal: function (e) {
        this.dismissNotificationHandler(this.state.selectedNotification, e)
        this.setState({
            selectedNotification: null,
            isOpenJourneyCompletionModal: false
        }, () => {
            this.props.onClose();
        })
    },

    onCloseOjtCompletionModal: function (e) {
        this.dismissNotificationHandler(this.state.selectedNotification, e)
        this.setState({
            selectedNotification: null,
            isOpenOjtCompletionModal: false
        }, () => {
            this.props.onClose()
        })
    },

    onCloseClassroomBulkCreateModal: function () {
        this.dismissNotificationHandler(this.state.selectedNotification)
        this.setState({
            selectedNotification: null,
            isOpenClassroomBulkCreateModal: false
        }, () => {
            this.props.onClose()
        })
    },

    openApprovalWorkflowRequest: function (notification) {
        this.setState({
            selectedNotification: notification,
            isApprovalWorkflowRequestOpen: true
        })
    },

    onCloseApprovalWorkflowRequest: function () {
        this.dismissNotificationHandler(this.state.selectedNotification);
        this.setState({
            selectedNotification: null,
            isApprovalWorkflowRequestOpen: false
        }, () => {
            this.props.onClose();
        })
    },

    removeProgressBar: function () {
        this.setState({
            notifications: [],
            skipCount: 0,
            isNotificationDeleting: false,
        })
    },

    animateProgressBar: function (percentageCompleted) {
        var me = this;
        if (this.deletionProgressBar) {
            this.deletionProgressBar.animate(percentageCompleted / 100, {
                    duration: 250,
                    step: function (state, line) {
                        line.setText("{0}%".format(percentageCompleted));
                    },

                }, function () {
                    if (percentageCompleted === 100) {
                        me.removeProgressBar();
                    }
                }
            )
        }

    },

    checkAndTrackDeleteStatus: function (percentageCompleted, invocationId) {
        var isProgressCompleted = 100;
        var percentageCompleted = parseFloat(percentageCompleted)
        this.animateProgressBar(percentageCompleted);
        if (percentageCompleted !== isProgressCompleted && percentageCompleted >= 0) {
            setTimeout(this.getNotificationDeletionStatus.bind(this, invocationId), 10000);

        } else {
            this.props.onNotificationDeleteCompletion();
        }
    },

    getNotificationDeletionStatus: function (invocationId) {
        var me = this;
        var deleteNotificationProgress = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getNotificationsDeletionProgress?invocationId={0}".format(invocationId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (percentageCompleted) {
                me.checkAndTrackDeleteStatus(percentageCompleted, invocationId);
            }
        })
        deleteNotificationProgress.submitRequest();
    },

    loadMoreBuzz: function () {
        this.setState({
            loadingMore: true
        }, this.getNotifications);
    },

    showFetchingMessage: function () {
        return <div className={"{0} notification-container".format(this.props.ctrCls)} ref="notificationlist">
            <ul className="notification-list">
                <div className="load-more-container loading-animation-ctr">
                    <div className="loading-spinner"/>
                </div>
            </ul>
        </div>;
    },

    showEmptyData: function () {
        return (
            <div className="notification-container">
                <div className="text-center center-message">
                    {S.getLocaleText("notificationView.emptyMessage")}
                </div>
            </div>);
    },

    renderNewDeleteConfirmation: function () {

        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay delete-notification-confirmation">
                    <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"new-delete-box delete-confirm-box"}
                                                                     displayNoButton={true}
                                                                     yesButtonText={S.getLocaleText("common.delete")}
                                                                     noButtonText={S.getLocaleText("common.cancelButton")}
                                                                     onSubmit={this.dismissAllNotification}
                                                                     onCancel={this.hideDeleteConfirmation}
                                                                     messageText={S.getLocaleText("notificationView.deleteNotificationConfirmText")}/>
                </SkilltronUI.util.LocalizedOverlay>

            )
        })
    },


    hideDeleteConfirmation: function (e) {

        Skilltron.app.AppHelper.hideUserAlert();
        if (e) {
            e.nativeEvent.stopImmediatePropagation();
            e.preventDefault();
            e.stopPropagation();
        }
    },

    onClickJourneyNotification: function (notification, event) {
        const {eventType} = notification;
        switch (eventType) {
            case Skilltron.model.notification.NotificationEntity.EventTypes.JOURNEY_UNASSIGNED:
                Utils.emptyFn();
                break;
            case Skilltron.model.notification.NotificationEntity.EventTypes.JOURNEY_COMPLETED:
                this.setState({
                    selectedNotification: notification,
                    isOpenJourneyCompletionModal: true
                })
                break;
            default:
                this.navigateToJourney(notification, event);
        }
    },

    onClickOjtNotification: function (notification, event) {
        const {eventType} = notification;
        switch (eventType) {
            case Skilltron.model.notification.NotificationEntity.EventTypes.OJT_STARTED:
            case Skilltron.model.notification.NotificationEntity.EventTypes.OJT_CONCLUDED:
                this.navigateToOjt(notification, event, true, false);
                break;
            case Skilltron.model.notification.NotificationEntity.EventTypes.OJT_COMPLETE:
                this.setState({
                    selectedNotification: notification,
                    isOpenOjtCompletionModal: true
                })
                break;
            case Skilltron.model.notification.NotificationEntity.EventTypes.OJT_ASSIGNMENT_EVALUATEE:
            case Skilltron.model.notification.NotificationEntity.EventTypes.OJT_READY_REATTEMPT_EVALUATEE:
                this.navigateToOjt(notification, event, false, false);
                break;
            case Skilltron.model.notification.NotificationEntity.EventTypes.OJT_ASSIGNMENT_EVALUATOR:
            case Skilltron.model.notification.NotificationEntity.EventTypes.OJT_READY_REATTEMPT_EVALUATOR:
                 this.navigateToOjt(notification, event, false, false,"CONDUCT");
                break;
            default:
                Utils.emptyFn();
        }
    },

    onClickClassroomBulkUploadNotification: function (notification) {
        this.setState({
            selectedNotification: notification,
            isOpenClassroomBulkCreateModal: true
        })
    },

    renderNotification : function ({notification, onClickHandler, iconCls, iconCtrCls = "", showSkillImage = false, isNewIcon= false}) {
        const skillThumbnailUrl = showSkillImage ? Skilltron.app.SimpleFileHelper.getThumbnailUrl(notification.skillImageUrl) : '';

        return (
            <div className={`notification-item ${onClickHandler ? 'clickable' : ''}`} onClick={onClickHandler}>
                <AppIcon ctrCls={`entity-icon ${iconCtrCls}`} iconCls={iconCls} isNewIcon={isNewIcon}/>
                <div className="notification-message">
                    {this.renderMessage(notification)}
                    <div className="created-time">{notification.getCreatedTimeDisplay()}</div>
                </div>
                {showSkillImage && skillThumbnailUrl && (
                    <div className="skill-image" style={{backgroundImage: `url('${skillThumbnailUrl}')`}}></div>
                )}
                {this.renderDismissButton(notification)}
            </div>
        );
    },


    renderCoachingUpdatedNotification(notification) {
        return (
            <div className="notification-item clickable"
                 onClick={this.showCoachingPopup}
            >
                <AppIcon ctrCls="entity-icon" iconCls="icon-module2"/>
                <div className={"notification-message"}>
                    {this.renderMessage(notification)}
                    <div className="created-time">{notification.getCreatedTimeDisplay()}</div>
                </div>
                {this.renderDismissButton(notification)}
            </div>
        );
    },

    showCoachingPopup() {
        Skilltron.app.AppHelper.fire("notification:showCoachingPopup", true);
        this.props.onClose();
    },

    navigateToReportees() {
        Skilltron.app.AppHelper.fire("notification:navigateToReportees")
        this.props.onClose();
    },

    renderReporteeEnrolledNotification(notification, e){
        return (
            <div className="notification-item clickable"
                 onClick={this.dismissAndRenderReportee.bind(null, notification, e)}
            >
                <AppIcon ctrCls="reportee-icon" iconCls="icon-reportee-notification" isNewIcon={true}/>
                <div className={"notification-message"}>
                    {this.renderMessage(notification)}
                    <div className="created-time">{notification.getCreatedTimeDisplay()}</div>
                </div>
                {this.renderDismissButton(notification)}
            </div>
        );
    },

    dismissAndRenderReportee: function(notification, e){
        this.dismissNotificationHandler(notification, e, this.renderUserReporteesView.bind(this, notification));
    },

    renderUserReporteesView: function(notification){
        const { title, eventData = {} } = notification;
        const { mappedOn = null } = eventData;
        const { user } = this.props;
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <UserReporteesView 
                        title={title}
                        onClose={()=>Skilltron.app.AppHelper.hideUserAlert()}
                        user={user}
                        mappedOn={mappedOn}/>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    toggleMessage: function (e, notification) {
        var messageStatus = (this.state.currentMessageId === notification.notificationId
            || this.state.currentMessageId === null) ? !this.state.messageExpanded : true;
        e.preventDefault();
        e.stopPropagation();
        this.setState({
                messageExpanded: messageStatus
            }, function () {
                this.setState({
                    currentMessageId: notification.notificationId
                })
            }
        );
    },


    getMessageText: function (notification) {
        return (this.state.messageExpanded && (notification.notificationId === this.state.currentMessageId)) ? notification.getTitle() : notification.getTitle().slice(0, 100);
    },

    renderMessage: function (notification) {
        var readMoreLabel = S.getLocaleText("trainerView.trainerSkillsView.readmoreLabel"),
            text = notification.getTitle(),
            me = this;

        if (notification.notificationId === this.state.currentMessageId && this.state.messageExpanded) {
            readMoreLabel = S.getLocaleText("trainerView.trainerSkillsView.readlessLabel");
        }
        return text.trim().length > 0 ? (
            <div className={"description-container"}>
                <div className="description-text"
                     dangerouslySetInnerHTML={{__html: this.getMessageText(notification).sanitizeForXSS()}}/>
                {notification.getTitle().trim().length > 100 ?
                    <span className="read-more" onClick={function (e) {
                        me.toggleMessage(e, notification)
                    }}>{readMoreLabel}</span> : ""}
            </div>
        ) : "";
    },

    renderDismissButton: function (notification) {
        var toRender;
        if (this.state.loadingNotificationId !== notification.notificationId) {
            toRender = <AppButton clickHandler={this.dismissNotificationHandler.bind(this, notification)}
                                  buttonCls="notification-close-button" buttonIconCls="icon-close-delete"/>;
        } else {
            toRender = <div className="loading-spinner"/>;
        }
        return toRender;
    },


    //// Handler methods

    navigateToSkill: function (notification, e) {
        var me = this;
        this.dismissNotificationHandler(notification, e, function () {
            Skilltron.app.AppHelper.fire("appflow:skillchosen", new Skilltron.model.Skill({
                skillId: notification.entityId,
                name: notification.eventData.skillName,
                imageUrl: notification.skillImageUrl
            }));
            me.routeUserAndToggleNotifications(notification);
        });
    },

    navigateToJourney: function (notification, e) {
        var me = this;
        this.dismissNotificationHandler(notification, e, function () {
            me.routeUserAndToggleNotificationsWithDismiss(notification);
        });
    },

    navigateToOjt: function (notification, e, showOtp, isHistory, ojtTakeType = "TAKE") {
        this.dismissNotificationHandler(notification, e, function () {
            Skilltron.app.AppHelper.navigateToUrl(`/l/ojt/${ojtTakeType}/${showOtp}/${isHistory}`)
        });
    },

    navigateToTeams: function (notification, e) {
        var me = this;
        this.dismissNotificationHandler(notification, e, function () {
            me.routeUserAndToggleNotificationsWithDismiss(notification);
        });
    },

    navigateToSurveyAndEvaluations: function (notification, e) {
        Skilltron.app.StaticDataHelper.setDataInCache("isEvaluationSurveyShown", false);
        var me = this;
        this.dismissNotificationHandler(notification, e, function () {
            me.routeUserAndToggleNotificationsWithDismiss(notification);
        });
    },

    dismissNotificationAndNavigate: function (notification, e) {
        var me = this;
        this.dismissNotificationHandler(notification, e, function () {
            me.routeUserAndToggleNotificationsWithDismiss(notification);
        });
    },

    routeUserAndToggleNotifications: function (notification) {
        if (notification.eventType === Skilltron.model.notification.NotificationEntity.EventTypes.ASSIGNMENT_SUBMITTED) {
            localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.ACTIVITY_TO_OPEN, notification.entityId);
            localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.ASSIGNMENT_REVIEW, true);
        }
        if (notification.getActionUrl()) {
            if (notification.desiredUserContext) {
                // For notification event type "REQUESTED_TO_JOIN_TEAM", no need to switch to desired UserContext since even trainer can be part of a team.
                if (this.props.userContext === notification.desiredUserContext || notification.eventType === Skilltron.model.notification.NotificationEntity.EventTypes.REQUESTED_TO_JOIN_TEAM) {
                    Skilltron.app.AppHelper.navigateToUrl(notification.getActionUrl());
                    if (notification.desiredUserContext === Skilltron.app.AppHelper.UserContexts.LEARNER) {
                        switch (notification.eventType) {
                            case Skilltron.model.notification.NotificationEntity.EventTypes.ASSIGNMENT_SUBMITTED :
                                this.scrollToWidget("pendingEvaluations");
                                break;
                        }
                    }
                } else {
                    Skilltron.app.AppHelper.fire("corporateflow:learnerNotificationClicked", notification);
                }
            }
        }
        this.props.onClose();
    },

    navigateToInteractiveActivity: function (notification, event) {
        this.dismissNotificationHandler(notification, event, function () {
            if (notification.getActionUrl()) {
                localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.ACTIVITY_TO_OPEN, notification.entityId);
                Skilltron.app.AppHelper.navigateToUrl(notification.getActionUrl());
            }
        });
        this.props.onClose();
    },

    scrollToWidget: function (widgetId) {
        const widgetToScroll = document.getElementById(widgetId);
        Skilltron.app.AppHelper.autoScrollToWidget(widgetToScroll);
    },

    joinLiveModuleAndToggleNotifications: function (notification) {
        notification.recordLiveModuleAttendance();
        notification.joinLiveModule(this.props.user);
        this.props.onClose();
    },

    routeUserAndToggleNotificationsWithDismiss: function (notification) {
        this.props.onDismiss();
        var actionUrl = notification.getActionUrl();
        if (actionUrl) {
            if (notification.eventType === Skilltron.model.notification.NotificationEntity.EventTypes.MOOC_MODULE_PUBLISHED || notification.eventType === Skilltron.model.notification.NotificationEntity.EventTypes.MOOC_MODULE_REMINDER) {
                if (notification.eventData.isHostedModule) {
                    Skilltron.app.AppHelper.navigateToUrl(actionUrl);
                } else {
                    Skilltron.app.AppHelper.getPartnerRedirectUrl(notification.entityId).then(moocUrls => {
                        if (moocUrls?.partnerRedirectUrl) {
                            window.open(moocUrls?.partnerRedirectUrl);
                        } else {
                            Skilltron.app.AppHelper.navigateToUrl(actionUrl);
                        }
                    });
                }
            } else {
                Skilltron.app.AppHelper.navigateToUrl(actionUrl);
            }
        }
        this.props.onClose();
    },

    dismissNotificationHandler: function (notification, e, callback) {
        e?.stopPropagation();
        this.setState({
            loadingNotificationId: notification.notificationId
        });

        var me = this;
        var deleteNotifications = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/deleteNotification/{0}"
                .format(notification.notificationId)),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            callback: function (data) {
                if (typeof callback === "function") {
                    callback();
                }
                var notifications = me.state.notifications.filter(function (item) {
                    return item.notificationId !== notification.notificationId;
                });
                me.setState({
                    notifications: notifications,
                    skipCount: me.state.skipCount - 1
                }, me.props.onDismiss);
            }
        });
        deleteNotifications.submitRequest();
    },

    getNotifications: function () {
        var me = this;
        this.setState({
            loadingMore: true
        });

        var headers = [
            {name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}
        ];

        var getNotifications = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getNotificationMicroServiceAPIUrl("currentuser/notifications/?takeCount={0}&continuationToken={1}".format(this.state.takeCount, this.state.continuationToken)),
            headers: headers,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                var responseData = JSON.parse(response);
                var notificationsData = responseData.notifications, notifications = me.state.notifications;
                notificationsData.forEach(function (notificationData) {
                    var notificationEntity = new Skilltron.model.notification.NotificationEntity(notificationData);
                    notificationEntity.checkAndCurateAssignmentNotification(me.props.user, me.props.userContext);
                    notifications.push(notificationEntity);
                });
                var countToAdd = (notificationsData.length < me.state.takeCount) ? notificationsData.length : me.state.takeCount;
                var newSkipCount = me.state.skipCount + countToAdd;
                me.setState({
                    notifications: notifications,
                    loadingState: (notifications.length > 0) ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                        : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    skipCount: newSkipCount,
                    loadedAll: (responseData.token == null || responseData.token == "") ? true : false,
                    isOfflineMode: false,
                    loadingMore: false,
                    continuationToken: responseData.token
                }, function () {
                    me.props.onOpenNotifications(notifications.length);
                });
            }
        });
        getNotifications.submitRequest({
            scope: this,
            offlineNotAvailableHandler: function () {
                me.setState({
                    loadingMore: false,
                    isOfflineMode: true
                });
            }
        });
    },

    getStartedLiveClassesNotification: function (liveClassIds) {
        var me = this;
        var getLiveNotifications = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getStartedLiveModuleClassesNotificationsByModuleId"),
            parameterString: JSON.stringify(liveClassIds),
            callback: function (data) {
                var notificationsData = JSON.parse(data), notifications = me.state.notifications;
                notificationsData.forEach(function (notificationData) {
                    notificationData.notificationText = S.getLocaleText("skillDetailedView.listing.liveModuleOperations.livemoduleStarted").format(notificationData.eventData.moduleName);
                    notifications.splice(0, 0, new Skilltron.model.notification.NotificationEntity(notificationData));
                });
                me.setState({
                    notifications: notifications
                });
            }
        });
        getLiveNotifications.submitRequest();
    },

    onClickNSFWReportNotification: function (notification,e) {
        this.routeUserAndToggleNotificationsWithDismiss(notification);
        this.dismissNotificationHandler(notification,e);
        this.props.onClose();
        this.props.onDismiss();
    },
    /*navigateToLesson: function (notification, e) {
        // Skilltron.app.AppHelper.navigateToUrl("/course/{0}/{1}".format(notification.eventData.courseId, notification.entityId));
        Skilltron.app.AppHelper.navigateToUrl(notification.getActionUrl());
        this.props.onClose();
    },

    navigateToLessonActivity: function (notification, e) {
        // Skilltron.app.AppHelper.navigateToUrl("/course/{0}/{1}/{2}"
        //     .format(notification.eventData.courseId, notification.eventData.lessonId, notification.entityId));
        Skilltron.app.AppHelper.navigateToUrl(notification.getActionUrl());
        this.props.onClose();
    },

    navigateToModule: function (notification, e) {
        // Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(notification.entityId));
        Skilltron.app.AppHelper.navigateToUrl(notification.getActionUrl());
        this.props.onClose();
    },

    navigateToBuzzPost: function (notification, e) {
        var notifications = this.props.notifications.filter(function (item) {
            return item.notificationId !== notification.notificationId;
        });
        this.props.onDismiss(notifications);

        //Todo: once url for buzzpost is ready.
        // Skilltron.app.AppHelper.navigateToUrl("/programs/{0}/buzz/{1}"
        //     .format(notification.eventData.programId, notification.entityId));
        Skilltron.app.AppHelper.navigateToUrl(notification.getActionUrl());
        this.props.onClose();
    },

    navigateToBuzzPostById: function (buzzId, notification, e) {
        var notifications = this.props.notifications.filter(function (item) {
            return item.notificationId !== notification.notificationId;
        });
        this.props.onDismiss(notifications);

        // Skilltron.app.AppHelper.navigateToUrl("/programs/{0}/buzz/{1}".format(notification.eventData.programId, buzzId));
        Skilltron.app.AppHelper.navigateToUrl(notification.getActionUrl());
        this.props.onClose();
    }*/
});
