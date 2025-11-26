Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.LeaderBoardMetadataOptionManipulator = React.createClass({
    propTypes: {
        optionText: React.PropTypes.string.isRequired,
        isOptionAllowed: React.PropTypes.bool.isRequired,
        onSaveComplete: React.PropTypes.func.isRequired,
        onSaving: React.PropTypes.func,
        isUpdatingDisabled: React.PropTypes.bool,
        applicationSettings: React.PropTypes.object.isRequired,
        leaderboardConfig: React.PropTypes.object.isRequired,
        fieldData: React.PropTypes.object.isRequired,
        userMessage: React.PropTypes.string
    },

    getInitialState: function () {
        return {
            saveState: 0, // 0 - Not saving, 1 - saving, 2 - save complete
            value: this.props.isOptionAllowed,
            userMessage: ""
        };
    },

    render: function () {
        var icon, text, extraCls;
        switch (this.state.saveState) {
            case 0:
                icon = <SkilltronUI.util.Checkbox cls="download-setting-checkbox" checked={this.state.value}
                                                  disabled={this.props.isUpdatingDisabled}
                                                  onCheckboxChange={this.props.isUpdatingDisabled ? Utils.emptyFn : this.saveDownloadableOption}/>;
                text = <div className="settings-text">{this.props.optionText}</div>;
                break;
            case 1:
                icon = <div className="loading-spinner"></div>;
                text = <div className="settings-text">{S.getLocaleText("common.saveInProgress")}</div>;
                break;
            case 2:
                icon = <AppIcon ctrCls="save-complete-icon" iconCls="icon-correct"/>;
                text = <div className="settings-text">{S.getLocaleText("common.saved")}</div>;
                extraCls = " dim-out-transition";
                break;
        }

        return (
            <div className={"settings-container " + extraCls} title={this.props.userMessage}>
                {icon}
                {text}
            </div>);
    },

    saveDownloadableOption: function (isChecked, event, data) {
        var updatedLeaderboardConfig = Utils.extend(this.props.leaderboardConfig.leaderboardFields, {});
        var updatedLeaderboardAppsettingsConfig;
        var count = 0, updatedValue;
        updatedLeaderboardConfig.forEach(function (fieldInfo) {
            if (fieldInfo[this.props.fieldParam] === true) {
                count++
            }
            if (fieldInfo.fieldId === this.props.fieldData.fieldId) {
                updatedValue = !fieldInfo[this.props.fieldParam];
                fieldInfo[this.props.fieldParam] = updatedValue;
            }
        }, this);

        if (this.props.maxAllowedEntries === 0 || count < this.props.maxAllowedEntries || !updatedValue) {
            event.stopPropagation();
            this.props.onSaving();
            this.setState({
                saveState: 1
            }, function () {
                var newValue = !this.state.value, me = this;
                var applicationSettings = this.props.applicationSettings.map(function (settingData) {
                    if (settingData.settingId === Skilltron.model.ApplicationSettingTypes.LEADERBOARD_CONFIGURATION) {
                        var temp = JSON.parse(settingData.settingValue);
                        temp.leaderboardFields = updatedLeaderboardConfig;
                        updatedLeaderboardAppsettingsConfig = temp;
                        settingData.settingValue = JSON.stringify(temp);
                    }
                    return settingData
                });

                var leaderboardSettings = this.props.applicationSettings.find(function (settingData) {
                    return (settingData.settingId === Skilltron.model.ApplicationSettingTypes.LEADERBOARD_CONFIGURATION);
                });

                var saveApplicationSettings = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/saveApplicationSettings"),
                    callType: Heuristix.AjaxCaller.MethodTypes.POST,
                    parameterString: JSON.stringify([leaderboardSettings])
                });

                saveApplicationSettings.callback = function (data) {
                    var result = JSON.parse(data);
                    me.props.onSaveComplete(true, applicationSettings, updatedLeaderboardAppsettingsConfig);
                    me.setState({
                        saveState: 2, // Show "Saved" for a short while
                        value: updatedValue
                    }, function () {
                        setTimeout(function () {
                            me.setState({
                                saveState: 0
                            });
                        }, 1500);
                    });
                };
                saveApplicationSettings.submitRequest();
            });
        } else {
            this.setState({
                saveState: 0
            });
            this.props.onSaveComplete(false, this.props.maxAllowedEntries);
        }

    }
});
