Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.PerformanceVsPotential = React.createClass({

    propTypes: {
        user: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            user: {}
        };
    },

    render: function () {
        console.log('Inside render')
        return  (
                <SkilltronUI.view.admin.ExternalPageView 
                    ctrCls={this.props.ctrCls}
                    user={this.props.user} ref={"performanceChart"}
                    pageUrl={Skilltron.app.AppHelper.getAdminWebUrl("#/performancevspotential",true)}                                                                     
                    onMessageReceive={this.reactToAdminMsg} />
        );
    },

    reactToAdminMsg: function(data){
        data = data || {};
        console.log(data);
        switch(data.type){
            case "admin-data-request":
                this.refs.performanceChart.sendMessage({
                    type: "performance-vs-potential-response",
                    msg: {
                        type: "performance-vs-potential-response",
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),                        
                        skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                        user: {userId: this.props.user.userId, userName: this.props.user.userName, dbPointer: this.props.user.dbPointer},
                        terminologyInfoString : JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        learningArchitectureServiceUrl: Skilltron.app.AppHelper.getLearningArchitectureMicroServiceAPIUrl(""),
                        skillOrientedLearningServiceAPIUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl(""),
                        lxpSkillServiceAPIUrl : Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl(),
                        performanceVsPotentialConfig : JSON.stringify(this.props.user.getPerformanceVsPotentialConfig()),
                        analyticsMicroServiceAPIUrl: Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("")
                    }
                });
            break;
        }
    }

});
