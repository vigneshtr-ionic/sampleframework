Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.LiveModuleSettingsConfigurator = React.createClass({
    propTypes: {
        liveModuleId: React.PropTypes.number.isRequired,
        ctrCls: React.PropTypes.string,
        onCancel: React.PropTypes.func,
        onDone: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onCancel: Utils.emptyFn,
            onDone: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - Access Config form, 2 - Learner selection
            accessibilityStatus: 1, // 1 - Available to all Learners, 2 - Selected Learners, 3 - Unavailable
            audience: [], // List of userIds selected
            availabilityStatus: 1, // 1 - Anytime, 2 - Between a selected date and time range
            availableFrom: null,
            availableUntil: null,
            saveComplete: false,
            isModuleVisibleToNewLearners: true
        }
    },

    componentDidMount: function () {
        var me = this;

        var getLocalizedDate = function (utcDate) {
            return utcDate ? moment(new Date(utcDate + " UTC")).format("YYYY-MM-DD HH:mm") : null;
        };

        // Ajax call to get the potential list of pre-req modules for the user to select
        var getLiveModuleAccessConfigOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getLiveModuleAccessConfiguration/{0}"
                .format(this.props.liveModuleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var accessConfig = JSON.parse(data);
                me.setState({
                    accessibilityStatus: accessConfig.accessibilityStatus || 1,
                    audience: accessConfig.audience || [],
                    availabilityStatus: accessConfig.availabilityStatus || 1,
                    availableFrom: getLocalizedDate(accessConfig.availableFrom),
                    availableUntil: getLocalizedDate(accessConfig.availableUntil),
                    isModuleVisibleToNewLearners: accessConfig.isModuleVisibleToNewLearners
                });
            }
        });
        getLiveModuleAccessConfigOperation.submitRequest();

        /*if (this.refs.fromDate && this.refs.toDate) {
            var fromPicker = this.refs.fromDate.getPickerInstance(),
                toPicker = this.refs.toDate.getPickerInstance();
            fromPicker.dateValidator = rome.val.beforeEq(toPicker);
            toPicker.dateValidator = rome.val.afterEq(fromPicker);
        }*/
    },

    render: function () {
        var toRender;
        if (this.state.viewState == 1) {
            var learnerCount = this.state.audience.length,
                learnersButtonLabel = learnerCount === 0 ? S.getLocaleText("skillDetailedView.creation.addLearnersButton") :
                    "{0} {1}".format(learnerCount, S.getLocaleText(learnerCount === 1 ? "common.learner" : "common.learners"));

            var availabilityCls = "", selectAvailabilityStatus = this.selectAvailabilityStatus, datePickerDisabled = false;
            if (this.state.accessibilityStatus === 3) {
                datePickerDisabled = true;
                selectAvailabilityStatus = Utils.emptyFn;
                availabilityCls = "not-clickable list-item-disabled";
            }

            var buttons = [];
            if (this.state.saveComplete) {
                buttons.push(
                    <AppButton buttonLabel="common.doneButton" buttonIconCls="icon-okay"
                               clickHandler={this.props.onDone} key={1}/>);
            } else {
                buttons.push(
                    <AppButton buttonLabel="common.cancelButton" buttonCls="secondary-button" key={2}
                               buttonIconCls="icon-close-delete" clickHandler={this.props.onCancel}/>);
                buttons.push(
                    <AppButton buttonLabel="common.saveButton" buttonCls="action" buttonIconCls="icon-save" key={3}
                               disabled={!this.canSaveConfiguration()} clickHandler={this.updateAccessConfiguration}/>);
            }
            toRender = (
                <div className="col-xs-12 col-lg-10 col-lg-offset-1 replay-access-configurator data-input-form">
                    <div className="text-center form-heading">
                        {S.getLocaleText("skillDetailedView.liveModuleSettingsConfigurator.heading")}
                    </div>
                    <div className="input-item">
                        <div className="section-heading label-text">
                            {S.getLocaleText("skillDetailedView.liveModuleSettingsConfigurator.replayAccessOptionText")}
                        </div>
                        <ul>
                            <li className={"list-item clearfix half-width " + (this.state.accessibilityStatus === 1 ? "selected" : "")}
                                onClick={this.setAccessibilityStatus} data-accessibilitystatus={1}>
                                <SkilltronUI.util.Checkbox checked={this.state.accessibilityStatus === 1}/>
                                <div className="access-option-text">
                                    {S.getLocaleText("skillDetailedView.liveModuleSettingsConfigurator.replayAccessibleToAll")}
                                </div>
                            </li>
                            <li className={"list-item clearfix half-width " + (this.state.accessibilityStatus === 3 ? "selected" : "")}
                                onClick={this.setAccessibilityStatus} data-accessibilitystatus={3}>
                                <SkilltronUI.util.Checkbox checked={this.state.accessibilityStatus === 3}/>
                                <div className="access-option-text">
                                    {S.getLocaleText("skillDetailedView.liveModuleSettingsConfigurator.replayInaccessibleToAll")}
                                </div>
                            </li>
                            <li className={"list-item clearfix " + (this.state.accessibilityStatus === 2 ? "selected" : "")}
                                onClick={this.setAccessibilityStatus} data-accessibilitystatus={2}>
                                <SkilltronUI.util.Checkbox checked={this.state.accessibilityStatus === 2}/>
                                <div className="access-option-text">
                                    {S.getLocaleText("skillDetailedView.liveModuleSettingsConfigurator.replayAccessibleToSelectedLearners")}
                                    <AppButton buttonCls="" buttonLabel={learnersButtonLabel}
                                               buttonIconCls="icon-learner"
                                               disabled={this.state.accessibilityStatus !== 2}
                                               clickHandler={this.showLearnerSelection}/>
                                </div>
                            </li>
                        </ul>
                    </div>

                    <div className="input-item">
                        <div className="section-heading label-text">
                            {S.getLocaleText("skillDetailedView.liveModuleSettingsConfigurator.replayAvailabilityOptionText")}
                        </div>
                        <ul>
                            <li className={"list-item clearfix " + availabilityCls + (this.state.availabilityStatus === 1 ? " selected" : "")}
                                onClick={selectAvailabilityStatus} data-availabilitystatus={1}>
                                <SkilltronUI.util.Checkbox checked={this.state.availabilityStatus === 1}/>
                                <div className="access-option-text">
                                    {S.getLocaleText("skillDetailedView.liveModuleSettingsConfigurator.replayAvailableAnytime")}
                                </div>
                            </li>
                            <li className={"list-item clearfix " + availabilityCls + (this.state.availabilityStatus === 2 ? " selected" : "")}
                                onClick={selectAvailabilityStatus} data-availabilitystatus={2}>
                                <SkilltronUI.util.Checkbox checked={this.state.availabilityStatus === 2}/>
                                <div className="access-option-text">
                                    <div className="label-text">
                                        {S.getLocaleText("skillDetailedView.liveModuleSettingsConfigurator.replayAvailableBetweenText")}
                                    </div>
                                    <SkilltronUI.util.DateTimePicker ref="fromDate" ctrCls="col-xs-12 available-from"
                                                                     isRequired={true}
                                                                     placeholder={S.getLocaleText("skillDetailedView.liveModuleSettingsConfigurator.replayAvailableFromDatePlaceHolder")}
                                                                     disabled={datePickerDisabled}
                                                                     initialValue={this.state.availableFrom}
                                                                     onDateChange={this.setAvailableFrom}/>
                                    <div className="label-text">
                                        {S.getLocaleText("skillDetailedView.liveModuleSettingsConfigurator.replayAvailableAndText")}
                                    </div>
                                    <SkilltronUI.util.DateTimePicker ref="toDate" ctrCls="col-xs-12 available-until"
                                                                     isRequired={true}
                                                                     placeholder={S.getLocaleText("skillDetailedView.liveModuleSettingsConfigurator.replayAvailableUntilPlaceholder")}
                                                                     disabled={datePickerDisabled}
                                                                     initialValue={this.state.availableUntil}
                                                                     onDateChange={this.setAvailableUntil}/>
                                </div>
                            </li>
                        </ul>
                    </div>

                    <div className="input-item">
                        <div className="section-heading label-text">
                            {S.getLocaleText("skillDetailedView.liveModuleSettingsConfigurator.moduleAvailabilityOptionText")}
                        </div>
                        <ul>
                            <li className={"list-item clearfix " + (this.state.isModuleVisibleToNewLearners ? " selected" : "")}
                                onClick={this.changeModuleVisibilityFlag}>
                                <SkilltronUI.util.Checkbox cls="live-module-option-checkbox"
                                                           checked={this.state.isModuleVisibleToNewLearners}
                                                           onCheckboxChange={this.changeModuleVisibilityFlag}/>
                                <span className="label-text clickable" onClick={this.changeModuleVisibilityFlag}>
                                    {S.getLocaleText("skillDetailedView.liveModuleSettingsConfigurator.visibleToNewLearners")}
                                </span>
                            </li>
                        </ul>
                    </div>

                    <div className="button-container text-center">
                        {buttons}
                    </div>
                </div>
            );
        } else {
            var getAllLearnersUnderModuleOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getAllLearnersUnderModule/{0}".format(
                    this.props.liveModuleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET
            });
            toRender = <SkilltronUI.util.SearchWidget key={new Date().valueOf()}
                                                      ajaxOperation={getAllLearnersUnderModuleOperation}
                                                      identifierColumn="userId"
                                                      ctrCls="full-height"
                                                      defaultSelectedList={this.state.audience}
                                                      title={this.getModuleLearnersSelectionTitle}
                                                      proceedButtonLabel={this.getProceedWithSelectionButtonLabel}
                                                      onProcessSelection={this.registerAudienceInReplayConfig}
                                                      onCancel={this.backToSettingsForm}
                                                      columns={Skilltron.model.User.getUserSearchWidgetConfig()}/>;
        }

        return (
            <div className={this.props.ctrCls}>
                {toRender}
            </div>
        );
    },

    getModuleLearnersSelectionTitle: function (totalLearnerCount) {
        return S.getLocaleText("skillDetailedView.liveModuleSettingsConfigurator.searchWidgetTitle", null, totalLearnerCount)
            .format(totalLearnerCount);
    },

    getProceedWithSelectionButtonLabel: function (selectedLearnerCount) {
        return S.getLocaleText("skillDetailedView.liveModuleSettingsConfigurator.searchWidgetProceedButton", null, selectedLearnerCount)
            .format(selectedLearnerCount);
    },

    registerAudienceInReplayConfig: function (selectedLearners) {
        var selectedAudience = selectedLearners.map(function (learner) {
            return parseInt(learner.data.userId);
        });
        this.setState({
            audience: selectedAudience,
            viewState: 1
        });
    },

    canSaveConfiguration: function () {
        var invalid = this.state.availabilityStatus == 2 && (!this.state.availableFrom || !this.state.availableUntil);
        return !invalid;
    },

    setAccessibilityStatus: function (event) {
        var accessibilityStatus = parseInt(event.currentTarget.getAttribute("data-accessibilitystatus"));
        if (accessibilityStatus !== this.state.accessibilityStatus) {
            this.setState({
                accessibilityStatus: accessibilityStatus
            });
        }
    },

    selectAvailabilityStatus: function (event) {
        var availabilityStatus = parseInt(event.currentTarget.getAttribute("data-availabilitystatus"));
        if (availabilityStatus !== this.state.availabilityStatus) {
            this.setState({
                availabilityStatus: availabilityStatus
            });
        }
    },

    changeModuleVisibilityFlag: function () {
        this.setState({
            isModuleVisibleToNewLearners: !this.state.isModuleVisibleToNewLearners
        });
    },

    showLearnerSelection: function () {
        this.setState({
            viewState: 2
        });
    },

    setAvailableFrom: function (value) {
        this.setState({
            availableFrom: value
        });
    },

    setAvailableUntil: function (value) {
        this.setState({
            availableUntil: value
        });
    },

    backToSettingsForm: function () {
        this.setState({
            viewState: 1
        });
    },

    updateAccessConfiguration: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.liveModuleSettingsConfigurator.saveInProgress")
        });

        var accessConfig = {
            liveModuleId: this.props.liveModuleId,
            accessibilityStatus: this.state.accessibilityStatus,
            audience: this.state.audience,
            availabilityStatus: this.state.availabilityStatus,
            availableFrom: this.state.availableFrom ? (new Date(this.state.availableFrom)).toUTCString() : null,
            availableUntil: this.state.availableUntil ? (new Date(this.state.availableUntil)).toUTCString() : null,
            isModuleVisibleToNewLearners: this.state.isModuleVisibleToNewLearners
        };

        var me = this;
        var saveLiveModuleAccessConfigOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/saveLiveModuleAccessConfiguration"),
            parameterString: JSON.stringify(accessConfig),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data);
                me.setState({
                    saveComplete: true
                });
            }
        });
        saveLiveModuleAccessConfigOperation.submitRequest();
    }

});
