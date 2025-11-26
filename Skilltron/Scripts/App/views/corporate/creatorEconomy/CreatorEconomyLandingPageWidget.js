Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.CreatorEconomy");

SkilltronUI.view.corporate.CreatorEconomy.LandingPageWidget = React.createClass({
    propsTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        setCanRenderWidget: React.PropTypes.func,
    },

    render() {
        const { user, userContext, setCanRenderWidget, title } = this.props;

        return (
            <SkilltronUI.view.corporate.CreatorEconomy.BaseComponent
                user={user}
                userContext={userContext}
                setCanRenderWidget={setCanRenderWidget}
                baseName="/l/landingpage"
            />
        );
    },
});
