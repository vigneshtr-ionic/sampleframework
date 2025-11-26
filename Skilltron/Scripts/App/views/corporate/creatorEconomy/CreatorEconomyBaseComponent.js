import FederatedMfeStrangler from "../../../components/FederatedMfeStrangler";
import LearnerLandingPageHelper from "../../../helpers/Learner/LearnerLandingPageHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.CreatorEconomy");

SkilltronUI.view.corporate.CreatorEconomy.BaseComponent = React.createClass({
    propsTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        baseName: React.PropTypes.string,
        setCanRenderWidget: React.PropTypes.func,
        isDashboardView: React.PropTypes.bool
    },

    onNavigateToCreateContent() {
        Skilltron.app.AppHelper.fire(
            "corporateflow:navigateToTrainerModuleScreen",
            Skilltron.app.AppHelper.UserContexts.SKILLMASTER,
            "/t/trainerprogramsview/programs",
            Utils.emptyFn,
            false
        );
    },

    onNavigateToModule(moduleId) {
        Skilltron.app.AppHelper.navigateToUrl(`/module/${moduleId}`);
    },

    onNavigateToLandingPage() {
        Skilltron.app.AppHelper.replaceUrl("/l/landingpage");
    },

    onNavigateToCreatorEconomyFullScreenView(path) {
        Skilltron.app.AppHelper.navigateToUrl(`/l/landingpage/creatorEconomy/${path}`);
    },

    onNavigateToReportHub() {
        Skilltron.app.AppHelper.navigateToUrl("/reportHub");
    },

    getCreatorEconomyAppName() {
        const { user } = this.props;
        const { CREATOR_ECONOMY } = Skilltron.model.CorporateWidgetKeys;
        return LearnerLandingPageHelper.getWidgetTitle(user, CREATOR_ECONOMY);
    },

    render() {
        const { user, userContext, baseName, setCanRenderWidget, isDashboardView } = this.props;
        const { CREATOR_ECONOMY_WEB } = Skilltron.model.FederatedMicroFrontendName;
        const {
            onNavigateToCreateContent,
            onNavigateToModule,
            onNavigateToLandingPage,
            onNavigateToCreatorEconomyFullScreenView,
            onNavigateToReportHub,
        } = this;

        const title = this.getCreatorEconomyAppName();
        return (
            <FederatedMfeStrangler
                mfeImportName={CREATOR_ECONOMY_WEB}
                user={user}
                userContext={userContext}
                showLoadingMask={isDashboardView && (userContext === Skilltron.app.AppHelper.UserContexts.LEARNER)}
            >
                {(Component, commonProps) => (
                    <Component
                        {...{
                            baseName,
                            title,
                            onNavigateToCreateContent,
                            onNavigateToModule,
                            onNavigateToLandingPage,
                            onNavigateToCreatorEconomyFullScreenView,
                            onNavigateToReportHub,
                            setCanRenderWidget,
                            isDashboardView,
                            ...commonProps
                        }}
                    />
                )}
            </FederatedMfeStrangler>
        );
    },
});
