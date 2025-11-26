import React, { Component } from 'react'
import { onCLS, onFID, onLCP } from 'web-vitals/attribution';
import { sendWebVitalMetric } from './helpers/GoogleAnalyticsHelper';
import AppHelper from './AppHelper';

class CoreWebVitalsTracker extends Component {
    constructor(props) {
        super(props);
        this.initialHashPortionOfLoadPageUrl = AppHelper.getCurrentHashPath(window.location.hash);
        this.onSendToAnalytics = this.onSendToAnalytics.bind(this);
    }

    componentDidMount() {
        onCLS(this.onSendToAnalytics);
        onFID(this.onSendToAnalytics);
        onLCP(this.onSendToAnalytics);
    }

    onSendToAnalytics(args) {
        sendWebVitalMetric(this.initialHashPortionOfLoadPageUrl, args)
    }

    render() {
        return this.props.children;
    }
}

export default CoreWebVitalsTracker;
