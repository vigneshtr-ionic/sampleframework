Skilltron.app.AppHelper.reactNamespace("SkilltronUI.views.corporate.microExperience");

SkilltronUI.views.corporate.microExperience.OjtMenteeCompletedModal = React.createClass({
    PropTypes: {
        ojt: React.PropTypes.object,
        onClose: React.PropTypes.func,
        onClickViewDetails: React.PropTypes.func
    },
    render: function () {
        const {ojtName, conductedOn, conductedBy} = this.props.ojt;
        const {result} = this.props.ojt;
        const isGrading = !!result;
        const completedText = `${S.getLocaleText(isGrading ? result.toLowerCase() === 'pass'
            ? "moduleDetailedView.listing.moduleCompletionSuccess" : "microExperiences.ojtCompleted" : "moduleDetailedView.listing.moduleCompletionSuccess")}`
        const conductedOnDate = moment(conductedOn).format('MMM DD, YYYY');
        return <div className={"journey-completion-modal-container ojt-modal-container"}>
            <div className={"modal-inner-container ojt-modal-inner-container"}>
                <div className={"congrats-heading"}>
                    {S.getLocaleText("skillDetailedView.journey.congratulations")}
                </div>
                <div className={"inner-container ojt-inner-container"}>
                    <SkilltronUI.util.SlickImage
                        ctrCls="ojt-completed-icon"
                        imageUrl={"Images/illustrations/ojt-completed.svg"}/>
                    {this.renderResultView()}
                    {this.renderOjtDetailsRow("conductedBy", conductedBy)}
                    {this.renderOjtDetailsRow("conductedOn", conductedOnDate)}
                    <div
                        className={"journey-completed-text ojt-completed-text"}>
                        {completedText}
                        <span className={"journey-name"} title={ojtName}> {`"${ojtName}"`} </span></div>
                </div>
                {this.renderViewDetailsButton()}
            </div>
            {this.renderClose()}
        </div>
    },
    renderClose: function () {
        return <div className={"close-button-container"}>
            <AppButton
                buttonCls={"close-btn"}
                buttonIconCls={"corp-close-icon"}
                isNewIcon={true}
                clickHandler={this.props.onClose}/>
        </div>
    },
    renderOjtDetailsRow: function (key, value) {
        return <div className={"ojt-details-row"}>
            <div className={"title"}>
                {S.getLocaleText(`microExperiences.${key}`)}
            </div>
            <div className={"value"}>
                {value}
            </div>
        </div>
    },
    renderResultView: function () {
        const {result, score} = this.props.ojt;
        const isGrading = !!result;
        if (isGrading) {
            const resultText =
                result.toLowerCase() === 'pass'
                    ? S.getLocaleText("corpLandPageView.learnerProgressWidget.learnerAnalyticsView.assessmentPassLabel")
                    : S.getLocaleText("corpLandPageView.learnerProgressWidget.learnerAnalyticsView.assessmentFailLabel")
            return <div className={"ojt-result-view"}>
                {this.renderResultColumn(S.getLocaleText("interactiveActivityView.analyticsView.scoreLabel"), `${score}%`, "result-number")}
                <div className={"separator"}/>
                {this.renderResultColumn(S.getLocaleText("assignmentView.analytics.result"), resultText)}
            </div>
        }
    },
    renderResultColumn: function (title, value, valueCls = "") {
        return <div className={"result-column"}>
            <span className={"result-title"}>
                {title}
            </span>
            <div className={`result-value ${valueCls}`}>
                {value}
            </div>
        </div>
    },
    renderViewDetailsButton: function () {
        return <AppButton
            buttonCls={"view-details-button"}
            clickHandler={this.props.onClickViewDetails}
            buttonLabel={S.getLocaleText("microExperiences.viewDetails")}/>
    }
});
