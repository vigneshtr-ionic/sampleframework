Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

SkilltronUI.view.corporate.LearningWalletDashboard = React.createClass({
    propTypes: function () {
        return {
            user: React.PropTypes.object,
            userContext: React.PropTypes.number,
            walletRechargeStatus: React.PropTypes.string
        };
    },

    getDefaultProps: function () {
        return {
            walletRechargeStatus: ""
        };
    },

    getInitialState: function () {
        return {
            walletHighLights: {
                openingBalance: 0,
                credits: 0,
                debit: 0,
                closingBalance: 0,
                firstTransactionDate: moment().add(10, 'days').format("YYYY-MM-DD")
            },
            walletModuleEnrollments: [],
            startMonth: moment().add(-1, 'month').format("YYYY-MM-DD"),
            endMonth: moment().format("YYYY-MM-DD"),
            isFetchingHighlights: false,
            isFetchingAnalytics: false,
            showRechargePopUp: false,
            amountToRecharge: 0
        }
    },

    componentDidMount: function () {
        this.checkQueryStringAndAlert();
        this.getWalletAnalyticsHighlights();
        this.getWalletAnalytics();
    },

    checkQueryStringAndAlert: function () {
        if (this.props.walletRechargeStatus !== "") {
            var statusMessage = "";
            if (this.props.walletRechargeStatus === "success") {
                statusMessage = S.getLocaleText("learningWallet.walletAnalytics.rechargesuccess");
            } else if (this.props.walletRechargeStatus === "error") {
                statusMessage = S.getLocaleText("learningWallet.walletAnalytics.rechargefailure");
            }
            Skilltron.app.AppHelper.showUserAlert({
                messageText: statusMessage,
                okButtonClickHandler: function () {
                    Skilltron.app.AppHelper.navigateToUrl("/l/learningWalletDashboard");
                }
            });
        }
    },

    render: function () {
        var learnerWalletConfig = new Skilltron.model.LearningWalletConfiguration(this.props.user.getLearningWalletConfig());
        var selfRechargeBtn = "";
        if (learnerWalletConfig.selfRechargeAllowed) {
            selfRechargeBtn = <div className={"action-buttons"}>
                <AppButton buttonCls={"recharge-button"}
                           buttonLabel={S.getLocaleText("learningWallet.walletAnalytics.recharge")}
                           clickHandler={this.openRechargePopup}/>
            </div>
        }
        return <div className={"row v-span-viewport-below-top-bar wallet-analytics-container"}>
            <div className={"full-screen-header"}>
                <AppButton buttonCls={"close-icon"} buttonIconCls={"icon-wrong"}
                           clickHandler={this.closeOutOfFullScreen}/>
                <div className={"header-title"}>{S.getLocaleText("learningWallet.walletAnalytics.title")}</div>
                {selfRechargeBtn}
            </div>
            <div className={"learning-wallet-page-content"}>
                <div className={"analytics-content"}>
                    <Scrollbars className={"wallet-analytics-content"} autoHide={true}>
                        {this.renderWalletAnalyticsHighlights()}
                        {this.renderWalletAnalyticsDetail()}
                        {this.checkAndRenderRechargePopup()}
                    </Scrollbars>
                </div>
            </div>
        </div>
    },

    checkAndRenderRechargePopup: function () {
        var toRender = "";
        if (this.state.showRechargePopUp) {
            toRender = <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay learner-wallet-recharge">
                <div className="alert-input-form-ctr recharge-form">
                    <div className="message">{S.getLocaleText("learningWallet.walletAnalytics.rechargeheading")}</div>
                    <SkilltronUI.util.ActionInput value={this.state.amountToRecharge} ctrCls={"recharge-input "}
                                                  onChange={this.updateRechargeAmount} allowOnlyNumbers={true}/>
                    <div className="buttons-ctr">
                        <AppButton buttonLabel="common.cancelButton" clickHandler={this.closeRechargePopup}
                                   buttonCls={"secondary-button"}/>
                        <AppButton buttonLabel="common.proceed" clickHandler={this.redirectToRecharge}
                                   disabled={(this.state.amountToRecharge < 10)}/>
                    </div>
                </div>

            </SkilltronUI.util.LocalizedOverlay>
        }
        return toRender;
    },

    updateRechargeAmount: function (amount) {
        this.setState({
            amountToRecharge: amount
        });
    },

    openRechargePopup: function () {
        if (this.props.user.email) {
            this.setState({
                showRechargePopUp: true
            })
        } else {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("learningWallet.walletAnalytics.emailerror")
            });
        }
    },

    closeRechargePopup: function () {
        this.setState({
            amountToRecharge: 0,
            showRechargePopUp: false
        })
    },

    redirectToRecharge: function () {
        var amountToRecharge = this.state.amountToRecharge;
        this.closeRechargePopup();
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("learningWallet.walletAnalytics.redirectpaymentmsg")
        });
        var paymentObject = {
            "Amount": amountToRecharge,
            "Email": this.props.user.email,
            "Name": "{0} {1}".format(this.props.user.firstName, this.props.user.lastName),
            "PaymentEntityId": 1,
            "PaymentType": 1,
            "returnUrl": window.location.href,
            "Phone": (this.props.user.mobileNumber) ? this.props.user.mobileNumber : 1234554321
        };
        var postCurrentUserAndRedirectProcess = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/payment/redirecttopayment"),
            parameterString: JSON.stringify(paymentObject),
            callback: function (response) {
                var responseData = JSON.parse(response);
                Skilltron.app.AppHelper.hideLoadingMask();
                window.location = responseData.redirectUrl;
            }
        });
        postCurrentUserAndRedirectProcess.submitRequest();
    },

    closeOutOfFullScreen: function () {
        Skilltron.app.AppHelper.navigateToUrl("/l/landingpage");
    },

    getWalletAnalyticsHighlights: function () {
        var me = this;
        me.setState({isFetchingHighlights: true}, function () {
            var getLearnerWalletHighLightsOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getLearnerWalletHighlights"),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (response) {
                    var highLights = JSON.parse(response);
                    if (highLights.firstTransactionDate) {
                        highLights.firstTransactionDate = moment(highLights.firstTransactionDate.format("YYYY-MM-DD"));
                    } else {
                        highLights.firstTransactionDate = moment().add(10, 'days').format("YYYY-MM-DD");
                    }
                    me.setState({
                        isFetchingHighlights: false,
                        walletHighLights: highLights
                    });
                }
            });
            getLearnerWalletHighLightsOperation.submitRequest();
        });
    },

    getWalletAnalytics: function () {
        var me = this;
        me.setState({isFetchingAnalytics: true}, function () {
            var getLearnerWalletHighLightsOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getMonthlyLearningWalletReport?fromDate={0}&toDate={1}".format(this.state.startMonth, this.state.endMonth)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (response) {
                    var monthlyAnalytics = JSON.parse(response);
                    me.setState({
                        walletModuleEnrollments: monthlyAnalytics,
                        isFetchingAnalytics: false
                    });
                }
            });
            getLearnerWalletHighLightsOperation.submitRequest();
        });
    },

    renderWalletAnalyticsHighlights: function () {
        var walletHighlights = this.state.walletHighLights;
        return <div className={"highlights-container"}>
            <div
                className={"col-xs-3 high-light-card opening-balance {0}".format(this.state.isFetchingHighlights ? "show-loading-animation" : "")}>
                <div className={"record-container"}>
                    <div className={"heading"}>
                        <AppIcon ctrCls="info-icon" iconCls="icon-wallet-18" isNewIcon={true}/>
                        {S.getLocaleText("learningWallet.walletAnalytics.openingBalance")}
                    </div>
                    <div className={"value"}>
                        {Skilltron.app.AppHelper.convertToCashDisplay(walletHighlights.openingBalance)}
                    </div>
                </div>
            </div>
            <div
                className={"col-xs-3 high-light-card credit {0}".format(this.state.isFetchingHighlights ? "show-loading-animation" : "")}>
                <div className={"record-container"}>
                    <div className={"heading"}>
                        <AppIcon ctrCls="info-icon" iconCls="icon-wallet-18" isNewIcon={true}/>
                        {S.getLocaleText("learningWallet.walletAnalytics.credit")}
                    </div>
                    <div className={"value"}>
                        {Skilltron.app.AppHelper.convertToCashDisplay(walletHighlights.credits)}
                    </div>
                </div>
            </div>
            <div
                className={"col-xs-3 high-light-card debit {0}".format(this.state.isFetchingHighlights ? "show-loading-animation" : "")}>
                <div className={"record-container"}>
                    <div className={"heading"}>
                        <AppIcon ctrCls="info-icon" iconCls="icon-wallet-18" isNewIcon={true}/>
                        {S.getLocaleText("learningWallet.walletAnalytics.debit")}
                    </div>
                    <div className={"value"}>
                        {Skilltron.app.AppHelper.convertToCashDisplay(walletHighlights.debit)}
                    </div>
                </div>
            </div>
            <div
                className={"col-xs-3 high-light-card closing-balance {0}".format(this.state.isFetchingHighlights ? "show-loading-animation" : "")}>
                <div className={"record-container"}>
                    <div className={"heading"}>
                        <AppIcon ctrCls="info-icon" iconCls="icon-wallet-18" isNewIcon={true}/>
                        {S.getLocaleText("learningWallet.walletAnalytics.closingBalance")}
                    </div>
                    <div className={"value"}>
                        {Skilltron.app.AppHelper.convertToCashDisplay(walletHighlights.closingBalance)}
                    </div>
                </div>
            </div>
        </div>
    },

    renderWalletAnalyticsDetail: function () {
        return <div className={"wallet-analytics-detail"}>
            {this.renderActionControlsRow()}
            <SkilltronUI.view.corporate.LearningWalletMonthlyRecords user={this.props.user}
                                                                     key={this.state.isFetchingAnalytics}
                                                                     userContext={this.props.userContext}
                                                                     walletHighLights={this.state.walletHighLights}
                                                                     isFetchingAnalytics={(this.state.isFetchingAnalytics)}
                                                                     walletModuleEnrollments={this.state.walletModuleEnrollments}/>
        </div>
    },

    renderActionControlsRow: function () {
        var searchBtn = "", exportBtn = "";
        if (!this.state.isFetchingHighlights) {
            searchBtn = <AppButton buttonCls={"action search-button"}
                                   buttonLabel={"exploreView.searchButtonLabel"}
                                   disabled={(this.state.startMonth === null || this.state.endMonth === null) || (moment(this.state.startMonth).isAfter(moment(this.state.endMonth)))}
                                   clickHandler={this.getWalletAnalytics}/>;
            exportBtn = <AppButton buttonCls={"action export-button hide"}
                                   buttonLabel={"common.export"} clickHandler={this.exportData}/>
        }
        return <div
            className={"action-controls {0}".format(this.state.isFetchingHighlights ? "show-loading-animation" : "")}>
            {this.renderMonthDropDowns()}
            {searchBtn}
            {exportBtn}
        </div>
    },

    renderMonthDropDowns: function () {
        if (this.state.isFetchingHighlights) {
            return "";
        }
        return <div className={"month-dropdowns"}>
            <SkilltronUI.util.DateTimePicker ctrCls="col-xs-12 no-padding"
                                             value={this.state.startMonth}
                                             includeTimeSelection={false}
                                             onDateChange={this.setStartMonth}
                                             minDateValue={this.state.walletHighLights.firstTransactionDate}
                                             maxDateValue={moment()}
                                             autoOpenOnValidation={false}
                                             initialValue={this.state.startMonth}/>
            {"to"}
            <SkilltronUI.util.DateTimePicker ctrCls="col-xs-12 no-padding"
                                             value={this.state.endMonth}
                                             includeTimeSelection={false}
                                             onDateChange={this.setEndMonth}
                                             minDateValue={this.state.walletHighLights.firstTransactionDate}
                                             maxDateValue={moment()}
                                             autoOpenOnValidation={false}
                                             initialValue={this.state.endMonth}/>
        </div>
    },

    setStartMonth: function (selectedValue) {
        this.setState({
            startMonth: moment(selectedValue).format("YYYY-MM-DD")
        }, function () {
            if (moment(this.state.endMonth) < moment(selectedValue)) {
                this.setState({
                    endMonth: null
                });
            }
        });
    },

    setEndMonth: function (selectedValue) {
        this.setState({
            endMonth: moment(selectedValue).format("YYYY-MM-DD")
        });
    },

    exportData: function () {

    }

});
