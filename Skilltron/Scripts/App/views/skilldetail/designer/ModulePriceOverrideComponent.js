Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.ModulePriceOverrideComponent = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        onPriceUpdate: React.PropTypes.func,
        onRewardUpdate: React.PropTypes.func,
        moduleData: React.PropTypes.object,
    },

    getDefaultProps: function () {

    },

    getInitialState: function () {
        return {
            toolTipOpen: false
        }
    },

    render: function () {
        var learnerWalletConfig = new Skilltron.model.LearningWalletConfiguration(this.props.user.getLearningWalletConfig());
        var allocationErrorMsg = "";
        var currencySymbol = learnerWalletConfig.getCurrencySymbol();

        if (this.props.moduleData.rewardPoint === null && this.props.moduleData.modulePrice === null) {
            allocationErrorMsg = <div
                className={"allocation-error"}>
                <AppIcon ctrCls="session-invalid-icon" iconCls="icon-alert"/>
                {S.getLocaleText("skillDetailedView.creation.modulePricing.allocationError")}
            </div>;
        }
        var learnerWalletConfig = new Skilltron.model.LearningWalletConfiguration(this.props.user.getLearningWalletConfig());
        return <div className={"course-pricing-container"}>
            <div className={"course-pricing-form"}>
                <div className={"container-heading"}>
                    {S.getLocaleText("skillDetailedView.creation.modulePricing.headingLabel")}
                </div>
                <div className={"course-pricing-detail"}>
                    <div className={"pricing-row"}>
                        <div className="input-label-item">
                            {S.getLocaleText("skillDetailedView.creation.modulePricing.modulePriceLabel")}
                        </div>
                        <SkilltronUI.util.ActionInput ctrCls={"cost-input"} allowDecimal={true}
                                                      valueSymbol={currencySymbol}
                                                      readonly={this.props.moduleData.modulePrice === null}
                                                      value={this.props.moduleData.modulePrice}
                                                      max={learnerWalletConfig.maxModuleprice}
                                                      onChange={this.props.onPriceUpdate}
                                                      allowOnlyNumbers={true}/>
                    </div>
                    <div className={"pricing-row hide"}>
                        <div className="input-label-item">
                            {S.getLocaleText("skillDetailedView.creation.modulePricing.completionRewardLabel")}
                        </div>
                        <SkilltronUI.util.ActionInput ctrCls={"cost-input"} allowDecimal={true}
                                                      valueSymbol={currencySymbol}
                                                      readonly={this.props.moduleData.rewardPoint === null}
                                                      value={this.props.moduleData.rewardPoint}
                                                      onChange={this.props.onRewardUpdate}
                                                      allowOnlyNumbers={true}/>

                    </div>
                </div>
                <div className={"tool-tip-icon"}>
                    {allocationErrorMsg}
                    <SkilltronUI.util.Tooltip
                        message={S.getLocaleText("skillDetailedView.creation.modulePricing.defaultInformation")}
                        position={Skilltron.model.PositionTypes.BOTTOM}>
                        <AppIcon iconCls="icon-info" ctrCls=""/>
                    </SkilltronUI.util.Tooltip>
                </div>
            </div>
        </div>
    }
});
