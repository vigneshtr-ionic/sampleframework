Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.ApplicationSettingsView = React.createClass({

    propTypes: {
        user: React.PropTypes.object.isRequired
    },

    getInitialState: function () {
        var applicationSettings = this.props.user.applicationSettings.map(function (setting) {
            return Utils.extend({}, setting);
        }, this);
        return {
            applicationSettings: applicationSettings,
            isSaving: false
        };
    },

    isSettingNeeded: function (settingType) {
        var settingsNotNeeded = [
            Skilltron.model.ApplicationSettingTypes.LEARNTRON_V1_JOIN_SESSION_URL,
            Skilltron.model.ApplicationSettingTypes.ACCESS_MANAGEMENT_CONFIGURATION,
            Skilltron.model.ApplicationSettingTypes.WEEKLY_USAGE_REPORT_EMAIL_RECIPIENTS
        ];
        return !settingsNotNeeded.contains(settingType);
    },

    getSettingCategories: function () {
        return [
            {
                category: "",
                settingTypes: [
                    Skilltron.model.ApplicationSettingTypes.ACCESS_MANAGEMENT_CONFIGURATION
                ]
            },
            {
                category: S.getLocaleText("admin.applicationSettingsView.categoryName.userProfiles"),
                settingTypes: [
                    Skilltron.model.ApplicationSettingTypes.DISALLOW_TEACHERS_CHANGING_PASSWORD,
                    Skilltron.model.ApplicationSettingTypes.DISALLOW_TEACHERS_CHANGING_PROFILE,
                    Skilltron.model.ApplicationSettingTypes.DISALLOW_STUDENTS_CHANGING_PASSWORD,
                    Skilltron.model.ApplicationSettingTypes.DISALLOW_STUDENTS_CHANGING_PROFILE
                ],
            },
            {
                category: S.getLocaleText("admin.applicationSettingsView.categoryName.emailSettings"),
                settingTypes: [
                    Skilltron.model.ApplicationSettingTypes.DAILY_USAGE_REPORT_EMAIL_RECIPIENTS,
                    Skilltron.model.ApplicationSettingTypes.WEEKLY_USAGE_REPORT_EMAIL_RECIPIENTS,
                    Skilltron.model.ApplicationSettingTypes.END_OF_CLASS_REPORT_EMAIL_RECIPIENTS
                ]
            },
            {
                category: S.getLocaleText("admin.applicationSettingsView.categoryName.support"),
                settingTypes: [
                    Skilltron.model.ApplicationSettingTypes.CONTACT_US_NEEDED,
                    Skilltron.model.ApplicationSettingTypes.CONTACT_US_TEXT,
                    Skilltron.model.ApplicationSettingTypes.CONTACT_US_VALUE
                ]
            }
        ];
    },

    render: function () {
        var categorizedAppSettings = this.getSettingCategories(this.state.applicationSettings),
            settingsDisplay = [];

        categorizedAppSettings.forEach(function (settingsCategory, index) {
            if (settingsCategory.category) {
                settingsDisplay.push(
                    <div key={index} className="form-heading small-heading">{settingsCategory.category}</div>
                );
            }
            settingsCategory.settingTypes.forEach( function (settingType, i) {
                if (!this.isSettingNeeded(settingType)) {
                    return;
                }
                var applicationSetting = this.state.applicationSettings.find(function (appSetting) {
                    return appSetting.settingId === settingType;
                });
                if (["true", "false"].contains(applicationSetting.settingValue.toLowerCase())) {
                    settingsDisplay.push(this.renderSettingWithCheckBox(applicationSetting));
                } else {
                    settingsDisplay.push(this.renderSettingWithTextBox(applicationSetting, i));
                }
            }, this);
        }, this);

        return (
            <div
                className="col-xs-12 col-sm-offset-1 col-sm-10 col-lg-offset-2 col-lg-8 data-input-form application-settings-ctr">
                <div className="text-center form-heading">{S.getLocaleText("admin.applicationSettingsView.title")}</div>
                <div className="settings-ctr">
                    {settingsDisplay}
                </div>
                <div className="btn-ctr">
                    <AppButton buttonLabel={this.state.isSaving ? S.getLocaleText("common.saveInProgress") : "common.saveButton"}
                               buttonIconCls="icon-save"
                               clickHandler={this.saveApplicationSettings} disabled={this.state.isSaving}/>
                </div>
            </div>
        );
    },

    renderSettingWithTextBox: function (setting, tabIndex) {
        return (
            <div className="input-item full-width" key={"setting-" + setting.settingId}>
                <div className="input-label-item">{setting.settingName}</div>
                <SkilltronUI.util.ExpandingTextArea
                    value={setting.settingValue}
                    tabIndex={tabIndex} placeholder={S.getLocaleText("widgets.searchWidget.emptyValue")}
                    onChange={this.changeTextBoxSettingsValue}
                    readonly={setting.settingId === Skilltron.model.ApplicationSettingTypes.ACCESS_MANAGEMENT_CONFIGURATION}
                    data={setting.settingId}/>
            </div>
        );
    },

    renderSettingWithCheckBox: function (setting) {
        return (
            <div className="input-item full-width checkbox-ctr" key={"setting-" + setting.settingId}>
                <SkilltronUI.util.Checkbox cls="enabled-status"
                                           checked={setting.settingValue === "true"}
                                           onCheckboxChange={this.changeCheckBoxSettingsValue}
                                           data={setting.settingId}/>
                <div className="input-label">{setting.settingName}</div>
            </div>
        );
    },

    changeTextBoxSettingsValue: function (textValue, textBoxdata) {
        var applicationSettings = this.state.applicationSettings;
        var settingValue = textValue;
        var settingId = textBoxdata;
        var updatedSetting = applicationSettings.find(function (setting) {
            return setting.settingId === settingId;
        });
        updatedSetting.settingValue = settingValue.toString();
        this.setState({
            applicationSettings: applicationSettings
        });
    },

    changeCheckBoxSettingsValue: function (checkBoxPreviousState, checkBoxEvent, checkBoxData) {
        var settingValue = !checkBoxPreviousState;
        var settingId = checkBoxData;
        var applicationSettings = this.state.applicationSettings;
        var updatedSetting = applicationSettings.find(function (setting) {
            return setting.settingId === settingId;
        });
        updatedSetting.settingValue = settingValue.toString();
        this.setState({
            applicationSettings: applicationSettings
        });
    },

    saveApplicationSettings: function () {
        var me = this;
        this.setState({isSaving: true});
        var getUserCountData = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/saveApplicationSettings/"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(me.state.applicationSettings),
            callback: function (result) {
                if (result) {
                    me.setState({isSaving: false});
                    var appUser = me.props.user;
                    appUser.setUserApplicationSettings(me.state.applicationSettings);
                } else {
                    console.log("Application Settings not updated");
                }
            }
        });
        getUserCountData.submitRequest();
    }

});