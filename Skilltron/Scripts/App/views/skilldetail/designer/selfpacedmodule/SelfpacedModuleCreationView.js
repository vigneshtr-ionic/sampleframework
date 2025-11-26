import CorporateUserConfirmationAlertV2 from "../../../../components/CorporateUserConfirmationAlertV2";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.SelfpacedModuleCreationView = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin, SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        skillId: React.PropTypes.number,
        moduleId: React.PropTypes.number,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        onCancel: React.PropTypes.func
    },


    getDefaultProps: function () {

    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - Configure 2 - Engage 3 - Audience 4 - Listen 5 - Analyze
            moduleData: {},
            moduleMirror: {},
            publishScreenMode: 1,
            moocPartners: [],
            activities: [],
            activitiesLoadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            showTabNavigationConfirmation: false,
            selectedTabView: 1,
            skill: {},
            allSkillRoles: [],
            textForRecommendations: ""
        }
    },

    componentDidUpdate: function (prevProps) {
        // This flow is needed to get the user permissions for activity creation to get enabled post-creation
        if (prevProps.moduleId === 0 && this.props.moduleId > 0) {
            this.getModuleActivities();
        }
    },

    showEmptyData: function () {

    },

    showFetchingMessage: function () {
        var infoFetchMessage = S.getLocaleText("skillDetailedView.activitiesView.emptyMessage");
        return <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 class-room-view"
                                               iconCls="icon-module2"
                                               displayMsg={infoFetchMessage}
                                               displayAddBtn={false}/>;
    },

    componentDidMount: function () {
        this.getSkillDetail();
    },

    populateRoleDetailsUnderSkill: function () {
        var me = this;
        var getRoleDetailsUnderSkill = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getRoleDetailsUnderSkill/{0}/{1}"
                .format(this.props.skillId, this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var skillDetails = JSON.parse(data);
                if(skillDetails?.userSkillRoleInfo)
                {
                    var skillPermissionIds = skillDetails.userSkillRoleInfo.permissions.map(function (p) {
                        return p.permissionId;
                    });
                    me.props.user.setSubjectLevelPermissions(skillPermissionIds);
                    me.setState({
                        allSkillRoles: skillDetails.allSkillRoles || [],
                        userSkillRoleInfo: skillDetails.userSkillRoleInfo
                    });
                }
                else{
                    me.showInvalidSkillPermissionAlert();
                }
            }
        });
        getRoleDetailsUnderSkill.submitRequest();
    },


    getSkillDetail: function () {
        var me = this;
        var getModulesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getSkillDetailsById/{0}/{1}"
                .format(this.props.skillId, this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var skillDetails = JSON.parse(data);
                me.setState({
                    users: skillDetails.users || [],
                    programId: skillDetails.skill.programId,
                    skill: new Skilltron.model.Skill(skillDetails.skill),
                    modulesCount: skillDetails.modulesCount || 0
                }, function () {
                    me.populateRoleDetailsUnderSkill();
                    me.getMoocPartners();
                    if (me.props.moduleId !== 0) {
                        var isMobileOrTabletPortariat = (Heuristix.support.isMobilePhone() || (Heuristix.support.isTablet() && (window.innerHeight > window.innerWidth)));
                        if (isMobileOrTabletPortariat && me.refs.containerElement) {
                            var ctr = ReactDOM.findDOMNode(me.refs.containerElement);
                            if (ctr) {
                                ctr.addEventListener("scroll", me.handleScrollOnMobileUI);
                            }
                        }
                        me.getModuleData();
                    } else {
                        var moduleData = new Skilltron.model.skill.SkillModule({
                            isPrivate: false,
                            moduleType: Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED,
                            authorUserId: me.props.user.userId,
                            authorName: me.props.user.getFullName()
                        });
                        moduleData.discoverabilityData = new Skilltron.model.skill.DiscoverabilityData({strictEnforceDiscoverabilityTargets: true});
                        var moduleMirror = Object.assign({}, moduleData);
                        moduleMirror.discoverabilityData = Object.assign({}, moduleMirror.discoverabilityData);
                        me.setState({
                            moduleData: moduleData,
                            moduleMirror: moduleMirror,
                            publishScreenMode: 1,
                            showSessionCreation: true,
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                        });
                    }
                    setTimeout(function () {
                        me.setState({
                            isLeftPaneCollapsed: true
                        });
                    }, 1000);
                });
            }
        });
        getModulesOperation.submitRequest({
            scope: this,
            offlineNotAvailableHandler: function () {
                this.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.OFFLINE_NOT_AVAILABLE
                });
            }
        });
    },

    getMoocPartners: function () {
        var me = this;
        var getMoocPartnersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getMoocPartners"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (response) {
                response = JSON.parse(response);
                var moocPartners = response.filter(function (partner) {
                    return partner.partnerId >= 100 && partner.partnerId < 200;
                });
                me.setState({
                    moocPartners: moocPartners
                });
            }
        });
        getMoocPartnersOperation.submitRequest();
    },

    getModuleData: function () {
        var me = this;
        var getModuleDetailOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleDetailsSummaryForSkillMaster/{0}".format(this.props.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var selfPacedModule = new Skilltron.model.skill.SkillModule(JSON.parse(data));
                selfPacedModule.discoverabilityData.moduleTags = selfPacedModule.discoverabilityData.moduleTags.map(function (moduleTag) {
                    moduleTag.value = moduleTag.tagId, moduleTag.label = moduleTag.tagName;
                    return moduleTag;
                });
                if (selfPacedModule.metaInformation) {
                    var meta = JSON.parse(selfPacedModule.metaInformation);
                    if (typeof meta.moduleCourseType !== "undefined") {
                        selfPacedModule.moduleCourseType = meta.moduleCourseType;
                    }
                    if (typeof meta.surveyId !== "undefined") {
                        selfPacedModule.surveyId = meta.surveyId;
                    }
                    if (typeof meta.fromSkillId !== "undefined") {
                        selfPacedModule.fromSkillId = meta.fromSkillId;
                    }
                    if (typeof meta.copiedFromModuleId !== "undefined") {
                        selfPacedModule.copiedFromModuleId = meta.copiedFromModuleId;
                    }
                    if (typeof meta.maintainSequence !== "undefined") {
                        selfPacedModule.maintainSequence = meta.maintainSequence;
                    }
                    if (typeof meta.isCertificateAvailable !== "undefined") {
                        selfPacedModule.isCertificateAvailable = meta.isCertificateAvailable;
                    }
                    if (typeof meta.isDueLockNeeded !== "undefined") {
                        selfPacedModule.isDueLockNeeded = meta.isDueLockNeeded;
                    }
                    if (typeof meta.isPrivate !== "undefined") {
                        selfPacedModule.isPrivate = meta.isPrivate;
                    }
                }
                var moduleMirror = Object.assign({}, selfPacedModule);
                moduleMirror.discoverabilityData = Object.assign({}, moduleMirror.discoverabilityData);

                var isClonedMode = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_CLONED);
                var viewState = (selfPacedModule.isDraft()) ? 2 : 5;
                if (isClonedMode) {
                    viewState = 1;
                }

                me.setState({
                    moduleData: selfPacedModule,
                    textForRecommendations: selfPacedModule.name,
                    moduleMirror: moduleMirror,
                    viewState: viewState,
                    publishScreenMode: (selfPacedModule.isDraft()) ? 1 : 2,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                }, function () {
                    sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_CLONED);
                    this.getModuleActivities();
                });
            }
        });
        getModuleDetailOperation.submitRequest();
    },

    getModuleActivities: function () {
        var me = this;
        var getActivitiesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getModuleWithActivities/{0}/{1}"
                .format(this.props.moduleId, this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var activities = [], responseData = JSON.parse(data);
                /*var skillPermissionIds = responseData.userSkillRoleInfo.permissions.map(function (p) {
                    return p.permissionId;
                });
                me.props.user.setSubjectLevelPermissions(skillPermissionIds);*/
                responseData.activities.forEach(function (activity) {
                    activities.push(new Skilltron.model.Activity(activity));
                });
                var moduleData = me.state.moduleData;
                moduleData.activities = activities;
                me.setState({
                    activities: activities,
                    moduleData: moduleData,
                    activitiesLoadingState: (activities.length > 0) ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                });
            }
        });
        getActivitiesOperation.submitRequest({
            errorHandler: function (statusCode,statusMessage,errorMessage) {
                let errorDetails = JSON.parse(errorMessage);
                const {errorCode} = errorDetails;
                if(errorCode === Skilltron.model.ModuleAccessibilityErrorTypes.NOT_ACCESSIBLE)
                    me.showInvalidSkillPermissionAlert();
            }
        });
    },

    updateActivities: function (activities, shouldRerender) {
        var newState = (activities.length > 0) ?
            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY;
        var moduleData = this.state.moduleData;
        moduleData.activities = activities;
        this.setState({
            activities: activities,
            moduleData: moduleData,
            activitiesLoadingState: (shouldRerender) ? newState : this.state.activitiesLoadingState
        });
    },

    handleScrollOnMobileUI: function (e) {
        var height = 200;
        if (e.target.scrollTop > 200 && this.state.fixedTopBarOpacity !== 1) {
            this.setState({
                fixedTopBarOpacity: 1
            });
        } else {
            var opacity = (e.target.scrollTop / height);
            this.setState({
                fixedTopBarOpacity: opacity
            });

        }
    },

    toggleLeftPane: function () {
        this.setState({
            isLeftPaneCollapsed: !this.state.isLeftPaneCollapsed
        });
    },

    goUpToSkillDetailedView: function () {
        // If learner is currently looking at an activity, then record progress before going back
        if (Skilltron.model.User.isLearner(this.props.userContext)) {
            this.stopTracking(S.getLocaleText("common.takingYouBack"), function () {
                Skilltron.app.AppHelper.navigateToUrl("/t/trainerskilldetailsview/{0}/modules".format(this.props.skillId), true);
            });
        } else {
            this.backToModulesListing();
        }
    },

    backToModulesListing: function () {
        Skilltron.app.AppHelper.navigateToUrl("/t/trainerskilldetailsview/{0}/modules".format(this.props.skillId), true);
    },

    renderSkillDetail: function () {
        var fixedTopbar = "";
        var isMobileOrTabletPortrait = (Heuristix.support.isMobilePhone() ||
            (Heuristix.support.isTablet() && (window.innerHeight > window.innerWidth)));
        if (isMobileOrTabletPortrait) {
            var opacityStyle = {
                opacity: this.state.fixedTopBarOpacity
            };
            fixedTopbar = <div className="skill-name-fixed-top-bar" style={opacityStyle}>{this.state.skill.name}</div>;
        }
        var skillRoleNames = this.state.allSkillRoles.map(function (skillRole) {
            return skillRole.roleName;
        });
        /*var mainContent = (
            <div className="user-mapping-container skill-tab-container">
                <SkilltronUI.util.CategorizedUserListingWidget userList={this.state.users}
                                                               categories={skillRoleNames}
                                                               categoryName="roleName"
                                                               canAdd={false}
                                                               canDeleteUser={false}
                                                               currentDeletingItem={this.state.currentDeletingItem}
                                                               canSelectUser={true}
                                                               onAddClicked={this.proceedToAddUsersUnderSkillRole}
                                                               userDeleteHandler={this.unmapUserFromSkill}
                                                               userSelectHandler={this.showUserProfile}
                                                               user={this.props.user}
                                                               userContext={this.props.userContext}/>
            </div>);*/
        var itemsToRender = [];
        var addToCategoryButton = "";

        skillRoleNames.forEach(function (category) {
            var userCount = this.getCategoryCount(category);
            var handlerFn = Utils.emptyFn;
            itemsToRender.push(
                <div className={"category-item "} key={category} onClick={handlerFn}
                     data-category={category}>
                    <AppIcon ctrCls={"item-handle "}
                             iconCls="icon-next"/>
                    <div className="item-text">{"{0} ({1})".format(category, userCount)}</div>
                    {addToCategoryButton}
                </div>);
        }, this);

        var mainContent = (
            <div className="user-mapping-container skill-tab-container">
                <div className={"categorized-user-listing " + this.props.ctrlCls}>
                    {itemsToRender}
                </div>
            </div>);
        var collarBtnCls = this.state.isLeftPaneCollapsed ? "right-pointing" : "left-pointing";
        var skillImage = this.state.skill.getPosterImage() || Skilltron.model.Skill.getDefaultSkillPlaceHolderImage();
        return <div className="col-xs-12 col-md-4 skill-detail-container" ref="containerElement">
            <AppButton buttonCls={"collapsable-collar hidden-xs " + collarBtnCls}
                       buttonIconCls="icon-next" clickHandler={this.toggleLeftPane}/>
            {fixedTopbar}
            <div className="skill-detail-wrapper">
                <div className="skill-details">
                    <SkilltronUI.util.SlickImage ctrCls="slidable-slick-image" imageUrl={skillImage}/>
                    <div className={"skill-detail {0}".format(this.state.isLeftPaneCollapsed ? "hidden" : "")}>
                        <div className="skill-name" title={this.state.skill.name}>{this.state.skill.name}</div>
                        <SkilltronUI.util.ScalarDisplay ctrCls="module-count" clsName="icon-modules"
                                                        displayValue={this.state.modulesCount}
                                                        caption={S.getLocaleText("common.modules")}/>
                    </div>
                    <div className="gradient-overlay"></div>
                </div>
            </div>

            {mainContent}
        </div>
    },

    getCategoryCount: function (category) {
        var usersUnderCategory = this.state.allSkillRoles.find(function (role) {
            return role.roleName === category;
        }, this);

        return usersUnderCategory.userCount;
    },

    showData: function () {
        var toRender = "";
        switch (this.state.viewState) {
            case 1:
                toRender = this.showSelfPacedModuleCreation();
                break;
            case 2:
                toRender = <SkilltronUI.view.skilldetail.SelfpacedModuleContentManager skillId={this.props.skillId}
                                                                                       key={this.state.activitiesLoadingState}
                                                                                       userContext={this.props.userContext}
                                                                                       user={this.props.user}
                                                                                       activities={this.state.activities}
                                                                                       loadingState={this.state.activitiesLoadingState}
                                                                                       onActivityUpdate={this.updateActivities}
                                                                                       canEdit={this.canEdit()}
                                                                                       onPublishBtnClick={this.goToPublish}
                                                                                       onPublish={this.markModuleAsPublished}
                                                                                       onReopen={this.disableAudienceTab}
                                                                                       moduleData={this.state.moduleData}/>;
                break;
            case 3:
                toRender = (
                    <SkilltronUI.view.skilldetail.ModuleSurveyManager key="item-7"
                                                                      ctrCls="col-xs-12 full-height"
                                                                      moduleData={this.state.moduleData}
                                                                      user={this.props.user}
                                                                      canEdit={this.canEdit()}
                                                                      onPublishBtnClick={this.goToPublish}
                                                                      isBatchesAvailable={false}/>);
                break;
            case 4:
                toRender = (
                    <SkilltronUI.view.module.SelfPacedModulePublishing key={this.state.activitiesLoadingState}
                                                                       ctrCls="col-xs-12 full-height"
                                                                       moduleToPublish={this.state.moduleData}
                                                                       viewMode={this.state.publishScreenMode}
                                                                       onCancel={this.backToListing}
                                                                       user={this.props.user}
                                                                       ref={"selfpacedpublishing"}
                                                                       canEdit={this.canEdit()}
                                                                       onCertificateSettingsUpdate={this.onCertificateSettingsUpdate}
                                                                       onThemeUpdate={this.onSelectedThemeUpdate}
                                                                       onSelectedCertificateUpdate={this.onSelectedCertificateUpdate}
                                                                       onPrivateSettingsUpdate={this.onPrivateSettingsUpdate}
                                                                       onLockUpdate={this.onDueLockUpdated}
                                                                       onSequenceUpdate={this.onSequenceSettingsUpdated}
                                                                       onPublish={this.markModuleAsPublished}
                                                                       onCompletionSettingUpdate={this.onCompletionSettingUpdated}/>);

                break;
            case 5:
                toRender = (
                    <SkilltronUI.view.module.ModuleAnalyticsView key="item-8"
                                                                 canEdit={this.canEdit()}
                                                                 user={this.props.user}
                                                                 moduleData={this.state.moduleData}/>);

                break;
            default:
                toRender = "";
                break;

        }
        var collapseCls = this.state.isLeftPaneCollapsed ? "collapsed" : "";
        return <div
            className={"row v-span-viewport-below-top-bar skill-details class-room-view self-paced-module-view " + collapseCls}>
            <AppButton buttonCls="hierarchy-back-button" buttonIconCls="icon-back"
                       clickHandler={this.goUpToSkillDetailedView}/>
            {this.renderSkillDetail()}
            <div className={"col-xs-12 class-room-right-pane"}>
                <div className="tab-cover">
                    {this.renderTabs()}
                </div>
                {toRender}
                {this.renderTabNavigationConfirmation()}
            </div>
        </div>
    },

    onCertificateSettingsUpdate: function (state) {
        var module = this.state.moduleData;
        module.isCertificateAvailable = state;
        this.setState({
            moduleData: module
        });
    },

    onSelectedCertificateUpdate: function (certificateId) {
        var module = this.state.moduleData;
        module.selectedCertificateDesign = certificateId;
        this.setState({
            moduleData: module
        });
    },

    onSelectedThemeUpdate: function (selectedThemeId) {
        var module = this.state.moduleData;
        module.selectedTheme = selectedThemeId;
        this.setState({
            moduleData: module
        });
    },

    onPrivateSettingsUpdate: function (state) {
        var module = this.state.moduleData;
        module.isPrivate = state;
        this.setState({
            moduleData: module
        });
    },

    onDueLockUpdated: function (state) {
        var module = this.state.moduleData;
        module.isDueLockNeeded = state;
        this.setState({
            moduleData: module
        });
    },

    onSequenceSettingsUpdated: function (state) {
        var module = this.state.moduleData;
        module.maintainSequence = state;
        this.setState({
            moduleData: module
        });
    },

    onCompletionSettingUpdated: function (state) {
        var module = this.state.moduleData;
        module.isQuizMandatoryForCompletion = state;
        this.setState({
            moduleData: module
        });
    },

    renderTabs: function () {
        var isActivitiesFetched = this.state.activitiesLoadingState !== SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;

        var publishTabText = (this.state.moduleData.state === Skilltron.model.skill.SkillModule.States.PUBLISHED ||
            this.state.moduleData.state === Skilltron.model.skill.SkillModule.States.REPUBLISHED) ? "Publish settings" : "Publish";

        var tabs = [
            {
                iconCls: "icon-plan2",
                ctrCls: "text-uppercase",
                name: "Configure",
                active: (this.state.viewState === 1),
                data: 1
            },
            {
                iconCls: "icon-engage",
                ctrCls: "text-uppercase review-submissions-tab",
                name: "engage",
                active: (this.state.viewState === 2 && isActivitiesFetched),
                disabled: this.state.moduleData.isNew(),
                data: 2
            },
            {
                iconCls: "icon-listen",
                ctrCls: "text-uppercase review-submissions-tab",
                name: "listen",
                active: (this.state.viewState === 3),
                disabled: this.state.moduleData.isNew(),
                data: 3
            }
        ];
        if (this.props.user.canPublishSelfPacedModules()) {
            tabs.push({
                iconCls: "icon-invite",
                ctrCls: "text-uppercase",
                name: publishTabText,
                active: (this.state.viewState === 4),
                disabled: (this.state.moduleData.isNew() || this.state.moduleData.isInReOpenedState() || !isActivitiesFetched || !this.areActivitiesValid()),
                data: 4
            });
        }

        if (!this.state.moduleData.isDraft()) {
            tabs.push({
                iconCls: "icon-track",
                ctrCls: "text-uppercase review-submissions-tab",
                name: "Audience & Analytics",
                active: (this.state.viewState === 5),
                disabled: (this.state.moduleData.isNew() || this.state.moduleData.state === 1),
                data: 5
            });
        }


        return (
            <TabbedComponent key={this.areActivitiesValid()}
                             ctrCls="col-xs-12 col-md-10 col-md-offset-1 classroom-sessions-tabs new-tabs-container center-tab-switch"
                             tabs={tabs} onTabSelection={this.changeTab}/>);
    },

    hideTabNavigationConfirmation: function () {
        this.setState({
            showTabNavigationConfirmation: false,
            selectedTabView: 1
        });
    },

    changeTab: function (tabIndex, viewState) {
        if (this.state.viewState === 4) {
            var publishingComponent = this.refs.selfpacedpublishing;
            if (publishingComponent && publishingComponent.isAnyChangeMade()) {
                this.setState({
                    showTabNavigationConfirmation: true,
                    selectedTabView: viewState
                });
            } else {
                this.setTabViewState(viewState);
            }
        } else {
            this.setTabViewState(viewState);
        }
    },

    renderTabNavigationConfirmation: function () {
        var toRender = "", me = this;
        if (this.state.showTabNavigationConfirmation) {
            toRender = (
            <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert
                    messageText={"Your changes will be lost. Are you sure you want to proceed?"} onSubmit={function () {
                    me.setTabViewState(me.state.selectedTabView)
                }} onCancel={this.hideTabNavigationConfirmation}/>
            </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    setTabViewState: function (viewState) {
        this.setState({
            viewState: viewState,
            showTabNavigationConfirmation: false,
            publishScreenMode: (this.state.moduleData.isDraft()) ? 1 : 2,
            activitiesLoadingState: (this.state.activities.length > 0) ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
        });
    },

    areActivitiesValid: function () {
        var allValid = false;
        if (this.state.activitiesLoadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE) {
            allValid = true;
            this.state.activities.forEach(function (a) {
                allValid = allValid && a.isActivityValid();
            });
        }
        return allValid;
    },

    goToPublish: function (viewMode) {
        this.setState({
            publishScreenMode: viewMode,
            viewState: 3
        });
    },

    canEdit: function () {
        return this.props.user.canAddSelfPacedModules() && this.state.moduleData.canUserEditThisModule(this.props.user.userId);
    },

    showSelfPacedModuleCreation: function () {
        var ctrCls = "col-xs-12 col-lg-offset-2 col-lg-8 data-input-form module-details-input-form module-creation "
            + this.props.componentCls;

        var disableCls = (this.canEdit()) ? "" : "disable-edit";

        var formHeading, saveButton,
            cancelBtnText = this.state.moduleData.isDraft() || this.isSaveNeeded() ? "common.cancelButton" : "common.doneButton";


        if ((this.state.moduleData.isDraft() || this.isSaveNeeded()) && this.canEdit()) {
            if (this.state.moduleData.isNew()) {
                formHeading = S.getLocaleText("skillDetailedView.creation.headingselfpaced");
                saveButton = <AppButton buttonLabel="common.createButton" buttonCls="classroom-main-btn"
                                        buttonIconCls="icon-add" buttonData={this.state.moduleData}
                                        clickHandler={this.handleCreate} disabled={!this.canCreateModule()}/>;
            } else {
                formHeading = S.getLocaleText("skillDetailedView.updation.headingselfpaced");
                saveButton = <AppButton buttonLabel="common.saveButton" buttonCls="classroom-main-btn"
                                        buttonIconCls="icon-save" buttonData={this.state.moduleData}
                                        clickHandler={this.saveUpdatedModule} disabled={!this.canCreateModule()}/>;
            }
        }
        var dbPointer = this.props.user.dbPointer.toLowerCase();
        var isTagMandatory = (dbPointer === "mnm" || dbPointer === "mnmqa");
        return (
            <div className={ctrCls}>
                <div className="text-center form-heading">
                    {formHeading}
                </div>
                <div className={"form-container "}>
                    <div className={"input-item " + disableCls}>
                        <div className={"col-xs-8 no-padding"}>
                            <SkilltronUI.util.ExpandingTextArea rows="1" maxCharacter={150}
                                                                labelItem={S.getLocaleText("skillDetailedView.creation.moduleNameField")}
                                                                placeholder={S.getLocaleText("skillDetailedView.creation.moduleNameFieldPlaceHolder")}
                                                                ctrCls="input-item" onChange={this.onModuleNameChange}
                                                                onBlur={this.getRecommendedImages}
                                                                isRequired={true} value={this.state.moduleData.name}/>
                        </div>
                        {this.renderCourseTypeSelector()}
                    </div>
                    <div className={"input-item " + disableCls}>
                        <SkilltronUI.util.ExpandingTextArea rows="1"
                                                            labelItem={S.getLocaleText("skillDetailedView.creation.moduleDescriptionField")}
                                                            placeholder={S.getLocaleText("skillDetailedView.creation.moduleDescriptionFieldPlaceHolder")}
                                                            ctrCls="input-item"
                                                            onChange={this.onModuleDescriptionChange}
                                                            isRequired={true}
                                                            value={this.state.moduleData.description}/>
                    </div>
                    <div className={"input-item " + disableCls}>
                        <div className="input-label-item">
                            {S.getLocaleText("skillDetailedView.creation.moduleImage")}
                        </div>
                        <SkilltronUI.util.ImageSelectorAndCropper
                            defaultImageUrl={this.state.moduleData.moduleImageUrl}
                            label={S.getLocaleText("skillsView.creation.imageInputField")}
                            allowedAspectRatio={(4 / 3)} onReady={this.setModuleImage}
                            autoCropArea={1} onSelectionCancelled={this.removeModuleImage}
                            includeRecommendations={true}
                            defaultImages={Skilltron.model.CorpStockImages.SelfPaced}
                            textForRecommendations={this.state.textForRecommendations}
                            onImageError={this.removeModuleImage}/>
                    </div>
                </div>
                <div className="button-container text-center creation-btns highlighted">
                    <AppButton buttonLabel={cancelBtnText} buttonCls="classroom-main-btn secondary-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.backToModulesListing}/>
                    {saveButton}
                </div>
            </div>);
    },

    renderCourseTypeSelector: function () {
        var courseTypeSelector = "";
        if (this.state.moocPartners.length > 0) {
            var options = this.state.moocPartners.map(function (partner) {
                return {value: partner.partnerId, label: partner.partnerName};
            });
            courseTypeSelector = <div className={"col-xs-4 "}>
                <div className="input-label-item">
                    {"Course Type"}
                </div>
                <SelectControl key={new Date().valueOf()}
                               clearable={false}
                               searchable={false}
                               className="no-padding enforce-selector"
                               onChange={this.setModuleCourseType}
                               value={this.state.moduleData.moduleCourseType}
                               options={options}/>
            </div>;
        }
        return courseTypeSelector;
    },

    setModuleCourseType: function (selectedCourseType) {
        var moduleData = this.state.moduleData;
        moduleData.moduleCourseType = selectedCourseType.value;
        this.updateModuleData(moduleData);
    },

    setModuleImage: function (moduleImageDataUrl) {
        var moduleData = this.state.moduleData;
        moduleData.setModuleImageUrl(moduleImageDataUrl);
        this.setState({
            moduleData: moduleData
        });
    },

    removeModuleImage: function () {
        this.setModuleImage("");
    },

    handleCreate: function () {
        var moduleData = this.state.moduleData;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.creation.creationInProgress")});

        var moduleToCreate = Utils.extendIf({
            skillId: this.props.skillId,
            topicId: null, // TODO: Can be non-Null
            topicName: "Selfpaced Module"
        }, moduleData);
        moduleToCreate.metaInformation = JSON.stringify(moduleToCreate.getMetaInformationObject());
        var me = this;
        var createModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(moduleData.getCreateMethodName()),
            parameterString: JSON.stringify(moduleToCreate),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data); // This will return an array with module ID and classroom session IDs. ModuleID will be in the first position.
                var moduleId = result;
                moduleData.consumeCreateMethodResult(moduleId);
                moduleData.skillId = me.props.skillId;
                var moduleMirror = Object.assign({}, moduleData);
                moduleMirror.discoverabilityData = Object.assign({}, moduleMirror.discoverabilityData);
                me.setState({
                    moduleData: moduleData,
                    moduleMirror: moduleMirror,
                }, function () {
                    Skilltron.app.AppHelper.navigateToUrl("/module/selfpaced/{0}/{1}".format(me.props.skillId, moduleId));
                });
            }
        });
        createModuleOperation.submitRequest();
    },

    saveUpdatedModule: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.updation.saveInProgress")});
        var me = this, moduleToUpdate = this.state.moduleData;
        moduleToUpdate.discoverabilityData.moduleId = moduleToUpdate.moduleId;
        moduleToUpdate.metaInformation = JSON.stringify(moduleToUpdate.getMetaInformationObject());
        var updateModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/update"),
            parameterString: JSON.stringify(moduleToUpdate),
            callback: function (data) {
                var moduleMirror = Object.assign({}, moduleToUpdate);
                moduleMirror.discoverabilityData = Object.assign({}, moduleMirror.discoverabilityData);
                me.setState({
                    moduleMirror: moduleMirror
                });
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        updateModuleOperation.submitRequest();
    },

    isSaveNeeded: function () {
        return ((JSON.stringify(this.state.moduleData) !== JSON.stringify(this.state.moduleMirror)));
    },

    onSettingsChange: function (newSettings) {
        var moduleData = this.state.moduleData;
        moduleData.discoverabilityData = newSettings;
        this.setState({
            moduleData: moduleData
        });
    },

    canCreateModule: function () {
        var isDiscoverabilitySettingsValid = true;
        if (this.refs.discoverabilitysettings) {
            var discoverabilityComponent = this.refs.discoverabilitysettings;
            isDiscoverabilitySettingsValid = discoverabilityComponent.isValid();
        }
        return this.state.moduleData.isNameValid() && this.state.moduleData.isDescriptionValid() && isDiscoverabilitySettingsValid;
    },

    markModuleAsPublished: function (publishedConfiguration) {
        var publishedModule = this.state.moduleData;
        publishedModule.markPublished(publishedConfiguration);
        this.setState({
            moduleData: publishedModule,
            viewState: 1
        });
    },

    updateModuleData: function (moduleData) {
        this.setState({
            moduleData: moduleData
        });
    },

    onModuleNameChange: function (value) {
        var moduleData = this.state.moduleData;
        moduleData.name = value;
        this.updateModuleData(moduleData);
    },

    onModuleDescriptionChange: function (value) {
        var moduleData = this.state.moduleData;
        moduleData.description = value;
        this.updateModuleData(moduleData);
    },

    disableAudienceTab: function () {
        var moduleData = this.state.moduleData;
        moduleData.setState(Skilltron.model.skill.SkillModule.States.REOPENED);
        this.setState({
            moduleData: moduleData
        });
    },

    getRecommendedImages: function () {
        this.setState({
            textForRecommendations: this.state.moduleData.name
        })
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
