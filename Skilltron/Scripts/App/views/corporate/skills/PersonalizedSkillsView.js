Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.skills");
import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";

const PersonalizedSkillsView = React.createClass({
    displayName: "PersonalizedSkillsView",

    propTypes: {
        user: React.PropTypes.object.isRequired,
        updateWidgetTitle: React.PropTypes.func,
        onRendered: React.PropTypes.func,
        isFullScreen: React.PropTypes.bool,
        isSkillWheelView: React.PropTypes.bool,
        userContext: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            isFullScreen: false,
            updateWidgetTitle: Utils.emptyFn,
            onRendered: Utils.emptyFn,
            isSkillWheelView: false,
        }
    },

    render: function() {
        if (this.props.user.isLxpEssentialsClient()) {
            return (
                <SkilltronUI.view.corporate.skills.PersonalizedSkillWidgetV2
                    user={this.props.user}
                    userContext={this.props.userContext}
                    onRendered={this.onRendered}
                    landingPageRoute={
                        (!this.props.user.isChatStyleLxpOnboarding() && this.props.viewMode == 'full'
                        ? SkilltronUI.view.corporate.skills.PersonalizedSkillWidgetV2.LandingPageRoutes.SKILL_WIDGET_FULL_SCREEN
                            :SkilltronUI.view.corporate.skills.PersonalizedSkillWidgetV2.LandingPageRoutes.SKILL_WIDGET)
                    ? (this.props.user.isChatStyleLxpOnboarding() && this.props.viewMode == 'wheel'
                        ? SkilltronUI.view.corporate.skills.PersonalizedSkillWidgetV2.LandingPageRoutes.SKILL_WIDGETV2
                        : SkilltronUI.view.corporate.skills.PersonalizedSkillWidgetV2.LandingPageRoutes.SKILL_WIDGET_FULL_SCREEN)
                    : SkilltronUI.view.corporate.skills.PersonalizedSkillWidgetV2.LandingPageRoutes.SKILL_WIDGET
                    }
                />
            );
        }

        return (
            <SkilltronUI.view.corporate.skills.PersonalizedSkillsListingView
            {...this.props}
                user={this.props.user}
                ctrCls="v-span-viewport-below-top-bar gr-full-width"
                userContext={this.props.userContext}
                key={this.props.userContext}
            />
        );
    }
});
SkilltronUI.view.corporate.skills.PersonalizedSkillsView = withUniqueId(PersonalizedSkillsView)
