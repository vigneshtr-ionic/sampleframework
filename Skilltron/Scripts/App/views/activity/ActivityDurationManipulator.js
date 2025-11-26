Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.activity");

SkilltronUI.view.activity.ActivityDurationManipulator = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        activityId: React.PropTypes.number,
        user: React.PropTypes.object,
        onDurationChange: React.PropTypes.func,
        estimatedDuration: React.PropTypes.number,
        showForm:React.PropTypes.bool,
        onClick:React.PropTypes.func,
        onDurationSavedOrClosed:React.PropTypes.func,
        previousDuration:React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onDurationChange: Utils.emptyFn,
            estimatedDuration:0,
            showForm:false,
            onClick:Utils.emptyFn,
            onDurationSavedOrClosed:Utils.emptyFn,
            previousDuration:0
        };
    },

  

    render: function () {
        var ctrCls = this.props.ctrCls, estimatedDurationAsMins = this.getEstimatedDurationAsMins(),
            minutesText = estimatedDurationAsMins === 1 ? S.getLocaleText("common.minute") : S.getLocaleText("common.minutes");
        return (
            <div className={"settings-container duration-settings {0}".format(ctrCls)} onClick={this.props.onClick}>
                <AppIcon ctrCls="timer-icon" iconCls="icon-timer"/>
                <div className="settings-text">{"{0} {1}".format(estimatedDurationAsMins, minutesText)}</div>
                <AppIcon iconCls="icon-required-field"  ctrCls="required-icon"/>
                {this.props.showForm ? this.renderAlertInputFormForDuration():""}
            </div>
        );
    },

    renderAlertInputFormForDuration:function(){
        var estimatedDurationAsMins=this.getEstimatedDurationAsMins();
        var isSaveDisabled=isNaN(estimatedDurationAsMins) || estimatedDurationAsMins<=0 || !(Boolean(estimatedDurationAsMins));
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay activity-creation-view">
                <div className="alert-input-form-ctr estimated-duration-form">
                    <AppButton buttonCls="form-close-button" buttonIconCls="corp-close-icon" clickHandler={this.closeFormWithoutSaving} isNewIcon/>
                    <div className="message">{S.getLocaleText("activityCreationHelper.admFormText")}</div>
                    <div className="input-with-units">
                        <input type="number" className="estimated-duration data-input-form" value={estimatedDurationAsMins} onChange={this.onDurationChange}  min={1}/>
                        <div className="units-text">{S.getLocaleText("common.minutes")}</div>
                    </div>
                    <div className="buttons-ctr">
                        <AppButton buttonLabel="common.clear" clickHandler={this.clearEstimatedDuration} buttonCls={"secondary-button"}/>
                        <AppButton buttonLabel="common.saveButton" clickHandler={this.saveEstimatedDuration} disabled={isSaveDisabled}/>
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>            
        );
    },
    closeFormWithoutSaving:function(e){
        e.stopPropagation();
        this.props.onDurationSavedOrClosed(false);
        this.props.onDurationChange(this.props.previousDuration);
    },
    getEstimatedDurationAsMins:function(){
        return this.props.estimatedDuration / 60;
    },
    getEstimatedDurationAsSecs:function(value){
        return value * 60;
    },
    onDurationChange:function(e){
        var value=e.target.value;
        this.props.onDurationChange(this.getEstimatedDurationAsSecs(parseInt(value)));
    },
    clearEstimatedDuration:function(){
        this.props.onDurationChange(0);
    },
    saveEstimatedDuration: function (event, silent) {
        if (event) {
            event.stopPropagation();
        }
        if (this.props.estimatedDuration === 0) {
            return;
        }
        if (silent !== true) {
            Skilltron.app.AppHelper.showLoadingMask();
        }
        var activity = {
            activityId: this.props.activityId,
            estimatedDuration: parseInt(this.props.estimatedDuration)
        };
        var me = this;
        var updateActivityDurationOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/updateEstimatedActivityDuration"),
            parameterString: JSON.stringify(activity),
            callback: function (data) {
                if (silent !== true) {
                    me.props.onDurationSavedOrClosed(true);
                    Skilltron.app.AppHelper.hideLoadingMask();
                }
            }
        });
        updateActivityDurationOperation.submitRequest();
    }
});
