Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.");

SkilltronUI.view.TrainingCalendarView = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            // implement as needed
        };
    },

    getInitialState: function () {
        return {
            // implement as needed
        }
    },

    backToLandingPage: function () {
        this.refs.navBackButton.goBack(null, null, true); // Setting this to true to enable History based back navigation always.
    },

    render: function () {
        return (
            <div className="row v-span-viewport-below-top-bar" style={{height: "calc(100% - 64px)"}}>
                <SkilltronUI.util.BackNavigationControl ctrCls={"hierarchy-back-button back-btn"}
                                                        ref="navBackButton"
                                                        onBack={this.backToLandingPage} />
                <SkilltronUI.view.admin.TrainingModuleCalendar user={this.props.user}
                                                           userContext={this.props.userContext} />
            </div>);
    },

    goBack: function () {
        window.history.back();
    }

});