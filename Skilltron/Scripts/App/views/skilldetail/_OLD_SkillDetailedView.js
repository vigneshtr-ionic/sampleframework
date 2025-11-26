Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.SkillDetailedView = React.createClass({
    propTypes: {
        skillId: React.PropTypes.number.isRequired,
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        viewType: React.PropTypes.number
    },

    getInitialState: function () {
        return {
            selectedViewType: 1 // 1 - Modules, 2 - Buzz
        }
    },

    render: function () {
        var viewType = [
            {
                name: S.getLocaleText("common.modules"),
                url: "/skillarea/{0}/modules".format(this.props.skillId),
                iconCls: 'modulesTab',
                active: this.props.viewType === 1
            },
            {
                name: "Buzz",
                url: "/skillarea/{0}/buzz".format(this.props.skillId),
                iconCls: 'buzzTab',
                active: this.props.viewType === 2
            }
        ];

        var toRender = null;
        switch (this.props.viewType) {
            case V.SkillDetailedViewTypes.MODULES:
                toRender = <SkilltronUI.view.skilldetail.ModulesView skillId={this.props.skillId}
                                                                     userContext={this.props.userContext}
                                                                     user={this.props.user}/>;
                break;
            case V.SkillDetailedViewTypes.BUZZ:
                toRender = <SkilltronUI.view.buzz.BuzzView buzzPosts={[]}/>;
                break;
            case V.SkillDetailedViewTypes.ANALYTICS:
                toRender = <SkilltronUI.view.skills.SkillLevelAnalyticsDashboard skillId={this.props.skillId}
                                                                                userContext={this.props.userContext}
                                                                                user={this.props.user}/>
                break;
        }

        /* Commented by Subash until Buzz functionality is implemented
         <TabbedComponent tabs={tabs} ctrCls="col-md-offset-2 col-md-8"/>
         */

        return toRender;

    }

});