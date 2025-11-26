Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.IDAPSurvey = React.createClass({
    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        idapDocument: React.PropTypes.object,
        selectedUsers: React.PropTypes.array,
        onSurveyButtonClick: React.PropTypes.func,
        allowedSkills: React.PropTypes.array,
        ctrCls: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            allowedSkills: [],
            ctrCls: ""
        };
    },

    getInitialState: function () {
        return {
            viewState: 1,
            surveyDetail: null,
            enrolledSubElements: this.props.allowedSkills
        };
    },

    componentDidMount: function () {
    },

    render: function () {
        var toRender = "", idapData = this.props.idapDocument.idapData;
        var surveyCls = "";
        var requestUrl = "api/journey/getFeedbackResponses/{0}".format(idapData.developmentAreasFeedback.surveyId);
        toRender = <SkilltronUI.view.survey.SurveyQuestionsAnalytics requestUrl={requestUrl}
                                                                     user={this.props.user}
                                                                     chartType={"column"}
                                                                     differentiateColors={false}
                                                                     onResponseRetrieved={this.props.onResponseRetrieved}
                                                                     surveyId={idapData.developmentAreasFeedback.surveyId}/>;
        return <div className={"idap-section rating-section {0}".format(this.props.ctrCls)}>
            {toRender}
        </div>
    }

});