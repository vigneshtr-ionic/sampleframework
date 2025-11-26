import React, { Component } from 'react';
import { setPageViewParamsAndSendEvent } from "./helpers/GoogleAnalyticsHelper"
import AppHelper from './AppHelper';

class SoftNavigationMetricTracker extends Component {
    constructor(props) {
        super(props);
        this.initiatorTypesToIgnore = {
            "beacon": "beacon" // Ignoring GA calls
        };
        this.networkCalls = [];
        this.scrollPercentage = 0;
        this.previousUrlDuringBrowserNavigation = undefined;
        this.resourcesObserver = new PerformanceObserver((list) => {
            list.getEntries().filter((entry) => {
                return this.initiatorTypesToIgnore[entry.initiatorType] === undefined
            }).forEach((entry) => {
                this.networkCalls.push(entry.toJSON());
            });
        });
        this.timerIdForAutomaticTriggerOfAnalytics = -1;
        this.onHistoryChange = this.onHistoryChange.bind(this);
        this.onGlobalScrollCapture = this.onGlobalScrollCapture.bind(this);
        this.onGlobalClickCapture = this.onGlobalClickCapture.bind(this);
        this.initialHashPortionOfLoadPageUrl = AppHelper.getCurrentHashPath(window.location.hash);
    }

    componentDidMount() {
        Skilltron.app.AppHelper.bind("routing:beforeRoute", this.onBeforeRoute, this);
        Skilltron.app.AppHelper.bind("routing:afterRoute", this.onAfterRoute, this);

        window.addEventListener("popstate", this.onHistoryChange);

        document.addEventListener("click", this.onGlobalClickCapture, true);

        document.addEventListener("scroll", this.onGlobalScrollCapture, true);
    }

    componentWillUnmount() {
        Skilltron.app.AppHelper.unbind("routing:beforeRoute", this.onBeforeRoute, this);
        Skilltron.app.AppHelper.unbind("routing:afterRoute", this.onAfterRoute, this);

        window.removeEventListener("popstate", this.onHistoryChange)

        document.removeEventListener("click", this.onGlobalClickCapture, true)

        document.removeEventListener("scroll", this.onGlobalScrollCapture, true)

        this.clearAutomaticTriggerTimeout();

        this.disconnectObserver();
        // TODO: Do we need to send page analytics during unmount?
    }

    disconnectObserver() {
        this.resourcesObserver?.disconnect();
    }

    onGlobalScrollCapture(e) {
        // Disabling horizontal scroll check, because we don't load any items during horizontal scroll
        // if (e.srcElement.scrollLeft > 0) {
        //     scrollPercentage = ((e.srcElement.offsetWidth + e.srcElement.scrollLeft) / e.srcElement.scrollWidth) * 100;
        // }
        if (e.srcElement.scrollTop > 0) {
            this.scrollPercentage = Math.max(((e.srcElement.offsetHeight + e.srcElement.scrollTop) / e.srcElement.scrollHeight) * 100, this.scrollPercentage);
            if (this.scrollPercentage > 20) {
                this.disconnectObserver();
            }
        }
    }

    onGlobalClickCapture(e) {
        let isValidClick = false;
        let isDisabled = e.srcElement.isDisabled;
        let isContentEditable = e.srcElement.isContentEditable;
        switch (e.srcElement.tagName) {
            case "BUTTON": {
                isValidClick = isDisabled;
            }
            case "LI":
            case "TEXTAREA": {
                isValidClick = isContentEditable;
            }
            case "INPUT": {
                isValidClick = true;
            }
        }
        if (isValidClick) {
            this.disconnectObserver();
        }
    }

    onBeforeRoute() {
        window.isSoftNavViaRouter = true;
    }

    onAfterRoute(oldUrl, newUrl) {
        if (oldUrl === newUrl) {
            return;
        }
        if (this.initialHashPortionOfLoadPageUrl === oldUrl) {
            // Ignoring because it is a hard navigation and resetting for navigating to the same screen
            this.initialHashPortionOfLoadPageUrl = "";
            this.setRequiredAttributesForTheCurrentPage(newUrl);
            return;
        }
        if (this.timerIdForAutomaticTriggerOfAnalytics !== -1) {
            this.sendPrevPageAnalytics(oldUrl);
        }
        this.setRequiredAttributesForTheCurrentPage(newUrl)
    }

    onHistoryChange() {
        if (!window.isSoftNavViaRouter) {
            if (this.previousUrlDuringBrowserNavigation && AppHelper.getCurrentHashPath(document.location.hash) !== this.previousUrlDuringBrowserNavigation) {
                this.sendAnalyticsAndResetProperties(this.previousUrlDuringBrowserNavigation, {
                    'page_is_browser_navigation': 1
                });
            }
        }
        this.previousUrlDuringBrowserNavigation = AppHelper.getCurrentHashPath(document.location.hash);
    }

    setRequiredAttributesForTheCurrentPage(url) {
        window.isSoftNavViaRouter = false;
        this.previousUrlDuringBrowserNavigation = url;
        this.resourcesObserver.observe({ type: "resource", buffered: false });
        this.setTimerForAutomaticTriggerOfAnalytics(url);
    }

    sendAnalyticsAndResetProperties(url, customParams = {}) {
        setPageViewParamsAndSendEvent(url, this.networkCalls, {
            ...customParams,
            'page_active_element': document.activeElement.className,
            'page_scroll_percentage': Math.ceil(this.scrollPercentage), // Rounding to near ceil value
        })
        this.resetPropertiesForNextSoftNavigation();
    }

    sendPrevPageAnalytics(url) {
        this.sendAnalyticsAndResetProperties(url);
    }

    resetPropertiesForNextSoftNavigation() {
        this.networkCalls = [];
        this.scrollPercentage = 0;
        this.disconnectObserver();
        this.clearAutomaticTriggerTimeout();
    }

    clearAutomaticTriggerTimeout() {
        if (this.timerIdForAutomaticTriggerOfAnalytics !== -1) {
            clearTimeout(this.timerIdForAutomaticTriggerOfAnalytics);
            this.timerIdForAutomaticTriggerOfAnalytics = -1;
        }
    }

    setTimerForAutomaticTriggerOfAnalytics(url) {
        this.timerIdForAutomaticTriggerOfAnalytics = setTimeout(() => {
            /**
             * Max timer for us to send analytics. After 5 mins,
             * analytics will be send if there is no navigation.
             */
            this.sendAnalyticsAndResetProperties(url);
            this.timerIdForAutomaticTriggerOfAnalytics = -1;
        }, 1000 * 60 * 5);
    }

    render() {
        return this.props.children;
    }
}

export default SoftNavigationMetricTracker;
