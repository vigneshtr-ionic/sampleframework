class LearnerLandingPageHelper {
    static getWidgetConfigFromLearnerLandingPageConfig(user, widgetIdentifier) {
        const pageConfig = user.getLearnerLandingPageConfiguration();
        const learnerPageWidgets = (pageConfig.default || pageConfig).widgets || [];
        return learnerPageWidgets.find((widget) => widget.componentId === widgetIdentifier);
    }

    static getWidgetConfigSafely(user, widgetIdentifier, canRenderWidget = true) {
        const { CREATOR_ECONOMY } = Skilltron.model.CorporateWidgetKeys;

        if (widgetIdentifier.toLowerCase() === "buzzview" && !user.isBuzzEnabled()) {
            return null;
        }
        else if (widgetIdentifier.toLowerCase() === "myreportees" && !user.isPeerCoachingEnabled() && !user.hasReportees()) {
            return null;
        }
        else if (widgetIdentifier === CREATOR_ECONOMY && (!user.isCreatorEconomyEnabled() || !canRenderWidget)) {
            return null;
        }

        let widgetConfig = this.getWidgetConfigFromLearnerLandingPageConfig(user, widgetIdentifier);
        if (widgetIdentifier === "categorizedSkillsView" && !widgetConfig) {
            widgetConfig = this.getWidgetConfigFromLearnerLandingPageConfig(user ,"skillsView");
            widgetConfig.componentId = "categorizedSkillsView"; // Only one skillsview going fwd
        }
        return widgetConfig;
    }

    static getWidgetTitle(user, widgetIdentifier) {
        let homeWidget = "homeWidget";
        if(widgetIdentifier === homeWidget)
            return S.getLocaleText("learnerLanding.leftNavigation.homeWidgetTitle");
        
        const widgetConfig = this.getWidgetConfigFromLearnerLandingPageConfig(user, widgetIdentifier);
        return Skilltron.app.TerminologyHelper.curateTerms(Skilltron.model.CorporateWidgetIdentifiers.getWidgetTextForCurrentLocale(widgetConfig, "title"));
    }
}

export default LearnerLandingPageHelper;
