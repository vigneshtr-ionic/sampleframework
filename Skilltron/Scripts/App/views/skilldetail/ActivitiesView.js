/**
 * Created by ragu on 03-01-2017.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");
import { downloadCertificate } from "../../helpers/CertificateHelper";

SkilltronUI.view.skilldetail.ActivitiesView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.ActivityAnalyticsCaptureMixin],

    propTypes: {
        moduleId: React.PropTypes.number.isRequired,
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        activityIdToTrigger: React.PropTypes.number
    },

    getInitialState: function () {
        return {
            skillId: null,
            activities: null,
            moduleData: null,
            activityTypeForCreation: null,
            skill: null,
            isLeftPaneCollapsed: false,
            viewState: 1, // 1 - Activity Listing, 2 - Activity Type Selection for Add, 3 - Add Activity Form, 4 - Publishing a Module 5 - Show Activity Detail
            publishScreenMode: 1,
            selectedActivity: null,
            isNeedFullScreen: false,
            fixedTopBarOpacity: 0,
            showReopenConfirmationPopup: false,
            defaultToAnalyticsMode: false,
            // These state variables will be populated only for classroom module
            classroomSessions: [],
            batchParticipants: [],
            batchInstructros: [],
            profileDocumentLink: "",
            classroomBatches: [],
            showBatchChange: false,
            showUnEnrollConfirmation: false,
            canShowSurvey: false,
            showSessionPopup: false
        }
    },

    componentDidMount: function () {
        this.getModuleDetailWithActivities(this.props.moduleId);
    },

    getModuleDetailWithActivities: function (moduleId) {
        var me = this, isSkillMaster = this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER,
            methodName = isSkillMaster ? "getModuleWithActivities" : "getModuleWithActivitiesForLearner",
            moduleModelClass = isSkillMaster ? Skilltron.model.skill.SkillModule : Skilltron.model.skill.LearnerSkillModule,
            activityModelClass = isSkillMaster ? Skilltron.model.Activity : Skilltron.model.LearnerActivity;
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.FORCE_RENDER);
        var getModulesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/{0}/{1}/{2}"
                .format(methodName, moduleId, this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var skillModuleData = JSON.parse(data), activities = [];
                if (typeof skillModuleData.errorCode !== "undefined") {
                    me.handleErrors(skillModuleData);
                } else {
                    var moduleData = new moduleModelClass(skillModuleData);
                    skillModuleData.activities.forEach(function (activityData) {
                        activities.push(new activityModelClass(activityData));
                    });
                    var skillDetail = {
                        skillId: skillModuleData.skillId,
                        programId: skillModuleData.programId,
                        name: skillModuleData.skillName,
                        imageUrl: skillModuleData.imageUrl
                    };
                    if (skillModuleData.userSkillRoleInfo) {
                        var skillPermissionIds = skillModuleData.userSkillRoleInfo.permissions.map(function (p) {
                            return p.permissionId;
                        });
                        me.props.user.setSubjectLevelPermissions(skillPermissionIds);
                    }
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        skillId: skillModuleData.skillId,
                        activities: activities,
                        moduleData: moduleData,
                        programId: skillModuleData.programId,
                        skill: new Skilltron.model.Skill(skillDetail),
                        isNeedFullScreen: Heuristix.support.isMobilePhone() || Heuristix.support.isTablet()
                    }, function () {
                        if (Skilltron.app.AppHelper.isInApiMode()) {
                            if (window.postMessage) {
                                window.postMessage("activityUILoaded", "*");
                            }
                            if (me.props.activityIdToTrigger) {
                                me.openActivityFromUrl(me.props.activityIdToTrigger);
                            }
                        } else {
                            if (this.state.moduleData.isClassRoomModule()) {
                                me.getClassRoomParticipants();
                            } else {
                                var launchingActivityId = moduleData.getLaunchingActivityId();
                                if (launchingActivityId > 0) {
                                    if(me.props.isHostedModule){
                                        Skilltron.app.AppHelper.navigateToUrl("/module/mooc/{0}/{1}".format(me.props.moduleId, launchingActivityId), true);
                                    }
                                    else{
                                        Skilltron.app.AppHelper.navigateToUrl("/module/{0}/{1}".format(me.props.moduleId, launchingActivityId), true);
                                    }
                                }
                            }
                        }

                        setTimeout(function () {
                            if (me.state.isNeedFullScreen) {
                                me.setState({
                                    isLeftPaneCollapsed: true
                                });
                            }
                        }, 800);
                        if (me.refs.containerElement) {
                            var ctr = ReactDOM.findDOMNode(me.refs.containerElement);
                            if (ctr) {
                                ctr.addEventListener("scroll", me.handleScrollOnMobileUI);
                            }
                        }
                    });
                }
            }
        });
        getModulesOperation.submitRequest();
    },


    handleErrors: function (errorData) {
        var me = this;
        switch (errorData.errorCode) {
            case Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.NOT_ACCESSIBLE:
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("skillDetailedView.activitiesView.accessabilityNoPermission"),
                    okButtonClickHandler: function () {
                        var homeUrl = me.props.user.getStartPageForUser(me.props.userContext, false);
                        Skilltron.app.AppHelper.navigateToUrl(homeUrl);
                    }
                });
                break;
            case Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.NOT_ENROLLED:
                var moduleData = new Skilltron.model.skill.LearnerSkillModule(errorData.moduleData);
                me.setState({
                    skillId: moduleData.skillId
                }, function () {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: (
                            <SkilltronUI.util.LocalizedOverlay
                                ctrCls={"module-detail-overlay skill-explore-module-detail"}>
                                <SkilltronUI.view.exploration.ModuleExplorationDetailedView
                                    moduleData={moduleData}
                                    onEnrolled={this.onModuleEnroll}
                                    isExploreView={false}
                                    onPopupclose={me.goUpToSkillDetailedView}
                                    user={me.props.user}/>
                            </SkilltronUI.util.LocalizedOverlay>
                        )
                    });
                });

                break;
            case Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.WAIT_LISTED_ENROLLMENT:
                var moduleData = new Skilltron.model.skill.LearnerSkillModule(errorData.moduleData);
                me.setState({
                    skillId: moduleData.skillId
                }, function () {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: (
                            <SkilltronUI.util.LocalizedOverlay
                                ctrCls={"module-detail-overlay skill-explore-module-detail"}>
                                <SkilltronUI.view.exploration.ModuleExplorationDetailedView
                                    moduleData={moduleData}
                                    onEnrolled={this.onModuleEnroll}
                                    isExploreView={false}
                                    onPopupclose={me.goUpToSkillDetailedView}
                                    user={me.props.user}/>
                            </SkilltronUI.util.LocalizedOverlay>
                        )
                    });
                });
                break;
            case Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.PRE_REQUISITES_PENDING:
                var moduleNames = errorData.prerequisiteModules.map(function (module) {
                    return module.name;
                });
                me.setState({
                    skillId: errorData.skillId
                }, Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("skillDetailedView.activitiesView.prerequisiteInformation").format(moduleNames.join(", "), moduleNames[0]),
                    okButtonClickHandler: function () {
                        var moduleToLoad = errorData.prerequisiteModules[0].moduleId;
                        Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(moduleToLoad));
                    }
                }));
                break;
            case Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.OVER_DUE_ERROR:
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("skillDetailedView.activitiesView.dueLockMessage").format(moment(errorData.dueDate).format("MMM Do, YYYY [at] hh:mm A")),
                    okButtonClickHandler: function () {
                        window.history.back();
                    }
                });

                break;
        }
    },

    onModuleEnroll: function (module) {
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.FORCE_RENDER, true);
        Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(module.moduleId));
    },

    componentWillReceiveProps: function (nextProps) {
        var needForceRender = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.FORCE_RENDER);
        if (nextProps.moduleId && (needForceRender || nextProps.moduleId !== this.props.moduleId)) {
            this.getModuleDetailWithActivities(nextProps.moduleId);
        }
        if (nextProps.activityIdToTrigger) {
            if (this.state.selectedActivity !== null && this.isLearner()) {
                if (nextProps.activityIdToTrigger !== this.state.selectedActivity.activityId) {
                    this.proceedToCloseActivity(this.state.selectedActivity, function () {
                        this.openActivityFromUrl(nextProps.activityIdToTrigger);
                    });
                }
            } else if (this.props.activityIdToTrigger) {
                if (this.props.activityIdToTrigger !== nextProps.activityIdToTrigger) {
                    this.openActivityFromUrl(nextProps.activityIdToTrigger);
                }
            } else {
                this.openActivityFromUrl(nextProps.activityIdToTrigger);
            }
        } else {
            if (this.state.selectedActivity !== null) { // if user opened activity and updated props do not contain activity id then take user back to activity listing
                this.backToListing();
            }
        }
    },

    onTypeFormSubmit: function () {
        var moduleData = this.state.moduleData;
        var audienceMeta = {};
        if (moduleData.audienceMeta) {
            audienceMeta = JSON.parse(moduleData.audienceMeta);
            audienceMeta.webhookResponse = "submitted";
        } else {
            audienceMeta.webhookResponse = "submitted";
        }
        moduleData.audienceMeta = JSON.stringify(audienceMeta);
        this.setState({
            moduleData: moduleData
        }, this.closeSurveyForm);
    },

    componentDidUpdate: function () {
        /*var isActivityShown = this.state.viewState != 1 && this.state.clickedElementPosition != 0;
         if (isActivityShown) {
         var listing = this.refs.listing.children;
         var elementPosition = this.state.clickedElementPosition;
         var container = this.refs.containerElement;
         var me = this;
         console.log(listing);
         setTimeout(function () {
         //container.scrollTop = element.parentElement.children[elementPosition].offsetTop;
         me.setState({
         clickedElementPosition: 0
         });
         }, 800);

         }*/
    },

    showFetchingMessage: function () {
        var infoFetchMessage = S.getLocaleText("skillDetailedView.activitiesView.emptyMessage"),
            listFetchMessage = S.getLocaleText("skillDetailedView.activitiesView.emptyMessage");

        return (
            <div className="row v-span-viewport-below-top-bar activities-view">
                <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 col-md-4 skill-detail-container"
                                                iconCls="icon-modules"
                                                displayMsg={infoFetchMessage}
                                                displayAddBtn={false}/>
                <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 col-md-8 activity-right-pane"
                                                iconCls="icon-activities"
                                                displayMsg={listFetchMessage}
                                                displayAddBtn={false}/>
            </div>);
    },

    showEmptyData: function () {
        var toRender, backBtnCls = (Skilltron.model.User.isLearner(this.props.userContext)) ? "learner-back" : "";
        if (this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER) {
            if (this.state.viewState === 1) {
                toRender = (
                    <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 module-detail-empty-view"
                                                    iconCls="icon-modules"
                                                    displayType={S.getLocaleText("common.activities")}
                                                    displayAddBtn={this.props.user.canAddSelfPacedModules()}
                                                    onAdd={this.enterActivityTypeSelection}/>);
            } else if (this.state.viewState === 2) {
                toRender = <SkilltronUI.view.module.ActivityTypeSelector ctrCls="col-xs-12 full-height type-selector"
                                                                         user={this.props.user}
                                                                         userContext={this.props.userContext}
                                                                         onSelect={this.enterActivityAddition}
                                                                         onCancel={this.backToListing}/>;
            } else if (this.state.viewState === 3) {
                toRender = this.showActivityCreationScreen();
            }
        } else {
            toRender = (
                <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 module-detail-empty-view"
                                                iconCls="icon-modules"
                                                displayMsg={S.getLocaleText("moduleDetailedView.listing.noActivitiesAvailable")}
                                                displayAddBtn={false}/>);
        }

        return (
            <div className="v-span-viewport-below-top-bar position-relative">
                <AppButton buttonCls={"hierarchy-back-button " + backBtnCls} buttonIconCls="icon-back"
                           clickHandler={this.goUpToSkillDetailedView}/>
                {toRender}
            </div>);
    },

    showData: function () {
        var leftPane = this.renderLeftPaneContent(), moduleTypeCls = "",
            backBtnCls = (Skilltron.model.User.isLearner(this.props.userContext)) ? "learner-back" : "";
        var rightPaneContent = "";
        if (this.state.viewState === 1) {
            if (this.state.moduleData.moduleType === 4) {
                moduleTypeCls = "class-room";
                rightPaneContent = this.renderClassRoomActivities();
            } else {
                rightPaneContent = this.renderActivityList();
            }
        } else if (this.state.viewState === 2) {
            rightPaneContent = (
                <SkilltronUI.view.module.ActivityTypeSelector key="item-5"
                                                              ctrCls="col-xs-12 full-height type-selector"
                                                              user={this.props.user}
                                                              userContext={this.props.userContext}
                                                              onSelect={this.enterActivityAddition}
                                                              onCancel={this.backToListing}/>);
        } else if (this.state.viewState === 3) {
            rightPaneContent = this.showActivityCreationScreen();
        } else if (this.state.viewState === 4) {
            rightPaneContent = (
                <SkilltronUI.view.module.SelfPacedModulePublishing key="item-7"
                                                                   ctrCls="col-xs-12 full-height"
                                                                   moduleToPublish={this.state.moduleData}
                                                                   viewMode={this.state.publishScreenMode}
                                                                   user={this.props.user}
                                                                   onCancel={this.backToListing}
                                                                   onPublish={this.markModuleAsPublished}/>);
        } else if (this.state.viewState === 5) {
            var key = "activity-view-{0}".format(this.state.selectedActivity.activityId);
            rightPaneContent = (
                <div className="col-xs-12 activity-detail-container" key={key}>
                    <SkilltronUI.view.ActivityViewHelper ctrCls="full-height" onDone={this.onDoneActivity}
                                                         saveAnalytics={this.saveAnalytics}
                                                         user={this.props.user}
                                                         defaultToAnalyticsMode={this.state.defaultToAnalyticsMode}
                                                         onCancel={this.backToListing}
                                                         subjectId={this.state.moduleData.skillId}
                                                         activityData={this.state.selectedActivity}
                                                         userContext={this.props.userContext}/>
                </div>);
        } else if (this.state.viewState === 6) {
            rightPaneContent = (<SkilltronUI.util.UserProfileDocumentViewer closeHandler={this.closeUserProfile}
                                                                            ctrCls={"user-profile-doc-container"}
                                                                            documentLink={this.state.profileDocumentLink}/>);
        }

        var ctrCls = "row v-span-viewport-below-top-bar skill-details activities-view";
        if (this.state.isLeftPaneCollapsed) {
            ctrCls += " collapsed";
        }
        if (this.state.isNeedFullScreen) {
            ctrCls += " floating-sidepanel";
        }
        var pageContent = <div className={"col-xs-12 col-md-8 activity-right-pane " + moduleTypeCls}>
            {this.showCertificateDownloadingPanel()}
            {this.renderSurveyDetailPanel()}
            {rightPaneContent}
            {this.renderTypeFormEmbedWidget()}
        </div>;
        return (
            <div className={ctrCls}>
                <AppButton buttonCls={"hierarchy-back-button " + backBtnCls} buttonIconCls="icon-back"
                           clickHandler={this.goUpToSkillDetailedView}/>
                {leftPane}
                {pageContent}
                {this.showUnEnrollConfirmation()}
                {this.renderSessionsPopup()}
            </div>);
    },

    renderTypeFormEmbedWidget: function () {
        var toRender = "";
        if (this.canRenderSurvey()) {
            var moduleData = new Skilltron.model.skill.ClassRoomModule(this.state.moduleData);
            toRender = <TypeformEmbed
                popup
                autoOpen={false}
                url={moduleData.previewUrl}
                hideHeaders
                hideFooter
                ref={"typeformEmbed"}
                style={{top: 100}}
                onSubmit={this.onTypeFormSubmit}
            />
        }
        return toRender;
    },

    showUnEnrollConfirmation: function () {
        var toRender = "";
        if (this.state.showUnEnrollConfirmation) {
            toRender = (<SkilltronUI.util.LocalizedOverlay key={new Date().valueOf()}
                                                           ctrCls={""}>
                <div className={"alert-section"}>
                    <div className={"heading"}>
                        {"Are you sure to un-enroll from batch?"}
                    </div>
                    <div className={"buttons-ctr"}>
                        <AppButton buttonCls="action"
                                   buttonLabel={"Yes"}
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.proceedUnEnroll}/>
                        <AppButton buttonCls="secondary-button"
                                   buttonLabel={"No"}
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.hideUnEnrollConfirmation}/>
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    proceedUnEnroll: function () {
        this.hideUnEnrollConfirmation();
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillsView.listing.unEnrollingLoadingMask")});
        var audienceDetail = {moduleId: this.props.moduleId, participantId: this.props.user.userId};
        var unEnrollFromBatch = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/module/unEnrollLearner?isHostedModule=${this.state.moduleData.isHostedModule}`),
            parameterString: JSON.stringify(audienceDetail),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.goUpToSkillDetailedView();
            }
        });
        unEnrollFromBatch.submitRequest();
    },

    renderLeftPaneContent: function () {
        var moduleCard = "", activityList = "", moduleTypeCls = "", classRoomParticipants = "", fixedTopbar = "",
            skillPanel = "";
        var opacityStyle = {
            opacity: this.state.fixedTopBarOpacity
        };
        if (this.state.skill !== null) {
            fixedTopbar = (
                <div className="col-xs-12 col-sm-4 skill-name-fixed-top-bar" style={opacityStyle}>
                    <AppIcon ctrCls="module-type-icon" iconCls="icon-self-paced"/>
                    <div className="skill-name">{this.state.moduleData.name}</div>
                    <div className="activity-list-header text-uppercase">{S.getLocaleText("common.activities")}</div>
                </div>);
            if (this.state.moduleData !== null) {
                var isClassRoomModule = this.state.moduleData.isClassRoomModule();
                if (isClassRoomModule) {
                    moduleTypeCls = "class-room";
                }
                if (this.state.viewState !== 1 && this.state.viewState !== 6) {
                    if (isClassRoomModule) {
                        activityList = this.renderClassRoomActivities();
                    } else {
                        activityList = this.renderActivityList();
                    }
                } else {
                    if (isClassRoomModule) {
                        if (this.state.batchParticipants.length > 0) {
                            classRoomParticipants = this.renderParticipantsList();
                        }
                    }
                }
                moduleCard = (<SkilltronUI.view.skilldetail.ModuleRenderHelper editable={false}
                                                                               skillId={this.props.skillId}
                                                                               user={this.props.user}
                                                                               selectable={false}
                                                                               unEnrollFromBatch={this.unEnrollFromBatch}
                                                                               showAvailableBatches={this.showAvailableBatches}
                                                                               showSessionDetails={this.showSessionsPopup}
                                                                               userContext={this.props.userContext}
                                                                               moduleData={this.state.moduleData}/>);
            }

            var collarIconCls = this.state.isLeftPaneCollapsed ? "right-pointing" : "left-pointing";
            skillPanel = (
                <div className={"col-xs-8 col-md-4 skill-detail-container " + moduleTypeCls}>
                    <AppButton buttonCls={"collapsable-collar " + collarIconCls} buttonIconCls="icon-next"
                               clickHandler={this.toggleLeftPane}/>
                    <div className="scroll-cover" ref="containerElement">
                        {fixedTopbar}
                        <div className="user-mapping-container skill-tab-container modules-list-container">
                            {moduleCard}
                            <hr/>
                            {activityList}
                        </div>
                        {classRoomParticipants}
                    </div>
                </div>);
            /*  skillPanel = (
                  <div className="col-xs-8 col-md-4 skill-detail-container ">
                      <AppButton buttonCls={"collapsable-collar " + collarIconCls} buttonIconCls="icon-next"
                                 clickHandler={this.toggleLeftPane}/>
                      <div className="scroll-cover" ref="containerElement">
                          {fixedTopbar}
                          <div className="skill-details">
                              <img className="skill-image" src={this.state.skill.getPosterImage()}/>
                              <div className="skill-name text-uppercase">
                                  {this.state.skill.name}
                              </div>
                          </div>
                          <div className="user-mapping-container skill-tab-container modules-list-container">
                              {moduleCard}
                              {activityList}
                          </div>
                      </div>
                  </div>);*/
        } else {
            skillPanel = <SkilltronUI.util.EmptyDataView ctrCls="col-xs-8 col-md-4 skill-detail-container"
                                                         iconCls="icon-modules"
                                                         displayMsg={S.getLocaleText("skillDetailedView.activitiesView.emptyMessage")}
                                                         displayAddBtn={false}/>;
        }
        return skillPanel;
    },

    getClassRoomParticipants: function () {
        var me = this;
        var getClassRoomParticipantsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getClassRoomParticipantsList/{0}?batchId={1}".format(this.state.moduleData.moduleId, this.state.moduleData.batchInfo.batchId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var result = JSON.parse(data);
                me.setState({
                    batchParticipants: result.participants,
                    batchInstructros: result.instructors
                }, function () {
                    me.getClassRoomBatches();
                });
            }
        });
        getClassRoomParticipantsOperation.submitRequest();
    },

    showAvailableBatches: function () {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay skill-explore-module-detail"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={this.state.moduleData}
                                                                                isExploreView={false}
                                                                                onEnrolled={this.updateModuleState}
                                                                                user={this.props.user}/>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    updateModuleState: function (moduleData) {
        this.setState({
            moduleData: moduleData
        });
    },

    unEnrollFromBatch: function () {
        this.setState({
            showUnEnrollConfirmation: true
        });
    },

    hideUnEnrollConfirmation: function () {
        this.setState({
            showUnEnrollConfirmation: false
        });
    },

    hideBatchList: function () {
        this.setState({
            showBatchChange: false
        });
    },

    getClassRoomBatches: function () {
        var me = this;
        var getModuleBatchesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleBatchesAndDetail/{0}".format(this.state.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var batches = JSON.parse(data), moduleBatches = [];
                batches.forEach(function (batch) {
                    var batchRecord = new Skilltron.model.skill.ModuleBatch(batch);
                    batchRecord.batchInstructors = batch.batchInstructors;
                    moduleBatches.push(batchRecord);
                });
                var moduleData = me.state.moduleData;
                moduleData.moduleBatches = moduleBatches;
                me.setState({
                    classroomBatches: moduleBatches,
                    moduleData: moduleData
                });
            }
        });
        getModuleBatchesOperation.submitRequest();
    },

    renderParticipantsList: function () {
        var skillRoleNames = ["Learner", "Instructor"];
        var instructors = [];
        this.state.batchInstructros.forEach(function (instructor) {
            instructor.roleName = "Instructor";
        });
        var users = this.state.batchParticipants.concat(this.state.batchInstructros);
        return <SkilltronUI.util.CategorizedUserListingWidget userList={users}
                                                              ctrlCls={"classroom-users"}
                                                              categories={skillRoleNames}
                                                              categoryName="roleName"
                                                              isTabsExpanded={true}
                                                              canSelectUser={true}
                                                              userSelectHandler={this.showUserProfile}
                                                              user={this.props.user}
                                                              userContext={this.props.userContext}/>;
    },

    showUserProfile: function (user) {
        if (user.profileDocumentLink) {
            var isFileUrl = Skilltron.app.SimpleFileHelper.isFileUrl(user.profileUrl);
            if (!isFileUrl) {
                window.open(user.profileUrl);
            } else {
                this.setState({
                    profileDocumentLink: user.profileDocumentLink,
                    viewState: 6
                });
            }
        } else if (this.state.profileDocumentLink) {
            this.setState({
                profileDocumentLink: "",
                viewState: 1
            });
        }
    },

    closeUserProfile: function () {
        this.setState({
            profileDocumentLink: "",
            viewState: 1
        });
    },

    canRenderSurvey: function () {
        var canRenderSurvey = false;
        var isPresent = false;
        if (this.state.moduleData.participationLog) {
            var participationLog = JSON.parse(this.state.moduleData.participationLog);
            if (participationLog.sessionParticipationLog && participationLog.sessionParticipationLog.length > 0) {
                var presentSessions = participationLog.sessionParticipationLog.filter(function (log) {
                    return log.attendance === 0;
                });
                isPresent = (presentSessions.length > 0);
            } else {
                isPresent = (participationLog.attendance === 0);
            }
        }
        var metaInformation = this.state.moduleData.metaInformation;
        var isSurveyAvailable = false;
        if (metaInformation) {
            var metaInfo = JSON.parse(metaInformation);
            isSurveyAvailable = (typeof metaInfo.surveyId !== "undefined" && metaInfo.surveyId !== "" && metaInfo.surveyId !== null);
        }


        if (this.state.viewState === 1 && isSurveyAvailable && ((this.state.moduleData.isClassRoomModule() && this.state.moduleData.batchInfo && this.state.moduleData.batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED && isPresent) || (this.state.moduleData.isSelfPaced() && (this.state.moduleData.isModuleCompleted() || this.state.canShowSurvey)))) {
            if (this.state.moduleData.audienceMeta === "" || (this.state.moduleData.audienceMeta !== "" && !this.state.moduleData.isSurveyTaken())) {
                canRenderSurvey = true;
            }
        }
        return canRenderSurvey;
    },

    renderSurveyDetailPanel: function () {
        if (this.state.selectedActivity) {
            return "";
        }
        var surveyPanel = "";
        if (this.canRenderSurvey()) {
            var headingMessage = this.state.moduleData.isSelfPaced() ? S.getLocaleText("moduleDetailedView.listing.selfpacedsurveyHeading") : S.getLocaleText("moduleDetailedView.listing.classroomsurveyHeading");
            surveyPanel = <div className={"survey-panel"}>
                <div className={"survey-heading"}>
                    {headingMessage}
                </div>
                <div className={"survey-launch-btns"}>
                    <AppButton buttonCls="close-alert-button"
                               buttonIconCls="" buttonLabel={"Take now"}
                               clickHandler={this.showSurveyForm}/>
                </div>
            </div>;
        }
        return surveyPanel;
    },

    setCanShowSurvey: function () {
        var canShowSurvey = false;
        var activities = this.state.activities;
        var mandatoryActivities = activities.filter(function (activity) {
            return activity.isMandatory;
        });
        if (mandatoryActivities.length > 0) {
            var completedMandatoryActivities = mandatoryActivities.filter(function (mandatoryActivity) {
                return mandatoryActivity.isCompleted;
            });
            canShowSurvey = completedMandatoryActivities.length === mandatoryActivities.length;
        } else {
            var completedActivities = activities.filter(function (mandatoryActivity) {
                return mandatoryActivity.isCompleted;
            });
            canShowSurvey = completedActivities.length === activities.length;
        }
        this.setState({
            canShowSurvey: canShowSurvey
        });
    },

    showCertificateDownloadingPanel: function () {
        if (this.state.selectedActivity) {
            return "";
        }
        var certificateDownloadBtn = "";
        var metaInformation = this.state.moduleData.metaInformation;
        var isSurveyAvailable = false, gradedAllAssessments = true;
        if (metaInformation) {
            var metaInfo = JSON.parse(metaInformation);
            isSurveyAvailable = (typeof metaInfo.surveyId !== "undefined" && metaInfo.surveyId !== "" && metaInfo.surveyId !== null);
        }

        var isPresent = false;
        if (this.state.moduleData.participationLog) {
            var participationLog = JSON.parse(this.state.moduleData.participationLog);
            if (participationLog.sessionParticipationLog && participationLog.sessionParticipationLog.length > 0) {
                var presentSessions = participationLog.sessionParticipationLog.filter(function (log) {
                    return log.attendance === 0;
                });
                isPresent = (presentSessions.length > 0);
            } else {
                isPresent = (participationLog.attendance === 0);
            }
        }


        var isTemplatesConfigured = false;
        var certificatePreference = this.props.user.getModuleCertificateConfiguration();
        if (this.state.moduleData.isClassRoomModule()) {
            var classRoomCertificate = certificatePreference.find(function (certificate) {
                return certificate.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
            });
            isTemplatesConfigured = classRoomCertificate && classRoomCertificate.preferredCertificateDesignIds.length > 0;
        } else if (this.state.moduleData.isSelfPaced()) {
            var selfPacedCertificate = certificatePreference.find(function (certificate) {
                return certificate.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED;
            });
            isTemplatesConfigured = selfPacedCertificate && selfPacedCertificate.preferredCertificateDesignIds.length > 0;
            gradedAllAssessments = this.checkAllAssessmentsGraded();
        }

        if ((this.state.moduleData.isClassRoomModule() && this.state.moduleData.batchInfo
                && this.state.moduleData.batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED
                && isPresent && (this.state.moduleData.isCertificateAvailable && isTemplatesConfigured))
            || this.state.moduleData.isSelfPaced() && ((this.state.moduleData.isModuleCompleted()
                || this.state.canShowSurvey) && (this.state.moduleData.isCertificateAvailable && isTemplatesConfigured
                && gradedAllAssessments))) {
            var headingMessage = this.state.moduleData.isSelfPaced() ? S.getLocaleText("moduleDetailedView.listing.certificateSelfPacedHeading") : S.getLocaleText("moduleDetailedView.listing.certificateClassroomHeading");
            if (isSurveyAvailable) {
                if (this.state.moduleData.audienceMeta !== "" && this.state.moduleData.isSurveyTaken()) {
                    certificateDownloadBtn = <div className={"survey-panel"}>
                        <div className={"survey-launch-btns"}>
                            <div className={"survey-heading"}>
                                {headingMessage}
                            </div>
                            <AppButton buttonCls="close-alert-button"
                                       buttonIconCls="" buttonLabel={"common.downloadCertificate"}
                                       clickHandler={downloadCertificate.bind(this, this.state.moduleData.moduleId)}/>
                        </div>
                    </div>;
                }
            } else {
                certificateDownloadBtn = <div className={"survey-panel"}>
                    <div className={"survey-launch-btns"}>
                        <div className={"survey-heading"}>
                            {headingMessage}
                        </div>
                        <AppButton buttonCls="close-alert-button"
                                   buttonIconCls="" buttonLabel={"common.downloadCertificate"}
                                   clickHandler={downloadCertificate.bind(this, this.state.moduleData.moduleId)}/>
                    </div>
                </div>;
            }
        }
        return certificateDownloadBtn;
    },

    checkAllAssessmentsGraded: function () {
        var isGraded = true, activities = this.state.activities;
        var assessmentRecords = activities.filter(function (activity) {
            return activity.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT;
        });
        if (assessmentRecords.length > 0) {
            var gradedAssessments = assessmentRecords.filter(function (assessment) {
                return assessment.isGraded;
            });
            isGraded = (gradedAssessments.length === assessmentRecords.length);
        }
        return isGraded;
    },

    showSurveyForm: function () {
        var typeFormRef = this.refs.typeformEmbed;
        typeFormRef.typeform.open();
    },

    closeSurveyForm: function () {
        var typeFormRef = this.refs.typeformEmbed;
        typeFormRef.typeform.close();
    },

    renderClassRoomActivities: function () {
        if (this.state.activities.length > 0) {
            var isActivityShown = this.state.viewState !== 1;
            var isPresent = false;
            if (this.state.moduleData.participationLog) {
                var participationLog = JSON.parse(this.state.moduleData.participationLog);
                if (participationLog.sessionParticipationLog && participationLog.sessionParticipationLog.length > 0) {
                    var presentSessions = participationLog.sessionParticipationLog.filter(function (log) {
                        return log.attendance === 0;
                    });
                    isPresent = (presentSessions.length > 0);
                } else {
                    isPresent = (participationLog.attendance === 0);
                }
            }
            var conciseCls = isActivityShown ? "concise-view-container" : "";
            var isSurveyAvailable = this.canRenderSurvey();
            conciseCls = (isSurveyAvailable) ? conciseCls + " with-survey" : conciseCls;

            var preModuleActivities = this.renderModuleSections(Skilltron.model.Activity.ActivityMappingTypes.PRE_MODULE),
                trainingMaterials = "", postModuleActivities = "";
            if (this.state.moduleData.batchInfo && this.state.moduleData.batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED && isPresent) {
                trainingMaterials = this.renderModuleSections(Skilltron.model.Activity.ActivityMappingTypes.TRAINING_MATERIAL);
                postModuleActivities = this.renderModuleSections(Skilltron.model.Activity.ActivityMappingTypes.POST_MODULE);
            }
            return (
                <div key="item-3"
                     className={"col-xs-12 activities-list-container classroom-activity-list " + conciseCls}>
                    {preModuleActivities}
                    {trainingMaterials}
                    {postModuleActivities}
                </div>);
        } else {
            return (<SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 module-detail-empty-view"
                                                    iconCls="icon-modules"
                                                    displayType={S.getLocaleText("common.activities")}/>);
        }
    },

    renderActivityList: function () {
        var isSkillMaster = this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER,
            canEdit = isSkillMaster && this.state.moduleData.isDraft() && this.props.user.canAddSelfPacedModules(),
            isReopened = this.state.moduleData.isInReOpenedState(),
            isActivityShown = this.state.viewState !== 1;
        if (this.state.activities.length === 0) {
            if (this.state.viewState === 1) {
                return (
                    <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 module-detail-empty-view"
                                                    iconCls="icon-activities"
                                                    displayType={S.getLocaleText("common.activities")}
                                                    displayAddBtn={canEdit}
                                                    onAdd={this.enterActivityTypeSelection}/>);
            } else {
                return "";
            }
        }

        var activityListing = [], count = this.state.activities.length, totalDuration = 0;

        this.state.activities.forEach(function (activityData, i) {
            var key = "activity-{0}".format(activityData.activityId);
            var selected = (this.state.selectedActivity !== null && (this.state.selectedActivity.activityId === activityData.activityId));
            var isConciseView = Heuristix.support.isMobilePhone() || isActivityShown;
            if (isSkillMaster) {
                activityListing.push(
                    <SkilltronUI.view.module.ActivityItemDisplay key={key} 
                                                                 user={this.props.user}
                                                                 editable={canEdit}
                                                                 index={i + 1}
                                                                 isReopened={isReopened}
                                                                 activityData={activityData}
                                                                 onBack={this.backToListing}
                                                                 isSelected={selected}
                                                                 isConciseView={isConciseView}
                                                                 onActivitySelection={this.openActivityDetail}
                                                                 onDeleteActivity={this.removeActivityFromList}/>
                );
            } else {
                var canAccess = this.state.moduleData.canLearnerAccessActivity(i + 1, activityData, this.state.activities);
                activityListing.push(
                    <SkilltronUI.view.module.LearnerActivityItemDisplay canAccess={canAccess} key={key}
                                                                        isSelected={selected}
                                                                        isConciseView={isConciseView}
                                                                        onActivitySelection={this.openActivityForLearner}
                                                                        activityData={activityData}/>
                );
            }
            totalDuration += activityData.getAssessedDuration(this.props.userContext);
        }, this);

        var isSurveyAvailable = this.canRenderSurvey();
        var conciseCls = isActivityShown ? "concise-view-container" : "";
        conciseCls = (isSurveyAvailable) ? conciseCls + " with-survey" : conciseCls;
        var headingText = "";
        if (isActivityShown) {
            headingText = S.getLocaleText("common.activities");
        } else if (this.state.isLeftPaneCollapsed) {
            headingText = S.getLocaleText("moduleDetailedView.listing.headingWithModuleName").format(this.state.moduleData.name);
        } else {
            headingText = S.getLocaleText("moduleDetailedView.listing.heading");
        }

        var activityListingContainer = "";
        if (isSkillMaster && this.props.user.canAddSelfPacedModules()) {
            var buttons = [];
            if (!isActivityShown) {
                if (this.state.moduleData.isDraft()) {
                    var publishMethod = this.enterPublishScreen;
                    var publishBtnTxt = S.getLocaleText("moduleDetailedView.proceedPublish");
                    if (this.state.moduleData.isInReOpenedState()) {
                        publishMethod = this.rePublishModule;
                        publishBtnTxt = S.getLocaleText("moduleDetailedView.proceedRepublish")
                    }
                    buttons.push(
                        <AppButton key={1}
                                   buttonLabel={S.getLocaleText("moduleDetailedView.addAnotherActivityButtonLabel")}
                                   buttonCls="pull-left"
                                   buttonIconCls="icon-add"
                                   clickHandler={this.enterActivityTypeSelection}/>);
                    buttons.push(
                        <AppButton key={2} buttonLabel={publishBtnTxt}
                                   buttonCls="action pull-right"
                                   buttonIconCls="icon-join"
                                   clickHandler={publishMethod} buttonData={1}/>);
                } else {
                    buttons.push(
                        <AppButton key={3} buttonLabel={S.getLocaleText("moduleDetailedView.editPublishSettings")}
                                   buttonCls="action"
                                   buttonIconCls="icon-settings"
                                   clickHandler={this.enterPublishScreen} buttonData={2}/>);
                    buttons.push(<AppButton key={5} buttonLabel={S.getLocaleText("skillDetailedView.addlearners")}
                                            buttonCls="action"
                                            buttonIconCls="icon-add2"
                                            clickHandler={this.enterPublishScreen} buttonData={3}/>);
                    buttons.push(<AppButton key={4} buttonLabel={S.getLocaleText("skillDetailedView.reopen")}
                                            buttonIconCls="icon-edit"
                                            clickHandler={this.triggerModuleReOpenConfirmation} buttonData={3}/>);
                }
            }

            var buttonCtr = "";
            if (buttons.length > 0) {
                buttonCtr = (
                    <div className="buttons-ctr hidden-xs text-center">
                        {buttons}
                        {this.checkAndDisplayModuleReopenConfirmation()}
                    </div>);
            }

            activityListingContainer = (
                <div key="item-2" className={"col-xs-12 activities-list-container editable " + conciseCls}>
                    <div className="activity-list-header text-uppercase">{headingText}</div>
                    <SkilltronUI.view.module.ActivityListing
                        uiStateId={this.state.programId + "-" + this.state.skillId + "-" + this.props.moduleId + "-" + conciseCls + "-" + "activities-list"}
                        ctrCls="activities-list" ref="listing"
                        activities={this.state.activities}
                        onQuestionMoveDown={this.moveActivityDown}
                        onQuestionMoveUp={this.moveActivityUp}
                        allowReordering={canEdit}>
                        {activityListing}
                    </SkilltronUI.view.module.ActivityListing>
                    {buttonCtr}
                </div>);
        } else {
            activityListingContainer = (
                <div key="item-3" className={"col-xs-12 activities-list-container " + conciseCls}>
                    <div className="activity-list-header text-uppercase">{headingText}</div>
                    <SkilltronUI.view.module.ActivityListing
                        uiStateId={this.state.programId + "-" + this.state.skillId + "-" + this.props.moduleId + "-" + conciseCls + "-" + "activities-list"}
                        ctrCls="activities-list" ref="listing"
                        activities={this.state.activities}
                        allowReordering={canEdit}>
                        {activityListing}
                    </SkilltronUI.view.module.ActivityListing>
                </div>);
        }
        return activityListingContainer;
    },

    renderModuleSections: function (mappingType) {
        var isActivityShown = this.state.viewState !== 1;
        var isConciseView = Heuristix.support.isMobilePhone() || isActivityShown;
        var conciseCls = isActivityShown ? "concise-view-container" : "";
        var activitiesList = this.getActivitiesUnderSection(mappingType);
        var sectionHeading = "";
        if (activitiesList.length > 0) {
            if (mappingType === Skilltron.model.Activity.ActivityMappingTypes.PRE_MODULE) {
                sectionHeading = "Pre-module activities";
            } else if (mappingType === Skilltron.model.Activity.ActivityMappingTypes.POST_MODULE) {
                sectionHeading = "Post-module activities";
            } else if (mappingType === Skilltron.model.Activity.ActivityMappingTypes.TRAINING_MATERIAL) {
                sectionHeading = "Training Material";
            }
            return (<div className="pre-module-container classroom-section">
                <div className="activity-list-header">{sectionHeading}</div>
                <SkilltronUI.view.module.ActivityListing
                    uiStateId={this.state.programId + "-" + this.state.skillId + "-" + this.props.moduleId + "-" + conciseCls + "-" + "activities-list"}
                    ctrCls="activities-list" ref="listing"
                    activities={this.state.activities}
                    onQuestionMoveDown={this.moveActivityDown}
                    onQuestionMoveUp={this.moveActivityUp}>
                    {activitiesList}
                </SkilltronUI.view.module.ActivityListing>
            </div>);
        } else {
            return "";
        }
    },

    getActivitiesUnderSection: function (mappingType) {
        var activitiesList = [], activities = [];
        var isActivityShown = this.state.viewState !== 1;
        var isConciseView = Heuristix.support.isMobilePhone() || isActivityShown;
        var conciseCls = isActivityShown ? "concise-view-container" : "";
        if (this.state.activities.length > 0) {
            activities = this.state.activities.filter(function (activity) {
                return (activity.mappingType === mappingType)
            });
            if (activities.length > 0) {
                activities.forEach(function (activityData, i) {
                    var key = "activity-{0}".format(activityData.activityId);
                    var selected = (this.state.selectedActivity !== null && (this.state.selectedActivity.activityId === activityData.activityId));
                    if (activityData.isActivityValid()) {
                        activitiesList.push(
                            <SkilltronUI.view.module.LearnerActivityItemDisplay key={key}
                                                                                isSelected={selected}
                                                                                isConciseView={isConciseView}
                                                                                onActivitySelection={this.openActivityForLearner}
                                                                                activityData={activityData}/>
                        );
                    }
                }, this);
            } else {
                var infoEmptyMessage = S.getLocaleText("skillDetailedView.creation.noActivities");
                activitiesList = <div className={"text-center empty-message"}>
                    {infoEmptyMessage}
                </div>;
            }
        }
        return activitiesList;
    },

    hideModuleReopenConfirmation: function (e) {
        e.stopPropagation();
        this.setState({
            showReopenConfirmationPopup: false
        });
    },

    proceedModuleReopen: function (e) {
        e.stopPropagation();
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.moduleReopenInProgress")});
        var moduleId = this.state.moduleData.moduleId;
        var me = this;
        var moduleData = this.state.moduleData;
        var deleteModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/reopen/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data);
                if (result) {
                    moduleData.setState(Skilltron.model.skill.SkillModule.States.REOPENED)
                    me.setState({
                        moduleData: moduleData
                    });
                }
            }
        });
        deleteModuleOperation.submitRequest();

        this.setState({
            showReopenConfirmationPopup: false
        }, function () {

        });
    },

    checkAndDisplayModuleReopenConfirmation: function () {
        if (!this.state.showReopenConfirmationPopup) {
            return "";
        }
        return (
            <SkilltronUI.util.LocalizedOverlay>
                <AppButton buttonCls="close-button" buttonIconCls="icon-close-delete"
                           clickHandler={this.hideModuleReopenConfirmation}/>
                <div className="module-buttons-container">
                    <div className="heading-text">
                        {S.getLocaleText("skillDetailedView.reopenModuleConfirmationText")}
                    </div>
                    <AppButton buttonLabel="common.yesButton" buttonCls="action text-uppercase"
                               buttonIconCls="icon-okay"
                               clickHandler={this.proceedModuleReopen}/>
                    <AppButton buttonLabel="common.noButton" buttonCls="secondary-button text-uppercase"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.hideModuleReopenConfirmation}/>
                </div>
            </SkilltronUI.util.LocalizedOverlay>);
    },

    triggerModuleReOpenConfirmation: function () {
        this.setState({
            showReopenConfirmationPopup: true
        });
    },

    goUpToSkillDetailedView: function () {
        if (this.isLearner()) {
            if (this.state.selectedActivity != null) { // if activity is opened then take back to activity listing
                this.stopTracking(S.getLocaleText("common.takingYouBack"), function () {
                    // activity listing screen
                    Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(this.props.moduleId), true);
                });
                return;
            } else {
                // skill detail page
                Skilltron.app.AppHelper.navigateToUrl("/skill/{0}/1/1".format(this.state.skillId), true);
                return;
            }
        } else {
            // skill lising screen
            Skilltron.app.AppHelper.navigateToUrl("/t/trainerskilldetailsview/{0}/modules".format(this.state.skillId), true);
        }
    },

    toggleLeftPane: function () {
        this.setState({
            isLeftPaneCollapsed: !this.state.isLeftPaneCollapsed
        });
    },

    /*backToSkills: function () {
     var landingUrl = this.props.user.getProgramLandingPageUrl(this.state.programId);
     Skilltron.app.AppHelper.navigateToUrl(landingUrl);
     },*/

    showActivityCreationScreen: function () {
        var activityOrderValues = this.state.activities.map(function (a) {
            return a.activityOrder
        });
        var maxActivityOrder = activityOrderValues.length > 0 ? Math.maxOfArray(activityOrderValues) : 0;
        var newActivity = new Skilltron.model.Activity({
            activityType: this.state.activityTypeForCreation,
            activityOrder: maxActivityOrder + 1
        });

        return <SkilltronUI.view.module.ActivityCreationHelper ctrCls="full-height" key="item-6"
                                                               moduleId={this.props.moduleId}
                                                               onDesignNow={this.addActivityToListAndOpen}
                                                               newActivity={newActivity} user={this.props.user}
                                                               onDesignLater={this.addActivityToList}
                                                               onCancel={this.backToListing}/>;
    },

    addActivityToListAndOpen: function (activityData) {
        this.addActivityToList(activityData, function () {
            this.openActivityDetail(activityData);
        });
    },

    addActivityToList: function (activityData, onUpdate) {
        onUpdate = onUpdate || Utils.emptyFn;

        var activities = this.state.activities;
        activities.push(activityData);
        this.setState({
            viewState: 1,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            activities: activities
        }, function () {
            onUpdate.call(this);
        });
    },

    removeActivityFromList: function (activityId) {
        var activities = this.state.activities;
        var removedActivity = activities.findAndRemove(function (a) {
            return a.activityId === activityId;
        });
        if (removedActivity) {
            this.setState({
                viewState: 1,
                activities: activities
            });
        }
    },

    enterActivityTypeSelection: function () {
        this.setState({
            viewState: 2
        });
    },

    enterActivityAddition: function (activityType) {
        this.setState({
            activityTypeForCreation: activityType,
            viewState: 3
        });
    },

    enterPublishScreen: function (e, mode) {
        this.setState({
            viewState: 4,
            publishScreenMode: mode
        });
    },

    rePublishModule: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("moduleDetailedView.modulepublish.republishing")});
        var republishModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/rePublish/{1}".format(this.props.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var moduleData = me.state.moduleData;
                var publishConfig = {
                    moduleDueDate: moduleData.moduleDueDate,
                    autoPublish: moduleData.autoPublish,
                    preRequisiteModules: moduleData.preRequisiteModules
                };
                me.markModuleAsPublished(publishConfig);
            }
        });
        republishModuleOperation.submitRequest();
    },

    backToListing: function () {
        this.setState({
            isNeedFullScreen: false,
            isLeftPaneCollapsed: (Heuristix.support.isMobilePhone() || Heuristix.support.isTablet()),
            selectedActivity: null,
            viewState: 1
        }, function () {
            Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(this.props.moduleId), true);
        });
    },

    saveAnalytics: function () {
        this.retrieveAndPersistAnalytics();
    },

    proceedToCloseActivity: function (activityInfo, callBack) {
        if (this.isLearner()) {
            this.stopTracking(S.getLocaleText("moduleDetailedView.listing.closingThisActivity"),
                function (savedActivityAnalyticsData) {
                    if (activityInfo) {
                        if (typeof activityInfo.isPassed !== "undefined") {
                            savedActivityAnalyticsData["isPassed"] = activityInfo.isPassed;
                        }
                    }
                    this.checkAndSetActivityProgressForLearner(savedActivityAnalyticsData, function () {
                        callBack.call(this);
                    });
                }
            );
        } else { // SkillMaster
            if (!this.state.moduleData.isDraft()) {
                this.backToListing();
            } else {
                var activities = this.state.activities;
                var activityToUpdate = activities.find(function (a) {
                    return a.activityId === this.state.selectedActivity.activityId;
                }, this);
                if (activityInfo) {
                    if (activityInfo.activityVolume)
                        activityToUpdate.setVolume(activityInfo.activityVolume);
                    if (activityInfo.metaInformation) {
                        activityToUpdate.setMetaInformation(activityInfo.metaInformation);
                    }
                    if (activityInfo.isMandatory) {
                        activityToUpdate.isMandatory = activityInfo.isMandatory;
                    }
                    // } else {
                    //     activityToUpdate.setVolume(activityVolume);
                }

                this.setState({
                    activities: activities
                }, function () {
                    this.backToListing();
                });
            }
        }
    },

    onDoneActivity: function (activityInfo) {
        this.proceedToCloseActivity(activityInfo, this.learnerCallBackOnActivityClose);
    },

    learnerCallBackOnActivityClose: function () {
        if (this.props.user.isK12Segment() || this.state.moduleData.isClassRoomModule()) {
            this.backToListing();
            return;
        }
        var unfinishedNextActivity = this.getNextUnfinishedActivity();
        if (unfinishedNextActivity) {
            this.openActivityDetail(unfinishedNextActivity, false);
        } else {
            this.backToListing();
        }
    },

    getNextUnfinishedActivity: function () {
        var activities = this.state.activities;
        var currentActivityIndex = activities.findIndex(function (a) {
            return a.activityId === this.state.selectedActivity.activityId;
        }, this);

        var unfinishedNextActivity = activities.find(function (activity, activityIndex) {
            return ((this.state.selectedActivity.isCompleted) && (!activity.isCompleted));
        }, this);
        if (unfinishedNextActivity) {
            var nextActivityIndex = activities.findIndex(function (a) {
                return a.activityId === unfinishedNextActivity.activityId;
            }, this);
            if (nextActivityIndex < currentActivityIndex) {
                return null;
            } else {
                return unfinishedNextActivity.isMandatory ? unfinishedNextActivity : null;
            }
        } else {
            return null;
        }
    },

    checkAndSetActivityProgressForLearner: function (activityProgress, onReady) {
        // If the current activity was completed just now, indicate such on UI
        if (!this.state.selectedActivity.isCompleted) {
            if (activityProgress.analyticsId && activityProgress.markComplete === true && !activityProgress.isXAPI) {
                if (this.state.selectedActivity.isQuiz()) {
                    if (activityProgress.isPassed) {
                        this.state.selectedActivity.setCompleted();
                    } else {
                        this.state.selectedActivity.setInProgress();
                    }
                } else {
                    this.state.selectedActivity.setCompleted();
                }
            } else {
                this.state.selectedActivity.setInProgress();
            }
        }
        this.setState({
            activities: this.state.activities
        }, function () {
            onReady.call(this);
            this.setCanShowSurvey();
        });
    },

    markModuleAsPublished: function (publishedConfiguration) {
        var publishedModule = this.state.moduleData;
        publishedModule.markPublished(publishedConfiguration);
        this.setState({
            moduleData: publishedModule,
            viewState: 1
        });
    },

    moveActivityDown: function (fromPosition, toPosition) { // fromPosition is lesser than toPosition
        var activities = this.state.activities.map(function (activity) {
            return activity;
        });

        var removedElements = activities.splice(fromPosition, toPosition - fromPosition);
        activities.insertArrayAt(fromPosition - 1, removedElements);
        this.updateActivityOrder(activities);
    },

    moveActivityUp: function (fromPosition, toPosition) { // fromPosition is greater than toPosition
        var activities = this.state.activities.map(function (activity) {
            return activity;
        });

        var removedElements = activities.splice(toPosition - 1, fromPosition - toPosition);
        activities.insertArrayAt(toPosition, removedElements);
        this.updateActivityOrder(activities);
    },

    updateActivityOrder: function (activities) {
        var dataToSave = [];
        activities.forEach(function (activity, index) {
            var orderIndex = index + 1;
            dataToSave.push({
                activityId: activity.activityId,
                activityOrder: orderIndex
            });
            activity.activityOrder = orderIndex;
        });

        this.setState({
            activities: activities
        });

        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.updateActivityOrderingInProgress")});
        var saveActivityOrder = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/updateActivityOrdering/{1}".format(this.props.moduleId)),
            parameterString: JSON.stringify(dataToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        saveActivityOrder.submitRequest();
    },

    openActivityDetail: function (activityToOpen, defaultToAnalyticsMode) {
        this.setState({
            defaultToAnalyticsMode: defaultToAnalyticsMode
        }, function () {
            // navigating to activity url
            if(this.props.isHostedModule){
                Skilltron.app.AppHelper.navigateToUrl("/module/mooc/{0}/{1}".format(this.props.moduleId, activityToOpen.activityId), true);
            }
            else{
                Skilltron.app.AppHelper.navigateToUrl("/module/{0}/{1}".format(this.props.moduleId, activityToOpen.activityId), true);
            }
        })
    },

    openActivityFromUrl: function (toLaunchActivityId) {
        if (this.state.moduleData) {
            //activityData is not Present incase of activity launch from url
            var activityToOpen = this.state.activities.find(function (activityData) {
                return activityData.activityId === toLaunchActivityId;
            });
            var me = this;
            this.setState({
                viewState: 5,
                selectedActivity: activityToOpen,
                isNeedFullScreen: (activityToOpen.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ
                    || activityToOpen.activityType === Skilltron.model.Activity.ActivityTypes.INTERACTIVE
                    || activityToOpen.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT)
                || (Heuristix.support.isMobilePhone() || Heuristix.support.isTablet())
            }, function () {
                setTimeout(function () {
                    if (me.state.isNeedFullScreen) {
                        me.setState({
                            isLeftPaneCollapsed: true
                        });
                    }
                }, 800);
            });
        }
    },

    openActivityForLearner: function (activityToOpen) {
        // If learner is currently looking at an activity, record learner progress and then open the one selected
        if (this.state.selectedActivity != null && this.state.selectedActivity.activityId !== activityToOpen.activityId) {
            this.stopTracking(S.getLocaleText("moduleDetailedView.listing.openingThisActivity"),
                function (savedActivityAnalyticsData) {
                    this.checkAndSetActivityProgressForLearner(savedActivityAnalyticsData, function () {
                        this.openActivityDetail(activityToOpen);
                    });
                }
            );
        } else {
            this.openActivityDetail(activityToOpen);
        }
    },

    handleScrollOnMobileUI: function (e) { // For achieving a fixed height on top part of UI upon scrolling
        var height = 200;
        if (e.target.scrollTop > 200 && this.state.fixedTopBarOpacity !== 1) {
            this.setState({
                fixedTopBarOpacity: 1
            });
        } else {
            if (e.target.scrollTop < 200 && (this.state.fixedTopBarOpacity >= 0)) {
                var opacity = (e.target.scrollTop / height);
                this.setState({
                    fixedTopBarOpacity: opacity
                });
            }
        }
    },

    isLearner: function () {
        return this.props.userContext === Skilltron.app.AppHelper.UserContexts.LEARNER;
    },

    showSessionsPopup: function () {
        this.setState({
            showSessionPopup: true
        });
    },

    hideSessionsPopup: function () {
        this.setState({
            showSessionPopup: false
        });
    },

    renderSessionsPopup: function () {
        var toRender = "";
        if (this.state.showSessionPopup) {
            var selectedBatch = this.state.classroomBatches.find(function (batch) {
                return batch.batchId === this.state.moduleData.batchInfo.batchId
            }, this);
            toRender = <div className={"setting-overlay session-overlay"}>
                <div className="col-xs-10 advance-setting-alert sessions-alert">
                    <div className={"popup-heading"}>
                        <div className={"heading-text"}>
                            {"Sessions under " + selectedBatch.batchName}
                        </div>
                        <AppButton buttonCls={"close-icon "} buttonLabel={"+"}
                                   clickHandler={this.hideSessionsPopup}/>
                    </div>
                    {this.renderSessionRecords(selectedBatch)}
                </div>
            </div>;
        }
        return toRender;
    },

    renderSessionRecords: function (batch) {
        var me = this, selectedBatch = batch, sessions = selectedBatch.iltBatchSessions;
        if (sessions.length === 0) {
            return <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 "
                                                   iconCls="icon-whiteboard"
                                                   displayMsg={"No Sessions in this batch..."}
                                                   displayAddBtn={false}/>
        }
        var sessionsRecords = sessions.map(function (session) {
            return <div className={"session-row"}>
                <div className={"col-xs-3 session-name"}>
                    <div className={"session-input"}>
                        {session.sessionName}
                    </div>
                </div>
                <div className={"col-xs-3 session-name"}>
                    <div className={"session-input"}>
                        {moment(session.sessionStartDate).format("Do MMM,YYYY hh:mm a")}
                    </div>
                </div>
                <div className={"col-xs-3 session-name"}>
                    <div className={"session-input"}>
                        {moment(session.sessionEndDate).format("Do MMM,YYYY hh:mm a")}
                    </div>
                </div>
                <div className={"col-xs-4 session-name additional-note"}>
                    <div className={"session-input"}>
                        {session.additionalNote}
                    </div>
                </div>
            </div>
        }, this);

        return <div className={"setting-container"}>
            <div className={"grid-heading session-row"}>
                <div className={"col-xs-3 session-name"}>
                    <div className={"input-label-item "}>
                        {S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionNamePlaceHolder")}
                    </div>
                </div>
                <div className={"col-xs-3 session-name"}>
                    <div className={"input-label-item "}>
                        {S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionStartPlaceHolder")}
                    </div>
                </div>
                <div className={"col-xs-3 session-name"}>
                    <div className={"input-label-item "}>
                        {S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionEndPlaceHolder")}
                    </div>
                </div>
                <div className={"col-xs-4 session-name additional-note"}>
                    <div className={"input-label-item "}>
                        {S.getLocaleText("skillDetailedView.creation.additionalNotes")}
                    </div>
                </div>
            </div>
            <Scrollbars autoHide={true}>
                {sessionsRecords}
            </Scrollbars>
        </div>
    }
});
