Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.skills");

SkilltronUI.view.corporate.skills.AssessmentPopupRedirectView = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        skillId: React.PropTypes.number,
        assessmentType: React.PropTypes.number
    },

    getDefaultProps: function() {
        return {
            user: {},
            skillId: null,
            assessmentType: null
        }
    },

    getInitialState: function() {
        return {
        };
    },

    componentDidMount: function() {
        if(this.props.assessmentType == SkilltronUI.view.corporate.skills.SkillAssessment.AssessmentTypes.MERCER_METTL){
            var assessmentDataReq = {
                assessmentType : this.props.assessmentType, 
                assessmentData: {
                    redirectUrl: ''
                }
            }
            var createAssessment = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/skills/{0}/user/{1}/assessments".format(this.props.skillId, this.props.user.userId)),
                headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }], 
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify(assessmentDataReq),
                callback: function (data) {
                    var assessmentData = JSON.parse(data);
                    window?.opener?.postMessage(JSON.parse(JSON.stringify({type: "assessment-created", assessmentData})));
                    window.location.href = JSON.parse(assessmentData.assessmentConfig)?.testUrl;
                }
            });
            createAssessment.submitRequest({
                errorHandler: function (status, statusText, responseText) {
                    var errorMsg = S.getLocaleText("connectivityHelper.somethingWentWrong");
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: errorMsg
                    });
                }
            });
        }
    },

    render: function() {
        return (
            <div className="full-app-overlay">
                <div className="loading-spinner"/>
                {S.getLocaleText("common.loading")}
            </div>
        )
    }
})