Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.ProficiencyScaleConfiguration = React.createClass({
     propTypes: {
        user: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            user: {}
        };
    },

    render: function () {
        return  (
            <Scrollbars>
                <SkilltronUI.view.admin.ExternalPageView 
                    user={this.props.user} ref={"adminPage"}
                    pageUrl={Skilltron.app.AppHelper.getAdminWebUrl("#/ProficiencyScaleConfiguration", true)}                                                                     
                    onMessageReceive={this.reactToAdminMsg} />
            </Scrollbars>
        );
    },

    reactToAdminMsg: function(data){
        data = data || {};
        switch(data.type){
            case "admin-data-request":
                this.refs.adminPage.sendMessage({
                    type: "proficiency-scale-configuration",
                    msg: {
                        type: "default-skill-mapping-data-response",
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),                        
                        skilltronAPIUrl: Skilltron.app.AppHelper.getServerUrl(""),
                        user: {userId: this.props.user.userId, userName: this.props.user.userName, dbPointer: this.props.user.dbPointer},
                        terminologyInfoString : JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        learningArchitectureServiceUrl: Skilltron.app.AppHelper.getLearningArchitectureMicroServiceAPIUrl(""),
                        skillOrientedLearningServiceAPIUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl(""),
                        isLxpEssentialsClient: this.props.user.isLxpEssentialsClient(),
                        showProficiencyConfig: this.props.user.isLxpProClient(),
                        showCriticalityConfig: this.props.user.isLxpProClient() && !this.props.user.isLxpEssentialsClient(),
                        lxpSkillServiceAPIUrl : Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl(),
                        isNon5PLInstance : this.props.user.isNon5PLInstance()
                    }
                });
            break;
        }
    }
});
