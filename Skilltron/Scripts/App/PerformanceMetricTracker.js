import React, { Component } from 'react';
import CoreWebVitalsTracker from './CoreWebVitalsTracker';
import SoftNavigationMetricTracker from './SoftNavigationMetricTracker';
import HardNavigationMetricTracker from './HardNavigationMetricTracker';

/**
 * Detailed documentation URL - https://disprz.atlassian.net/l/cp/nBkGb7z4
 */
class PerformanceMetricTracker extends Component {
    render() {
        return (
            <CoreWebVitalsTracker>
                <HardNavigationMetricTracker>
                    <SoftNavigationMetricTracker>
                        {this.props.children}
                    </SoftNavigationMetricTracker>
                </HardNavigationMetricTracker>
            </CoreWebVitalsTracker>
        );
    }
}

export default PerformanceMetricTracker;
