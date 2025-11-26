import React, { Component, PropTypes } from "react";

class JourneyNavigationView extends Component {
    constructor(props){
        super(props);
    }

    backToJourneyList = () =>{
        Skilltron.app.AppHelper.navigateToUrl("/t/trainerprogramsview/journeys");
    }

    renderJourneyDetail = () => {
        return <SkilltronUI.view.JourneyView user={this.props.user} 
                                             userContext={this.props.userContext}
                                             journeyId={this.props.journeyId}
                                             checkForViewState={true}
                                             key={this.props.journeyId}
                                             onCancel={this.backToJourneyList}
                                             showCreateSurvey={true}
                                             isMasterView={true}
                                             ctrCls={"v-span-viewport-below-top-bar gr-full-width full-screen"}
                                            
                                             />
    }

    render() {
        return this.renderJourneyDetail()
    }
}

JourneyNavigationView.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number,
    journeyId: PropTypes.number.isRequired 
}

export default JourneyNavigationView;