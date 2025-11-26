Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.CreatorEconomy");

SkilltronUI.view.corporate.CreatorEconomy.FullScreenView = React.createClass({
    propsTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        isDashboardView: React.PropTypes.bool
    },

    render() {
        return (
            <SkilltronUI.view.corporate.CreatorEconomy.BaseComponent
                user={this.props.user}
                userContext={this.props.userContext}
                baseName={this.props.baseName ?? "/l/landingpage/creatorEconomy"}
                isDashboardView={this.props.isDashboardView ?? false}
            />
        );
    },
});
