import React, { Component } from "react";
import { clearHistory, navigateToUrl } from "../../../AppHelper";

class AdoptionLogger extends Component {
    constructor(props) {
        super(props);
    }

    componentDidMount = () => {
        clearHistory(null,true);
        this.timer = setTimeout(() => {
            navigateToUrl(atob(this.props.redirectPath));
        }, 300);
    }

    componentWillUnmount = () => {
        clearTimeout(this.timer);
    }

    render = () => {
        const { viewSource, entityId, identifier, region } = this.props;
        const { userId, dbPointer } = this.props.user;
        const pixelTrackerImageUrl = `https://pixeltracker.disprz.com/pixel.gif?app-name=adoption&view-source=${viewSource}&event=login&db-pointer=${dbPointer}&user-id=${userId}&entity-id=${entityId}&region=${region}&identifier=${identifier}`;
        return (
            <div className="adoption-logger-view full-app-overlay">
                <img src={pixelTrackerImageUrl} alt="adoption-pixel-tracker"/>
                <div className="loading-spinner"/>
                {S.getLocaleText("common.loading")}
            </div>
        );
    }

}

export default AdoptionLogger;