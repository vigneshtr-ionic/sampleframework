Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

SkilltronUI.view.corporate.LearningWalletMonthlyRecords = React.createClass({
    getDefaultProps: function () {
        return {
            user: React.PropTypes.object,
            userContext: React.PropTypes.number,
            walletHighLights: React.PropTypes.object,
            walletModuleEnrollments: React.PropTypes.array,
            isFetchingAnalytics: React.PropTypes.bool
        };
    },

    getInitialState: function () {
        return {
            expandedMonth: null
        }
    },

    render: function () {
        return this.renderMonthlyRecords();
    },

    renderMonthlyRecords: function () {
        if (this.props.isFetchingAnalytics) {
            return <div className={"wallet-analytics-empty show-loading-animation"}>
                <div className={"empty-message show-loading-animation"}>
                    {S.getLocaleText("learningWallet.walletAnalytics.fetchingenrollments")}
                </div>
            </div>
        }
        var monthlyRecords = [];
        if (this.props.walletModuleEnrollments.length > 0) {
            this.props.walletModuleEnrollments.forEach(function (enrollments) {
                monthlyRecords.push(<SkilltronUI.view.corporate.LearningWalletMonthRecord key={enrollments.dateOfMonth}
                                                                                          user={this.props.user}
                                                                                          monthRecord={enrollments}/>);
            }, this);
        }
        return <div className={"monthly-records"}>
            {monthlyRecords}
        </div>
    }
});
