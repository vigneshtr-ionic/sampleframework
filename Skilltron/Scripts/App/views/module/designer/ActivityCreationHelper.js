Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.module");

SkilltronUI.view.module.ActivityCreationHelper = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        moduleId: React.PropTypes.number.isRequired,
        newActivity: React.PropTypes.object.isRequired,
        user: React.PropTypes.object.isRequired,
        onDesignLater: React.PropTypes.func,
        onDesignNow:React.PropTypes.func,
        onCancel: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onDesignLater: Utils.emptyFn,
            onDesignNow:Utils.emptyFn,
            onCancel: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            activityData: this.props.newActivity,
            viewState: 1 // 1 - Creation, Post-Creation
        }
    },

    render: function () {
        var activityDisplayMeta = this.state.activityData.getActivityTypeDisplayMeta();

        var buttons = [];
        if (this.state.viewState === 1) {
            buttons.push(<AppButton key="1" buttonLabel="common.cancelButton" clickHandler={this.props.onCancel}
                                    buttonCls="secondary-button" buttonIconCls="icon-close-delete"/>);
            buttons.push(<AppButton key="2" buttonLabel="common.createButton" clickHandler={this.createActivity}
                                    buttonCls=" action" buttonIconCls="icon-add"
                                    disabled={!this.canCreate()}/>);
        } else {
            buttons.push(<AppButton buttonLabel={S.getLocaleText("moduleDetailedView.activityCreationHelper.doItLater").format(activityDisplayMeta.primaryActionName)}
                                    buttonCls="secondary-button"
                                    key="3" clickHandler={this.designLater}/>);
            buttons.push(<AppButton buttonLabel={S.getLocaleText("moduleDetailedView.activityCreationHelper.doItNow").format(activityDisplayMeta.primaryActionName)}
                                    buttonCls=""
                                    key="4" clickHandler={this.designNow}/>);
        }

        var readonly = this.state.viewState === 2;
        var ctrCls = "col-xs-12 activity-details-input-form {0}"
            .format(this.props.ctrCls || "v-span-viewport-below-top-bar");

        return (
            <div className={ctrCls}>
                <div className="text-center form-heading">
                    {S.getLocaleText("moduleDetailedView.activityCreationHelper.activityDescriptionLabel").format(activityDisplayMeta.typeName)}
                </div>
                <div className="activity-details">
                    <div className="hidden-xs activity-type-info text-center">
                        <AppIcon ctrCls="activity-type-icon" iconCls={activityDisplayMeta.iconCls}/>
                        <div className="activity-type-label ">{activityDisplayMeta.typeName}</div>
                    </div>
                    <div className="activity-info">
                        <SkilltronUI.util.ExpandingTextArea rows="1" placeholder={S.getLocaleText("moduleDetailedView.activityCreationHelper.activityInfoPlaceholder")}
                                                            onChange={this.onNameChange} readonly={readonly}
                                                            value={this.state.activityData.name}/>
                    </div>
                </div>
                <div className="button-container text-center">
                    {buttons}
                </div>
            </div>);
    },

    canCreate: function () {
        return this.state.activityData.name && this.state.activityData.name.length > 0;
    },

    onNameChange: function (newText) {
        var activityData = this.state.activityData;
        activityData.setName(newText);
        this.setState({
            activityData: activityData
        });
    },

    designLater: function () {
        this.props.onDesignLater(this.state.activityData);
    },

    designNow: function () {
        var activityDetail = Utils.extend({}, this.state.activityData);
        Skilltron.app.AppHelper.fire("appflow:activitychosen", new Skilltron.model.Activity(activityDetail));

        /*var url = "/activity/{0}/{1}/true".format(this.state.activityData.activityType, this.state.activityData.activityId);
        Skilltron.app.AppHelper.navigateToUrl(url);*/
        this.props.onDesignNow(this.state.activityData);
    },

    createActivity: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("moduleDetailedView.activityCreationHelper.createActivityInProgress")});

        var me = this;
        var activityToCreate = Utils.extend({
            moduleId: this.props.moduleId
        }, this.state.activityData);

        var createActivityOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/create"),
            parameterString: JSON.stringify(activityToCreate),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var activityId = JSON.parse(data);
                me.state.activityData.setActivityId(activityId);
                me.setState({
                    viewState: 2
                });
            }
        });
        createActivityOperation.submitRequest();
    }
});