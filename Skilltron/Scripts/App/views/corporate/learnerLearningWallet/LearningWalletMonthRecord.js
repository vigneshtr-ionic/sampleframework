Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

SkilltronUI.view.corporate.LearningWalletMonthRecord = React.createClass({
    getDefaultProps: function () {
        return {
            user: React.PropTypes.object,
            monthRecord: React.PropTypes.object
        };
    },

    getInitialState: function () {
        return {
            isExpanded: false
        }
    },

    render: function () {
        var monthRecords = this.props.monthRecord;
        var monthName = moment(monthRecords.dateOfMonth).format("MMM, YYYY");
        var creditsInMonth = 0, debitsInMonth = 0, enrollmentRecords = [];

        var completedModules = monthRecords.moduleEnrollmentRecords.filter(function (enrollment) {
            return enrollment.isComplete;
        });

        var learnerWalletConfig = new Skilltron.model.LearningWalletConfiguration(this.props.user.getLearningWalletConfig());


        monthRecords.moduleEnrollmentRecords.forEach(function (enrollment) {
            creditsInMonth += enrollment.rewardPoint;
            debitsInMonth += enrollment.enrollmentCost;

            var moduleDefaultNameandImage = Skilltron.model.skill.SkillModule.getModuleTypesAndNames().find(function (module) {
                return module.moduleType === enrollment.moduleType;
            });

            var moduleImage = "";
            if (enrollment.moduleImage) {
                if (enrollment.moduleType !== Skilltron.model.skill.SkillModule.ModuleTypes.MOOC) {
                    moduleImage = Skilltron.app.SimpleFileHelper.getThumbnailUrl(enrollment.moduleImage);
                } else {
                    // For MOOC modules, image comes from Course Calatog
                    moduleImage = enrollment.moduleImage;
                }
            } else {
                if (moduleDefaultNameandImage) {
                    moduleImage = moduleDefaultNameandImage.defaultImagePlaceHolder;
                } else {
                    // this means  enrollment.moduleType was not within our range
                }
            }

            enrollmentRecords.push(<div className={"enrollment-row"}>
                <div className={"col-xs-4 module-name"}>
                    <SkilltronUI.util.SlickImage ctrCls={"new-module-image corp-image-holder"}
                                                 imageUrl={moduleImage}/>
                    {enrollment.moduleName}
                </div>
                <div className={"col-xs-2"}>
                    {enrollment.providerTypeName}
                </div>
                <div className={"col-xs-2 module-status"}>
                    {enrollment.isComplete ?
                        <div className={"status-row completed"}>{S.getLocaleText("artifactView.completeLabel")}</div> :
                        <div
                            className={"status-row pending"}>{S.getLocaleText("learningWallet.walletAnalytics.pending")}</div>}
                </div>
                {/*<div className={"col-xs-2 enrollment-value credit"}>
                    {learnerWalletConfig.currencyImage ?
                        <SkilltronUI.util.SlickImage ctrCls={"currency-image"}
                                                     imageUrl={learnerWalletConfig.currencyImage}/> :
                        <span className={"currency-symbol"}>{learnerWalletConfig.currencySymbol}</span>}
                    {enrollment.rewardPoint}
                </div>*/}
                <div className={"col-xs-2 enrollment-value debit module-wallet-price-info"}>
                    {learnerWalletConfig.getCurrencyImage() ?
                        <SkilltronUI.util.SlickImage ctrCls={"currency-image"}
                                                     imageUrl={learnerWalletConfig.getCurrencyImage()}/> :
                        <span className={"currency-symbol"}>{learnerWalletConfig.currencySymbol}</span>}
                    {"-{0}".format(enrollment.enrollmentCost)}
                </div>
            </div>);
        });


        return (
            <div className={"month-record {0}".format(this.state.isExpanded ? "expanded" : "")}>
                <div className={"month-record-heading "}>
                    <div className={"month-name"}>
                        {monthName}
                    </div>
                    <div className={"enrollment-details"}>
                        <div className={"label-display enrollment-count"}>
                            {monthRecords.moduleEnrollmentRecords.length}
                            <div
                                className={"wallet-label"}>{S.getLocaleText("learningWallet.walletAnalytics.enrolledLabel")}</div>
                        </div>
                        {completedModules.length > 0 ? (
                            <div className={"label-display enrollment-count"}>
                                {completedModules.length}
                                <div
                                    className={"wallet-label"}>{S.getLocaleText("learningWallet.walletAnalytics.completedLabel")}</div>
                            </div>) : null
                        }
                        <div className={"label-display enrollment-count"}>
                            {Skilltron.app.AppHelper.convertToCashDisplay(monthRecords.totalBalance)}
                            <div
                                className={"wallet-label"}>{S.getLocaleText("learningWallet.walletAnalytics.totalBalanceLabel")}</div>
                        </div>
                    </div>
                    <div className={"wallet-details"}>
                        <div className={"wallet-element credited"}>
                            <div className={"module-wallet-price-info credit-value"}>
                                {learnerWalletConfig.getCurrencyImage() ?
                                    <SkilltronUI.util.SlickImage ctrCls={"currency-image"}
                                                                 imageUrl={learnerWalletConfig.getCurrencyImage()}/> :
                                    <span className={"currency-symbol"}>{learnerWalletConfig.currencySymbol}</span>}
                                {"{0}".format(monthRecords.totalCredits)}
                            </div>
                            {S.getLocaleText("learningWallet.walletAnalytics.recharged")}
                        </div>
                        <div className={"wallet-element debited"}>
                            <div className={"module-wallet-price-info"}>
                                {learnerWalletConfig.getCurrencyImage() ?
                                    <SkilltronUI.util.SlickImage ctrCls={"currency-image"}
                                                                 imageUrl={learnerWalletConfig.getCurrencyImage()}/> :
                                    <span className={"currency-symbol"}>{learnerWalletConfig.currencySymbol}</span>}
                                {"-{0}".format(debitsInMonth)}
                            </div>
                            {S.getLocaleText("learningWallet.walletAnalytics.debited")}
                        </div>
                    </div>
                    <AppButton
                        buttonCls={"expand-icon {0}".format(monthRecords.moduleEnrollmentRecords.length === 0 ? "invisible" : "")}
                        buttonIconCls={"icon-next-resp"} isNewIcon={true}
                        clickHandler={this.expandThisMonth}/>
                </div>
                <div className={"module-record {0}".format(this.state.isExpanded ? "expanded" : "")}>
                    {enrollmentRecords}
                </div>
            </div>);
    },

    expandThisMonth: function () {
        this.setState({
            isExpanded: !this.state.isExpanded
        });
    }
});
