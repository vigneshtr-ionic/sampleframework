import React, {Component, PropTypes} from "react";
import MicroExperienceExternalPageView from "./MicroExperienceExternalPageView";

class MicroExperienceNavigationView extends Component {
    constructor(props) {
        super(props);
    }

    onOjtNotAvailable = () => {
        Skilltron.app.AppHelper.showToast({
            toastText: S.getLocaleText("microExperiences.invalildUrl")
        });
        this.closeMicroExperience();
    }

    closeMicroExperience = () =>{
        Skilltron.app.AppHelper.navigateToUrl("/t/trainerprogramsview/microExperiences");
    }

    render() {
        return <MicroExperienceExternalPageView
            user={this.props.user}
            userContext={this.props.userContext}
            initialPostMessageType={this.props.postMessageType}
            postMessage={this.props.postMessage}
            onCloseIframe={this.props.onClose}
            onOjtNotAvailable={this.onOjtNotAvailable}
        />
    }
}

MicroExperienceNavigationView.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number,
    postMessage: PropTypes.object,
    onClose: PropTypes.func,
    postMessageType: PropTypes.string
}

export default MicroExperienceNavigationView;
