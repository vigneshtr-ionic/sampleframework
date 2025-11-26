Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.skills");

SkilltronUI.view.corporate.skills.AssessmentRedirectRoute = React.createClass({
    //after user completes hacker earth assessment. he/she will be redirected to skilltron, 
    //where  this component will be loaded, to mark the assessment status of the user to 1 (assessment completed).
    propTypes: {
        user: React.PropTypes.object.isRequired,
        skillId: React.PropTypes.number,
        viewType: React.PropTypes.number,
        assessmentId: React.PropTypes.number,
        assessmentType: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            user: {},
            skillId: null,
            assessmentId: null,
            viewType: 1,
            assessmentType: 5
        }
    },

    getInitialState: function() {
        return {
        };
    },

    componentDidMount: function() {
        this.completeAssessment();
    },


    componentWillUnmount:function() {
    },

    render: function () {
        return (
            <div className="loading-assessment-view full-app-overlay">
                <div className="loading-spinner"/>
                {S.getLocaleText("common.loading")}
            </div>
        );
    },

    completeAssessment: function() {
        var assessmentData = {
            assessmentId: this.props.assessmentId,
            assessmentType: this.props.assessmentType
        };
        
        var me = this;
        var completeAssessment = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/skills/{0}/user/{1}/assessments/{2}/complete".format(this.props.skillId, this.props.user.userId, assessmentData.assessmentId)),
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(assessmentData),
            callback: function (data) {
                var completedAssessmentData = JSON.parse(data);
                Skilltron.app.AppHelper.clearHistory(null,true);
                Skilltron.app.AppHelper.navigateToUrl(me.getRedirectUrl(me.props.viewType));
            }
        });
        completeAssessment.submitRequest();
    },

    viewTypes: {
        PERSONALISED_SKILLS_LISTING: 1,
        PERSONALISED_SKILLS_VIEW_ALL: 2,
        SKILL_ASSESSMENT_LISTING_VIEW: 3
    },

    getRedirectUrl: function(viewType) {
        var redirectUrl = "/l/landingpage";
        switch(viewType) {
            case this.viewTypes.PERSONALISED_SKILLS_LISTING:
                redirectUrl = "/l/landingpage"
            break;
            case this.viewTypes.PERSONALISED_SKILLS_VIEW_ALL:
                redirectUrl = "/l/landingpage/fullscreen/personalizedSkillsView";
            break;
            case this.viewTypes.SKILL_ASSESSMENT_LISTING_VIEW:
                redirectUrl = "/l/skill/skillAssessment";
            break;
        }
        return redirectUrl;
    }

});
