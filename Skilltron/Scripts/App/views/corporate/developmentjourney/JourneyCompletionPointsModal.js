import React from "react";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.developmentjourney");

SkilltronUI.view.corporate.developmentjourney.JourneyCompletionPointsModal = React.createClass({
    PropTypes: {
        journey: React.PropTypes.object,
        onClose: React.PropTypes.func
    },
    render: function () {
        const {journeyName, points} = this.props.journey;
        const displayPoints = points ? parseInt(points) : 0;
        const pointLabel = S.getLocaleText(`moduleDetailedView.listing.${points > 1 ? "pointsText" : "pointText"}`)
        return <div className={"journey-completion-modal-container"}>
            <div className={"modal-inner-container"}>
                <div className={"congrats-heading"}>
                    {S.getLocaleText("skillDetailedView.journey.congratulations")}
                </div>
                <div className={"inner-container"}>
                    <img src={"Images/journey_widget/CompletionPoints.svg"}/>
                    <div className={"points"}> {`+${displayPoints}`} <span
                        className={"points-label"}> {pointLabel} </span></div>
                </div>
                <div
                    className={"journey-completed-text"}> {`${S.getLocaleText("moduleDetailedView.listing.moduleCompletionSuccess")}`}
                    <span className={"journey-name"} title={journeyName}> {`"${journeyName}"`} </span></div>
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
    }
});
