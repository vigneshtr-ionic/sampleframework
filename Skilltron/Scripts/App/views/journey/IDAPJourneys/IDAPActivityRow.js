Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.IDAPActivityRow = React.createClass({
    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        idapActivity: React.PropTypes.object,
        allowedSubElements: React.PropTypes.array,
        availableSubElements: React.PropTypes.array,
        activityType: React.PropTypes.number,
        onDeleteActivity: React.PropTypes.func,
        onStateUpdate: React.PropTypes.func,
        openConvoComments: React.PropTypes.func,
        canEdit: React.PropTypes.bool,
        canManagerEdit: React.PropTypes.bool,
        idapStatus: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            canEdit: true,
            openConvoComments: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            viewState: 1,
            showDeleteConfirmation: false
        }
    },

    render: function () {
        return <div className={"idap-activity-row"}>
            <div className={"col-xs-3 goal-element no-padding"}>
                {(this.props.canEdit || this.props.canManagerEdit) && <AppButton
                    buttonIconCls="icon-trash"
                    buttonCls="secondary-button"
                    disabled={!this.props.canEdit && !this.props.canManagerEdit}
                    clickHandler={this.showDeleteConfirmation}/>}
                {this.renderGoalSelector()}
            </div>
            <div className={"col-xs-3 goal-description"}>
                <SkilltronUI.util.ExpandingTextArea
                    isRequired={true}
                    readonly={!this.props.canEdit && !this.props.canManagerEdit}
                    onChange={this.setDescription}
                    value={this.props.idapActivity.description}
                    placeholder="Description"
                />
            </div>
            <div className={"col-xs-3 goal-measure"}>
                <SkilltronUI.util.ExpandingTextArea
                    isRequired={true}
                    readonly={!this.props.canEdit && !this.props.canManagerEdit}
                    onChange={this.setMeasure}
                    value={this.props.idapActivity.measureOfSuccess}
                    placeholder="Measure of Success"
                />
            </div>
            <div className={"col-xs-2 goal-timeline"}>
                <SkilltronUI.util.DateTimePicker ctrCls="journey-activity-due-date"
                                                 placeholder={S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionStartPlaceHolder")}
                                                 initialValue={this.props.idapActivity.startDate}
                                                 minDateValue={moment()}
                                                 disabled={!this.props.canEdit && !this.props.canManagerEdit}
                                                 includeTimeSelection={false}
                                                 autoClose={true}
                                                 onDateChange={this.setStartDate}/>
                <SkilltronUI.util.DateTimePicker ctrCls="journey-activity-due-date"
                                                 placeholder={S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionEndPlaceHolder")}
                                                 initialValue={this.props.idapActivity.endDate}
                                                 disabled={this.props.idapActivity.startDate === "" || (!this.props.canEdit && !this.props.canManagerEdit)}
                                                 minDateValue={(this.props.idapActivity.startDate === "") ? moment() : this.props.idapActivity.startDate}
                                                 includeTimeSelection={false}
                                                 autoClose={true}
                                                 onDateChange={this.setEndDate}/>
            </div>
            <div className={"col-xs-1 no-padding goal-status"}>
                {this.props.idapActivity.statusUpdates.isComplete ? <div className={"status-update"}>
                        <span
                            className={"status-text"}>{"Completed"}</span>
                        <AppButton buttonIconCls="icon-buzz-bubbles" clickHandler={this.openConvoComments}/></div> :
                    <div className={"status-update"}>
                        <span
                            className={"status-text"}>{this.getStatusTextPerCurrentDate()}</span>
                        <AppButton buttonCls={"conversation-popup-btn"} buttonIconCls="icon-buzz-bubbles"
                                   clickHandler={this.openConvoComments}/>
                    </div>}
            </div>
            {this.renderDeleteConfirmation()}
        </div>
    },

    getStatusTextPerCurrentDate: function () {
        return (this.props.idapActivity.startDate === "" || this.props.idapStatus !== Skilltron.model.Journey.Status.APPROVED) ? "" : moment(this.props.idapActivity.startDate).isBefore(moment()) ? "In-Progress" : "Not-started";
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
            return "";
        }
    },

    openConvoComments: function () {
        this.props.openConvoComments(this.props.idapActivity.activityId, this.props.activityType);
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

        var placeHolder = (this.props.activityType === 1) ? "Choose the competency that you would like to develop through experience..." :
            "Choose the competency that you would like to develop through exposure...";

        return <SelectControl key={new Date().valueOf()}
                              clearable={false}
                              searchable={false}
                              optionRenderer={optionRenderer}
                              valueRenderer={displayRenderer}
                              placeholder={placeHolder}
                              disabled={!this.props.canEdit && !this.props.canManagerEdit}
                              className="no-padding enforce-selector"
                              onChange={this.setGoalElement}
                              value={this.props.idapActivity.goalElement}
                              options={goalOptions}/>
    },

    setGoalElement: function (selectedElement) {
        var idapActivity = this.props.idapActivity;
        idapActivity.setGoalElement(selectedElement.value);
        this.updateState();
    },

    setDescription: function (description) {
        var idapActivity = this.props.idapActivity;
        idapActivity.setDescription(description);
        this.updateState();
    },

    setMeasure: function (mesaure) {
        var idapActivity = this.props.idapActivity;
        idapActivity.setMeasure(mesaure);
        this.updateState();
    },

    setStartDate: function (startDate) {
        var idapActivity = this.props.idapActivity;
        idapActivity.setStartDate(startDate);
        idapActivity.setEndDate(moment(startDate).add(1, "days"));
        this.updateState();
    },

    setEndDate: function (endDate) {
        var idapActivity = this.props.idapActivity;
        idapActivity.setEndDate(endDate);
        this.updateState();
    },

    deleteActivity: function () {
        this.props.onDeleteActivity(this.props.idapActivity.activityId, this.props.activityType);
        this.hideDeleteConfirmation();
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
        this.setState({}, function () {
            this.props.onStateUpdate();
        });
    }

});