Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.");

SkilltronUI.view.ReportHubView = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
    },

    getDefaultProps: function () {
        return {
            // implement as needed
        };
    },

    getInitialState: function () {
        return {
            // implement as needed
        };
    },

    backToLandingPage: function () {
        this.refs.navBackButton.goBack(null, null, true); // Setting this to true to enable History based back navigation always.
    },

    render: function () {
        return (
            <div className="row v-span-viewport-below-top-bar reporthub-view">
                <div className={"full-screen-header"}>
                    <SkilltronUI.util.BackNavigationControl
                        ctrCls={"hierarchy-back-button back-btn close-icon init-poisitioned-backbtn"}
                        ref="navBackButton"
                        displayLabel={S.getLocaleText("topBar.tooltipMessagess.reportHub")}
                        onBack={this.backToLandingPage}
                    />
                    <div className={"header-title"}>{S.getLocaleText("topBar.tooltipMessagess.reportHub")}</div>
                </div>
                <div className="row body-below-full-screen-header">
                    <SkilltronUI.view.admin.ReportView user={this.props.user}
                        pageUrl={Skilltron.app.AppHelper.getAnalyticsWebUrl("#/report-hub-and-scheduler")}
                        reportConfiguration={{ reportId: "reportHub" }}
                        navigateToAdminLanding={this.backToLandingPage}
                    />
                </div>
            </div>
        );
    },

    goBack: function () {
        window.history.back();
    },
});
