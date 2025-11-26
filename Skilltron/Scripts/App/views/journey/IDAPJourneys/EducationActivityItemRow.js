Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.EducationActivityItemRow = React.createClass({
    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        journeyId: React.PropTypes.number,
        journeyModule: React.PropTypes.object,
        allowedSubElements: React.PropTypes.array,
        onGoalSelection: React.PropTypes.func,
        activityType: React.PropTypes.number,
        onDeleteActivity: React.PropTypes.func,
        canEdit: React.PropTypes.bool,
        idapStatus: React.PropTypes.number
    },

    getInitialState: function () {
        return {
            viewState: 1,
            onGoalSelection: Utils.emptyFn,
            canEdit: true,
            showDeleteConfirmation: false
        }
    },

    componentDidMount: function () {
    },

    getModuleTypeText: function () {
        var moduletypeText = "";
        switch (this.props.journeyModule.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                moduletypeText = S.getLocaleText("skillDetailedView.moduletypes.selfpaced");
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                moduletypeText = S.getLocaleText("skillDetailedView.moduletypes.classroom");
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                moduletypeText = S.getLocaleText("skillDetailedView.moduletypes.moocModule");
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                moduletypeText = S.getLocaleText("skillDetailedView.moduletypes.live");
                break;
        }
        return moduletypeText;
    },

    render: function () {

        return <div className={"idap-activity-row"}>
            <div className={"col-xs-3 goal-element no-padding"}>
                {this.props.canEdit && <AppButton
                    buttonIconCls="icon-trash"
                    buttonCls="secondary-button"
                    disabled={!this.props.canEdit}
                    clickHandler={this.showDeleteConfirmation}/>}
                {this.renderGoalSelector()}
            </div>
            {/*<div className={"col-xs-3 goal-description"}>
                <SkilltronUI.util.ExpandingTextArea
                    readonly={true}
                    value={this.props.journeyModule.name}
                    placeholder="Description"
                />
            </div>
            <div className={"col-xs-3 goal-measure"}>
                <SkilltronUI.util.ExpandingTextArea
                    readonly={true}
                    value={this.getModuleTypeText()}
                    placeholder="Measure of Success"
                />
            </div>
            <div className={"col-xs-2 goal-timeline"}>
                <SkilltronUI.util.DateTimePicker ctrCls="journey-activity-due-date"
                                                 disabled={true}
                                                 placeholder={S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionStartPlaceHolder")}
                                                 initialValue={this.props.journeyModule.moduleStartDate}
                                                 includeTimeSelection={false}
                                                 onDateChange={this.setStartDate}/>
                <SkilltronUI.util.DateTimePicker ctrCls="journey-activity-due-date"
                                                 placeholder={S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionEndPlaceHolder")}
                                                 initialValue={this.props.journeyModule.moduleEndDate}
                                                 disabled={true}
                                                 includeTimeSelection={false}
                                                 onDateChange={this.setEndDate}/>
            </div>*/}
            {this.renderModuleItem()}
            {/* <div className={"col-xs-1 goal-status"}>
                <AppIcon iconCls="icon-buzz-bubbles"/>
            </div>*/}
            {this.renderDeleteConfirmation()}
        </div>
    },

    renderModuleItem: function () {
        if (this.props.journeyModule.skillId === 0) {
            return "";
        }
        var moduleInfo = this.props.journeyModule;
        var canAccessModule = (this.props.idapStatus === Skilltron.model.Journey.Status.APPROVED);
        return <SkilltronUI.view.corporate.ModuleListItem user={this.props.user}
                                                          ctrCls={" col-xs-9"}
                                                          showUnEnrolledButton={false}
                                                          showModuleImage={true}
                                                          userContext={this.props.userContext}
                                                          moduleData={moduleInfo}
                                                          onModuleItemClick={Utils.emptyFn}
                                                          onUnEnrolling={this.unEnrollingFromModule}
                                                          isDueDateNeeded={true}
                                                          isStatusInfoNeeded={true}
                                                          canAccessModule={!moduleInfo.isInWaitlist && canAccessModule}
                                                          isProgressBarNeeded={true}
                                                          isTypeDurationNeeded={true}
                                                          key={moduleInfo.moduleId}/>;
    },

    renderDeleteConfirmation: function () {
        if (this.state.showDeleteConfirmation) {
            return (
            <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert onCancel={this.hideDeleteConfirmation}
                                                            onSubmit={this.deleteActivity}
                                                            displayIcon={false}
                                                            messageText={"Are you sure to delete?"}/>
            </SkilltronUI.util.LocalizedOverlay>);
        } else {
            if (this.state.isBeingDeleted) {
                return <SkilltronUI.util.LocalizedOverlay ctrCls={this.props.ctrCls}>
                    <div className="confirmation-alert">
                        <div className="text-center confirmation-text">
                            {"Deleting..."}
                        </div>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>
            } else {
                return "";
            }
        }
    },

    renderGoalSelector: function () {
        var goalOptions = this.props.allowedSubElements.map(function (subElement) {
            var choiceValue = (subElement.strength) ? "Strength" : "Opportunity";
            var label = "{0} - ({1} - {2})".format(subElement.name, subElement.programName, subElement.programCategoryName.toUpperCase());
            return {value: subElement.skillId, label: label, choiceValue: choiceValue};
        });


        var optionRenderer = function (dropdownItem) {
            return (
                <div className={"user-context-item "}>
                    <div className="item-text">{dropdownItem.label}</div>
                    <div className={"choice-value"}>({dropdownItem.choiceValue})</div>
                </div>);
        };

        var displayRenderer = function (dropdownItem) {
            return (
                <div className={"user-context-item "}>
                    <div className="item-text">{dropdownItem.label}</div>
                    <div className={"choice-value"}>({dropdownItem.choiceValue})</div>
                </div>);
        };

        return <SelectControl key={new Date().valueOf()}
                              clearable={false}
                              searchable={false}
                              placeholder={"Choose the competency that you would like to develop through education..."}
                              disabled={(this.props.journeyModule.skillId !== 0)}
                              optionRenderer={optionRenderer}
                              valueRenderer={displayRenderer}
                              className="no-padding enforce-selector"
                              onChange={this.setGoalElement}
                              value={this.props.journeyModule.skillId}
                              options={goalOptions}/>
    },

    setGoalElement: function (selectedElement) {
        this.props.onGoalSelection(selectedElement.value);
    },

    deleteActivity: function () {
        var me = this;
        this.setState({
            showDeleteConfirmation: false,
            isBeingDeleted: true
        }, function () {
            var getIdapDataOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/deleteJoureyModule"),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify({
                    journeyId: this.props.journeyId,
                    moduleIds: [this.props.journeyModule.moduleId]
                }),
                callback: function (data) {
                    me.setState({
                        isBeingDeleted: false
                    }, function () {
                        me.props.onDeleteActivity(me.props.journeyModule.moduleId);
                    });
                }
            });
            getIdapDataOperation.submitRequest();
        });
    },

    showDeleteConfirmation: function () {
        this.setState({
            showDeleteConfirmation: true
        });
    },

    hideDeleteConfirmation: function () {
        this.setState({
            showDeleteConfirmation: false
        });
    },

    updateState: function () {
        this.setState({});
    }

});