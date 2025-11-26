/**
 * Created by ragu on 19-04-2017.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.weblink");

SkilltronUI.view.weblink.WeblinkSettings = React.createClass({
    propTypes: {
        weblinkActivityId: React.PropTypes.number.isRequired,
        weblinkMetaInformation: React.PropTypes.object.isRequired,
        isMandatory: React.PropTypes.bool,
        onCloseSettings: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            isMandatory: true,
            onCloseSettings: Utils.emptyFn
        }
    },

    getInitialState: function () {
        return {
            hideURL: this.props.weblinkMetaInformation.hideURL,
            iosUrl: this.props.weblinkMetaInformation.iosUrl,
            androidUrl: this.props.weblinkMetaInformation.androidUrl,
            isMandatory: this.props.isMandatory
        };
    },

    render: function () {
        var toggledWeblinkVisibilityMeta = this.getLatestMeta();
        toggledWeblinkVisibilityMeta.hideURL = !toggledWeblinkVisibilityMeta.hideURL;
        var activityDataToSave = new Skilltron.model.Activity({
            activityId: this.props.weblinkActivityId,
            metaInformation: JSON.stringify(toggledWeblinkVisibilityMeta),
            volume: 1
        });
        var weblinkVisibilityUpdateOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/update"),
            parameterString: JSON.stringify(activityDataToSave)
        });

        var mandatoryOptionUpdateOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/updateMandatoryOption/{0}/{1}"
                .format(this.props.weblinkActivityId, !this.state.isMandatory)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET
        });

        return (
            <div className="settings-panel">
                <AppButton buttonLabel="" buttonCls="close-settings" buttonIconCls="icon-close-delete"
                           clickHandler={this.closeSettings}/>
                <div className="form-heading">{S.getLocaleText("weblinkActivityView.settings.heading")}</div>
                <div className="weblink-activity-options input-item">
                    <SkilltronUI.view.activity.OptionManipulator ctrCls="weblink-visibility-manipulator half-width"
                                                                 isOptionAllowed={this.state.hideURL}
                                                                 callBack={this.updateWeblinkVisibilityState}
                                                                 optionText={S.getLocaleText("weblinkActivityView.settings.hideLinkForStudents")}
                                                                 saveOperation={weblinkVisibilityUpdateOperation}/>
                    <SkilltronUI.view.activity.OptionManipulator ctrCls="mandatory-manipulator half-width"
                                                                 isOptionAllowed={this.state.isMandatory}
                                                                 callBack={this.updateMandatoryState}
                                                                 optionText={S.getLocaleText("commonActivitiesView.isMandatory")}
                                                                 saveOperation={mandatoryOptionUpdateOperation}/>
                </div>
                <div className="app-urls input-item">
                    <div className="half-width ios-url">
                        <div className="input-label-item">{S.getLocaleText("weblinkActivityView.settings.urliOSDevicesHeading")}</div>
                        <SkilltronUI.util.EditableExpandingTextAreaControl rows="1" value={this.state.iosUrl}
                                                                           showSpinnerPostEdit={true}
                                                                           placeholder={S.getLocaleText("weblinkActivityView.settings.urliOSDevices")}
                                                                           defaultDisplayMode={this.state.iosUrl === "" ? 2 : 1}
                                                                           onEditComplete={this.oniOSUrlUpdate}/>
                    </div>
                    <div className="half-width android-url">
                        <div className="input-label-item">{S.getLocaleText("weblinkActivityView.settings.urlAndroidDevicesHeading")}</div>
                        <SkilltronUI.util.EditableExpandingTextAreaControl rows="1" value={this.state.androidUrl}
                                                                           showSpinnerPostEdit={true}
                                                                           placeholder={S.getLocaleText("weblinkActivityView.settings.urlAndroidDevices")}
                                                                           defaultDisplayMode={this.state.androidUrl === "" ? 2 : 1}
                                                                           onEditComplete={this.onAndroidUrlUpdate}/>
                    </div>
                </div>
            </div>);
    },

    oniOSUrlUpdate: function (newtext, onUpdate) {
        this.setState({
            iosUrl: newtext
        }, function () {
            this.saveMetaInformation(onUpdate);
        });
    },

    onAndroidUrlUpdate: function (newtext, onUpdate) {
        this.setState({
            androidUrl: newtext
        }, function () {
            this.saveMetaInformation(onUpdate);
        });
    },

    saveMetaInformation: function (onUpdate) {
        var me = this;
        var activityDataToSave = new Skilltron.model.Activity({
            activityId: this.props.weblinkActivityId,
            metaInformation: JSON.stringify(this.getLatestMeta()),
            volume: 1
        });
        var webLinkSettingsUpdateOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/update"),
            parameterString: JSON.stringify(activityDataToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var updateResult = JSON.parse(data);
                me.setState({}, onUpdate);
            }
        });
        webLinkSettingsUpdateOperation.submitRequest();
    },

    getLatestMeta: function () {
        var metaToSave = Utils.extend({}, this.props.weblinkMetaInformation);
        metaToSave.hideURL = this.state.hideURL;
        metaToSave.iosUrl = this.state.iosUrl;
        metaToSave.androidUrl = this.state.androidUrl;
        return metaToSave;
    },

    updateMandatoryState: function (newMandatoryState) {
        this.setState({
            isMandatory: newMandatoryState
        });
    },

    updateWeblinkVisibilityState: function (newVisibility) {
        this.setState({
            hideURL: newVisibility
        });
    },

    closeSettings: function () {
        this.props.onCloseSettings(this.getLatestMeta(), this.state.isMandatory);
    }

});
