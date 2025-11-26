

const onPageVisible = () => {
    Skilltron.app.AppHelper.fire("appflow:setPageVisibilityChange", { isPageInactive: false });
}

const onPageHidden = () => {
    Skilltron.app.AppHelper.fire("appflow:setPageVisibilityChange", { isPageInactive: true });
}

const setupIsPageActive = () => {
    // Warn if the browser doesn't support addEventListener
    if (typeof window.addEventListener === "undefined") {
        console.log("This app's performance may be sub-optimal due to unavailability of addEventListener options.");
    } else {
        // Handle page focus
        window.addEventListener("focus", onPageVisible, false);
        // Handle page blur
        window.addEventListener("blur", onPageHidden, false);
    }
}

const cleanupPageVisibilityListeners = () => {
    // Warn if the browser doesn't support removeEventListener
    if (typeof window.removeEventListener === "undefined") {
        console.log("This app's performance may be sub-optimal due to unavailability of removeEventListener options.");
    } else {
        // Remove page focus listener
        window.removeEventListener("focus", onPageVisible, false);
        // Remove page blur listener
        window.removeEventListener("blur", onPageHidden, false);
    }
}

const getEventNameBasedOnBrowserSupport = () => {
    let hidden, visibilityChange;
    if (typeof document.hidden !== "undefined") { // Opera 12.10 and Firefox 18 and later support
        hidden = "hidden";
        visibilityChange = "visibilitychange";
    } else if (typeof document.msHidden !== "undefined") {
        hidden = "msHidden";
        visibilityChange = "msvisibilitychange";
    } else if (typeof document.webkitHidden !== "undefined") {
        hidden = "webkitHidden";
        visibilityChange = "webkitvisibilitychange";
    } else if (typeof document.mozHidden !== "undefined") {
        hidden = "mozHidden";
        visibilityChange = "mozvisibilitychange";
    }
    return { hidden, visibilityChange };
}

const setupPageVisibility = () => {
    let lastHidden = new Date().valueOf();
    const { hidden, visibilityChange } = getEventNameBasedOnBrowserSupport();

    // If the page is hidden, stop the service call timer
    // if the page is shown, start the service call timer
    const handleVisibilityChange = () => {
        if (document[hidden]) {
            lastHidden = new Date().valueOf();
            onPageHidden();
        } else {
            var diff = new Date().valueOf() - lastHidden;
            if (diff > 750) // resize the windw wil result in difference less than 750
            {
                if (diff >= 2000) {
                    onPageVisible()
                }
            } else {
                console.log("Need to ignore the last hide");
            }
        }
    }

    // Warn if the browser doesn't support addEventListener or the Page Visibility API
    if (typeof document.addEventListener === "undefined" || typeof document.hidden === "undefined") {
        console.log("This app's performance may be sub-optimal due to unavailability of page visibility options.");
    } else {
        // Handle page visibility change
        document.addEventListener(visibilityChange, handleVisibilityChange, false);
    }
}

export {
    setupPageVisibility,
    setupIsPageActive,
    cleanupPageVisibilityListeners
};