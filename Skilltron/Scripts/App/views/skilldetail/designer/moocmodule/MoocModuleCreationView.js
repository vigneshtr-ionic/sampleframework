import CorporateUserConfirmationAlertV2 from "../../../../components/CorporateUserConfirmationAlertV2";
import {
    getWorkflowList,
    getMappedWorkflowForEntity,
    getManagerTypeDefination,
    updatedApprovalWorkflowForEntity,
    getWorkflowDetails
} from '../../../corporate/approvalWorkflow/ApprovalWorkflowEntityMappingHelper';
import ApprovalWorkflowExternalPageView from '../../../corporate/approvalWorkflow/ApprovalWorkflowExternalPageView';
import ApprovalWorkflowPostMessageType from '../../../../model/approvalWorkflow/ApprovalWorkFlowPostMessageType'
import { ApprovalWorkflowStatus } from "../../../../model/enum/ApprovalWorkflowEnum";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.MoocModuleCreationView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        skillId: React.PropTypes.number,
        moduleId: React.PropTypes.number,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        onCancel: React.PropTypes.func,
        metaData: React.PropTypes.object
    },

    getDefaultProps: function () {

    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - Configure 2 - Analyze, 3 Learning Request
            moduleData: {},
            moduleMirror: {},
            publishScreenMode: 1,
            activities: [],
            showTabNavigationConfirmation: false,
            selectedTabView: 1,
            skill: {},
            allSkillRoles: [],
            showModuleDefinition: false,
            selectedWorkflowId: null,
            workflowList: [],
            managerTypes: [],
            workflowListDetails: {}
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
        this.populateRoleDetailsUnderSkill();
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
                    }, function () {
                        if (me.props.moduleId !== 0) {
                            me.getModuleData();
                        } else {
                            var moduleData = new Skilltron.model.skill.SkillModule({
                                isPrivate: false,
                                moduleType: Skilltron.model.skill.SkillModule.ModuleTypes.MOOC,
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
                                showModuleDefinition: true,
                                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                            });
                        }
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
                    programId: skillDetails.skill.programId,
                    skill: new Skilltron.model.Skill(skillDetails.skill),
                    modulesCount: skillDetails.modulesCount || 0
                }, function () {
                    me.populateRoleDetailsUnderSkill();
                    if (me.props.moduleId !== 0) {
                        me.getModuleData();
                    } else {
                        var moduleData = new Skilltron.model.skill.SkillModule({
                            isPrivate: false,
                            moduleType: Skilltron.model.skill.SkillModule.ModuleTypes.MOOC,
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

    getModuleData: function () {
        var me = this;
        var getModuleDetailOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleDetailsSummaryForSkillMaster/{0}".format(this.props.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var moocModule = new Skilltron.model.skill.SkillModule(JSON.parse(data));
                moocModule.discoverabilityData.moduleTags = moocModule.discoverabilityData.moduleTags.map(function (moduleTag) {
                    moduleTag.value = moduleTag.tagId, moduleTag.label = moduleTag.tagName;
                    return moduleTag;
                });
                var moduleMirror = Object.assign({}, moocModule);
                moduleMirror.discoverabilityData = JSON.parse(JSON.stringify(moduleMirror.discoverabilityData));
                me.setState({
                    moduleData: moocModule,
                    moduleMirror: moduleMirror,
                    publishScreenMode: (moocModule.isDraft()) ? 1 : 2,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                }, function(){
                    if(me.props.user.getApprovalWorkflowConfig()?.isEnabled){
                        me.getDetailsForApprovalWorkflow();
                    }
                });
            }
        });
        getModuleDetailOperation.submitRequest();
    },

    getDetailsForApprovalWorkflow: function() {
        var { moduleData } = this.state;
        getWorkflowList()
            .then(workflowList => {
                this.setState({
                    workflowList
                }, () => {
                    getMappedWorkflowForEntity(moduleData.moduleId, moduleData.getEntityModuleType())
                        .then(entityMappedWorkflow => {
                            moduleData.setApprovalWorkflowId(entityMappedWorkflow.workflowId);
                            moduleData.setApprovalWorkflowRequestType(entityMappedWorkflow.requestType);
                            moduleData.setApprovalWorkflowStatus(entityMappedWorkflow.status);
                            this.setState({
                                selectedWorkflowId: entityMappedWorkflow.workflowId 
                            })
                            if(entityMappedWorkflow?.workflowId)
                                this.onWorkflowChange({value: entityMappedWorkflow.workflowId});
                            else if(this.state.workflowList.some(workflow => workflow.isDefault))
                                this.onWorkflowChange({value: this.state.workflowList.find(workflow => workflow.isDefault).workflowId})
                        })
                })
            })
        

        
        getManagerTypeDefination()
            .then(managerDetails => {
                this.setState({
                    managerTypes : managerDetails
                })
            })
    },

    onWorkflowChange: function (workflow) {
        var me = this;
        this.setState({
            selectedWorkflowId: workflow?.value
        }, me.getSelectedWorkflowDetails)
    },

    getSelectedWorkflowDetails: function ()  {
        var { selectedWorkflowId, workflowListDetails } = this.state;
        if(selectedWorkflowId && !workflowListDetails[selectedWorkflowId]){
            getWorkflowDetails(selectedWorkflowId)
                .then(workflowDetails =>{
                    var currentWorkflowDetail = {
                        [selectedWorkflowId]: workflowDetails
                    };
                    this.setState({
                        workflowListDetails: {
                            ...workflowListDetails,
                            ...currentWorkflowDetail
                        }
                    })
                })
        }    
    },

    saveApprovalWorkflowForEntity: function () {
        const {
            moduleData,
            selectedWorkflowId,
            workflowListDetails
        } = this.state;

        var payload = {
            workflowId: selectedWorkflowId,
            existingWorkflowId: moduleData.approvalWorkflowId,
            entityId: moduleData.moduleId,
            entityType: moduleData.getEntityModuleType()
        }

        updatedApprovalWorkflowForEntity(payload)
            .then(response => {
                if(response){
                    moduleData.setApprovalWorkflowId(selectedWorkflowId);
                    moduleData.setApprovalWorkflowRequestType(workflowListDetails[selectedWorkflowId]?.requestType);
                    moduleData.setApprovalWorkflowStatus(ApprovalWorkflowStatus.ACTIVE);
                }
            })
    },

    toggleLeftPane: function () {
        this.setState({
            isLeftPaneCollapsed: !this.state.isLeftPaneCollapsed
        });
    },

    getCategoryCount: function (category) {
        var usersUnderCategory = this.state.allSkillRoles.find(function (role) {
            return role.roleName === category;
        }, this);

        return usersUnderCategory.userCount;
    },

    onModuleDefinedComplete: function (moduleData, moduleMirror, result) {
        if (moduleMirror.moduleId === 0) {
            moduleData.moduleId = result;
            moduleMirror.moduleId = result;
        }
        this.setState({
            showModuleDefinition: false,
            moduleData: moduleData,
            moduleMirror: moduleMirror
        }, function () {
            var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(this.props.metaData);
            Skilltron.app.AppHelper.navigateToUrl("/mooc/create/{0}/{1}/4/{2}".format(this.props.metaData.skillId, this.state.moduleData.moduleId, meta));
        });
    },

    onDefinitionViewCancel: function () {
        if (this.state.moduleData.moduleId === 0) {
            this.navigateToModuleSelector();
        } else {
            this.setState({
                showModuleDefinition: false
            });
        }
    },

    navigateToModuleSelector: function () {
        var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(this.props.metaData);
        Skilltron.app.AppHelper.navigateToUrl("/t/moduleTypeSelectorView/{0}".format(meta));
    },

    showData: function () {
        var toRender = "", rightPaneCls = "";
        if (this.state.showModuleDefinition) {
            rightPaneCls = " module-definition-view";
            toRender = (<SkilltronUI.view.module.ModuleDefinitionView
                moduleData={this.state.moduleData}
                metaData={this.props.metaData}
                user={this.props.user}
                skillId={this.props.skillId}
                userContext={this.props.userContext}
                onModuleDefined={this.onModuleDefinedComplete}
                cancelEdit={this.onDefinitionViewCancel}/>);
        } else {
            switch (this.state.viewState) {
                case 1:
                    toRender = this.showMoocModuleCreationView();
                    break;
                case 2:
                    toRender = (
                        <SkilltronUI.view.module.ModuleAnalyticsView key="item-8"
                                                                     ctrCls="col-xs-12 full-height mooc-module"
                                                                     canEdit={this.canEdit()}
                                                                     user={this.props.user}
                                                                     moduleData={this.state.moduleData}/>);

                    break;
                case 3:
                    toRender = <ApprovalWorkflowExternalPageView 
                                user={this.props.user}
                                userContext={this.props.userContext}
                                initialPostMessageType={ApprovalWorkflowPostMessageType.APPROVAL_WORKFLOW_WEB_DATA_REQUEST}
                                page={"entity/{0}/{1}".format(this.state.moduleData.getEntityModuleType(), this.state.moduleData.moduleId)}
                                ctrCls={'workflow-page col-sm-offset-1 col-sm-10'}
                                containerCtrCls={'workflow-container col-xs-12'}
                                showParticleLoader={true}
                                postMessage={{
                                    entityName:this.state.moduleData.name
                                }}
                            />
                    break;
                default:
                    toRender = "";
                    break;

            }
        }
        var collapseCls = this.state.isLeftPaneCollapsed ? "collapsed" : "";
        return (
            <div
                className={"row v-span-viewport-below-top-bar new-module-creation-view skill-details class-room-view" +
                " new-mooc-view" +
                " selfpaced-module-view full-screen-view "}>
                {this.renderModuleHeader()}
                <div className={"col-xs-12 class-room-right-pane " + rightPaneCls}>
                    <div className="tab-cover">
                        {this.renderTabs()}
                    </div>
                    {toRender}
                </div>
            </div>);
    },

    renderModuleHeader: function () {
        var moduleHeader = "";
        if (!this.state.showModuleDefinition) {
            var classRoomDefaultNameandImage = Skilltron.model.skill.SkillModule.getModuleTypesAndNames().find(function (module) {
                return module.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.MOOC;
            });
            var imageUrl = (this.state.moduleData.moduleImageUrl) ? this.state.moduleData.moduleImageUrl : classRoomDefaultNameandImage.defaultImagePlaceHolder;
            moduleHeader = <div className={"module-header col-xs-12"}>
                <div className={"back-button-container "}>
                    <SkilltronUI.util.BackNavigationControl ctrCls={"hierarchy-back-button back-btn"} />
                </div>
                <div className={" title-container "}>
                    <div className={"image"}>
                        <SkilltronUI.util.SlickImage ctrCls={"new-module-image corp-image-holder "}
                                                     imageUrl={imageUrl}/>
                    </div>
                    <div className={"title"}>
                        <span className={"module-name"} title={this.state.moduleData.name}>{this.state.moduleData.name}</span>
                        <span className={"module-desc"} title={this.state.moduleData.description}>{this.state.moduleData.description}</span>
                        {/*{(this.canEdit()) &&
                        <AppButton clickHandler={this.goToDefineView} buttonCls="edit-icon"
                                   buttonIconCls="corp-icon-edit-36" isNewIcon={true}/>}*/}
                    </div>
                </div>

                <div className={"action-buttons"} key={this.state.updateKey}>
                    {this.getButtonsForCurrentTab()}
                </div>
            </div>
        }
        return moduleHeader;
    },

    getButtonsForCurrentTab: function () {
        var saveButton,
            cancelBtnText = this.state.moduleData.isDraft() || this.isSaveNeeded() ? "common.cancelButton" : "common.doneButton";
        switch (this.state.viewState) {
            case 1:
                if ((this.state.moduleData.isDraft() || this.isSaveNeeded()) && this.canEdit()) {
                    saveButton = <AppButton buttonLabel="common.saveButton" buttonCls="classroom-main-btn"
                                            buttonIconCls="icon-save" buttonData={this.state.moduleData}
                                            clickHandler={this.checkAndSaveModule} disabled={!this.canCreateModule()}/>;
                }
                break;
            case 3:
                break;
        }
        return <div className={"button-container action-buttons"} key={this.state.updateKey}>
            <SkilltronUI.util.BackNavigationControl ctrCls={"classroom-main-btn"}
                                                    displayLabel={cancelBtnText}
                                                    displayType={Skilltron.model.BackNavDisplayType.BUTTON} />
            {saveButton}
        </div>
    },

    goToDefineView: function () {
        this.setState({
            showModuleDefinition: true
        });
    },

    renderTabs: function () {
        var tabbedComponent = "";
        if (!this.state.showModuleDefinition) {
            var tabs = [
                {
                    iconCls: "icon-plan2",
                    ctrCls: "text-uppercase",
                    name: "Configure",
                    active: (this.state.viewState === 1),
                    data: 1
                }
            ];

            if (!this.state.moduleData.isDraft()) {
                tabs.push({
                    iconCls: "icon-track",
                    ctrCls: "text-uppercase review-submissions-tab",
                    name: "Audience & Analytics",
                    active: (this.state.viewState === 2),
                    disabled: (this.state.moduleData.isNew() || this.state.moduleData.state === 1),
                    data: 2
                });
            }

            if(this.props.user.getApprovalWorkflowConfig().isEnabled && this.state.moduleData.approvalWorkflowId) {
                tabs.push({
                    ctrCls: "learning-request-tab",
                    name: S.getLocaleText("approvalWorkflow.profileDropDownOptions.learningRequests"),
                    active: this.state.viewState === 3,
                    disabled: this.state.moduleData.isNew(),
                    data: 3
                })
            }

            tabbedComponent = (
                <TabbedComponent
                    ctrCls="col-xs-12 col-md-10 col-md-offset-1 classroom-sessions-tabs new-tabs-container"
                    tabs={tabs} onTabSelection={this.changeTab}/>);
        }
        return tabbedComponent;
    },

    changeTab: function (tabIndex, viewState) {
        this.setTabViewState(viewState);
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

    showMoocModuleCreationView: function () {

        var formHeading;

        var dbPointer = this.props.user.dbPointer.toLowerCase();
        var isTagMandatory = (dbPointer === "mnm" || dbPointer === "mnmqa");
        var ctrCls = "col-xs-12 col-sm-offset-1 col-sm-10 classroom-creation" +
            " module-settings-view";
        var disableCls = (this.canEdit()) ? "" : " read-only";
        var withOverrideCls = "", priceOverRideWidget = "";
        var learnerWalletConfig = new Skilltron.model.LearningWalletConfiguration(this.props.user.getLearningWalletConfig());
        if (learnerWalletConfig.enabled) {
            withOverrideCls = "with-price-override";
            priceOverRideWidget =
                <SkilltronUI.view.skilldetail.ModulePriceOverrideComponent ctrCls={"self-paced-pricing"}
                                                                           moduleData={this.state.moduleData}
                                                                           user={this.props.user}
                                                                           userContext={this.props.userContext}
                                                                           onPriceUpdate={this.updateModulePrice}
                                                                           onRewardUpdate={this.updateModuleReward}/>;
        }
        return (<Scrollbars autoHide={true} className={"module-settings-view-scroll-bar"}>
            <div className={ctrCls + disableCls}>
                <div className={"form-container enrollment-settings-group " + withOverrideCls}>
                    {/*<div className={"input-item " + disableCls}>
                        <div className={"col-xs-8 no-padding"}>
                            <SkilltronUI.util.ExpandingTextArea rows="1" maxCharacter={150}
                                                                labelItem={S.getLocaleText("skillDetailedView.creation.moocNameLabel")}
                                                                placeholder={S.getLocaleText("skillDetailedView.creation.moocNamePlaceHolder")}
                                                                ctrCls="input-item" onChange={this.onModuleNameChange}
                                                                isRequired={true} value={this.state.moduleData.name}/>
                        </div>
                    </div>
                    <div className={"input-item " + disableCls}>
                        <SkilltronUI.util.ExpandingTextArea rows="1"
                                                            labelItem={S.getLocaleText("skillDetailedView.creation.descriptionLabel")}
                                                            placeholder={S.getLocaleText("skillDetailedView.creation.moocDescriptionPlaceholder")}
                                                            ctrCls="input-item"
                                                            onChange={this.onModuleDescriptionChange}
                                                            isRequired={true}
                                                            value={this.state.moduleData.description}/>
                    </div>
                    <div className={"input-item " + disableCls}>
                        <div className="input-label-item">
                            {S.getLocaleText("skillDetailedView.creation.moocImage")}
                        </div>
                        <SkilltronUI.util.ImageSelectorAndCropper
                            defaultImageUrl={this.state.moduleData.moduleImageUrl}
                            label={S.getLocaleText("skillsView.creation.imageInputField")}
                            allowedAspectRatio={(4 / 3)} onReady={this.setModuleImage}
                            autoCropArea={1} onSelectionCancelled={this.removeModuleImage}
                            onImageError={this.removeModuleImage}/>
                    </div>*/}
                    {this.renderSelfEnrollmentSettingOptions()}
                    {this.renderDiscoverabilitySettings()}
                </div>
                {priceOverRideWidget}
            </div>
        </Scrollbars>);
    },

    onCostChange: function (moduleCost) {
        this.state.moduleData.setModuleCost(moduleCost);
        this.setState({});
    },

    renderDiscoverabilitySettings: function () {
        var moduleData = this.state.moduleData;
        return <SkilltronUI.view.skilldetail.ModuleDiscoverabilitySettingsView
            udfUpdateKey={this.state.udfUpdateKey}
            skillId={this.props.skillId}
            showUdfOptions={true}
            user={this.props.user}
            onSettingsChange={this.onSettingsChange}
            discoverabilityData={moduleData.discoverabilityData}
            isMoocModule={moduleData.isImportedModule()}
            canShowApprovalWorkflow={true} // can update after API call
            selectedWorkflowId={this.state.selectedWorkflowId}
            workflowList={this.state.workflowList}
            managerTypes={this.state.managerTypes}
            workflowListDetails={this.state.workflowListDetails}
            onWorkflowChange={this.onWorkflowChange}
            onCostChange={this.onCostChange}
            entityCost={moduleData.moduleCost}
            isModuleAuthor={this.state.moduleData.isCurrentUserIsModuleAuthor(this.props.user.userId)}
            ctrCls={"settings-group target-audiences"}/>
    },

    renderSelfEnrollmentSettingOptions: function () {
        var moduleData = this.state.moduleData;
        var value = 0;
        if (moduleData.discoverabilityData.isSelfEnrollmentAllowed) {
            value = 1;
        }
        if (this.props.user.isContentPermissionsEnabled() || moduleData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY) {
            value = 2;
        }
        return <div className={"settings-group selfenrollment-settings"}>
            <div className={"settings-heading"}>
                {S.getLocaleText("skillDetailedView.creation.moduleSettings.selfEnrollmentHeading")}
            </div>
            <div className={"settings-rows"}>
                <SkilltronUI.util.RadioGroup options={this.getSelfEnrollmentSettingOptions()}
                                             onChange={this.setModuleEnrollmentSetting} ctrCls={"enrolment-setting"}
                                             value={value}/>
            </div>
        </div>;
    },

    getSelfEnrollmentSettingOptions: function () {
        var options = [
            {
                value: 0,
                label: "Do not allow self enrollment"
            },
            {
                value: 1,
                label: S.getLocaleText("skillDetailedView.creation.moduleSettings.allowAllSelfEnroll")
            }
        ];
        if (this.props.user.isContentPermissionsEnabled()) {
            //Removing 'Allow any user to self enroll' option from radio because of content provider permission enabled by admin
            options = options.filter(o => o.value != 1)
        }
        var isListTypeUDFPresent = this.checkIfListTypeUDFPresent();
        if (isListTypeUDFPresent) {
            options.push({
                value: 2,
                label: S.getLocaleText("skillDetailedView.creation.moduleSettings.targettedSelfEnrollment")
            });
        }
        return options;
    },

    checkIfListTypeUDFPresent: function () {
        var isListTypeUDFPresent = false;
        this.props.user.organizationalMetaDataFields.forEach(function (item) {
            if (item.fieldType === "List") {
                isListTypeUDFPresent = true;
            }
        });
        return isListTypeUDFPresent;
    },

    setModuleEnrollmentSetting: function (selectedOption) {
        var updatedSettingValue = selectedOption.value;
        var moduleData = this.state.moduleData;
        var targetAudienceFor = 0;
        if (updatedSettingValue !== 2) {
            targetAudienceFor = (moduleData.targetAudienceFor !== 0 && moduleData.targetAudienceFor !== Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY)
                ? Skilltron.model.skill.SkillModule.TargetAudienceOptions.PUSH_ONLY : 0;
            if (targetAudienceFor === 0) {
                moduleData.discoverabilityData.udfValues = [];
            }
        } else {
            targetAudienceFor = (moduleData.targetAudienceFor !== 0) ? Skilltron.model.skill.SkillModule.TargetAudienceOptions.BOTH : Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY;
        }
        moduleData.discoverabilityData.isSelfEnrollmentAllowed = (updatedSettingValue !== 0);
        moduleData.allowSelfEnrollment = (updatedSettingValue !== 0);
        moduleData.targetAudienceFor = targetAudienceFor;
        this.setState({
            moduleData: moduleData
        });
    },

    isSaveNeeded: function () {
        return (JSON.stringify(this.state.moduleData) !== JSON.stringify(this.state.moduleMirror)) || (this.props.user.getApprovalWorkflowConfig()?.isEnabled && (this.state.moduleData.approvalWorkflowId != this.state.selectedWorkflowId));
    },

    canEdit: function () {
        return this.props.user.canAddMoocModules() && this.state.moduleData.canUserEditThisModule(this.props.user.userId);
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

    updateModuleData: function (moduleData) {
        this.setState({
            moduleData: moduleData
        });
    },

    updateModulePrice: function (updatedPrice) {
        var moduleData = this.state.moduleData;
        moduleData.modulePrice = updatedPrice;
        this.updateModuleData(moduleData);
    },

    updateModuleReward: function (updatedRewardPoint) {
        var moduleData = this.state.moduleData;
        moduleData.rewardPoint = updatedRewardPoint;
        this.updateModuleData(moduleData);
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

    checkAndSaveModule: function () {
        var modifiedModule = this.state.moduleData;
        var oldModule = this.state.moduleMirror;
        var me = this;
        if ((modifiedModule.modulePrice !== oldModule.modulePrice) || (modifiedModule.rewardPoint !== oldModule.rewardPoint)) {
            return Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        ctrCls={"module-buttons-container full-app-overlay mooc-price-override"}
                        displayIcon={false}
                        messageText={S.getLocaleText("skillDetailedView.creation.modulePricing.priceAssignmentConfirmation")}
                        onCancel={function () {
                            Skilltron.app.AppHelper.hideUserAlert();
                        }}
                        onSubmit={function () {
                            Skilltron.app.AppHelper.hideUserAlert();
                            me.saveUpdatedModule();
                        }}>
                    </SkilltronUI.util.CorporateUserConfirmationAlert>
                </SkilltronUI.util.LocalizedOverlay>)
            });
        }
        else {
            this.saveUpdatedModule();
        }
    },

    saveUpdatedModule: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.updation.saveInprogressMooc")});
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
                if(me.props.user.getApprovalWorkflowConfig()?.isEnabled){
                    me.saveApprovalWorkflowForEntity();
                }
            }
        });
        updateModuleOperation.submitRequest();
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
