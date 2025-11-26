Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.activity")

SkilltronUI.view.activity.MandatoryOptionManipulator = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        activityId: React.PropTypes.number.isRequired,
        isMandatory: React.PropTypes.bool.isRequired,
        onChange: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onChange: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            saveState: 0, // 0 - Not saving, 1 - saving, 2 - save complete
            value: this.props.isMandatory
        };
    },

    render: function () {
        var icon, text, extraCls = this.props.ctrCls;
        switch (this.state.saveState) {
            case 0:
                icon = <SkilltronUI.util.Checkbox cls="download-setting-checkbox" checked={this.state.value}
                                                  onCheckboxChange={this.saveMandatoryOption}/>;
                text = <div className="settings-text">Is Mandatory</div>;
                break;
            case 1:
                icon = <div className="loading-spinner"></div>;
                text = <div className="settings-text">Saving...</div>
                break;
            case 2:
                icon = <AppIcon ctrCls="save-complete-icon" iconCls="icon-correct"/>;
                text = <div className="settings-text">Saved</div>
                extraCls += " dim-out-transition";
                break;
        }

        return (
            <div className={"settings-container " + extraCls}>
                {icon}
                {text}
            </div>);
    },

    saveMandatoryOption: function () {
        var newValue = !this.state.value, me = this;
        this.setState({
            saveState: 1
        }, function () {
            var updateActivityMandatoryOption = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/updateMandatoryOption/{0}/{1}".format(
                    this.props.activityId, newValue
                )),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var result = JSON.parse(data);
                    me.setState({
                        saveState: 2 // Show "Saved" for a short while
                    }, function () {
                        setTimeout(function () {
                            me.setState({
                                saveState: 0,
                                value: newValue
                            });
                        }, 1500);
                    });
                }
            });
            updateActivityMandatoryOption.submitRequest();
        });
    }
});