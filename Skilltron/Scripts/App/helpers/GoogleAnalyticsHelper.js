import pathToRegex from 'path-to-regexp';

const setUserProperties = (key, value) => {
    if (!key) {
        console.warn("Failed setting google analytics user property - key not available")
        return;
    }
    gtag('set', 'user_properties', {
        [key]: value
    });
};

const setUserPreferredLanguage = (preferredLanguage) => {
    setUserProperties('preferred_language', preferredLanguage);
}

const setUserDbPointer = (dbPointer) => {
    setUserProperties('db_pointer', dbPointer);
}

const setUserId = (userId) => {
    gtag('set', 'user_id', userId);
}

const setRequiredUserProperties = () => {
    setUserId(Skilltron.app.StaticDataHelper.getDataFromCache("userId"));
    setUserDbPointer(Skilltron.app.StaticDataHelper.getDataFromCache("dbPointer"));
    setUserPreferredLanguage(Skilltron.app.AppHelper.retrieveUserLanguage());
}

const sendPageViewEvent = (viewConfig) => {
    gtag('event', 'page_view', viewConfig);
}

const sendCustomEvents = (name, params) => {
    gtag('event', name, params);
}

const urlKeysWithTheirRegexPattern = Object.entries(SkilltronUI.mixin.AppRouteDefinitions.routes).map(([key, value]) => {
    return {
        key: key,
        pattern: pathToRegex(key, [])
    };
});

const getUrlKeyForAUrl = (url) => {
    const currentUrlKeyWithRegexPattern = urlKeysWithTheirRegexPattern.find((urlKeyWithTheirRegexPattern) => {
        const matchedUrlWithPattern = new RegExp(urlKeyWithTheirRegexPattern.pattern).exec(url.replace("#!/", "/"))
        if (matchedUrlWithPattern) {
            return true;
        }
    });
    if (!currentUrlKeyWithRegexPattern) { // Required to handle case like "#!" instead of "#!/"
        return "/";
    }
    return currentUrlKeyWithRegexPattern.key.slice(1);
}

const stripOutTheFirstSlashIfAvailableForAUrl = (url) => {
    return url.startsWith("/") ? url.slice(1) : url
}

const setPageViewParamsAndSendEvent = (url, entries, customParams = {}) => {
    const waterfallDuration = entries.reduce((acc, item, i) => {
        const durations = {
            startTime: Math.min(acc.startTime, item.startTime),
            responseEnd: Math.max(acc.responseEnd, item.responseEnd)
        };
        if (i === entries.length - 1) {
            return durations.responseEnd - durations.startTime;
        }
        return durations;
    }, entries.length > 0 ? {
        startTime: Infinity,
        responseEnd: -Infinity
    } : 0);
    const previousPageAccumulatedDuration = entries.reduce((acc, item) => {
        return acc + item.duration;
    }, 0);
    const cachedItems = entries.filter((networkCall) => {
        return networkCall.transferSize === 0 && networkCall.decodedBodySize > 0;
    })
    const noOfCrossOriginItems = entries.filter((networkCall) => {
        return networkCall.transferSize === 0 && networkCall.decodedBodySize === 0;
    });
    const mappedUrl = getUrlKeyForAUrl(url);
    if (mappedUrl !== undefined) {
        const pageViewConfig = {
            'page_location': `${window.location.origin}/${mappedUrl}`,
            'page_location_original': `${window.location.origin}/${stripOutTheFirstSlashIfAvailableForAUrl(url)}`,
            'page_load_time': previousPageAccumulatedDuration,
            'page_load_waterfall_time': waterfallDuration,
            'page_total_resource_items': entries.length,
            'page_total_cached_items': cachedItems.length,
            'page_total_cross_origin_items': noOfCrossOriginItems.length,
            ...customParams,

        };
        url === "/" ? resetUserIdAndProperties() : setRequiredUserProperties();
        sendPageViewEvent(pageViewConfig);
        return;
    }
    console.warn("PLT: Not able to find mappedUrl")
}

const sendWebVitalMetric = (url, { name, delta, value, id, rating, attribution, navigationType }) => {
    let debug_target;
    switch (name) {
        case 'CLS':
            debug_target = attribution.largestShiftTarget;
            break;
        case 'LCP':
            debug_target = attribution.element;
            break;
        case 'FID':
            debug_target = attribution.eventTarget;
            break;
    }
    const mappedUrl = getUrlKeyForAUrl(url);
    if (mappedUrl !== undefined) {
        url === "/" ? resetUserIdAndProperties() : setRequiredUserProperties();
        sendCustomEvents(name, {
            page_location: `${window.location.origin}/${mappedUrl}`,
            page_location_original: `${window.location.origin}/${stripOutTheFirstSlashIfAvailableForAUrl(url)}`,
            metric_id: id, // Needed to aggregate events.
            metric_value: value,
            metric_delta: delta,
            metric_rating: rating,
            debug_target: debug_target,
            navigation_type: navigationType
        })
    }
}

const resetUserIdAndProperties = () => {
    setUserId("");
    setUserDbPointer("")
    setUserPreferredLanguage("");
}

export { setPageViewParamsAndSendEvent, sendWebVitalMetric };
