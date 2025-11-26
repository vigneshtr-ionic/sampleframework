Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.assignment");

import SelectedUsersWithImage from "../../../components/SelectedUsersWithImage";
import CorporateUserConfirmationAlertV2 from "../../../components/CorporateUserConfirmationAlertV2";
import { fetchAssignmentSubmissionCount, checkIsSubmissionAvailable, canEditAdditionalEvaluators } from "./AssignmentHelper";

SkilltronUI.view.assignment.AssignmentSettingsView = React.createClass({
    propTypes: {
        assignmentId: React.PropTypes.number,
        user: React.PropTypes.object.isRequired,
        assignmentData: React.PropTypes.object.isRequired,
        onSave: React.PropTypes.func,
        onChangeAssignment: React.PropTypes.func,
        skillId: React.PropTypes.number,
        defaultAssignmentData: React.PropTypes.object,
        moduleId: React.PropTypes.number,
        moduleStatus: React.PropTypes.number,
        moduleType: React.PropTypes.number,
        onCancel: React.PropTypes.func,
        managerTypes: React.PropTypes.array,
        isEditable: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            skillId: 0,
            onSave: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            onChangeAssignment: Utils.emptyFn,
            moduleType: Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED,
            managerTypes: [],
            isEditable: true
        };
    },

    getInitialState: function () {
        return {
            toDisplayEvaluatorSelection: false,
            toEditEvaluators: false,
            assignmentData: this.getAssignmentData(this.props.assignmentData),
            selectedEvaluatorType: this.props.assignmentData.getAssignmentEvaluatorType(),
            selectedEvaluators: this.props.assignmentData.getAssignmentEvaluatorDetails(),
            participantSubmissionData: [],
            initialAssignmentData: this.getAssignmentData(this.props.assignmentData),
        };
    },

    componentDidMount: function () {
        const { assignmentData = {}, selectedEvaluatorType = 0} = this.state
        if(selectedEvaluatorType === 0 && this.props.user.isAdditionalEvaluatorsAllowedOnAssignment() && assignmentData.isGradingAllowed() && assignmentData.isAssignmentLaunched()){
            fetchAssignmentSubmissionCount(this.props.assignmentId, assignmentData.getDefaultBatch(), this.updateParticipantSubmission);
        }        
    },

    getAssignmentData: function (assignmentData) {
        var assignmentData = { ...assignmentData };
        assignmentData.responseSettings = JSON.stringify(
            assignmentData.responseSettings
        );
        assignmentData.gradingSettings = JSON.stringify(
            assignmentData.gradingSettings
        );
        assignmentData.assignmentMetaData = JSON.stringify({
            approxTimeToComplete: assignmentData.approxTimeToComplete,
            evaluators: assignmentData.evaluators,
            evaluatorType: assignmentData.evaluatorType,
            passPercentage: assignmentData.passPercentage,
            isPassNeeded: assignmentData.isPassNeeded,
            reattemptsAllowed: assignmentData.reattemptsAllowed,
            isPassCriteriaEditable: assignmentData.isPassCriteriaEditable,
            minEvaluatorCount: assignmentData.numberOfRequiredEvaluators,
        });

        return new Skilltron.model.assignment.AssignmentActivity(
            JSON.parse(JSON.stringify(assignmentData))
        );
    },

    updateParticipantSubmission: function(data){
        this.setState({
            participantSubmissionData : data
        })
    },

    render: function () {
        var {assignmentData,initialAssignmentData} = this.state;
        var isPageDirty =  JSON.stringify(assignmentData) !== JSON.stringify(initialAssignmentData);
      
        var saveBtn = "";
        var canDisableSave = !assignmentData.getApproxTimeToComplete() || assignmentData.getNumberOfRequiredEvaluators() === 0 || !isPageDirty; 
        if (!this.state.toDisplayEvaluatorSelection) {
            saveBtn = (
                <AppButton
                    buttonLabel="common.saveButton"
                    clickHandler={this.saveAssignmentSettings}
                    buttonCls="action"
                    buttonIconCls="icon-save"
                    disabled={canDisableSave}
                />
            );
        }

        return (
            <div className={"assignment-settings-container"}>
                <Scrollbars>
                    <div className="assignment-setting">
                        {this.renderModuleEvaluatorSettings()}
                        <div className="setting-subheading  timing-settings">
                            <div className="heading-text text-uppercase">
                                <AppIcon iconCls="icon-timing" />
                                {S.getLocaleText(
                                    "assignmentView.assignmentSettings.timingText"
                                )}
                            </div>
                            <div className="assignment-setting-container">
                                <div className="checkbox-container">
                                    <div className="summary-text">
                                        {S.getLocaleText(
                                            "assignmentView.assignmentSettings.timeRequiredText"
                                        )}
                                    </div>
                                    {this.renderDurationDropdown()}
                                </div>
                            </div>
                        </div>

                        {this.renderMarkingSettings()}

                        <div className="setting-subheading response-settings">
                            <div className="heading-text text-uppercase">
                                <AppIcon iconCls="icon-responses" />
                                {S.getLocaleText(
                                    "assignmentView.assignmentSettings.responseSubHeading"
                                )}
                            </div>
                            <div className="assignment-setting-container">
                                <div className="checkbox-container">
                                    <SkilltronUI.util.Checkbox
                                        checked={assignmentData.isAttachmentAllowed()}
                                        onCheckboxChange={this.onCheckboxChange}
                                        disabled={!this.isDraft()}
                                        data="allowAttachment"
                                    />
                                    <div className="summary-text">
                                        {S.getLocaleText(
                                            "assignmentView.assignmentSettings.allowAttachmentHeading"
                                        )}
                                    </div>
                                </div>
                                <div className="checkbox-container">
                                    <SkilltronUI.util.Checkbox
                                        checked={assignmentData.isWebcamAllowed()}
                                        onCheckboxChange={this.onCheckboxChange}
                                        disabled={!this.isDraft()}
                                        data="allowWebcam"
                                    />
                                    <div className="summary-text">
                                        {S.getLocaleText(
                                            "assignmentView.assignmentSettings.allowWebcamHeading"
                                        )}
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>
                </Scrollbars>
                <div className="button-container">
                    <AppButton
                        buttonCls={"close-icon secondary-button"}
                        buttonLabel={"common.cancelButton"}
                        clickHandler={this.hideSettings}
                    />
                    {saveBtn}
                </div>
                {this.checkAndRenderEvaluatorSelection()}
            </div>
        );
    },

    hideSettings: function () {
        this.props.onCancel();
    },

    setMaxPoints: function (index, newAllowedMaxpoint) {
        var assignmentData = this.state.assignmentData;
        assignmentData.setMaxPoints(index, newAllowedMaxpoint);
        this.props.onChangeAssignment();
    },

    renderDurationDropdown: function () {
        var assignmentData = this.state.assignmentData;

        return (
            <div>
                <SkilltronUI.util.ActionInput
                    allowOnlyNumbers={true}
                    parseValue={true}
                    inputType='number'
                    ctrCls="allow-count assignment-dropdown with-border without-spinner"
                    onChange={this.triggerCompletionTimeOption}
                    readonly={!this.isDraft()}
                    value={assignmentData.getApproxTimeToComplete()}
                />
                <span>
                    ({S.getLocaleText("common.minutes")})
                </span>
            </div>
        );
    },

    renderModuleEvaluatorSettings: function () {
        const {assignmentData, selectedEvaluatorType, selectedEvaluators, participantSubmissionData} = this.state;
        if (
            !this.props.user.isAdditionalEvaluatorsAllowedOnAssignment() ||
            !assignmentData.isGradingAllowed()
        ) {
            return "";
        }

        var toRender = "";
        var renderEvaluatorsWithImage = "";
        if(selectedEvaluators?.length && selectedEvaluatorType === 0){
            renderEvaluatorsWithImage = <SelectedUsersWithImage 
                                            selectedUsers={selectedEvaluators}
                                            readonly={!this.isDraft(true)}
                                            userDisplayCount={3}
                                            updateSelectedUsers={this.updateSelectedEvaluators}
                                            showCloseMark={canEditAdditionalEvaluators(participantSubmissionData, assignmentData, selectedEvaluators)}/> 
        }
        if (
            this.props.moduleType !== null &&
            this.props.moduleType ===
            Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED
        ) {
            if (
                assignmentData.moduleAuthorUserId &&
                assignmentData.moduleAuthorUserId === this.props.user.userId
            ) {
                
                toRender = (
                    <div className="setting-subheading evaluator-settings">
                        <div className="heading-text text-uppercase">
                            <AppIcon iconCls="icon-trainer" />
                            {S.getLocaleText(
                                "assignmentView.assignmentSettings.evaluatorsLabel"
                            )}
                        </div>
                        <div className="assignment-setting-container">
                            <div className="checkbox-container">
                                <div className="summary-text">
                                    <div className="addEvaluators-content">
                                    {S.getLocaleText(
                                        "assignmentView.assignmentSettings.addEvaluatorsLabel"
                                    )}
                                    </div>
                                    <SkilltronUI.util.Tooltip
                                        message={S.getLocaleText("assignmentView.assignmentSettings.specifyAdditionalTrainersLabel")}
                                        position={Skilltron.model.PositionTypes.BOTTOM}
                                        ctrCls={"tooltip-dark text-align-tooltip"}
                                    >
                                        <AppIcon iconCls="icon-info" ctrCls="app-tip" />
                                    </SkilltronUI.util.Tooltip>
                                </div>
                                {this.selectEvaluatorsType()}
                                {renderEvaluatorsWithImage}

                                {this.renderSpecificPeopleEditIcon()}
                            </div>
                        </div>
                        <div className="assignment-setting-container">
                            <div className="checkbox-container">
                                {this.renderNumberOfEvaluatorsRequiredForScoring()}
                            </div>
                        </div>
                    </div>
                );
            }
        }
        return toRender;
    },

    selectEvaluatorsType: function() {
        const {assignmentData, selectedEvaluatorType, selectedEvaluators} = this.state;
        const {managerTypes} = this.props;
        
        var evaluatorOptions=[
            ...managerTypes,
            {
                value: 0, //CUSTOM
                label: S.getLocaleText("assignmentView.assignmentSettings.specificPeopleLabel")
            }];

        const optionRenderer = (dropdownItem)=> {
            return (<div className="user-context-item hidden-xs ">
                <div className="item-text">{dropdownItem.label}</div>
            </div>);
        }

        return(
            <SelectControl 
                className={`evaluator-dropdown ${this.isDraft() ? "" : "read-only"}`}
                onChange={(data)=>this.updateEvaluatorType(data)}
                optionRenderer={optionRenderer}
                value={(selectedEvaluators.length || selectedEvaluatorType) ? selectedEvaluatorType : ''}
                clearable={false}
                searchable={false}
                options={evaluatorOptions} 
                placeholder={S.getLocaleText("assignmentView.assignmentSettings.addEvaluatorsLabel")}
                disabled={!this.isDraft()}/>
        );
    },

    updateEvaluatorType: function(data) {
        const {assignmentData,selectedEvaluators} = this.state;
        
        assignmentData.setAssignmentEvaluatorType(data?.value);
        if(data?.value !== 0){

            assignmentData.setAssignmentEvaluatorDetails([]);
            assignmentData.setAssignmentEvaluators([]);
        }

        this.setState({
            selectedEvaluatorType: data? data.value : null,
            selectedEvaluators: data?.value !== 0 ? [] : selectedEvaluators
        },()=>{
            if(data?.value === 0){
                this.showEvaluatorSelection();
            }
        });
    },

    updateSelectedEvaluators: function(evaluatorRemoved) {
        const {selectedEvaluators, assignmentData, participantSubmissionData} = this.state;
        let updatedEvaluatorsList = selectedEvaluators.filter((evaluator) => evaluator?.userId !== evaluatorRemoved?.userId);
        let updatedEvaluatorIds = updatedEvaluatorsList?.map((user)=> user.userId);
        let evaluatorCount = assignmentData.getNumberOfRequiredEvaluators() > selectedEvaluators.length ? 0 : assignmentData.getNumberOfRequiredEvaluators();

        assignmentData.setAssignmentEvaluators(updatedEvaluatorIds);
        assignmentData.setAssignmentEvaluatorDetails(updatedEvaluatorsList);
        if(!checkIsSubmissionAvailable(participantSubmissionData)){
            assignmentData.setNumberOfRequiredEvaluators(evaluatorCount);
        }        

        this.renderEvaluatorNotificationInfo(this.props.moduleStatus !== Skilltron.model.skill.SkillModule.States.DRAFT);
                
        this.setState({
            selectedEvaluators : updatedEvaluatorsList
        })
    },

    showEvaluatorSelection: function () {
        this.setState({
            toDisplayEvaluatorSelection: true,
        });
    },
    onEditshowEvaluatorSelection: function() {
        this.setState({
            toEditEvaluators: true,
        });
    },

    closeEvaluatorSelection: function () {
        this.setState({
            toDisplayEvaluatorSelection: false,
            toEditEvaluators: false
        });
    },

    checkAndRenderEvaluatorSelection: function () {
        const{assignmentData, selectedEvaluators, participantSubmissionData}  = this.state;
        let evaluators = selectedEvaluators.map(evaluator => evaluator.userId);
        var selectedUsers = selectedEvaluators.slice();
        var userSelection = "";
        if (this.state.toDisplayEvaluatorSelection || this.state.toEditEvaluators) {
            const isSubmissionAvailable = checkIsSubmissionAvailable(participantSubmissionData);
            const tooltip = isSubmissionAvailable ? 
                                S.getLocaleText("assignmentView.assignmentSettings.additionalEvaluatorSelectionTooltip").format(assignmentData.getNumberOfRequiredEvaluators()-1) 
                                    : ""
            userSelection = (
                <SkilltronUI.util.UserSelectionWidget
                    key={new Date().valueOf()}
                    ctrCls={"assignment-evaluators-selection"}
                    proceedButtonLabel={this.getEvaluatorsProceedButtonLabel}
                    onProcessSelection={this.saveEvaluatorSelection}
                    allowSelectAllUsers={false}
                    selectedUsers={selectedUsers}
                    toEditEvaluators={this.state.toEditEvaluators}
                    excludeSelectedUsers={true}
                    user={this.props.user}
                    moduleId={this.props.moduleId}
                    onCancel={this.closeEvaluatorSelection}
                    extraQueryParams={{
                        skillFilterInfo: {
                            skillId: this.props.skillId,
                            allowedContextIds: [
                                Skilltron.app.AppHelper.UserContexts.SKILLMASTER,
                                Skilltron.app.AppHelper.UserContexts.LEARNER
                            ],
                        },
                    }}
                    userIdsToExclude={[assignmentData.moduleAuthorUserId]}
                    sortSelectedUsers={evaluators}
                    proceedButtonTooltip={tooltip}
                    assignmentUsersCount = {isSubmissionAvailable ? assignmentData.getNumberOfRequiredEvaluators()-1 : 0}
                />
            );
        }
        return userSelection;
    },

    getEvaluatorsProceedButtonLabel: function (count) {
        return S.getLocaleText(
            "assignmentView.assignmentSettings.proceeWithEvaluatorsCountLabel"
        ).format(count);
    },

    saveEvaluatorSelection: function (selectedLearners) {
        var assignmentData = this.state.assignmentData;
        this.setState({
            toDisplayEvaluatorSelection: false,
            toEditEvaluators: false
        });
        const {participantSubmissionData} = this.state;

        var evaluators = selectedLearners.map(function (user) {
            return user.userId;
        });

        let evaluatorCount = assignmentData.getNumberOfRequiredEvaluators() > evaluators.length ? ( evaluators.length === 0 ? 1 : 0) : assignmentData.getNumberOfRequiredEvaluators();

        selectedLearners = selectedLearners.map(({userId, userName, profilePic})=>({userId, userName, profilePic }));

        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText(
                "assignmentView.assignmentSettings.savingAdditionalEvaluatorsMsg"
            ),
        });
        var me = this;
        var saveEvaluators = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                "api/assignment/saveEvaluators"
            ),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify({
                assignmentId: this.props.assignmentId,
                evaluators: evaluators,
                moduleId: this.props.moduleId,
                trainerModuleUrl: window.location.href,
            }),
            callback: function (responseText) {
                assignmentData.setAssignmentEvaluators(evaluators);
                if(!checkIsSubmissionAvailable(participantSubmissionData)){
                    assignmentData.setNumberOfRequiredEvaluators(evaluatorCount);
                }                
                assignmentData.setAssignmentEvaluatorDetails(selectedLearners);
                me.props.onChangeAssignment();
                Skilltron.app.AppHelper.hideLoadingMask();
                
                me.renderEvaluatorNotificationInfo(me.props.moduleStatus !== Skilltron.model.skill.SkillModule.States.DRAFT);
                
                me.setState({
                    selectedEvaluators: selectedLearners
                })
            },
        });
        saveEvaluators.submitRequest();
    },

    renderEvaluatorNotificationInfo(isPublished){
        const messageText = isPublished ? S.getLocaleText("assignmentView.assignmentSettings.evaluatorsInfoSavedMsg")
                                    : S.getLocaleText("assignmentView.assignmentSettings.evaluatorsnotifylatermsg");

        Skilltron.app.AppHelper.showUserAlert({
            messageText:(<SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay user-alert-overlay"}>
                                    <CorporateUserConfirmationAlertV2
                                        headerText={S.getLocaleText("assignmentView.assignmentSettings.evaluatorsNotifyHeaderLabel")}
                                        messageText={messageText}
                                        displayNoButton={false}
                                        yesButtonText={"common.okay"}
                                        onSubmit={()=>Skilltron.app.AppHelper.hideUserAlert()}
                                        />
                                </SkilltronUI.util.LocalizedOverlay>
                            )
        }); 
    },


    onMaximumPointChange: function (questionId, newAllowedMaxpoint) {
        var assignmentData = this.state.assignmentData;
        assignmentData.setMaxPoints(questionId, newAllowedMaxpoint);
        this.props.onChangeAssignment();
    },

    triggerCompletionTimeOption: function (updatedDuration) {
        if (updatedDuration < 0 || isNaN(updatedDuration)) {
            return;
        }
        var newUpdateddDuration = updatedDuration === "" ? updatedDuration : parseInt(updatedDuration);
        var assignmentData = this.state.assignmentData;
        assignmentData.setApproxTimeToComplete(newUpdateddDuration);
        this.props.onChangeAssignment();
    },
    onCheckboxChange: function (checkboxValue, e, identifier) {
        var assignmentData = this.state.assignmentData;
        switch (identifier) {
            case "allowGrading":
                if (checkboxValue) {
                    // assignmentData.setMaxPoints("");
                    assignmentData.removeGradeValues();
                } else {
                    assignmentData.setGradeMaxValues();
                }
                assignmentData.setIsGradingAllowed(!checkboxValue);
                break;
            case "allowYoutube":
                assignmentData.setIsYoutubeAllowed(!checkboxValue);
                break;
            case "allowAttachment":
                assignmentData.setIsAttachmentAllowed(!checkboxValue);
                break;
            case "allowWebcam":
                assignmentData.setIsWebcamAllowed(!checkboxValue);
                break;
            case "completePassedLearnerActivity":
                assignmentData.setIsPassNeeded(!checkboxValue);
                break;
            case "editPassCriteria":
                assignmentData.setIsPassCriteriaEditable(!checkboxValue);
                assignmentData.setIsPassNeeded(false);
                break;
            default:
        }
        this.props.onChangeAssignment();
    },

    renderMarkingSettings: function () {
        var assignmentData = this.state.assignmentData;
        if (assignmentData.isGradingAllowed()) {
            var passPercentage = assignmentData.getPassPercentage();
            var passPercentageCls = passPercentage === 0 ? "disable-text " : "";
            var learnerPassedCtrCls =
                assignmentData.getIsPassCriteriaEditable() ||
                    passPercentage === 0
                    ? "disable-text "
                    : "";

            var editPassCriteria = this.isDraft() ? (
                <div
                    className={"checkbox-container pass-value {0}".format(
                        passPercentageCls
                    )}
                >
                    <SkilltronUI.util.Checkbox
                        checked={
                            assignmentData.getIsPassCriteriaEditable() &&
                            passPercentage > 0
                        }
                        onCheckboxChange={this.onCheckboxChange}
                        disabled={passPercentage === 0}
                        data="editPassCriteria"
                    />
                    <div className="edit-pass-criteria-text">
                        {S.getLocaleText(
                            "assignmentView.assignmentSettings.editPassCriteriaText"
                        )}
                    </div>
                    {(assignmentData.getIsPassCriteriaEditable() && assignmentData.getPassPercentage() > 0) &&
                        <div className="edit-criteria-text">
                            <AppIcon ctrCls="required-field-icon" iconCls="icon-required-field"/>
                            <span className="text-field">{S.getLocaleText("assignmentView.assignmentSettings.editCriteriaText")}</span>
                        </div>
                    }
                </div>
            ) : (
                ""
            );
            var canEnableCompleteLearnerCheckbox =
                passPercentage > 0 &&
                this.isDraft() &&
                !assignmentData.getIsPassCriteriaEditable();
            return (
                <div className="setting-subheading  marking-settings">
                    <div className="heading-text text-uppercase">
                        <AppIcon iconCls="icon-marking" />
                        {S.getLocaleText(
                            "assignmentView.assignmentSettings.markingText"
                        )}
                    </div>
                    <div className="assignment-setting-container">
                        <div
                            className={"checkbox-container {0}".format(
                                passPercentageCls
                            )}
                        >
                            <div className="summary-text">
                                {S.getLocaleText(
                                    "assignmentView.assignmentSettings.passCriteriaText"
                                )}
                            </div>
                            {this.renderInputPassPercentage()}
                        </div>
                    </div>
                    {editPassCriteria}
                    <div
                        className={"checkbox-container pass-value {0}".format(
                            learnerPassedCtrCls
                        )}
                    >
                        <SkilltronUI.util.Checkbox
                            checked={
                                assignmentData.getIsPassNeeded() &&
                                passPercentage > 0
                            }
                            onCheckboxChange={this.onCheckboxChange}
                            disabled={!canEnableCompleteLearnerCheckbox}
                            data="completePassedLearnerActivity"
                        />
                        <div className="complete-learner-text">
                            {S.getLocaleText(
                                "assignmentView.assignmentSettings.completePassedLearnersText"
                            )}
                        </div>
                    </div>
                    <div className="assignment-setting-container">
                        <div className="checkbox-container">
                            <div className="summary-text">
                                {S.getLocaleText(
                                    "assignmentView.assignmentSettings.allowFor"
                                )}
                            </div>
                            {this.renderReattemptCount()}
                        </div>
                    </div>
                </div>
            );
        }
    },

    renderInputPassPercentage: function () {
        var assignmentData = this.state.assignmentData;
        var canEdit = this.isDraft() || assignmentData.getIsPassCriteriaEditable();
        return (
            <div>
                <SkilltronUI.util.ActionInput
                    min={0}
                    max={100}
                    allowOnlyNumbers={true}
                    readonly={!canEdit}
                    ctrCls="allow-count assignment-dropdown with-border"
                    onChange={this.updatePassPercentage}
                    value={
                        assignmentData.getPassPercentage() > 0
                            ? assignmentData.getPassPercentage()
                            : ""
                    }
                />
                <span>
                    {S.getLocaleText(
                        "assignmentView.assignmentSettings.percentageTotalMarksText"
                    )}
                </span>
            </div>
        );
    },

    renderNumberOfEvaluatorsRequiredForScoring: function () {
        const {assignmentData, selectedEvaluators, selectedEvaluatorType, participantSubmissionData} = this.state;
        let alertCtrCls = assignmentData.getNumberOfRequiredEvaluators() === 0 ? ' alert ': ' ';

        if (!this.props.user.isAdditionalEvaluatorsAllowedOnAssignment() || selectedEvaluators.length === 0 || selectedEvaluatorType > 0)
            return "";
        else {
            const isSubmissionAvailable = checkIsSubmissionAvailable(participantSubmissionData);
            const onChangeFn = isSubmissionAvailable ? Utils.emptyFn : this.updateEvaluators;
            alertCtrCls = isSubmissionAvailable ? "read-only" : alertCtrCls;            

            return (
                <div>
                    <span>
                        {S.getLocaleText(
                            "assignmentView.assignmentSettings.evaluatorCountText"
                        )}
                    </span>
                    <SkilltronUI.util.ActionInput
                        min={0}
                        max={assignmentData.getAssignmentEvaluators().length + 1 }
                        allowOnlyNumbers={true}
                        readonly={isSubmissionAvailable}
                        ctrCls={"allow-count assignment-dropdown with-border {0}".format(alertCtrCls)}
                        onChange={onChangeFn}
                        value={assignmentData.getNumberOfRequiredEvaluators()}
                    />
                </div>
            );
        }
    },

    renderReattemptCount: function () {
        var assignmentData = this.state.assignmentData;
        var isDraft =
            assignmentData.isDraft() &&
            assignmentData.getPassPercentage() > 0 &&
            this.props.user.canEditActivity({
                isPersonalized: assignmentData.isAssignmentPersonalised(),
            }, this.props?.moduleType) && this.props.isEditable;

        return (
            <div>
                <input
                    disabled={!isDraft}
                    type="text"
                    className="allow-count assignment-dropdown with-border"
                    value={assignmentData.getAllowedReattempts()}
                    onChange={this.updateReattemptsCount}
                />
                <span>
                    {S.getLocaleText(
                        "assignmentView.assignmentSettings.reattemptCountMessage"
                    )}
                </span>
            </div>
        );
    },

    updatePassPercentage: function (value) {
        var assignmentData = this.state.assignmentData;
        if(!value && assignmentData.isDraft()){  
            assignmentData.setIsPassNeeded(false);
            assignmentData.setAllowedReattempts(0);
            assignmentData.setIsPassCriteriaEditable(false);
        }
        assignmentData.setPassPercentage(value);
        this.props.onChangeAssignment();
    },

    updateReattemptsCount: function (e) {
        var assignmentData = this.state.assignmentData;
        var value;
        if (e.currentTarget.value) {
            if (e.currentTarget.value === "0-") {
                value = -1;
            } else {
                if (parseInt(e.currentTarget.value) >= -1) {
                    value = parseInt(e.currentTarget.value);
                } else {
                    value = 0;
                }
            }
        } else {
            value = 0;
        }
        assignmentData.setAllowedReattempts(value);
        this.props.onChangeAssignment();
    },

    updateEvaluators: function (value) {
        var assignmentData = this.state.assignmentData;
        assignmentData.setNumberOfRequiredEvaluators(value);
        this.props.onChangeAssignment();
    },

    saveAssignmentSettings: function () {
        var assignmentData = this.state.assignmentData;
        const evulatorIds =  assignmentData.getAssignmentEvaluatorDetails() 
                                ? [...assignmentData.getAssignmentEvaluatorDetails()].map(evaluator =>evaluator.userId)
                                : [];
                            
        var assignmentRepresentation = {
            assignmentId: this.props.assignmentId,
            assignmentMetaData: JSON.stringify({
                approxTimeToComplete: assignmentData.getApproxTimeToComplete(),
                evaluators: evulatorIds,
                evaluatorType: assignmentData.getAssignmentEvaluatorType(),
                passPercentage: assignmentData.getPassPercentage(),
                isPassNeeded: assignmentData.getIsPassNeeded(),
                reattemptsAllowed: assignmentData.getAllowedReattempts(),
                isPassCriteriaEditable:
                    assignmentData.getIsPassCriteriaEditable(),
                minEvaluatorCount:
                    assignmentData.getNumberOfRequiredEvaluators(),
            }),
            responseSettings: JSON.stringify({
                allowAttachment: assignmentData.isAttachmentAllowed(),
                allowYoutube: assignmentData.isYoutubeAllowed(),
                allowWebcam: assignmentData.isWebcamAllowed(),
            }),
            gradingSettings: JSON.stringify({
                allowGrading: assignmentData.isGradingAllowed(),
                grades: assignmentData.getGradeDetails(),
            }),
        };

        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("assignmentView.saveInProgress"),
        });

        var me = this;
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                "api/assignment/saveAssignmentSetting"
            ),
            parameterString: JSON.stringify(assignmentRepresentation),
            callback: function (response) {
                me.props.onSave(assignmentData);
            },
        });
        saveOperation.submitRequest();
    },

    isDraft( allowEditAfterPublish = false) {
        const { user, moduleType, isEditable} = this.props;
        const { assignmentData }= this.state;
        return user.canEditActivity(
                    {
                        isPersonalized: assignmentData.isAssignmentPersonalised()
                    }, 
                    moduleType
                ) && ((isEditable && assignmentData.isDraft()) || allowEditAfterPublish);
    },

    renderSpecificPeopleEditIcon(){
        const { selectedEvaluatorType,selectedEvaluators } = this.state;
        const canShowEditIcon = selectedEvaluatorType === 0;

        return  canShowEditIcon ? 
        (
            <AppButton  buttonCls="trainer-edit-btn edit-icon" 
                        buttonIconCls="edit-icon" 
                        isNewIcon={true}
                        disabled={!this.isDraft(true)}
                        clickHandler={this.onEditshowEvaluatorSelection}/>
        ): null
    }
});
