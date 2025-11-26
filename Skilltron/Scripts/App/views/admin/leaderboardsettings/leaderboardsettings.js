
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.LeaderBoardSettings = React.createClass({

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        isViewOnly: React.PropTypes.bool,
        onClose: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            isViewOnly: false,
            onClose: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return this.getObjectForInitialState(false);
    },

    getObjectForInitialState: function (toCancelOperation) {
        var leaderBoardConfig = Object.assign({}, this.props.user.getLeaderboardConfiguration());
        var pointsTable = Object.assign({}, leaderBoardConfig.pointsTable);
        return {
            viewState: 1, // 1 - Normal State, 2 - Data Saved state, 3 - Show Popup, 4 - Show Recalculate Message
            leaderBoardPointsTable: Object.assign({}, pointsTable),
            leaderBoardPointsTableMirror: Object.assign({}, pointsTable),
            leaderBoardConfig: this.props.user.getLeaderboardConfiguration(),
            updateKey: new Date().valueOf(),
            pointsTableDefinitions: toCancelOperation === true ? this.state.pointsTableDefinitions : []
        };
    },

    componentDidMount: function () {
        var me = this;
        var getLeaderboardPointDefinitions = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/getLeaderboardPointDefinitions"), //Skilltron.app.AppHelper.getModularMonolithApiUrl("api/leaderboard/pointsdefinitions"),
            //headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var pointsTableDefinitions = JSON.parse(data);
                me.setState({
                    pointsTableDefinitions: pointsTableDefinitions
                })
            }
        });
        getLeaderboardPointDefinitions.submitRequest();
    },

    isLiveModuleDisabled: function (settingValue) {
        return !this.props.user.isLiveFeatureEnabled() && settingValue.includes("term_live");
    },
    

    render: function () {
        var me = this;
        var leaderBoardInfo = [], isSaved = this.isSaved();
        var categorizedLeaderBoardConfig = this.state.pointsTableDefinitions.groupBy(function (data) {
            return data.category;
        });
        var isReadOnly = this.props.isViewOnly ? true : isSaved;

        categorizedLeaderBoardConfig.forEach(function (result, i) {
            var leaderboardItemUnderCategory = [];
            result.values.forEach(function (itemData, j) {
                
                

                // Skip 0 point leaderboard items for viewonly display
                if (me.props.isViewOnly && me.state.leaderBoardPointsTable[itemData.eventName] === 0) {
                    return;
                }
                var percentCls = "", allowOnlyNumbers = false, validationFn = null;
                if (itemData.eventName === "liveClassParticipationPercentage" || itemData.eventName === "replayParticipationPercentage") {
                    percentCls = "percent-input";
                    allowOnlyNumbers = true;
                    validationFn = function (enteredNumber) {
                        return enteredNumber <= 100 ;
                    };
                }
                leaderboardItemUnderCategory.push(
                    <li className={"input-item leaderboardsettings-item-row item-details {0}".format(this.isLiveModuleDisabled(itemData.description) ? "disabled" : "")}  key={"lb-event-{0}-{1}".format(i, j)}>
                        <div className="label-text half-width">
                            {Skilltron.app.TerminologyHelper.curateTerms(itemData.description)}
                        </div>
                        <div className={"half-width points " + percentCls}>
                            
                            <SkilltronUI.util.ActionInput key={me.state.updateKey + itemData.eventName}
                                                          allowOnlyNumbers={allowOnlyNumbers}
                                                          validationFunction={validationFn}
                                                          allowDecimal={true}
                                                          ctrCls={isNaN(me.state.leaderBoardPointsTable[itemData.eventName]) ? 'invalid' : ''}
                                                          onChange={me.changePointsValue.bind(this, itemData)}
                                                          onBlur={me.validatePointsValue.bind(this, itemData)}
                                                          readonly={isReadOnly || this.isLiveModuleDisabled(itemData.description)}
                                                          value={me.state.leaderBoardPointsTable[itemData.eventName]}/>
                                                
                        </div>
                    </li>);
            }, this);

            // if any leaderboard items are to be added, then display header along with it
            if (leaderboardItemUnderCategory.length > 0) {
                leaderBoardInfo.push(
                    <li className="leaderboardsettings-item-header category-header" key={"lb-heading-" + i}>
                        {Skilltron.app.TerminologyHelper.curateTerms(JSON.parse(result.key))}
                    </li>);
                leaderBoardInfo = leaderBoardInfo.concat(leaderboardItemUnderCategory)
            }
        }, this);

        var buttons = [];
        if (isSaved) {
            buttons.push(
                <AppButton buttonLabel="common.doneButton" buttonIconCls="icon-okay" clickHandler={this.backToForm}
                           key={1}/>);
        } else {
            buttons.push(
                <AppButton buttonLabel="common.saveButton" buttonCls="action" buttonIconCls="icon-save"
                           clickHandler={this.showPopup} disabled={!me.canSave()} key={2}/>);
        }

        var ctrCls = "{0} leaderboardsettings-master data-input-form {1}".format(this.props.ctrCls, (this.state.viewState === 3 || this.state.viewState === 4) ? "blur-bg" : "");

        return (
            <div className={"leaderboardsettings-container"}>
                <div className={ctrCls}>
                    <div className="form-heading">
                        <span
                            className="heading-text">{this.props.isViewOnly ? S.getLocaleText("corpLandPageView.leaderBoardSettingsTitle") : S.getLocaleText("admin.leaderboardsettings.title")}</span>
                        {this.renderCloseButtonForLearnerView()}
                    </div>
                    <div className="leaderboardsettings-header-row item-details">
                        <div
                            className="label-text half-width">{S.getLocaleText("admin.leaderboardsettings.platformHeading")}</div>
                        <div
                            className="label-text half-width points">{S.getLocaleText("admin.leaderboardsettings.pointHeading")}
                            <AppIcon iconCls="icon-required-field" ctrCls="required-field-icon"/></div>
                    </div>
                    <Scrollbars>
                        <ul className="leaderboardsettings-items-list">
                            {leaderBoardInfo}
                        </ul>
                    </Scrollbars>
                    {!this.props.isViewOnly ?
                        <div className="button-container text-center">
                            {buttons}
                        </div> : ""}
                </div>
                {this.renderPopup()}
            </div>
        );
    },

    renderCloseButtonForLearnerView: function () {
        var toRender = "";
        if (this.props.isViewOnly) {
            toRender = <AppButton buttonCls="close-alert-button"
                                  buttonIconCls="icon-close-delete"
                                  clickHandler={this.props.onClose}/>
        }
        return toRender;
    },

    renderPopup: function () {
        var me = this;
        return (
            <div
                className={"popup-container {0}".format((this.state.viewState === 3 || this.state.viewState === 4) ? 'show-popup' : '')}>
                <div className={this.state.viewState === 3 ? 'show' : 'hide'}>
                    <div
                        className="popup-heading"> {S.getLocaleText("admin.leaderboardsettings.saveOptionsHeading")} </div>
                    <div className="text-center options">
                        <AppButton buttonLabel={S.getLocaleText("admin.leaderboardsettings.recalculateButtonLabel")}
                                   buttonCls="action" clickHandler={me.saveLeaderBoardConfiguration.bind(null, true)}
                                   buttonIconCls="icon-save" key={1}/>
                    </div>
                    <div className="text-center options">
                        <AppButton buttonLabel={S.getLocaleText("admin.leaderboardsettings.applyButtonLabel")}
                                   buttonCls="action" clickHandler={me.saveLeaderBoardConfiguration.bind(null, false)}
                                   buttonIconCls="icon-save" key={2}/>
                    </div>
                    <div className="text-center options">
                        <AppButton buttonLabel={"common.cancelButton"} buttonCls="secondary-button"
                                   buttonIconCls="icon-save"
                                   clickHandler={me.cancelOperation} key={3}/>
                    </div>
                </div>
                <div className={"save-message {0}".format(this.state.viewState === 4 ? 'show' : 'hide')}>
                    {S.getLocaleText("admin.leaderboardsettings.recalculationMessage")}
                    <div className="text-center options">
                        <AppButton buttonLabel={"common.okayButton"} buttonCls="action" buttonIconCls="icon-save"
                                   clickHandler={me.closePopup}/>
                    </div>
                </div>
            </div>
        )
    },

    isSaved: function () {
        return this.state.viewState === 2;
    },

    backToForm: function () {
        this.setState({
            viewState: 1
        });
    },

    validatePointsValue: function (data, val) {
        var leaderBoardPoints = this.state.leaderBoardPointsTable;
        var leaderBoardPointsMirror = this.state.leaderBoardPointsTableMirror;
        var keyValue = this.state.updateKey;
        if (val === "" || isNaN(val)) {
            leaderBoardPoints[data.eventName] = leaderBoardPointsMirror[data.eventName];
            keyValue = new Date().valueOf();
        }
        else {
            leaderBoardPointsMirror[data.eventName] = Number(val);
            leaderBoardPoints[data.eventName] = Number(val);
        }

        this.setState({
            leaderBoardPointsTableMirror: leaderBoardPointsMirror,
            leaderBoardPointsTable: leaderBoardPoints,
            updateKey: keyValue
        });
    },

    changePointsValue: function (data, val) {
       

        if (isNaN(val)) {
            return;
        }
        else {
            
            var leaderBoardPoints = this.state.leaderBoardPointsTable;
            var leaderBoardPointsMirror = this.state.leaderBoardPointsTableMirror;
            leaderBoardPoints[data.eventName] = val ? Number(val) : val;
            leaderBoardPointsMirror[data.eventName] = val ? Number(val) : val;
            this.setState({
                leaderBoardPointsTableMirror: leaderBoardPointsMirror,
                leaderBoardPointsTable: leaderBoardPoints
            });
        }
    },

   

    cancelOperation: function () {
        var initialState = Utils.extend({}, this.getObjectForInitialState(true));
        this.setState(initialState);
    },

    closePopup: function () {
        this.setState({
            viewState: 1
        })
    },

    showPopup: function () {
        this.setState({
            viewState: 3
        })
    },

    saveLeaderBoardConfiguration: function (isRecompute) {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("admin.leaderboardsettings.saveConfigurationInProgress")});
        var me = this, leaderboardsettings = {};
        var leaderboardConfigToSave = this.state.leaderBoardConfig;
        leaderboardConfigToSave.pointsTable = Object.assign({}, me.state.leaderBoardPointsTable);
        leaderboardsettings.recomputeExistingPoints = isRecompute;
        leaderboardsettings.leaderboardSettingValue = JSON.stringify(leaderboardConfigToSave);
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/saveLeaderboardSettings"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(leaderboardsettings),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.user.setLeaderBoardSettings(leaderboardsettings.leaderboardSettingValue);
                var result = JSON.parse(data);
                me.setState({
                    viewState: isRecompute ? 4 : 2
                });
            }
        });
        saveOperation.submitRequest();
    },

    canSave: function () {
        var me = this;
        var saveRecord = false;

        for (var leaderboardEvent in this.state.leaderBoardPointsTable) {
            var currentValue = me.state.leaderBoardPointsTable[leaderboardEvent];
            var existingValue = me.state.leaderBoardConfig.pointsTable[leaderboardEvent];
            var isEmpty = currentValue.length == 0;
            if (isEmpty){
                return false;
            }
            var isPointTableChanged = currentValue !== existingValue;


            if(isPointTableChanged){
                saveRecord = true;
            }
        }
        return saveRecord;
    }

});
