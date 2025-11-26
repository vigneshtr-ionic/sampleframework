import { getSelfPacedPreRequisiteModules } from "../../../../../helpers/FilterUtilHelper";
import { TrainerSearchTabsV2 } from "../../../../../model/enum/TrainerSearchTabsV2";
import { isLearnerAdditionAllowed } from "../../../../versioning/helper/VersioningHelper";
import VersioningSettings from "../../../../versioning/trainerView/VersioningSettings";
import CustomNotificationView from "../../../../customNotification/views/CustomNotificationView";
import EsignSetting from "../../../../eSign/TrainerView/EsignSetting";
import Banner from "../../../../../components/Banner";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail.designer");
const MAX_DUE_DAYS=999;
SkilltronUI.view.skilldetail.designer.ModuleSettingsView = React.createClass({
    propTypes: {
        moduleData: React.PropTypes.any,
        skillId: React.PropTypes.number,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        canEdit: React.PropTypes.bool,
        onModuleSettingsChange: React.PropTypes.func,
        saveModule: React.PropTypes.func,
        onSettingSave: React.PropTypes.func,
        workflowList: React.PropTypes.array,
        managerTypes: React.PropTypes.array,
        workflowListDetails: React.PropTypes.object,
        selectedWorkflowId: React.PropTypes.string,
        onWorkflowChange: React.PropTypes.func,
        canShowWarning: React.PropTypes.bool,
        esignaturesTemplates:  React.PropTypes.array,
    },
    getDefaultProps: function () {
        return {
            canEdit: false,
            onModuleSettingsChange: Utils.emptyFn,
            saveModule: Utils.emptyFn,
            onSettingSave: Utils.emptyFn,
            workflowList: [],
            managerTypes: [],
            workflowListDetails: {},
            selectedWorkflowId: "",
            onWorkflowChange: Utils.emptyFn,
            canShowWarning: false,
            esignaturesTemplates: []
        };
    },

    getInitialState: function () {
        return {
            allowedModuleOptions: [],
            selectedRemedialModuleIds: this.props.moduleData.moduleRemedials.map(function (module) {
                return {
                    value: module.moduleId,
                    label: module.name
                };
            }),
            selectedModules: this.props.moduleData.preRequisiteModules.map(function (module) {
                return {
                    value: module.moduleId,
                    label: module.name,
                    hasMultipleversions : (module.moduleId < module.latestVersionId || module.versionNumber > 1)
                };
            }),
            confirmedPreReqModules: this.props.moduleData.preRequisiteModules.map(function (module) {
                return {
                    value: module.moduleId,
                    label: module.name,
                    hasMultipleversions: (module.moduleId < module.latestVersionId || module.versionNumber > 1)
                };
            }),
            selectedModuleIds:this.props.moduleData.preRequisiteModules.map(function (module) {
                return module.moduleId;
            }),
            confirmedPreReqModuleIds:this.props.moduleData.preRequisiteModules.map(function (module) {
                return module.moduleId;
            }),
            availableRemedialModules: [],
            fetchRemedialModules: true,
            showAdvancedSetting: false,
            showSelectPreRequisiteModules: false,
            udfUpdateKey: new Date().valueOf(),
            inputSearchtext: ''
        };
    },

    componentDidMount: function () {
        window.addEventListener('on-search', this.triggerNewSearch.bind(this));
        window.addEventListener('journeyContentHandler', this.handleModuleSelection.bind(this));
    },

    componentWillUnmount: function () {
        window.removeEventListener("journeyContentHandler",this.handleModuleSelection.bind(this))
        window.removeEventListener("on-search",this.triggerNewSearch.bind(this));
    },

    triggerNewSearch: function (e) {
        this.setState({
            inputSearchtext: e.detail.term
        })
    },


    handleModuleSelection: function (e) {
       const moduleData = {
         moduleId: e.detail.id,
         name: e.detail.title,
         versionNumber: e.detail?.versionNumber || 0
       };
       this.onModuleSelection(moduleData);
    },

    renderMandatorySettingsOptions: function (isEnrollmentDisabled = false, disableCls = " ") {

        var affectedSettingCount = 0;
        if (this.props.moduleData.moduleRemedials.length > 0) {
            affectedSettingCount += 1;
        }
        if (this.props.moduleData.preRequisiteModules.length > 0) {
            affectedSettingCount += 1;
        }
        if (this.props.moduleData.isPrivate) {
            affectedSettingCount += 1;
        }

        var countText = "";
        if (affectedSettingCount > 0) {
            countText = <div className={"change-count-span"}>
                {affectedSettingCount}
            </div>;
        }

        var mandatorySettingLabel = S.getLocaleText("skillDetailedView.creation.moduleSettings.pushEnrollmentHeading");
        return <div className={`settings-group mandatory-settings ${disableCls}`}>
            <div className={"settings-heading"}>
                {mandatorySettingLabel}
                <div className={"advanced-setting-label"}>
                    <AppButton buttonCls={"advanced-setting-button"}
                               buttonLabel={S.getLocaleText("skillDetailedView.creation.moduleSettings.advancedSettingsLabel")}
                               clickHandler={this.showAdvanceSetting}>
                        {countText}
                    </AppButton>
                </div>
            </div>
            <div className={"settings-rows"}>
                <SkilltronUI.util.Tooltip
                    position={Skilltron.model.PositionTypes.RIGHT}
                    ctrCls={"module-enrollment-setting-tooltip"}
                    message={S.getLocaleText("versioning.trainerView.pushEnrolmentDisableTooltip")}
                    hideTooltip={!isEnrollmentDisabled}>
                    <SkilltronUI.util.RadioGroup
                        options={this.getMandatorySettingOptions()}
                        onChange={this.setModuleMandatorySetting} ctrCls={"mandatory-setting"}
                        value={this.getValueForModuleMandatorySetting()}/>
                </SkilltronUI.util.Tooltip>
            </div>
        </div>
    },

    renderSelfEnrollmentSettingOptions: function (isEnrollmentDisabled = false, disableCls = " ") {
        return <div className={`settings-group selfenrollment-settings ${disableCls}`}>
            <div className={"settings-heading"}>
                {S.getLocaleText("skillDetailedView.creation.moduleSettings.selfEnrollmentHeading")}
            </div>
            <div className={"settings-rows"}>
                <SkilltronUI.util.Tooltip
                    position={Skilltron.model.PositionTypes.RIGHT}
                    ctrCls={"module-enrollment-setting-tooltip self"}
                    message={S.getLocaleText("versioning.trainerView.selfEnrolmentDisableTooltip")}
                    hideTooltip={!isEnrollmentDisabled}>
                    <SkilltronUI.util.RadioGroup
                        options={this.getSelfEnrollmentSettingOptions()}
                        onChange={this.setModuleEnrollmentSetting} ctrCls={"enrolment-setting"}
                        value={this.getValueForModuleEnrollmentSetting()}/>
                </SkilltronUI.util.Tooltip>
            </div>
        </div>;
    },

    renderDueDateSetings: function () {
        const { moduleData,user } = this.props;
        const { isVersionEnabled ,isDueLockNeeded, isFixedDueDate} = moduleData;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
        const checkBoxLabel =   (isVersionEnabled && versionConfig?.isVersionEnabled) ?
                                S.getLocaleText("versioning.trainerView.versionSetting.lockSettingLabel")
                                : S.getLocaleText("skillDetailedView.creation.moduleSettings.lockSettingLabel");

        return <div className={"settings-group duedate-settings"}>
            <div className={"settings-heading"}>
                {S.getLocaleText("skillDetailedView.creation.moduleSettings.dueDateSettings")}
                <SkilltronUI.util.Checkbox
                    checkBoxLabel={checkBoxLabel}
                    onCheckboxChange={this.updateLockSetting}
                    checked={isDueLockNeeded}
                    cls={"setting-row lock-settings"}/>
            </div>
            <div className={"settings-rows"}>
                <SkilltronUI.util.RadioGroup options={this.getDueDateSettingOptions()}
                                             key={isFixedDueDate}
                                             onChange={this.setDueDatePreference} ctrCls={"duedate-setting setting-row"}
                                             value={isFixedDueDate}/>

            </div>
            {this.renderDueDateBanner()}
        </div>
    },

    renderDueDateBanner: function () {
        const bannerMsg = S.getLocaleText("skillDetailedView.creation.moduleSettings.dueDateChangeBannerText");
        return  (
            <Banner
                bannerMsg={bannerMsg}
                ctrCls={"version-setting-info"}
            />
        )
    },

    renderAutoResetSetings: function () {
        if(!this.props.user.isAutoResetAllowed()){
            return (null);
        }
        var moduleData = this.props.moduleData;
        return <div className={"settings-group autoreset-settings"}>
            <div className={"settings-heading"}>
                {S.getLocaleText("skillDetailedView.creation.moduleSettings.autoResetSettings")}
            </div>
            <div className={"settings-rows"}>
                <SkilltronUI.util.RadioGroup options={this.getAutoResetSettingOptions()}
                                             key={moduleData.isAutoResetEnabled}
                                             onChange={this.setAutoResetDelay} ctrCls={"setting-row"}
                                             value={moduleData.isAutoResetEnabled}/>

            </div>
        </div>
    },

    render: function () {
        var readOnlyCls = "", priceOverRideWidget = "", pointsOverrideWidget = "";

        const {
            moduleData = {},
            user = {},
            userContext = 0,
            canEdit = false
        } = this.props;

        if (!moduleData.isDraft() && (!canEdit || !user.canPublishSelfPacedModules())) {
            readOnlyCls = "read-only";
        }
        var learnerWalletConfig = new Skilltron.model.LearningWalletConfiguration(user.getLearningWalletConfig());
        if (learnerWalletConfig.enabled) {
            priceOverRideWidget =
                <div className="col-2">
                    <SkilltronUI.view.skilldetail.ModulePriceOverrideComponent ctrCls={"self-paced-pricing"}
                                                                               moduleData={moduleData}
                                                                               user={user}
                                                                               userContext={userContext}
                                                                               onPriceUpdate={this.updateModulePrice}
                                                                               onRewardUpdate={this.updateModuleReward}/>
                </div>
        }
        pointsOverrideWidget =
            <SkilltronUI.view.skilldetail.LeaderPointsOverrideComponent moduleData={moduleData}
                                                                        user={user}
                                                                        userContext={userContext}
                                                                        onPointsUpdate={this.updateLeaderboardPoints}/>

        const isEnrollmentDisabled = !isLearnerAdditionAllowed(moduleData);
        const disableCls = isEnrollmentDisabled ? " versioning-ctr disable-module-enrollment-setting " : " ";

        return <Scrollbars autoHide={true} className={"module-settings-view-scroll-bar"}>
            <div
                className={"col-xs-12 col-md-10 col-sm-12 col-lg-10 col-lg-offset-1 col-md-offset-1" +
                " module-settings-view " + readOnlyCls}>
                <div className="enrollment-settings-group with-price-override">
                    <div className="top-row">
                        <div className="col-1">
                            {this.renderMandatorySettingsOptions(isEnrollmentDisabled, disableCls)}
                            {this.renderSelfEnrollmentSettingOptions(isEnrollmentDisabled, disableCls)}
                            {this.renderVersioningSettings()}
                            {this.renderModuleBuzzConfiguraion()}
                            {this.renderEsignature()}
                        </div>
                        <div className="col-2">
                        {priceOverRideWidget}
                        {pointsOverrideWidget}
                        </div>
                    </div>
                    {this.renderDiscoverabilitySettings()}
                    {this.renderDueDateSetings()}
                    {this.renderCustomizedNotificationSettings()}
                    {this.renderAdvanceSetting()}
                    {this.renderSelectPreRequisiteModules()}
                </div>
            </div>
        </Scrollbars>
    },

    onCostChange: function (moduleCost) {
        this.props.moduleData.setModuleCost(moduleCost);
    },

    renderDiscoverabilitySettings: function () {
        // var showUdfOptions = (this.props.moduleData.targetAudienceFor !== 0);
        return <SkilltronUI.view.skilldetail.ModuleDiscoverabilitySettingsView
            udfUpdateKey={this.state.udfUpdateKey}
            skillId={this.props.skillId}
            user={this.props.user}
            showUdfOptions={true}
            onSettingsChange={this.updateDiscoverabilityChanges}
            discoverabilityData={this.props.moduleData.discoverabilityData}
            isMoocModule={this.props.moduleData.isImportedModule()}
            ctrCls={"settings-group target-audiences"}
            canShowApprovalWorkflow={true} // can update after API call
            selectedWorkflowId={this.props.selectedWorkflowId}
            workflowList={this.props.workflowList}
            managerTypes={this.props.managerTypes}
            workflowListDetails={this.props.workflowListDetails}
            onWorkflowChange={this.props.onWorkflowChange}
            onCostChange={this.onCostChange}
            entityCost={this.props.moduleData.moduleCost}
            isVersionEnabled = {this.props.moduleData.isVersionEnabled}
            isModuleAuthor={this.props.moduleData.isCurrentUserIsModuleAuthor(this.props.user.userId)}
            />
    },

    getMandatorySettingOptions: function () {
        var options = [
            {
                value: 1,
                label: this.props.moduleData.isDraft() && !this.props.moduleData.isInReOpenedState() ?
                    S.getLocaleText("skillDetailedView.creation.moduleSettings.toallexistingandnewlearner") :
                    S.getLocaleText("skillDetailedView.creation.moduleSettings.toallnewlearner")
            }
        ];
        var isListTypeUDFPresent = this.checkIfListTypeUDFPresent();
        if (isListTypeUDFPresent) {
            options.push({
                value: 2,
                label: this.props.moduleData.isDraft() && !this.props.moduleData.isInReOpenedState() ?
                    S.getLocaleText("skillDetailedView.creation.moduleSettings.toexistingandnewwithTA") :
                    S.getLocaleText("skillDetailedView.creation.moduleSettings.tonewlearnerswithTA")
            });
        }
        options.push({
            value: 0,
            label: S.getLocaleText("skillDetailedView.creation.moduleSettings.laterlearnerselection")
        });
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

    getSelfEnrollmentSettingOptions: function () {
        var options = [
            {
                value: 0,
                label: S.getLocaleText("skillDetailedView.creation.moduleSettings.donotAllowAllSelfEnroll")
            },
            {
                value: 1,
                label: S.getLocaleText("skillDetailedView.creation.moduleSettings.allowAllSelfEnroll")
            }
        ];
        if (this.props.user.isContentPermissionsEnabled() && this.props.moduleData.isImportedModule()) {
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

    getDueDateSettingOptions: function () {
        const { moduleData, user } = this.props;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
        const { isFixedDueDate, moduleCompletionDays, publishDate, isOptedPublishLater, moduleDueDate , isVersionEnabled} = moduleData;
        const dueDaysLabel =    (isVersionEnabled && versionConfig?.isVersionEnabled) ?
                                S.getLocaleText("versioning.trainerView.versionSetting.dueDays") :
                                S.getLocaleText("skillDetailedView.creation.moduleSettings.dueDays");
        let dueInDays = 5;
        if (isFixedDueDate) {
            dueInDays = "";
        }
        else {
            dueInDays = moduleCompletionDays || 5; // Default 5
            moduleData.setModuleDueDate((publishDate) ? moment(publishDate).add(moduleCompletionDays, 'days') : moment().add(moduleCompletionDays, 'days'));
        }

        var dueDateWarning = "", minDate;
        if (isOptedPublishLater) {
            dueDateWarning = <div className="setting-desc">
                {S.getLocaleText("skillDetailedView.creation.moduleSettings.scheduledDateWarning").format(moment(publishDate).format("MMM Do, YYYY h:mm A"))}
            </div>;
            minDate = publishDate;
        }

        return [
            {
                value: true,
                label: (<div className={"setting-text"}>
                    {S.getLocaleText("skillDetailedView.creation.moduleSettings.fixedDueDate")}
                    <div className={"due-date"}>
                        <SkilltronUI.util.DateTimePicker ctrCls="module-due-date"
                                                         placeholder={S.getLocaleText("common.dateAndTime")}
                                                         disallowPastDateSelection={true}
                                                         minDateValue={minDate}
                                                         timeInterval={(15 * 60)}
                                                         initialValue={(!isFixedDueDate) ? "" : moduleDueDate}
                                                         onDateChange={this.setModuleDueDate}
                                                         autoOpenOnValidation={false}/>
                    </div>
                    {dueDateWarning}
                </div>)
            },
            {
                value: false,
                label: (<div className={"setting-text due-days-section"}>
                    {dueDaysLabel}
                    <SkilltronUI.util.ActionInput ctrCls={"due-days"} allowDecimal={true}
                                                  value={dueInDays}
                                                  max={MAX_DUE_DAYS}
                                                  onChange={this.setDueOnDays}
                                                  allowOnlyNumbers={true}/>
                    {S.getLocaleText("skillDetailedView.creation.moduleSettings.daysPostEnrollment")}
                </div>)
            }
        ]
    },

    getAutoResetSettingOptions: function () {
        const { moduleData, user } = this.props;
        const { isVersionEnabled, resetDelayInDays : resetDelay ,isAutoResetEnabled } = moduleData;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
        const autoResetDelayLabel = (isVersionEnabled && versionConfig?.isVersionEnabled)?
                                    S.getLocaleText("versioning.trainerView.versionSetting.autoResetDelay")
                                    :S.getLocaleText("skillDetailedView.creation.moduleSettings.autoResetDelay");

        return [
            {
                value: false,
                label: (<div className={"setting-text"}>
                    {S.getLocaleText("skillDetailedView.creation.moduleSettings.disableAutoReset")}
                </div>)
            },
            {
                value: true,
                label: (<div className={"setting-text due-days-section"}>
                    {autoResetDelayLabel}
                    <SkilltronUI.util.ActionInput ctrCls={"due-days"} allowDecimal={false}
                                                  value={isAutoResetEnabled ? resetDelay : ""}
                                                  max={MAX_DUE_DAYS}
                                                  onChange={this.setResetDelayInDays}
                                                  allowOnlyNumbers={true}/>
                    {S.getLocaleText(resetDelay === 1 ? "common.dayText" : "common.daysText")}
                </div>)
            }
        ]
    },

    getValueForModuleMandatorySetting () {
        const moduleData = this.props.moduleData;
        let value = moduleData.autoPublish ? 1 : 0;

        if ((this.props.user.isContentPermissionsEnabled() && this.props.moduleData.isImportedModule()) ||
            moduleData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.PUSH_ONLY ||
            moduleData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.BOTH) {
            value = 2;
        }
        return value;
    },

    getValueForModuleEnrollmentSetting () {
        const moduleData = this.props.moduleData;
        let value = moduleData.discoverabilityData.isSelfEnrollmentAllowed ? 1 : 0;

        if ((this.props.user.isContentPermissionsEnabled() && this.props.moduleData.isImportedModule()) ||
            moduleData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY ||
            moduleData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.BOTH) {
            value = 2;
        }
        return value;
    },

    setResetDelayInDays: function (days) {
        var moduleData = this.props.moduleData;
        moduleData.resetDelayInDays = Math.min(Math.max(1, days), 365);
        this.onModuleChange(moduleData);
    },

    setDueOnDays: function (days) {
        var moduleData = this.props.moduleData;
        moduleData.moduleCompletionDays = days;
        moduleData.moduleDueDate = (moduleData.publishDate) ? moment(moduleData.publishDate).add(days, 'days') : moment().add(days, 'days');
        this.onModuleChange(moduleData);
    },

    setModuleDueDate: function (dueDate) {
        var moduleData = this.props.moduleData;
        moduleData.moduleDueDate = moment(dueDate);
        this.onModuleChange(moduleData);
    },

    updateModulePrice: function (updatedPrice) {
        var moduleData = this.props.moduleData;
        moduleData.modulePrice = updatedPrice;
        this.onModuleChange(moduleData);
    },

    updateLeaderboardPoints: function(updatedPoints) {
        var moduleData = this.props.moduleData;
        moduleData.setModuleLeaderboardPoints({
            entityId: moduleData.moduleId,
            eventName: 'selfPacedModuleCompletion',
            points: updatedPoints
        })
    },

    updateModuleReward: function (updatedRewardPoint) {
        var moduleData = this.props.moduleData;
        moduleData.rewardPoint = updatedRewardPoint;
        this.onModuleChange(moduleData);
    },

    setDueDatePreference: function (selectedValue) {
        var moduleData = this.props.moduleData;
        moduleData.isFixedDueDate = selectedValue.value;
        if (selectedValue.value) {
            moduleData.moduleCompletionDays = 0;
        } else {
            moduleData.moduleCompletionDays = moduleData.moduleCompletionDays || 5;
            moduleData.moduleDueDate = (moduleData.publishDate) ? moment(moduleData.publishDate).add(moduleData.moduleCompletionDays, 'days') : moment().add(moduleData.moduleCompletionDays, 'days');
        }
        this.onModuleChange(moduleData);
    },

    setAutoResetDelay: function (selectedValue) {
        var moduleData = this.props.moduleData;
        moduleData.isAutoResetEnabled = selectedValue.value;
        this.onModuleChange(moduleData);
    },

    setModuleMandatorySetting: function (selectedOption) {
        const prevValue = this.getValueForModuleMandatorySetting();
        var moduleData = this.props.moduleData;

        if (prevValue === selectedOption.value) {
            return;
        }
        var updatedSettingValue = selectedOption.value;
        var targetAudienceFor = 0;
        if (updatedSettingValue !== 2) {
            targetAudienceFor = (moduleData.targetAudienceFor !== 0 && moduleData.targetAudienceFor !== Skilltron.model.skill.SkillModule.TargetAudienceOptions.PUSH_ONLY)
                ? Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY : 0;
        } else {
            targetAudienceFor = (moduleData.targetAudienceFor !== 0) ? Skilltron.model.skill.SkillModule.TargetAudienceOptions.BOTH : Skilltron.model.skill.SkillModule.TargetAudienceOptions.PUSH_ONLY;
        }
        moduleData.autoPublish = (updatedSettingValue !== 0);
        moduleData.targetAudienceFor = targetAudienceFor;
        this.setState({
            udfUpdateKey: new Date().valueOf()
        }, function () {
            this.onModuleChange(moduleData);
        });
    },

    setModuleEnrollmentSetting: function (selectedOption) {
        const prevValue = this.getValueForModuleEnrollmentSetting();
        var moduleData = this.props.moduleData;

        if (prevValue === selectedOption.value) {
            return;
        }
        var updatedSettingValue = selectedOption.value;
        var targetAudienceFor = 0;
        if (updatedSettingValue !== 2) {
            targetAudienceFor = (moduleData.targetAudienceFor !== 0 && moduleData.targetAudienceFor !== Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY)
                ? Skilltron.model.skill.SkillModule.TargetAudienceOptions.PUSH_ONLY : 0;
        } else {
            targetAudienceFor = (moduleData.targetAudienceFor !== 0) ? Skilltron.model.skill.SkillModule.TargetAudienceOptions.BOTH : Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY;
        }
        moduleData.discoverabilityData.isSelfEnrollmentAllowed = (updatedSettingValue !== 0);
        moduleData.targetAudienceFor = targetAudienceFor;
        this.setState({
            udfUpdateKey: new Date().valueOf()
        }, function () {
            this.onModuleChange(moduleData);
        });

    },

    updateDiscoverabilityChanges: function (updatedDiscoverabilityData) {
        var moduleData = this.props.moduleData;
        moduleData.discoverabilityData = updatedDiscoverabilityData;
        this.onModuleChange(moduleData);
    },

    onModuleChange: function (updatedModule) {
        this.props.onModuleSettingsChange(updatedModule);
    },

    updateCanShowWarning: function(value){
        this.setState({
            canShowWarning: value
        })
    },

    updateLockSetting: function () {
        var moduleData = this.props.moduleData;
        moduleData.isDueLockNeeded = !moduleData.isDueLockNeeded;
        this.onModuleChange(moduleData);

        this.updateCanShowWarning(moduleData.isDueLockNeeded);
    },

    showAdvanceSetting: function () {
        this.setState({
            showAdvancedSetting: true
        });
    },

    hideAdvancedSetting: function () {
        this.setState({
            showAdvancedSetting: false
        });
    },

    renderAdvanceSetting: function () {
        var advancedSetting = "";
        if (this.state.showAdvancedSetting) {
            advancedSetting = <div className={"setting-overlay"}>
                <div className="col-xs-10 advance-setting-alert user-alert">
                    <div className={"popup-heading"}>
                        <div className={"heading-text"}>
                            {S.getLocaleText("skillDetailedView.creation.moduleSettings.advancedSettingsLabel")}
                        </div>
                        <div className={"heading-close-btn"}>
                            <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"+"}
                                       clickHandler={this.hideAdvancedSetting}/>
                        </div>
                    </div>
                    <div className={"setting-container"}>
                        <Scrollbars autoHide={true}>
                            {this.renderLaunchOnDateSelector()}
                            {this.renderPreRequisiteModuleSelector()}
                            {this.renderRemedialModules()}
                            {this.renderEditPermissions()}
                            {this.renderAutoResetSetings()}
                        </Scrollbars>
                    </div>
                    <div className={"button-container"}>
                        <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"common.cancelButton"}
                                   clickHandler={this.hideAdvancedSetting}/>
                        <AppButton buttonCls={"close-icon"} buttonLabel={"common.saveButton"}
                                   clickHandler={this.saveModulePublishingSettings}/>
                    </div>
                </div>
            </div>;
        }
        return advancedSetting;
    },

    renderEditPermissions: function () {
        const { moduleData, user } = this.props;
        const { isVersionEnabled, authorUserId, isPrivate } = moduleData;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
        const checkBoxLabel =   (isVersionEnabled && versionConfig?.isVersionEnabled) ?
                                S.getLocaleText("versioning.trainerView.versionSetting.privatemoduleLabel")
                                :S.getLocaleText("moduleDetailedView.modulepublishing.privatemoduleLabel")

        if (authorUserId !== 0 && authorUserId !== user.userId) {
            return "";
        }
        return <div className={"settings-group launch-setting"}>
            <div className={"settings-heading"}>
                {S.getLocaleText("skillDetailedView.creation.editPermissionLabel")}
            </div>
            <SkilltronUI.util.Checkbox
                checkBoxLabel={checkBoxLabel}
                onCheckboxChange={this.updatePrivateSettings}
                checked={isPrivate}
                cls={"setting-row lock-settings"}/>
        </div>;
    },

    renderModuleBuzzConfiguraion:function(){
        if ((this.props.moduleData.authorUserId !== 0 && this.props.moduleData.authorUserId !== this.props.user.userId)||!this.props.user.isBuzzEnabled()) {
            return "";
        }
        return <div className={"settings-group launch-setting"}>
            <div className={"settings-heading"}>
                {S.getLocaleText("skillDetailedView.creation.socialLearningLabel")}
            </div>
            <div className="settings-rows">
                <SkilltronUI.util.Checkbox
                    checkBoxLabel={S.getLocaleText("moduleDetailedView.modulepublishing.allowBuzzLabel")}
                    onCheckboxChange={this.updateModuleBuzzConfiguration}
                    checked={this.props.moduleData.isBuzzEnabled}
                    cls={"setting-row lock-settings"}/>
            </div>
        </div>;
    },

    renderLaunchOnDateSelector: function () {
        var moduleData = this.props.moduleData;
        return <div className={"settings-group launch-setting launched-on"}>
            <div className={"settings-heading"}>
                {S.getLocaleText("skillDetailedView.creation.launchOnLabel")}
            </div>
            <SkilltronUI.util.Checkbox
                cls={"setting-row"}
                checkBoxLabel={<div className={"setting-text"}>
                    {S.getLocaleText("skillDetailedView.creation.launchOnDateLabel")}
                    <div className={"due-date"}>
                        <SkilltronUI.util.DateTimePicker ctrCls="module-due-date launch-date"
                                                         placeholder={S.getLocaleText("common.dateAndTime")}
                                                         initialValue={moduleData.launchDate}
                                                         onDateChange={this.setLaunchDate}
                                                         autoOpenOnValidation={false}/>
                    </div>
                </div>}
                checked={true}/>
        </div>;
    },

    renderRemedialModules: function () {
        const { availableRemedialModules = [], fetchRemedialModules = false } = this.state;

        if(this.canRenderRemedialModules()){
            if (availableRemedialModules.length > 0 && !fetchRemedialModules) {
                return this.renderRemedialModuleSelector()
            }else if(fetchRemedialModules){
                this.getRemedialModules();
                return <div className="loading-spinner"/>;
            }
        }
    },

    renderUdfRestrictionsMessage: function () {
        var toRender = "";
        var selectedPreRequisiteModuleIds = (this.state.selectedRemedialModuleIds || []).map(function (item) {
            return item.value;
        });
        var udfRestrictedRemedials = this.getUdfRestrictedRemedialModules(selectedPreRequisiteModuleIds);
        if (udfRestrictedRemedials.length > 0) {
            var restrictedModuleNames = udfRestrictedRemedials.map(function (module) {
                return module.label;
            });
            toRender = <div className="module-visibility-desc remedial-info common">
                <div className={"warning-message"}>
                    <AppIcon iconCls={"icon-info"}/>
                    {S.getLocaleText("moduleDetailedView.modulepublish.udfRestrictedRemedialAlert")}
                </div>
                <span className={"module-name"}>
                    {restrictedModuleNames.join(", ")}
                </span>
            </div>
        }
        return toRender;
    },

    renderPreRequisiteModuleSelector: function () {
        const { moduleData,user } = this.props;
        const { isVersionEnabled } = moduleData;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
        const prerequisiteHeading = (isVersionEnabled && versionConfig?.isVersionEnabled) ?
                                    S.getLocaleText("versioning.trainerView.versionSetting.prerequisiteHeading")
                                    :S.getLocaleText("skillDetailedView.creation.prerequisiteHeading");

        return <div className={"settings-group prerequisite-setting"}>
                    <div className={"settings-heading"}>
                        {prerequisiteHeading}
                        <AppButton buttonCls={"close-button secondary-button"} buttonLabel={"skillDetailedView.creation.moduleSettings.selectModules"}
                                   clickHandler={this.showSelectPreRequisitesModules}/>
                    </div>
                    {this.state.selectedModules.length>0 &&
                        <div className="selected-prerequisite-modules setting-row">{this.getModules()}</div>
                    }
                    {this.renderVersionedModulePrequisiteInfo()}
            </div>;
    },

    getUdfRestrictedRemedialModules: function (remedialModuleIds) {
        return this.state.availableRemedialModules.filter(function (module) {
            return remedialModuleIds.contains(module.value) && module.data.discoverabilityData.udfValues.length > 0;
        });
    },

    getModules:function(){
        var selectedModules=this.state.selectedModules,me=this,toRender="";
        toRender=selectedModules.map(function(module){
            return(
                <div className="module-item" key={module.value}>
                    <span onClick={me.clearSelectedModule.bind(null,module.value)}>x</span>
                    {module.label}
                </div>
            );
        });
        return toRender;
    },

    clearSelectedModule:function(moduleId){
        var selectedModules=this.state.selectedModules.filter(function(module){
            return module.value!==moduleId;
        });
        var selectedModuleIds=this.state.selectedModuleIds.filter(function(module){
            return module!==moduleId;
        });
        this.setState({
            selectedModules:selectedModules,
            selectedModuleIds:selectedModuleIds,
            confirmedPreReqModules:selectedModules,
            confirmedPreReqModuleIds:selectedModuleIds
        });
    },

    handleRemedialModuleSelection: function (selectedModules) {
        this.setState({
            selectedRemedialModuleIds: selectedModules
        });
    },

    setLaunchDate: function (date) {
        var moduleData = this.props.moduleData;
        moduleData.setLaunchDate(date);
        this.onModuleChange(moduleData);
    },

    updatePrivateSettings: function (isChecked) {
        var moduleData = this.props.moduleData;
        moduleData.setIsPrivate(!isChecked);
        this.onModuleChange(moduleData);
    },

    updateModuleBuzzConfiguration:function(isChecked){
        var moduleData = this.props.moduleData;
        moduleData.setModuleBuzzConfiguration(!isChecked);
        this.onModuleChange(moduleData);
    },

    getPreRequisiteModules: function () {
        var me = this;
        // Ajax call to get the potential list of pre-req modules for the user to select
        var getPreRequisiteModulesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getPotentialPreRequisiteModules?moduleId={0}"
                .format(this.props.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var allowedModulesData = JSON.parse(data), allowedModuleOptions = [];
                allowedModulesData.forEach(function (moduleData) {
                    var moduleEntity = new Skilltron.model.skill.SkillModule(moduleData);
                    allowedModuleOptions.push({
                        value: moduleEntity.moduleId,
                        moduleName: moduleEntity.name,
                        label: moduleEntity.name
                    });
                });
                me.setState({
                    allowedModuleOptions: allowedModuleOptions
                });
            }
        });
        getPreRequisiteModulesOperation.submitRequest();
    },

    canRenderRemedialModules: function () {
        const { moduleData = {}, user = {}} = this.props;
        const quizActivities = moduleData.activities.filter(function (activity) {
            return activity.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ;
        });
        let mandatoryQuizzes = [];
        if (quizActivities.length > 0) {
            mandatoryQuizzes = quizActivities.filter(function (quiz) {
                const quizSettings = new Skilltron.model.quiz.QuizSettings(JSON.parse(quiz.metaInformation));
                return quizSettings.isMandatoryPassEnabled(quiz.isMandatory);
            });
        }
        return user.isRemedialModulesEnabled() && mandatoryQuizzes.length > 0
    },

    getRemedialModules: function () {
        var me = this;
        var getRemedialModulesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModulesForRemedial/{0}".format(this.props.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var response = JSON.parse(data);
                var responses = response.map(function (response) {
                    return {
                        value: response.moduleId,
                        label: "{0} ({1})".format(response.name, response.skillName),
                        data: response
                    };
                });
                me.setState({
                    fetchRemedialModules: false,
                    availableRemedialModules: responses
                });
            }
        });
        getRemedialModulesOperation.submitRequest();
    },

    saveModulePublishingSettings: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.modulepublish.savingSettingsInProgress")
        });
        var selectedPreRequisiteModuleIds = (this.state.selectedModules || []).map(function (item) {
            return item.value;
        });
        var selectedRemedials = (this.state.selectedRemedialModuleIds || []).map(function (module) {
            return module.value;
        });

        var me = this, moduleToUpdate = this.props.moduleData;
        moduleToUpdate.discoverabilityData.moduleId = moduleToUpdate.moduleId;
        moduleToUpdate.metaInformation = JSON.stringify(moduleToUpdate.getMetaInformationObject());
        moduleToUpdate.moduleRemedialIds = selectedRemedials;
        moduleToUpdate.prerequisiteModuleIds = selectedPreRequisiteModuleIds;

        var publishModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateSelfPacedmodule"),
            parameterString: JSON.stringify(moduleToUpdate),
            callback: function (data) {
                moduleToUpdate.setRemedialModules((me.state.selectedRemedialModuleIds || []).map(function (module) {
                    return {moduleId: module.value, name: module.label};
                }));
                var filteredPreRequisites = (me.state.selectedModules || []).filter(function (module) {
                    return selectedPreRequisiteModuleIds.contains(module.value);
                });
                moduleToUpdate.setPrerequisiteModules((filteredPreRequisites || []).map(function (module) {
                    return {moduleId: module.value, name: module.label};
                }));
                me.setState({
                    showAdvancedSetting: false
                }, function () {
                    me.onModuleChange(moduleToUpdate);
                    me.props.onSettingSave(moduleToUpdate);
                    Skilltron.app.AppHelper.hideLoadingMask();
                });
            }
        });
        publishModuleOperation.submitRequest();
    },

    showSelectPreRequisitesModules: function () {
        this.setState({
            showAdvancedSetting: false,
            showSelectPreRequisiteModules: true
        });
    },

    renderSelectPreRequisiteModules: function () {
        const  preRequisiteFilterValues = getSelfPacedPreRequisiteModules();
        var selectPreRequisiteModules="";
        if (this.state.showSelectPreRequisiteModules) {
                var proceedBtnLabel = S.getLocaleText("common.proceed");
                selectPreRequisiteModules=<SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                    <div className={"import-activities-container module-search-results-view"}>
                        <div className="clear-search" onClick={this.hideModuleSelection}>
                            <AppIcon iconCls="corp-close-icon" ctrCls="close-icon" isNewIcon={true} />
                        </div>
                        <div className="explore-preview-container below-search-header">
                            {this.props.user.isCerebroSearchEnabled()
                                ? (
                                    <div className="pre-requisites-new-search-view">
                                        <SkilltronUI.view.searchV2.SearchBarV2
                                            searched={this.state.inputSearchtext?.trim().length > 0 && this.state.inputSearchtext!=="*"}
                                            value={this.state.inputSearchtext}
                                            userContext={this.props.userContext}
                                            excludeContentSuggestions={true}
                                            placeholder={S.getLocaleText("exploreView.searchInputPlaceHolder")}
                                            isArtifactSearchEnabled={false}
                                        />
                                        <div className="new-search-module-search-results-container">
                                            <SkilltronUI.view.searchV2.TrainerSearchWidgetV2
                                                moduleSearchText={this.state.inputSearchtext}
                                                user={this.props.user}
                                                hideTabs={true}
                                                currentTabId={TrainerSearchTabsV2.LEARNING_ITEM}
                                                showFilter={true}
                                                showFirst={['module']}
                                                allowedLearningTypes={['module']}
                                                isJourneyPage={true}
                                                selectModulesForStandardJourney={true}
                                                selectedLearningItems={this.state.selectedModules?.map((module) => ({ id: module.value }))}
                                                moduleIdsToExclude={[this.props.moduleData.moduleId]}
                                                filterOptionsToBeDisabled={["Content Type"]}
                                                selectedFilters={[
                                                    {
                                                        fieldName: 'content_type.keyword',
                                                        options: [
                                                            {
                                                                type: 'normal',
                                                                label: 'self-paced',
                                                                value: 'self-paced',
                                                            },
                                                            {
                                                                type: 'normal',
                                                                label: 'mooc',
                                                                value: 'mooc',
                                                            }
                                                        ],
                                                        searchTerm: '',
                                                        isTruncated: false,
                                                    },
                                                ]}
                                                excludeRetiredModules={true}
                                            />
                                        </div>
                                    </div>
                                )
                                : (
                                    <SkilltronUI.view.JourneyModuleListingView
                                        user={this.props.user}
                                        ctrCls="col-md-12 col-lg-12"
                                        userContext={this.props.userContext}
                                        toAllowModuleSelection={true}
                                        defaultFilters={preRequisiteFilterValues}
                                        onModuleSelection={this.onModuleSelection}
                                        addedModuleIdCollection={this.state.selectedModuleIds}
                                        includeFiltersInResponse={false}
                                        currentModuleId={this.props.moduleData.moduleId}
                                    />
                            )}
                        </div>
                        <div className={"button-container"}>
                            <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"common.cancelButton"}
                                       clickHandler={this.hideModuleSelection}/>
                            <AppButton buttonLabel={proceedBtnLabel}
                                       disabled={this.state.selectedModuleIds.length===0}
                                       buttonCls="add-activity-btn"
                                       clickHandler={this.getSelectedModules}/>
                        </div>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>;

        }
        return selectPreRequisiteModules;
    },

    onModuleSelection: function (moduleData) {
        var stateItem='selectedModules';
        var currentValues = [];
        Object.assign(currentValues, this.state[stateItem]);
        if(!this.state.selectedModuleIds.includes(moduleData.moduleId)){
            currentValues.push({
                value:moduleData.moduleId,
                label:moduleData.name,
                hasMultipleversions: moduleData?.versionNumber > 1
            });
        }
        else {
            var itemToRemove = this.removeSelectedModule(moduleData);
            currentValues.splice(itemToRemove, 1);
        }
        this.setState({
            selectedModules:currentValues
        },function(){
            this.getModulesIds();
        });

    },

    removeSelectedModule:function(moduleData){
        var index=this.state.selectedModuleIds.findIndex(function(moduleId){
            return moduleId===moduleData.moduleId;
        });
        return index;
    },

    getModulesIds:function(){
        var selectedModuleIds=[];
        this.state.selectedModules.forEach(function(moduleData){
            selectedModuleIds.push(moduleData.value);
        });
        this.setState({
            selectedModuleIds:selectedModuleIds
        });
    },

    hideModuleSelection: function () {
        this.setState({
            selectedModules:this.state.confirmedPreReqModules,
            selectedModuleIds:this.state.confirmedPreReqModuleIds,
            showSelectPreRequisiteModules:false,
            showAdvancedSetting:true,
            inputSearchtext: ''
        });
    },

    getSelectedModules:function(){
        const { selectedModules , selectedModuleIds } = this.state;
        this.setState({
            showSelectPreRequisiteModules:false,
            showAdvancedSetting:true,
            confirmedPreReqModules:selectedModules,
            confirmedPreReqModuleIds:selectedModuleIds,
            inputSearchtext: ''
        });
    },

    renderVersionedModulePrequisiteInfo () {
        const { confirmedPreReqModules } = this.state;
        const { user } = this.props;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
        const isAnyVersionedModuleAvailable = versionConfig?.isVersionEnabled && confirmedPreReqModules.some(({hasMultipleversions}) => hasMultipleversions === true);

        if(isAnyVersionedModuleAvailable){
            const sanitizedText = S.getLocaleText("skillDetailedView.creation.moduleSettings.versionedModulePrerequisiteInfo").sanitizeForXSS();
            return <div className="version-pre-req-ctr" dangerouslySetInnerHTML={{ __html: sanitizedText }}/>
        }
    },

    renderVersioningSettings: function (){
        const versionConfig = this.props.user.getPlatformModuleConfiguration().getVersionConfig();
        const canShowVersionSettings = !this.props.moduleData.isGoOneModule() && versionConfig?.isVersionEnabled;

        if(canShowVersionSettings){
            return (
                <VersioningSettings
                    onModuleChange = {this.onModuleChange}
                    moduleData = {this.props.moduleData}
                    isBeta={versionConfig.isBeta}
                />
            )
        }
    },

    renderRemedialModuleSelector: function(){
        const { availableRemedialModules, selectedRemedialModuleIds} = this.state;
        return (
            <div className={"settings-group remedial-setting"}>
                <div className={"settings-heading"}>
                    {S.getLocaleText("moduleDetailedView.modulePublish.remedialModuleLabel")}
                </div>
                <div className={"setting-row"}>
                    <SelectControl className="module-pre-req-selector"
                        key={selectedRemedialModuleIds.length}
                        backspaceToRemoveMessage={""}
                        placeholder={S.getLocaleText("skillDetailedView.creation.prerequisiteselectorplaceholder")}
                        multi={true} value={selectedRemedialModuleIds}
                        options={availableRemedialModules}
                        onChange={this.handleRemedialModuleSelection} />
                    {this.renderUdfRestrictionsMessage()}
                </div>
            </div>
        );
    },

    renderCustomizedNotificationSettings: function () {
        const { moduleData = {}, managerTypes = [], user = {} } = this.props;
        const { canShowWarning = false } = this.state;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
        const canShowVersionInfo = moduleData?.isVersionEnabled && versionConfig?.isVersionEnabled;
        const moduleDataObj = {
            moduleId: moduleData.moduleId,
            parentModuleId: moduleData.parentModuleId,
            programName: moduleData.programName,
            skillName: moduleData.skillName,
            moduleName: canShowVersionInfo ? `${moduleData.name} - ${moduleData.versionDetail.versionNumber}.0` : moduleData.name,
            moduleType: Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED
        }
        return (
            <CustomNotificationView
                moduleData={moduleDataObj}
                managerTypes={managerTypes}
                user={user}
                canShowLockModuleWarning={canShowWarning}
                updateCanShowWarning={this.updateCanShowWarning}
            />
        )
    },

    renderEsignature: function () {
        if (this.props.moduleData.isGoOneModule()){
            return null;
        }
        return (
            <EsignSetting
                isBeta={true}
                moduleData={this.props.moduleData}
                onModuleDataChange={this.onModuleChange}
                esignaturesTemplates={this.props.esignaturesTemplates}
            />
        );
    }
});
