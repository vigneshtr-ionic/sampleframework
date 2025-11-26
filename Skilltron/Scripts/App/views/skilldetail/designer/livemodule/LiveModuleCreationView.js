import {setRefreshModule} from "../../../../redux/actions/module/ModuleActions";
import {setRefreshSkill} from "../../../../redux/actions/skill/SkillActions";
import {connect} from "react-redux";
import CorporateUserConfirmationAlertV2 from "../../../../components/CorporateUserConfirmationAlertV2";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

const LiveModuleCreationView = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin, SkilltronUI.mixin.DataFetchAndDisplayMixin,SkilltronUI.mixin.LiveModuleValidationMixin],
    propTypes: {
        skillId: React.PropTypes.number,
        moduleId: React.PropTypes.number,
        moduleType: React.PropTypes.number,
        viewState: React.PropTypes.number,
        viewMode: React.PropTypes.number,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        onCancel: React.PropTypes.func,
        metaData: React.PropTypes.object
    },
    getDefaultProps: function () {
        return {
            componentCls: "",
            moduleType: 1,
            onModuleEdit: Utils.emptyFn,
            onConfigSettings: Utils.emptyFn,
            onModuleDelete: Utils.emptyFn,
            onModuleCopy: Utils.emptyFn,
            viewMode: 1,
            metaData: {}
        };
    },
    getInitialState: function () {
        return {
            viewState: !this.props.viewState ? 1 : this.props.viewState, // 1 - Configure 2 - Engage 3 - Audience 4 - Listen 5 - Analyze
            viewMode: this.props.viewMode,
            moduleName: "",
            moduleData: {},
            isLiveNow: false,
            isLiveClassStarting: false,
            showButtons: false,
            scheduledDate: null,
            sessionDuration: "",
            sessionPresenterId: this.props.user.userId,
            sessionPresenterUserName: this.props.user.userName,
            sessionPresenterName: this.props.user.getFullName(),
            isReplayAccessible: false,
            isModuleVisibleToNewLearners: false,
            learnerCount: 0,
            participants: null,
            showDeleteConfirmationButtons: false,
            showCopyConfirmationButtons: false,
            moderatorCount: 0,
            moderators: [],
            guestUrl: "",
            localFileSelector: null,
            displayTransientCopiedMessage: false,
            analyticsViewOpen: false,
            usersForImport: [],
            inviteesListParsingInProgress: false,
            searchWidgetData: [],
            iframeSrc: null,
            liveClassMode: 1, //1-preparemode , 2 -startmode
            fetchingInProgress: false,
            enableTestDriveButton:false,
            metaData: this.props.metaData ? this.props.metaData : {},
            isExternalProvider: false,
            analyticsUpdateKey: new Date().valueOf(),
            canDeliverLiveModule: false,
            fetchingEvaluationDetail: false,
            isSurveyAvailableWithQuestion:false,
        };
    },

    // Implemented to parse and use metaInformation inside moduleData
    componentWillMount: function () {
        if (this.state.moduleData.metaInformation && this.state.moduleData.metaInformation.length > 0) {
            var meta = JSON.parse(this.state.moduleData.metaInformation);
            var moderators = meta.moderators != undefined ? meta.moderators : [];
            this.setState({
                scheduledDate: meta.scheduledDate,
                sessionDuration: meta.sessionDuration || "",
                learnerCount: meta.learnerCount || 0,
                sessionPresenterId: meta.sessionPresenterId || this.state.sessionPresenterId,
                sessionPresenterUserName: meta.sessionPresenterUserName || this.state.sessionPresenterUserName,
                sessionPresenterName: meta.sessionPresenterName || this.state.sessionPresenterName,
                moderators: moderators,
                isModuleVisibleToNewLearners: (typeof meta.isModuleVisibleToNewLearners === "undefined") ? false : meta.isModuleVisibleToNewLearners,
                moderatorCount: meta.moderatorCount != undefined ? meta.moderatorCount : 0,
                guestUrl: meta.guestUrl || ""
            });
        }
        if (this.state.viewMode === 1) {
            this.setState({
                participants: []
            });
        }
    },
    componentDidMount: function () {
        var me = this;
        if (Skilltron.model.User.isTeacher(this.props.userContext)) {
            Skilltron.app.LiveSessionsHelper.bind("liveclass:moderateStart", this.checkAndIndicateClassInProgress);
            Skilltron.app.LiveSessionsHelper.bind("liveclass:moderateEnd", this.checkAndRemoveClassInProgress);
        }
        this.setLiveV2PartnerData();
        if (this.props.moduleId !== 0) {
            this.getModuleData();
        }
        else {
            var moduleData = new Skilltron.model.skill.SkillModule({
                moduleType: this.props.moduleType,
                autoPublish:false
            });

            moduleData.discoverabilityData = new Skilltron.model.skill.DiscoverabilityData({strictEnforceDiscoverabilityTargets: true});
            var moduleMirror = Object.assign({}, moduleData);
            moduleMirror.discoverabilityData = Object.assign({}, moduleMirror.discoverabilityData);
            this.setState({
                moduleData: moduleData,
                moduleMirror: moduleMirror,
                publishScreenMode: 1,
                showSessionCreation: true
            }, function () {
                if (this.state.learnerCount == 0) {
                    this.getMyPermissions();
                }
            });
        }

    },
    componentWillUnmount: function () {
        if (Skilltron.model.User.isTeacher(this.props.userContext)) {
            Skilltron.app.LiveSessionsHelper.unbind("liveclass:moderateStart", this.checkAndIndicateClassInProgress);
            Skilltron.app.LiveSessionsHelper.unbind("liveclass:moderateEnd", this.checkAndRemoveClassInProgress);
        }
    },

    showEmptyData: function () {
        var infoFetchMessage = S.getLocaleText("skillDetailedView.activitiesView.emptyMessage");
        return <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 class-room-view"
                                               iconCls="icon-module2"
                                               displayMsg={infoFetchMessage}
                                               displayAddBtn={false}/>;
    },

    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay("col-xs-12 v-span-viewport-below-top-bar data-input-form module-details-input-form module-creation live-module-creation",
            S.getLocaleText("skillDetailedView.liveModuleItem.fetchingInProgress"), true);
    },

    openZoomCourse: function () {
        this.setState({
            viewState: 1
        }, function () {
            Skilltron.ui.skilldetail.LiveModuleOperationsHelper.joinLiveClass(
                this.state.moduleData.moduleId, this.props.user, null, true, this.state.isExternalProvider);
        })
    },

    updateAnalytics: function(){
        this.setState({
            analyticsUpdateKey: new Date().valueOf()
        })
    },


    onSurveyEdit: function (e, mode) {
        if (mode == 2){
            if (this.state.moduleData.isUnSyncedTypeFormSurvey()) {
                this.getSurveyPreviewUrl();
            } else {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: (
                        <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay survey-preview-overlay">
                            <div className={"survey-preview-container"}>
                                <AppButton buttonCls="close-alert-button"
                                            buttonIconCls="icon-wrong"
                                            clickHandler={function () {
                                                Skilltron.app.AppHelper.hideUserAlert()
                                            }}/>
                                <SkilltronUI.view.survey.SurveyAuthoringManager
                                    contextData={this.state.moduleData}
                                    evaluationId={this.state.moduleData.evaluationId}
                                    canEdit={this.canEdit() || this.props.user.canPublishSelfPacedModules()}
                                    onSave={this.updateSurveyToModule}
                                    showPreview={true}
                                    onSurveyUpdate={this.updateSurveyToModule}
                                    user={this.props.user}
                                    onClose={function () {
                                        Skilltron.app.AppHelper.hideUserAlert();
                                    }}
                                    surveyType={Skilltron.model.Survey.EvaluationContextTypes.MODULE}
                                    isSurveyAvailableWithQuestion={this.state.isSurveyAvailableWithQuestion}/>
                            </div>
                        </SkilltronUI.util.LocalizedOverlay>)
                });
            }
        }
        else{
            this.setState({
                viewMode : 8
            })
        }
    },

    renderSurveyDetail: function () {
        if (this.state.moduleData.isUnSyncedTypeFormSurvey()) {
            var iframeAttributes = {};
            iframeAttributes.src = this.state.surveyPreviewUrl;
            return <div className={"setting-overlay"}>
                <div className="col-xs-11 advance-setting-alert survey-preview-alert user-selection-alert">
                    <div className={"popup-heading"}>
                        <div className={"heading-close-btn"}>
                            <AppButton
                                buttonCls={"close-icon secondary-button"}
                                buttonLabel={"+"}
                                clickHandler={this.backToListing}/>
                        </div>
                    </div>
                    <iframe {...iframeAttributes} id="surveypreview" className="survey-prview-iframe"/>
                </div>
            </div>;
        }
        return <SkilltronUI.view.survey.SurveyAuthoringManager
            contextData={this.state.moduleData}
            evaluationId={this.state.moduleData.evaluationId}
            canEdit={this.canEdit()}
            onSave={this.updateSurveyToModule}
            onSurveyUpdate={this.updateSurveyToModule}
            isDraft={this.state.moduleData.evaluationId === 0 || !this.state.isAnyOneBatchCompleted}
            user={this.props.user}
            onClose={function () {
                Skilltron.app.AppHelper.hideUserAlert();
            }}
            surveyType={Skilltron.model.Survey.EvaluationContextTypes.MODULE}/>;
    },

    updateSurveyToModule: function (evaluationData) {
        this.state.moduleData.setEvaluationId(evaluationData.data.moduleSurveyData.evaluationId);
        this.setState({
            moduleData:  this.state.moduleData,
            isSurveyAvailableWithQuestion:  true
        });
    },


    showData: function () {
        var toRender = "", buttonContainer = "";
        var ctrCls = "col-xs-12 col-lg-offset-1 col-lg-10 data-input-form module-details-input-form module-creation live-module-creation" +
            this.props.componentCls;
        var collapseCls = this.state.isLeftPaneCollapsed ? "collapsed" : "";
        if (this.state.viewState == 1) {
            switch (this.state.viewMode) {
                case 1:
                    toRender = (<SkilltronUI.view.module.ModuleDefinitionView moduleData={this.state.moduleData}
                                                                              user={this.props.user}
                                                                              skillId={this.props.skillId}
                                                                              metaData={this.state.metaData}
                                                                              userContext={this.props.userContext}
                                                                              onModuleDefined={this.onModuleDefinedComplete}
                                                                              cancelEdit={this.cancelEdit}/>);
                    break;
                case 2:
                    toRender = (<SkilltronUI.view.skilldetail.ModuleBasicsView moduleData={this.state.moduleData}
                                                                               skillId={this.props.skillId}
                                                                               user={this.props.user}
                                                                               onStateUpdate={this.updateState}
                                                                               onModuleBasicsComplete={this.onModuleBasicComplete}
                                                                               backToModulesListing={this.backToModulesListing}
                                                                               isExternalProvider={this.state.isExternalProvider}
                                                                               userContext={this.props.userContext}
                                                                               canDeliverLiveModule={this.state.canDeliverLiveModule}
                                                                               isSurveyAvailableWithQuestion ={this.state.isSurveyAvailableWithQuestion}
                                                                               onSurveyEdit={this.onSurveyEdit}
                                                                               />);
                    break;
                case 3:
                    toRender = (<SkilltronUI.view.skilldetail.ModuleInviteScreen moduleData={this.state.moduleData}
                                                                                 skillId={this.props.skillId}
                                                                                 user={this.props.user}
                                                                                 onModulePublish={this.onModuleBasicComplete}
                                                                                 onModuleInviteCompleted={this.onModuleInviteCompleted}
                                                                                 backToModulesListing={this.backToModulesListing}
                                                                                 isExternalProvider={this.state.isExternalProvider}
                                                                                 userContext={this.props.userContext}>

                    </SkilltronUI.view.skilldetail.ModuleInviteScreen>);
                    break;
                case 4:
                    var requestUrl = "api/module/getSurveyResponses/{0}/{1}/{2}?isModule={3}".format(this.state.moduleData.surveyId, this.state.moduleData.moduleId, 0, true);
                    toRender = (
                        <div className={"survey-analytics-container "}>
                        <SkilltronUI.view.survey.SurveyQuestionsAnalytics requestUrl={requestUrl}
                                                                          moduleData={this.state.moduleData}
                                                                          contextType={Skilltron.model.Survey.EvaluationContextTypes.MODULE}
                                                                          moduleId={this.state.moduleData.moduleId}
                                                                          evaluationId={this.state.moduleData.evaluationId}
                                                                          isUnSyncedSurvey={this.state.moduleData.isUnSyncedTypeFormSurvey()}
                                                                          canEdit={this.canEdit()}
                                                                          user={this.props.user}
                                                                          ctrCls="survey-analytics-wrapper"
                                                                          surveyId={this.state.moduleData.surveyId}/>
                    </div>);
                    break;
                case 5:
                    toRender = (
                        <div className="student-analytics-ctr text-center">
                            <SkilltronUI.view.AttendanceReport
                                key={this.state.analyticsUpdateKey}
                                onInviteLearners={this.updateAnalytics}
                                moduleData={this.state.moduleData}
                                isExternalProvider={this.state.isExternalProvider}
                                user={this.props.user}/>
                        </div>);
                    break;
                case 8:
                    toRender = this.renderSurveyDetail()

            }

        }
        else if (this.state.viewState === 2) {
            Skilltron.app.AppHelper.navigateToUrl("/module/join/livesession/{1}/{2}".format(this.state.moduleData.moduleId, this.state.liveClassMode));
            toRender = (null);
        }
        var headerView = "", fullScreenClass = "", disableContinueButton = false, startButtonLabel = "", testDriveButton = "",
            disableContinueButtonText = "", sessionStartHandler = this.startLiveClass;
        if(this.toShowTestDriveButton()){
            testDriveButton = ( <AppButton buttonCls="action hidden-xs text-uppercase"
                                      buttonLabel={S.getLocaleText("skillDetailedView.listing.liveModuleOperations.testDriveButtonLabel")}
                                      buttonIconCls="icon-start" clickHandler={this.openTestDrive}
            />)
        }
        if (!this.state.moduleData.isNotValidModuleProviderId()) {
            if (this.state.moduleData.state === Skilltron.model.skill.SkillModule.States.PUBLISHED) {
                startButtonLabel = S.getLocaleText("skillDetailedView.listing.liveModuleOperations.continueButton");
                sessionStartHandler = this.continueLiveClass;
                if (this.state.moduleData.liveSessionEndTime != null || this.state.moduleData.isExternalProvider()) {
                    var sessionEndTime = moment(this.state.moduleData.liveSessionEndTime);
                    var scheduledEndTime = moment(this.state.moduleData.getScheduledDate()).add(this.state.sessionDuration, "minutes");
                    var now = moment();
                    var timeToConsider = sessionEndTime.isAfter(scheduledEndTime) ? sessionEndTime : scheduledEndTime;
                    var toDisableContinue = this.state.moduleData.isExternalProvider() ? now.diff(timeToConsider, 'minutes') > 0 : now.diff(timeToConsider, 'minutes') > 60;
                    if (toDisableContinue) {
                        disableContinueButton = true;
                        disableContinueButtonText = S.getLocaleText("skillDetailedView.listing.liveModuleOperations.disableContinueButtonText")
                    }
                }
            }
            else {
                startButtonLabel = S.getLocaleText("skillDetailedView.listing.liveModuleOperations.startButton");
            }
            var replayButton = "", viewNotesButton = "";
            if (this.state.moduleData.state !== Skilltron.model.skill.SkillModule.States.DRAFT && this.state.moduleData.isSessionRecorded() && !this.state.moduleData.isMSTeams()) {
                var isSyncingInProgress = this.state.moduleData.isSyncingInProgress();
                replayButton = (<AppButton buttonCls="action hidden-xs text-uppercase"
                                           disabled={isSyncingInProgress}
                                           tooltipText={isSyncingInProgress ? S.getLocaleText("skillDetailedView.listing.awaitingSyncMsg") : ""}
                                           buttonLabel={S.getLocaleText("skillDetailedView.listing.liveModuleOperations.viewReplayButton")}
                                           buttonIconCls="icon-replay" clickHandler={this.viewReplay}/>)
                if (this.state.moduleData.isLiveModulePrepareApplicable()) {
                    viewNotesButton = (<AppButton buttonCls="action hidden-xs text-uppercase"
                                                  buttonLabel={S.getLocaleText("skillDetailedView.listing.liveModuleOperations.viewNotesButton")}
                                                  buttonIconCls="icon-view" clickHandler={this.prepareClass}/>)
                }
            }
            else if (this.state.moduleData.state === Skilltron.model.skill.SkillModule.States.DRAFT && (this.state.sessionPresenterId === this.props.user.userId) && !this.state.moduleData.isExternalProvider() && this.state.canDeliverLiveModule) {
                replayButton = (<AppButton buttonCls="action hidden-xs text-uppercase"
                                           buttonLabel={"skillDetailedView.listing.liveModuleOperations.planButtonLabel"}
                                           buttonIconCls="icon-engage" clickHandler={this.prepareClass}/>)
            }

            buttonContainer = (<div className={"buttons-container"}>
                {viewNotesButton}
                {replayButton}
                {(this.state.sessionPresenterId === this.props.user.userId) && this.state.canDeliverLiveModule &&
                <AppButton buttonCls="action hidden-xs text-uppercase"
                           buttonLabel={startButtonLabel} disabled={disableContinueButton}
                           tooltipText={disableContinueButtonText}
                           buttonIconCls="icon-start" clickHandler={sessionStartHandler}
                />}
                {testDriveButton}
            </div>);
        }

        if (this.state.viewMode == 8 ){
            buttonContainer = (<div className={"buttons-container"}>
                                    <SkilltronUI.util.BackNavigationControl ctrCls={"close-icon secondary-button close-button"}
                                    key={"button-1-{0}".format(this.state.viewMode)}
                                    displayLabel={S.getLocaleText("common.closeButton")}
                                    displayType={Skilltron.model.BackNavDisplayType.BUTTON}
                                    onBack={this.changeTab.bind(null, _, 2)}/>
                            </div>)
        }

        if (this.state.viewState == 1 && this.state.viewMode > 1) {
            fullScreenClass = "full-screen-view";
            headerView = (<div className={"module-header"}>
                <div className={"back-button-container"}>
                    <SkilltronUI.util.BackNavigationControl ctrCls={"trainer-back-btn"}
                                                            onBack={this.goUpToSkillDetailedView}/>
                </div>
                <div className={"title-container"}>
                    <div className={"image"}>
                        <img src={this.state.moduleData.moduleImageUrl}/>
                    </div>
                    <div className={"title"}>
                        <span className={"module-name"} title={this.state.moduleData.name}>{this.state.moduleData.name}</span>
                        <span className={"module-desc"} title={this.state.moduleData.description}>{this.state.moduleData.description}</span>
                        <AppButton clickHandler={this.goToDefineView} buttonCls="edit-icon" buttonIconCls="icon-edit"/>
                    </div>
                    {buttonContainer}
                </div>
            </div>);
        }


        return (<div
            className={"row v-span-viewport-below-top-bar skill-details class-room-view selfpaced-module-view live-module-view new-module-view {0} {1}".format(fullScreenClass, this.state.viewMode === 1 ? "new-module-creation-view" : "") + collapseCls}>
            {headerView}
            <div
                className={"col-xs-12 class-room-right-pane {0}".format(this.state.viewMode === 1 ? "module-definition-view" : "")}>
                <div className="tab-cover">
                    {this.renderTabs()}
                </div>
                {toRender}
            </div>
        </div>);
    },
    setLiveV2PartnerData:function () {
        var me = this;
        Skilltron.app.StaticDataHelper.getMOOCPartners().then(function (allMoocPartners) {
            var liveV2Config = allMoocPartners.find(function(partner){
                return partner.partnerId === Skilltron.model.MOOCPartners.Partners.DISPRZ_LIVE_V2;
            })
            if(liveV2Config){
                var liveV2Data = JSON.parse(liveV2Config.partnerMeta);
                me.setState({
                    enableTestDriveButton:liveV2Data.enableTestDrive
                })
            }
        });
    },
    toShowTestDriveButton:function () {
        return (this.state.moduleData.isLiveV2() && this.state.moduleData.isDraft() && this.state.sessionPresenterId === this.props.user.userId && this.state.enableTestDriveButton)
    },
    checkAndIndicateClassInProgress: function (listofSessions) {
        listofSessions = listofSessions || [];
        var liveSessionIds = listofSessions.map(function (elem) {
            return elem.liveSessionId;
        });
        if (!liveSessionIds.contains(this.state.moduleData.moduleId)) {
            return;
        }
        //The below code check is for any other skillmaster, or skill master with moderator for the session
        var me = this;
        var isModeratorUser = this.state.moderators.contains(this.props.user.userId);
        if (isModeratorUser) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay ctrCls={"live-class-moderate-alert"}>
                        <div className="bg-overlay">
                            <div className="alert-container">
                                <div className="alert-text">
                                    {S.getLocaleText("skillDetailedView.listing.liveModuleOperations.moderateAlertText")}
                                </div>
                                <div className={"buttons-container"}>
                                    <AppButton buttonLabel="skillDetailedView.listing.liveModuleOperations.moderateNow"
                                               buttonCls="action text-uppercase"
                                               buttonIconCls="icon-join"
                                               clickHandler={this.moderateClass}/>
                                    <AppButton buttonLabel="skillDetailedView.listing.liveModuleOperations.closeModule"
                                               buttonCls="secondary-button text-uppercase"
                                               buttonIconCls="icon-close-delete"
                                               clickHandler={function () {
                                                   Skilltron.app.AppHelper.hideUserAlert();
                                                   me.backToModulesListing();
                                               }}/>
                                </div>
                            </div>
                        </div>
                    </SkilltronUI.util.LocalizedOverlay>
                )
            });
        }
        else {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("skillDetailedView.listing.liveModuleOperations.moduleAuthorAlertText").format(S.getLocaleText("skillDetailedView.moduletypes.live")),
                okButtonClickHandler: this.backToModulesListing
            });
        }

    },
    moderateClass: function () {
        Skilltron.ui.skilldetail.LiveModuleOperationsHelper.joinLiveClass(this.state.moduleData.moduleId, null, null, true);
        Skilltron.app.AppHelper.hideUserAlert();
        this.backToModulesListing();
    },
    saveSurveyId: function (surveyId) {
        this.state.moduleData.setSurveyId(surveyId);
        var moduleData = this.state.moduleData;
        var metaInfo = JSON.parse(moduleData.metaInformation);
        metaInfo.surveyId = surveyId;
        moduleData.metaInformation = JSON.stringify(metaInfo);
        this.setState({
            moduleData: moduleData
        });
    },
    canEdit: function () {
        return this.state.moduleData.canUserEditThisModule(this.props.user.userId);
    },
    checkAndRemoveClassInProgress: function (lessonIdsOfLiveSessions) {
        lessonIdsOfLiveSessions = lessonIdsOfLiveSessions || [];
        var liveSessionIds = lessonIdsOfLiveSessions.map(function (elem) {
            return elem.liveSessionId;
        });
        if (!liveSessionIds.contains(this.state.moduleData.lessonId)) {
            return;
        }
        this.setState({
            isLiveNow: false
        });
    },
    prepareClass: function () {
        if (this.state.moduleData.isLiveV2()) {
            Skilltron.app.AppHelper.navigateToUrl("/module/disprzlive/prepare/{0}".format(this.state.moduleData.moduleId));
        }
        else {
            this.setState({
                viewState: 2,
                liveClassMode: 1
            });
        }

    },
    viewReplay: function () {
        if (this.state.moduleData.isLiveV2()) {
            Skilltron.app.AppHelper.navigateToUrl("/module/disprzlive/replay/{0}".format(this.state.moduleData.moduleId));
        } else {
            this.setState({
                viewState: 2,
                liveClassMode: 3
            });
        }
    },
    continueLiveClass: function () {
        if (this.isSessionContinueWithinAllowedDelay(this.state.moduleData.getScheduledDate(),this.state.sessionDuration,this.state.moduleData.liveSessionEndTime)) {
            if (this.state.moduleData.isLiveV2()) {
                Skilltron.app.AppHelper.navigateToUrl("/module/disprzlive/start/{0}".format(this.state.moduleData.moduleId));
            }
            else {
                this.setState({
                    viewState: 2,
                    liveClassMode: 2
                });
            }

        } else {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("liveModuleCreation.alertMessage").format(S.getLocaleText("skillDetailedView.moduletypes.live"))
            });
        }
    },
    startLiveClass: function () {
        if (this.isStartingPastSession(this.state.scheduledDate)) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("liveModuleCreation.alertMessage").format(S.getLocaleText("skillDetailedView.moduletypes.live"))
            });

        }
        else if (this.isStartingFutureSession(this.state.scheduledDate)) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("liveModuleCreation.alertMessageFuture").format(S.getLocaleText("skillDetailedView.moduletypes.live"))
            });
        }
        else {
            if (this.state.moduleData.isLiveV2()) {
                Skilltron.app.AppHelper.navigateToUrl("/module/disprzlive/start/{0}".format(this.state.moduleData.moduleId));
            }
            else {
                this.setState({
                    viewState: 2,
                    liveClassMode: 2
                });
            }
        }
    },
    openTestDrive:function () {
        Skilltron.app.AppHelper.navigateToUrl("/module/disprzlive/test/{0}".format(this.state.moduleData.moduleId));
    },
    goToDefineView: function () {
        this.setState({
            viewState: 1,
            viewMode: 1
        })
    },

    goToPlanView: function () {
        this.setState({
            viewState: 1,
            viewMode: 3
        })
    },

    getModuleData: function () {
        var me = this;
        var getModuleDetailOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleDetailsSummaryForSkillMaster/{0}".format(this.props.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var liveModule = new Skilltron.model.skill.SkillModule(JSON.parse(data));
                liveModule.discoverabilityData.moduleTags = liveModule.discoverabilityData.moduleTags.map(function (moduleTag) {
                    moduleTag.value = moduleTag.tagId, moduleTag.label = moduleTag.tagName;
                    return moduleTag;
                });
                var meta = {}, isExternalProvider = liveModule.isExternalProvider();
                if (liveModule.metaInformation) {
                    meta = JSON.parse(liveModule.metaInformation);
                    if (typeof meta.moduleCourseType !== "undefined") {
                        liveModule.moduleCourseType = meta.moduleCourseType;
                    }
                    if (typeof meta.surveyId !== "undefined") {
                        liveModule.surveyId = meta.surveyId;
                    }
                    if (typeof meta.fromSkillId !== "undefined") {
                        liveModule.fromSkillId = meta.fromSkillId;
                    }
                    if (typeof meta.copiedFromModuleId !== "undefined") {
                        liveModule.copiedFromModuleId = meta.copiedFromModuleId;
                    }
                    if (typeof meta.maintainSequence !== "undefined") {
                        liveModule.maintainSequence = meta.maintainSequence;
                    }
                    if (typeof meta.isCertificateAvailable !== "undefined") {
                        liveModule.isCertificateAvailable = meta.isCertificateAvailable;
                    }
                }
                var moduleMirror = Object.assign({}, liveModule);
                moduleMirror.discoverabilityData = Object.assign({}, moduleMirror.discoverabilityData);
                var moderators = meta.moderators != undefined ? meta.moderators : [];
                me.initialmoduleName = liveModule.name;
                me.initialmoduleDescription = liveModule.description;
                me.initialmoduleImageUrl = liveModule.moduleImageUrl;
                var toDirectToAnalytics = me.props.viewMode === 5 && liveModule.isSyncingNeeded();
                var metaData = {
                    skillId: liveModule.skillId,
                    skillName: liveModule.skillName,
                    programId: liveModule.programId,
                    programName: liveModule.programName
                };
                me.setState({
                    moduleData: liveModule,
                    moduleMirror: moduleMirror,
                    metaData: metaData,
                    viewMode: toDirectToAnalytics ? 5 : 2,
                    scheduledDate: meta.scheduledDate,
                    sessionDuration: meta.sessionDuration || "",
                    learnerCount: meta.learnerCount || 0,
                    sessionPresenterId: meta.sessionPresenterId || me.state.sessionPresenterId,
                    sessionPresenterUserName: meta.sessionPresenterUserName || me.state.sessionPresenterUserName,
                    sessionPresenterName: meta.sessionPresenterName || me.state.sessionPresenterName,
                    moderators: moderators,
                    isModuleVisibleToNewLearners: (typeof meta.isModuleVisibleToNewLearners === "undefined") ? false : meta.isModuleVisibleToNewLearners,
                    moderatorCount: meta.moderatorCount != undefined ? meta.moderatorCount : 0,
                    guestUrl: meta.guestUrl || "",
                    publishScreenMode: (liveModule.isDraft()) ? 1 : 2,
                    isExternalProvider: isExternalProvider
                }, function () {
                    me.fetchLearners();
                    me.checkAndIndicateClassInProgress(Skilltron.app.LiveSessionsHelper.getAllActiveSessions());
                    me.getEvaluationId();
                });
            }
        });
        getModuleDetailOperation.submitRequest();
    },
    fetchLearners: function () {
        // if learnercount (ie invitee count) on the Live Module is greater than 0, then fetch the participants
        // info which will needed when modifying the invitees
        if (this.state.learnerCount > 0) {
            // Get all learners invited for this live module at present
            var me = this;
            var getLiveClassInvitees = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getLearnersForModule/{0}"
                    .format(this.state.moduleData.moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var learnerList = JSON.parse(data), participants = [];
                    learnerList.forEach(function (learner) {
                        if (me.state.sessionPresenterId !== learner.userId) {
                            participants.push(learner.userId);
                        } else {
                            // Ignore the learner, who may be presenter
                        }
                    });
                    me.setState({
                        participants: participants
                    },function(){
                        me.getMyPermissions();
                    });
                }
            });
            getLiveClassInvitees.submitRequest();
        }
        else {
            this.setState({
                participants: []
            },function(){
                this.getMyPermissions();
            });
        }
    },

    getMyPermissions: function(){
        var me = this;
        var getMyPermissionsUnderSkill = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getMyPermissionsUnderSkill/{0}/{1}".format(this.props.skillId,this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var myPermissionsList = JSON.parse(data);
                var hasDeliverLivePermission = myPermissionsList.permissions.find(function(permission){
                    return permission.permissionId === Skilltron.model.CorpUser.SkillLevelPermissions.DELIVER_LIVE_MODULES
                })

                me.setState({
                    canDeliverLiveModule: hasDeliverLivePermission ? true : false,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                })
            }
        })
        getMyPermissionsUnderSkill.submitRequest({
            errorHandler: function (statusCode,statusMessage,errorMessage) {
                let errorDetails = JSON.parse(errorMessage);
                const {errorCode} = errorDetails;
                if(errorCode === Skilltron.model.ModuleAccessibilityErrorTypes.NOT_ACCESSIBLE)
                    me.showInvalidSkillPermissionAlert();
            }
        });
    },

    changeDuration: function (e) {
        var value = parseInt(e.target.value);
        if (isNaN(value) || value <= 0) {
            value = "";
        }
        this.setState({
            sessionDuration: value
        });
    },
    onSettingsChange: function (newSettings) {
        var moduleData = this.state.moduleData;
        moduleData.discoverabilityData = newSettings;
        this.setState({
            moduleData: moduleData
        });
    },

    onNameChange: function (newText) {
        var moduleData = this.state.moduleData;
        moduleData.setName(newText);
        this.setState({
            moduleName: newText
        });
    },


    changeModuleVisibilityFlag: function () {
        this.setState({
            isModuleVisibleToNewLearners: !this.state.isModuleVisibleToNewLearners
        });
    },
    onDescriptionChange: function (newText) {
        var moduleData = this.state.moduleData;
        moduleData.setDescription(newText);
        this.setState({
            moduleData: moduleData
        });
    },

    getEvaluationId: function () {
        var me = this;
        this.setState({
            fetchingEvaluationDetail: true
        }, function () {
            var getEvaluationIdOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("api/evaluation/getEvaluationIdOfEntity?entityId={0}&evaluationType={1}").format(this.state.moduleData.moduleId, Skilltron.model.Survey.EvaluationContextTypes.MODULE),
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var evaluationDetail = JSON.parse(data);
                    me.setState({
                        fetchingEvaluationDetail: false
                    }, function () {
                        if (evaluationDetail) {
                            me.updateState();
                            if (evaluationDetail.evaluationId > 0) {
                                me.state.moduleData.setEvaluationId(evaluationDetail.evaluationId);
                                me.state.moduleData.setEvaluationRunId(evaluationDetail.evaluationRunId);
                                me.state.moduleData.setEvaluationStatus(evaluationDetail.status);
                                me.state.moduleData.setIsSurveyIsMandatory(evaluationDetail.isMandatory);
                                me.state.moduleData.setAudienceCompleted(evaluationDetail?.audienceCompleted);
                                me.getEvaluationQuestion();
                                var moduleMirror = me.state.moduleMirror;
                                moduleMirror.evaluationId = evaluationDetail.evaluationId;
                                moduleMirror.evaluationRunId = evaluationDetail.evaluationRunId;
                                moduleMirror.evaluationStatus = evaluationDetail.status;
                                me.setState({
                                    moduleMirror: moduleMirror
                                });
                            }
                        }
                    });
                }
            });
            getEvaluationIdOperation.submitRequest();
        });
    },

    getEvaluationQuestion: function() {
        let me = this;
        let getEvaluationQuestion = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("api/evaluation/getEvaluationQuestionsForEvaluationId?evaluationId={0}".format(me.state.moduleData.evaluationId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [
                {
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }
            ],
            callback: function (responseData) {
                var evaluationQuestion = JSON.parse(responseData);
                me.setState({
                    isSurveyAvailableWithQuestion: evaluationQuestion.length > 0
                })
            }
        });
        getEvaluationQuestion.submitRequest();
    },


    getPresenterName: function () {
        return "{0}{1}".format(this.state.sessionPresenterName,
            this.state.sessionPresenterId === this.props.user.userId ? S.getLocaleText("skillDetailedView.listing.currentAuthorLabel") : "");
    },

    goUpToSkillDetailedView: function () {
        // If learner is currently looking at an activity, then record progress before going back
        if (Skilltron.model.User.isLearner(this.props.userContext)) {
            this.stopTracking(S.getLocaleText("common.takingYouBack"), function () {
                Skilltron.app.AppHelper.navigateToUrl("/t/trainerskilldetailsview/{0}/modules".format(this.props.skillId), true);
            });
        } else {
            if (this.state.viewMode === 8 ){ //In Survey Mode
                this.changeTab(_,2)
            }
            else{
                this.backToModulesListing();
            }
        }
    },

    backToModulesListing: function () {
        this.clearCacheOnSkillAndModuleListScreen();
        Skilltron.app.AppHelper.navigateToUrl("/t/trainerskilldetailsview/{0}/modules".format(this.props.skillId), true);
    },

    onModuleDefinedComplete: function (moduleData, moduleMirror, result) {
        this.clearCacheOnSkillAndModuleListScreen();
        var isExternalProvider = moduleData.isExternalProvider();
        if (moduleMirror.moduleId === 0) {
            moduleData.moduleId = result;
            moduleMirror.moduleId = result;
            this.setState({
                moduleData: moduleData,
                moduleMirror: moduleMirror,
                viewMode: 2
            },function () {
                var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(this.props.metaData);
                Skilltron.app.AppHelper.navigateToUrl("/liveModule/create/{0}/{1}/4/{2}".format(this.props.metaData.skillId, this.state.moduleData.moduleId, meta));
            })
        } else if ((moduleData.name != this.initialmoduleName) && moduleData.getScheduledDate() != null) {
            var me = this;
            var messageText = moduleData.getLearnersCount() == 0 ? S.getLocaleText("skillDetailedView.listing.liveModuleOperations.moduleNameChangedWithoutLearners")
                : S.getLocaleText("skillDetailedView.listing.liveModuleOperations.moduleNameChanged");
            var _sendCreateRequest = function (canSendEmail) {
                Skilltron.app.AppHelper.hideUserAlert();
                me.sendCreateRequest(moduleData, canSendEmail);
            }
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay
                        ctrCls={"full-app-overlay"}><SkilltronUI.util.CorporateUserConfirmationAlert
                        ctrCls={"add-team-alert"}
                        onSubmit={_sendCreateRequest.bind(null, true)}
                        onCancel={_sendCreateRequest.bind(null, false)}
                        messageText={messageText}/>
                    </SkilltronUI.util.LocalizedOverlay>
                )
            });
        } else {
            this.setState({
                moduleData: moduleData,
                moduleMirror: moduleMirror,
                viewMode: 2,
                isExternalProvider: isExternalProvider
            },function(){
                let metaData = {
                    skillId: moduleData.skillId,
                    skillName: moduleData.skillName,
                    programId: moduleData.programId,
                    programName: moduleData.programName
                };
                var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(metaData);
                Skilltron.app.AppHelper.navigateToUrl("/liveModule/create/{0}/{1}/4/{2}".format(moduleData.skillId, this.state.moduleData.moduleId, meta));
            })
        }
    },

    clearCacheOnSkillAndModuleListScreen() {
        this.props.setRefreshModule({
            refreshModule: true
        })
        this.props.setRefreshSkill({
            refreshSkill: true
        })
    },

    sendCreateRequest: function (moduleData, canSendEmail) {
        // Ensuring additional properties are set on the object to save, for this Live module
        Skilltron.app.AppHelper.showLoadingMask(S.getLocaleText("skillDetailedView.creation.savingInProgress"));
        var updateUrl = "api/livemodule/updateLiveModule";
        this.packageAddtionalDataToSave(moduleData);
        moduleData.learnerIds = this.state.participants;
        moduleData.canSendUpdateEmail = (this.state.moduleData.isNew() || ((moduleData.name !== this.initialmoduleName) && this.state.moduleData.getScheduledDate() !== null)) && !!canSendEmail;
        var moduleToUpdate = Utils.extendIf({
            skillId: this.props.skillId,
            topicId: null, // TODO: Can be non-Null
            topicName: "Live Modules",
            isModuleVisibleToNewLearners: false
        }, moduleData);

        var me = this;
        var updateModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(updateUrl),
            parameterString: JSON.stringify(moduleToUpdate),
            callback: function (data) {
                me.clearCacheOnSkillAndModuleListScreen();
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data); // This will return an array with module ID and classroom session IDs. ModuleID will be in the first position.
                moduleData.skillId = me.props.skillId;
                var moduleMirror = Object.assign({}, moduleData);
                moduleMirror.discoverabilityData = Object.assign({}, moduleMirror.discoverabilityData);
                me.setState({
                    moduleData: moduleData,
                    moduleMirror: moduleMirror,
                    viewMode: 2
                });
            }
        });
        updateModuleOperation.submitRequest();
    },

    packageAddtionalDataToSave: function (moduleData) {
        moduleData.logoIdentifier = LogoLoader.getLogoIdentifier();
        var metaInfo = moduleData.getMetaInformationObjectBasedOnType();
        moduleData.metaInformation = JSON.stringify(metaInfo);
    },

    cancelEdit: function (navBackButton) {
        if (this.state.moduleMirror.moduleId === 0 && navBackButton) {
            navBackButton.goBack();
        }
        else {
            this.setState({
                viewMode: 2
            });
        }
    },
    onModuleBasicComplete: function (moduleData, moduleMirror) {
        var meta = JSON.parse(moduleData.metaInformation);
        var moderators = meta.moderators != undefined ? meta.moderators : [];
        this.setState({
            moduleData: moduleData,
            moduleMirror: moduleMirror,
            scheduledDate: meta.scheduledDate,
            sessionDuration: meta.sessionDuration || "",
            learnerCount: meta.learnerCount || 0,
            sessionPresenterId: meta.sessionPresenterId || this.state.sessionPresenterId,
            sessionPresenterUserName: meta.sessionPresenterUserName || this.state.sessionPresenterUserName,
            sessionPresenterName: meta.sessionPresenterName || this.state.sessionPresenterName,
            moderators: moderators,
            isModuleVisibleToNewLearners: (typeof meta.isModuleVisibleToNewLearners === "undefined") ? false : meta.isModuleVisibleToNewLearners,
            moderatorCount: meta.moderatorCount != undefined ? meta.moderatorCount : 0,
            guestUrl: meta.guestUrl || ""
        })
    },
    onModuleInviteCompleted: function (moduleData, moduleMirror) {
        this.setState({
            moduleData: moduleData,
            moduleMirror: moduleMirror,
            viewMode: 3
        })
    },
    renderTabs: function () {
        if (this.state.viewState == 1 && [1, 8].contains(this.state.viewMode) )
            return (null);
        var tabs = [
            {
                iconCls: "icon-plan2",
                ctrCls: "basics-tab self-paced-tab",
                name: S.getLocaleText("skillDetailedView.liveModuleItem.basicsLabel"),
                active: (this.state.viewState === 1 && this.state.viewMode == 2),
                data: 2
            },
            {
                iconCls: "icon-invite",
                ctrCls: "invite-tab self-paced-tab",
                name: S.getLocaleText("skillDetailedView.liveModuleItem.inviteLabel"),
                active: (this.state.viewState === 1 && this.state.viewMode == 3),
                disabled: this.state.moduleData.isNotValidModuleProviderId(),
                data: 3
            },
           
            {
                iconCls: "icon-track",
                ctrCls: "analytics-tab self-paced-tab",
                name: S.getLocaleText("common.analytics"),
                active: (this.state.viewState === 1 && this.state.viewMode == 5),
                disabled: this.state.moduleData.isDraft(),
                data: 5
            }

        ];

        if (this.state.moduleData.isCompletedLiveModule() && this.state.moduleData.isSurveyEnabled){
            const surveyTab =  {
                iconCls: "icon-listen",
                ctrCls: "survey-tab self-paced-tab",
                name: S.getLocaleText("skillDetailedView.creation.surveyAnalytics"),
                active: (this.state.viewState === 1 && this.state.viewMode == 4),
                disabled: this.state.moduleData.isNotValidModuleProviderId(),
                data: 4
            }
            tabs.splice(2,0,surveyTab);
        }
        return (
            <TabbedComponent
                ctrCls="col-xs-12 col-md-10 col-sm-12 col-lg-10 col-lg-offset-1 col-md-offset-1 new-tabs-container"
                tabs={tabs} onTabSelection={this.changeTab}/>);
    },
    changeTab: function (tabIndex, viewMode) {
        this.setState({
            viewMode: viewMode
        });
    },


    registerSessionPresenter: function (selectedPresenter) {
        var userInfo = selectedPresenter.data;
        this.setState({
            viewMode: 1,
            sessionPresenterId: parseInt(userInfo.userId),
            sessionPresenterUserName: userInfo.userName,
            sessionPresenterName: userInfo.userFullName
        });
    },
    backToCreation: function () {
        this.setState({
            viewMode: 1
        });
    },
    getSearchWidgetTitle: function (totalLearnerCount) {
        return S.getLocaleText("skillDetailedView.liveModuleInvitees.searchWidgetTitle", null, totalLearnerCount)
            .format(totalLearnerCount);
    },

    getSearchModerateWidgetTitle: function (totalLearnerCount) {
        return S.getLocaleText("skillDetailedView.liveModuleItem.selectFromModeratorsLabel")
            .format(totalLearnerCount);
    },

    getSearchWidgetTitleProceedButtonLabel: function (selectedLearnerCount) {
        return S.getLocaleText("skillDetailedView.liveModuleInvitees.searchWidgetProceedButton", null, selectedLearnerCount)
            .format(selectedLearnerCount);
    },
    getModeratorIdsFromState: function () {
        var moderatorIds = this.state.moderators.map(function (moderatorId) {
            return parseInt(moderatorId);
        });
        return moderatorIds;
    },
    getLearnerUserIdsFromParticipantsState: function () {
        var learnerIds = this.state.participants.map(function (participant) {
            return parseInt(participant.userId);
        });
        var learnerIdObject = [];
        learnerIds.forEach(function (learner) {
            learnerIdObject.push({
                userId: learner
            });
        })
        return learnerIdObject;
    },
    getLearnerIdsFromParticipantsState: function () {
        var learnerIds = this.state.participants.map(function (participant) {
            return parseInt(participant.userId);
        });

        return learnerIds;
    },
    getSearchWidgetTitleProceedModeratorButtonLabel: function (selectedModeratorCount) {
        return S.getLocaleText("skillDetailedView.liveModuleItem.proceedwithModeratorsLabel")
            .format(selectedModeratorCount);
    },
    registerModeratorForModuleCreation: function (selectedModerators) {
        var selectedModerateUsers = selectedModerators.map(function (moderator) {
            return moderator.data.userId;
        });
        this.setState({
            viewMode: 1,
            moderators: selectedModerateUsers,
            moderatorCount: selectedModerateUsers.length
        });
    },
    registerInviteesForModuleCreation: function (selectedLearners) {
        var selectedParticipants = selectedLearners.map(function (learner) {
            if (this.state.viewMode === 7) { // Data from older search widget handled here
                learner = learner.data;
            }
            learner.firstName = learner.userFirstName;
            learner.lastName = learner.userLastName;
            return new Skilltron.model.User(learner);
        }, this);
        this.setState({
            viewMode: 1,
            participants: selectedParticipants,
            learnerCount: selectedParticipants.length
        });
    },

    navigateToModuleSelector: function () {
        var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(this.state.metaData);
        Skilltron.app.AppHelper.navigateToUrl("/t/moduleTypeSelectorView/{0}".format(meta));
    },
    updateState: function () {
        this.setState({});
    },

    showInvalidSkillPermissionAlert: function(){
        Skilltron.app.AppHelper.showUserAlert({
            messageText:(   <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay user-alert-overlay"}>
                                <CorporateUserConfirmationAlertV2
                                    messageText={S.getLocaleText("skillDetailedView.invalidSkillPermission.userAlertMessage")}
                                    displayNoButton={false}
                                    yesButtonText={"common.okay"}
                                    onSubmit={()=>this.navigateToStartPageForUser()}
                                    />
                            </SkilltronUI.util.LocalizedOverlay>
                        )
        });
    },

    navigateToStartPageForUser: function(){
        const getStartPageForUser = this.props.user.getStartPageForUser(this.props.userContext);
        Skilltron.app.AppHelper.hideUserAlert(); 
        Skilltron.app.AppHelper.navigateToUrl(getStartPageForUser);
        
    }


});

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshModule: (data) => dispatch(setRefreshModule(data)),
    setRefreshSkill: (data) => dispatch(setRefreshSkill(data)),
})

SkilltronUI.view.skilldetail.LiveModuleCreationView = connect(null, mapDispatchToProps)(LiveModuleCreationView);
