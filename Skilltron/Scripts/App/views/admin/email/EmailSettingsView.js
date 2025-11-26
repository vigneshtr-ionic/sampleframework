Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.EmailSettingsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number
    },

    getInitialState: function () {
        return {
            viewState: 1,// 1- Display all Email type preferences 2 - Customize EmailType
            emailPreferenceToEdit: null,
            emailTypePreferences: [],
            toShowFooterSettings: false
        };
    },

    componentDidMount: function () {
        var me = this;
        var getPreferences = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/emailsettings/getAllEmailTypePreferences"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var preferencesData = JSON.parse(data), preferenceItems = [];
                preferencesData.forEach(function (emailPreference) {
                    preferenceItems.push(new Skilltron.model.EmailTypePreference(emailPreference));
                });
                preferenceItems.sort(function (p1, p2) {
                    return p1.getEmailTypeCategoryOrder() - p2.getEmailTypeCategoryOrder();
                });
                me.setState({
                    loadingState: preferenceItems.length === 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    emailTypePreferences: preferenceItems
                });
            }
        });
        getPreferences.submitRequest();
    },

    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay("col-xs-12 user-admin-section", S.getLocaleText("admin.emailCustomization.emailSettingsView.emailPreferences.fetchingMessage"), true);
    },

    showEmptyData: function () {
        return this.getCenteredMessageDisplay("", S.getLocaleText("admin.emailCustomization.emailSettingsView.emailPreferences.emptyMessage"));
    },

    checkAndRenderEmailFooterSettings: function () {
        var toRender = "";
        if (this.state.toShowFooterSettings) {
            toRender = (<SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                            <SkilltronUI.view.admin.EmailFooterSettingsView onDone={this.hideFooterSettings}
                                                                            onCancel={this.hideFooterSettings} />
                        </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    showData: function () {
        var toRender;
        if (this.state.viewState === 1) {
            var groupedEmailTypes = this.state.emailTypePreferences.groupBy(function (emailType) {
                return emailType.getEmailTypeCategory();
            });

            var categorizedEmails = groupedEmailTypes.filter(function (emailType) {
                return emailType.key !== "\"\"";
            });

            categorizedEmails = categorizedEmails.concat(groupedEmailTypes.filter(function (emailType) {
                return emailType.key === "\"\"";
            }));

            var emailTypeListing = this.getCategorizedEmailList(categorizedEmails);

            var cls = "col-xs-12 col-sm-offset-1 col-sm-10 col-lg-offset-2 col-lg-8 " +
                "user-admin-tasks-selector email-type-preferences email-settings-view";
            toRender = (
                <div className={cls}>
                    <div className="form-heading">
                        {S.getLocaleText("admin.emailCustomization.emailSettingsView.emailPreferences.heading")}
                        <span className="buttons-container">
                        <AppButton
                            buttonLabel={S.getLocaleText("admin.emailCustomization.emailSettingsView.emailFooterLabel")}
                            buttonCls="cta-button customize-btn email-footer-button"
                            buttonIconCls="icon-email-new"
                            clickHandler={this.showFooterSettings} />
                    </span>
                    </div>
                    
                    <Scrollbars>
                        <ul className={"email-type-list"}>
                            {emailTypeListing}
                        </ul>
                    </Scrollbars>
                    {this.checkAndRenderEmailFooterSettings()}
                </div>);
        } else if (this.state.viewState === 2) {
            toRender = <SkilltronUI.view.admin.EmailCustomizationForm emailTypeId={this.state.emailPreferenceToEdit}
                onDone={this.backToListing}
                onCancel={this.backToListing}
                emailFooterImageUrl={this.state.emailFooterImageUrl}
            />;
        }
        else {
            // do nothing
        }
        return toRender;
    },
    getCategorizedEmailList: function (groupedEmailTypes) {
        var emailTypeListing = [];
        groupedEmailTypes.forEach(function (item) {
            var emailTypePreferences = item.values, listingForGroup = [];
            emailTypePreferences.forEach(function (preference) {
                if (this.checkAndAllowEmailType(preference.emailTypeId)) {
                    var isDisabled = !this.props.user.isLiveFeatureEnabled() && this.isLiveModulePreferences(preference.emailTypeId);
                    listingForGroup.push(
                        <SkilltronUI.view.admin.EmailTypePreferenceItem key={preference.emailTypeId}
                                                                        emailTypeId={preference.emailTypeId}
                                                                        emailTypeDescription={preference.emailTypeDescription}
                                                                        isEnabled={preference.isEnabled}
                                                                        isCustomized={preference.isCustomized}
                                                                        onCustomization={this.customizeEmailType}
                                                                        emailTypes={this.EmailTypes}
                                                                        configData={preference.configurationMetaData}
                                                                        onConfigChange={this.onConfigChange}
                                                                        isDisabled={isDisabled}
                                                                        user={this.props.user}
                                                                        userContext={this.props.userContext}
                        />);
                }
            }, this);
            if (listingForGroup.length > 0) {
                var emailCategory = JSON.parse(item.key) || S.getLocaleText("admin.emailCustomization.emailSettingsView.otherCategoryLabel");
                emailTypeListing.push(
                    <li className={"email-type-category"}
                        key={emailCategory}
                        ref={emailCategory}>
                            {Skilltron.app.TerminologyHelper.curateTerms(emailCategory)}
                    </li>);
                emailTypeListing = emailTypeListing.concat(listingForGroup);
            }
        }, this);
        return emailTypeListing;
    },

    scrollIntoSelectedType: function (emailType) {
        var emailTypeSelected = this.state.emailTypePreferences.find(function (email) {
            return email.emailTypeId === emailType
        });
        var categoryToScrollInto = emailTypeSelected.getEmailTypeCategory();
        var typeRef = this.refs[categoryToScrollInto];
        typeRef.scrollIntoView({ behavior: 'smooth' });
    },

    onConfigChange: function (emailTypeId, updatedConfig) {
        var newEmailTypePreferences = [];
        Object.assign(newEmailTypePreferences, this.state.emailTypePreferences);
        var stateItemToUpdate = newEmailTypePreferences.find(function (preference) {
            return preference.emailTypeId === emailTypeId;
        });
        stateItemToUpdate.setConfigurationMetaData(updatedConfig);
        this.setState({
            emailTypePreferences: newEmailTypePreferences
        });

    },

    showFooterSettings: function () {
        this.setState({
            toShowFooterSettings: true
        })
    },

    hideFooterSettings: function () {
        this.setState({
            toShowFooterSettings: false
        })
    },

    isLiveModulePreferences: function (emailTypeId) {
        var liveModuleTypes = [
            this.EmailTypes.LEARNER_LIVE_SESSION_INVITE,
            this.EmailTypes.LEARNER_LIVE_SESSION_STARTED_INTIMATION,
            this.EmailTypes.PRESENTER_LIVE_SESSION_INVITE,
            this.EmailTypes.MODERATOR_LIVE_SESSION_INVITE,
            this.EmailTypes.LEARNER_LIVE_SESSION_UPDATE,
            this.EmailTypes.PRESENTER_LIVE_SESSION_UPDATE,
            this.EmailTypes.MODERATOR_LIVE_SESSION_UPDATE,
            this.EmailTypes.LEARNER_LIVE_SESSION_DELETE,
            this.EmailTypes.PRESENTER_LIVE_SESSION_DELETE,
            this.EmailTypes.MODERATOR_LIVE_SESSION_DELETE,
            this.EmailTypes.USER_REMOVED_FROM_LIVE_NOTIFICATION
        ];
        return liveModuleTypes.contains(emailTypeId);
    },

    checkAndAllowEmailType: function (emailTypeId) {
        var welcomeEmailType = this.props.user.isPasswordSalted() ? this.EmailTypes.SECURE_USER_ACCOUNT_CREATED : this.EmailTypes.NEW_USER_WELCOME_NOTIFICATION;
        var commonTypes = [welcomeEmailType];
        if (commonTypes.contains(emailTypeId)) {
            return true;
        } else { // Corporate
            var corpTypes = [
                this.EmailTypes.LEARNER_LIVE_SESSION_INVITE,
                this.EmailTypes.LEARNER_LIVE_SESSION_STARTED_INTIMATION,
                this.EmailTypes.FORGOT_USERNAME_EMAIL,
                this.EmailTypes.USER_NAME_CHANGE_NOTIFICATION,
                this.EmailTypes.PASSWORD_RESET_LINK_EMAIL,
                this.EmailTypes.LEARNER_MODULE_PUBLISHED_INTIMATION,
                this.EmailTypes.SELFPACED_SELF_ENROLLMENT_NOTIFICATION,
                this.EmailTypes.LEARNER_SKILL_ASSIGNMENT_INVITE,
                this.EmailTypes.EMAIL_VERIFICATION_CODE_FOR_SELF_REG,
                this.EmailTypes.CLASSROOM_MODULE_PARTICIPANT_ADDED_NOTIFICATION,
                this.EmailTypes.CLASSROOM_MODULE_PARTICIPANT_STATUS_CHANGED_NOTIFICATION,
                this.EmailTypes.PRESENTER_LIVE_SESSION_INVITE,
                this.EmailTypes.MODERATOR_LIVE_SESSION_INVITE,
                this.EmailTypes.CLASSROOM_MODULE_SELF_ENROLL_NOTIFICATION,
                this.EmailTypes.CLASSROOM_MODULE_SELF_ENROLL_WAITLIST_NOTIFICATION,
                /*this.EmailTypes.CLASSROOM_MODULE_BATCH_CREATED_NOTIFICATION,*/
                this.EmailTypes.CLASSROOM_MODULE_OPEN_SPOT_AVAILABLE_NOTIFICATION,
                this.EmailTypes.CLASSROOM_MODULE_BATCH_DELETED_NOTIFICATION,
                this.EmailTypes.CLASSROOM_MODULE_BATCH_UPDATED_NOTIFICATION,
                this.EmailTypes.CLASSROOM_MODULE_INSTRUCTOR_ADDED,
                this.EmailTypes.CLASSROOM_MODULE_INSTRUCTOR_BATCH_UPDATE,
                this.EmailTypes.CLASSROOM_MODULE_INSTRUCTOR_BATCH_DELETE,
                this.EmailTypes.CLASSROOM_MODULE_PUBLISH_NOTIFICATION,
                this.EmailTypes.MODULE_DUE_REMINDER_NOTIFICATION,
                this.EmailTypes.MODULE_SUMMARY,
                this.EmailTypes.CLASSROOM_MODULE_NOMINATION_NOTIFICATION,
                this.EmailTypes.CLASSROOM_MODULE_NOMINATED_NOTIFICATION,
                this.EmailTypes.CLASSROOM_MODULE_OPEN_SPOT_AVAILABLE_FOR_NOMINATED_NOTIFICATION,
                this.EmailTypes.CLASSROOM_INSTRUCTOR_REMOVED_NOTIFICATION,
                this.EmailTypes.CLASSROOM_LEARNER_REMOVED_NOTIFICATION,
                this.EmailTypes.LEARNER_LIVE_SESSION_UPDATE,
                this.EmailTypes.PRESENTER_LIVE_SESSION_UPDATE,
                this.EmailTypes.MODERATOR_LIVE_SESSION_UPDATE,
                this.EmailTypes.LEARNER_LIVE_SESSION_DELETE,
                this.EmailTypes.PRESENTER_LIVE_SESSION_DELETE,
                this.EmailTypes.MODERATOR_LIVE_SESSION_DELETE,
                this.EmailTypes.MODULE_DUEDATE_CHANGE,
                this.EmailTypes.MODULE_PROGRESS_RESET,
                this.EmailTypes.MODULE_UNENROLL,
                this.EmailTypes.SELFPACED_MODULE_COMPLETION_REMINDER,
                this.EmailTypes.MOOC_MODULE_PUBLISHED_NOTIFICATION,
                this.EmailTypes.JOURNEY_ASSIGNED_NOTIFICATION,
                this.EmailTypes.USER_REMOVED_FROM_LIVE_NOTIFICATION,
                this.EmailTypes.CLASSROOM_BATCH_USER_CANCELLATION,
                this.EmailTypes.CLASSROOM_BATCH_INSTRUCTOR_CANCELLATION,
                this.EmailTypes.LEARNER_RECOMMENDATION_EMAIL,
                this.EmailTypes.CLASSROOM_BATCH_INVITE,
                // this.EmailTypes.ASSIGNMENT_GRADING_INVITE,
                // this.EmailTypes.ASSIGNMENT_SUBMITTED_NOTIFICATION,
                // this.EmailTypes.ASSIGNMENT_GRADED_NOTIFICATION,
                this.EmailTypes.JOURNEY_UNASSIGNED_NOTIFICATION,
                this.EmailTypes.JOURNEY_UPDATED_NOTIFICATION,
                this.EmailTypes.ASSIGN_MANAGER_LEVEL_EVALUATION,
                this.EmailTypes.ASSIGN_PEER_LEVEL_EVALUATION,
                this.EmailTypes.ASSIGN_REPORTEE_EVALUATION,
                this.EmailTypes.ASSIGN_SELF_EVALUATION,
                this.EmailTypes.ASSIGN_SURVEY,
                this.EmailTypes.CLASSROOM_MODULE_POST_READ_NOTIFICATION,
                this.EmailTypes.REMINDER_MANAGER_LEVEL_EVALUATION,
                this.EmailTypes.REMINDER_PEER_LEVEL_EVALUATION,
                this.EmailTypes.REMINDER_REPORTEE_EVALUATION,
                this.EmailTypes.REMINDER_SELF_EVALUATION,
                this.EmailTypes.REMINDER_STANDALONE_SURVEY,
                this.EmailTypes.MOOC_COMPLETION_REMINDER,
                this.EmailTypes.LIVE_SESSION_RECORDED_INVITE,
                this.EmailTypes.JOURNEY_REMINDER_NOTIFICATION,
                this.EmailTypes.QUIZ_SCORE_CHANGED_NOTIFICATION,
                this.EmailTypes.PERIODIC_JOURNEY_SUMMARY,
                this.EmailTypes.LEARNER_JOURNEY_CERTIFICATE,
                this.EmailTypes.SELF_JOURNEY_ASSIGNED_NOTIFICATION,
                this.EmailTypes.UNUSED_USER_NOTIFICATION,
                this.EmailTypes.CLASSROOM_MODULE_CERTIFICATE_NOTIFICATION,
				this.EmailTypes.PASSWORD_EXPIRED_NOTIFICATION,
                this.EmailTypes.SELFPACED_MODULE_CERTIFICATE_NOTIFICATION,
                this.EmailTypes.OJT_COMPLETION,
                this.EmailTypes.LAUNCH_DRIP_NOTIFICATION,
                this.EmailTypes.CONTENT_RETIREMENT_TRAINER,
                this.EmailTypes.CONTENT_RETIREMENT_ADMIN,
                this.EmailTypes.REPORT_HUB_EXPORT_READY_FOR_DOWNLOAD,
                this.EmailTypes.REPORT_HUB_EXPORT_FAILED,
            ];

            if (this.props.user.isAdditionalEvaluatorsAllowedOnAssignment()) {
                corpTypes.push(this.EmailTypes.ASSIGNMENT_GRADING_INVITE);
                corpTypes.push(this.EmailTypes.ASSIGNMENT_SUBMITTED_NOTIFICATION);
                corpTypes.push(this.EmailTypes.ASSIGNMENT_GRADED_NOTIFICATION);
            }

            var gradeSettings = this.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.GRADEBOOK_CONFIGURATION);
            if (gradeSettings) {
                corpTypes.push(this.EmailTypes.CERTIFICATE_PUBLISHED);
            }
            if (corpTypes.contains(emailTypeId)) {
                return true;
            }
        }
        return false;
    },

    backToListing: function (isEmailPreferenceCustomized) {
        // Find the emailPreferenceItem from this.state.emailPreferenceToEdit, which was just now being customized
        var emailTypeToScrollInto = this.state.emailPreferenceToEdit;
        var emailPreferenceBeingEdited = this.state.emailTypePreferences.find(function (emailTypePreference) {
            return emailTypePreference.emailTypeId === this.state.emailPreferenceToEdit;
        }, this);

        // if the customization status on emailPreferenceBeingEdited is changed, when coming back to listing
        if (emailPreferenceBeingEdited && emailPreferenceBeingEdited.isCustomized !== isEmailPreferenceCustomized) {
            // Update the listing accordingly
            emailPreferenceBeingEdited.isCustomized = isEmailPreferenceCustomized;
            this.setState({
                viewState: 1,
                emailTypePreferences: this.state.emailTypePreferences,
                emailPreferenceToEdit: null
            }, this.scrollIntoSelectedType.bind(null, emailTypeToScrollInto));
        } else {
            this.setState({
                viewState: 1,
                emailPreferenceToEdit: null
            }, this.scrollIntoSelectedType.bind(null, emailTypeToScrollInto));
        }
    },

    customizeEmailType: function (e, emailTypeId) {
        this.setState({
            viewState: 2,
            emailPreferenceToEdit: emailTypeId
        });
    },

    EmailTypes: Skilltron.model.EmailTypes

});
