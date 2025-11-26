import React, { Component } from 'react'
import { setPageViewParamsAndSendEvent } from './helpers/GoogleAnalyticsHelper';
import AppHelper from './AppHelper';

class HardNavigationMetricTracker extends Component {
    constructor(props) {
        super(props);
        this.navigationObserver = new PerformanceObserver((list) => {
            list.getEntries().forEach((entry) => {
                if (entry.domComplete > 0) {
                    setPageViewParamsAndSendEvent(AppHelper.getCurrentHashPath(window.location.hash), [entry.toJSON()], {
                        'page_is_initial_load': 1
                    });
                }
            });
        });
    }

    componentDidMount() {
        this.navigationObserver.observe({ type: "navigation", buffered: true })
    }

    componentWillUnmount() {
        this.navigationObserver?.disconnect();
    }

    render() {
        return this.props.children;
    }
}

export default HardNavigationMetricTracker;
