Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.activity");

SkilltronUI.view.activity.OptionManipulator = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        optionText: React.PropTypes.string.isRequired,
        isOptionAllowed: React.PropTypes.bool.isRequired,
        callBack: React.PropTypes.func.isRequired,
        saveOperation: React.PropTypes.object.isRequired // instance of AjaxCaller
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    getInitialState: function () {
        return {
            saveState: 0, // 0 - Not saving, 1 - saving, 2 - save complete
            value: this.props.isOptionAllowed
        };
    },

    componentDidMount: function () {

    },

    render: function () {
        var icon, text, extraCls = this.props.ctrCls;
        switch (this.state.saveState) {
            case 0:
                icon = <SkilltronUI.util.Checkbox cls="download-setting-checkbox" checked={this.state.value}
                                                  checkBoxLabel={this.props.optionText}
                                                  onCheckboxChange={this.saveDownloadableOption}/>;
                //text = <div className="setting-text settings-text">{this.props.optionText}</div>;
                break;
            case 1:
                icon = <div className="loading-spinner"></div>;
                text = <div className="setting-text settings-text">{S.getLocaleText("common.saveInProgress")}</div>;
                break;
            case 2:
                icon = <AppIcon ctrCls="save-complete-icon" iconCls="icon-correct"/>;
                text = <div className="setting-text settings-text">{S.getLocaleText("common.saved")}</div>;
                extraCls += " dim-out-transition";
                break;
        }

        return (
            <div className={"settings-container " + extraCls}>
                {icon}
                {text}
            </div>);
    },

    saveDownloadableOption: function (isChecked, event, data) {
        event.stopPropagation();
        var me = this;
        this.setState({
            saveState: 1
        }, function () {
            var newValue = !this.state.value, me = this;
            me.props.saveOperation.callback = function (data) {
                var result = JSON.parse(data);
                me.props.callBack(newValue);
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
            };
            me.props.saveOperation.submitRequest();
        });
    }
});
