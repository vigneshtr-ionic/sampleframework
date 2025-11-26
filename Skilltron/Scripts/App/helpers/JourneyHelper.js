import LIST_TYPE from "../model/searchAndFilter/ListType";
import {JourneyFilterType} from "../model/Journey/JourneyFilterType";
import {trimText} from "./CommonHelper";

/**
 * Returns a boolean indicating if the count is zero.
 * @param {number} count
 * @returns {boolean} - True if the count is zero, false otherwise.
 */
const isCountZero = (count) => count === 0;

/**
 * Checks if the user has permission for "Manage standard Journeys created by others"
 * @param {object} user
 * @returns {boolean} - True if the user has any of the specified permissions, false otherwise.
 */
const hasOtherJourneyPermission = (user) =>
    user.canEditOtherStandardJourneys()
    || user.canManageLearnersInOtherStandardJourneys()
    || user.canViewAnalyticsOfOtherStandardJourneys()
    || user.canDeleteOtherStandardJourneys()

/**
 * Checks if selected journey type is standard journey or not
 * @param {number} journeyType
 * @returns {boolean} - True if journey type is "Standard Journey", false otherwise
 */
const isStandardJourney = (journeyType) => journeyType === JourneyFilterType.STANDARD_JOURNEY;

/**
 * Checks if selected journey type is "All Journey Types" or not
 * @param {number} journeyType
 * @returns {boolean} - True if journey type is "All Journey Types", false otherwise
 */
const isAllJourneyType = (journeyType) => journeyType === JourneyFilterType.ALL;

/**
 * @param {object} user
 * @param {number} journeyType
 * @returns {boolean} -
 * 1. True if journey Type is "Standard Journey" or
 * 2. Adaptive journey is not enabled or
 * 3. If "All journey Type" selected and personalized journey is disabled
 */
const isEligibleForDisableOthers = (user, journeyType) =>
    isStandardJourney(journeyType)
    || !user.isAdaptiveJourneyEnabled()
    || (isAllJourneyType(journeyType) && !user.isAdaptiveJourneyEnabled())

/**
 * @param {object} user
 * @param {number} journeyType
 * @returns {boolean} - True if journey Type is "Standard Journey"
 * and If the user does not have any of the specific permissions from "Manage standard Journeys created by others"
 */
const isDisableOthers = (user, journeyType) => isEligibleForDisableOthers(user, journeyType) && !hasOtherJourneyPermission(user);

/**
 * Appends the count to an option and returns the formatted string.
 * @param {string} optionKey - Language key of the option under "trainerView.sortOptions".
 * @param {number} count
 * @returns {string}
 */
const addCountToOption = (optionKey, count) =>
    `${S.getLocaleText(`trainerView.sortOptions.${optionKey}`)} (${count})`;

/**
 * Returns user created by filter options based on user, count summary, and journey type.
 * @param {object} user
 * @param {object} countSummary
 * @param {number} journeyType
 * @returns {Array} - An array of filter options.
 */
const createsByFilterOptions = (user, countSummary, journeyType) => {
    const {onlyMeCount, othersCount, totalCount} = countSummary;
    const disableOthers = isCountZero(othersCount) || isDisableOthers(user, journeyType)
    return [
        {
            value: LIST_TYPE.ALL,
            label: addCountToOption("allJourneys", totalCount),
            count: totalCount,
            disabled: isCountZero(totalCount)
        },
        {
            value: LIST_TYPE.ONLY_ME,
            label: addCountToOption("createdByMe", onlyMeCount),
            count: onlyMeCount,
            disabled: isCountZero(onlyMeCount)
        },
        {
            value: LIST_TYPE.OTHERS,
            label: addCountToOption("createdByOthersLabel", othersCount),
            count: othersCount,
            disabled: disableOthers
        }
    ];
}

/**
 * Returns journey type options
 * @returns {Array}
 */
const journeyTypeOptions = () => [
    {
        label: S.getLocaleText("skillDetailedView.journey.allJourneyTypes"),
        value: JourneyFilterType.ALL
    },
    {
        label: S.getLocaleText("skillDetailedView.journey.standardJourney"),
        value: JourneyFilterType.STANDARD_JOURNEY
    },
    {
        label: S.getLocaleText("skillDetailedView.journey.adaptiveJourneyLabel"),
        value: JourneyFilterType.PERSONALIZED_JOURNEY
    }
];

/**
 * Checks id given option is "others" or not
 * @param {string} option
 * @returns {boolean} - True if option is "others" else false.
 */
const isOthers = (option) => option === LIST_TYPE.OTHERS;

/**
 * Replaces the "others" option with "all" if the user doesn't have "Manage standard Journeys created by others" permission for others.
 * @param {string} createdBy
 * @param {object} user
 * @param {number} journeyType
 * @returns {string} - "all" if user permission condition don't met
 */
const replaceOthersWithAllIfNoPermission = (createdBy, user, journeyType) => {
    const others = isOthers(createdBy);
    const othersDisabled = isDisableOthers(user, journeyType)
    if (others && othersDisabled) {
        return LIST_TYPE.ALL;
    }
    return createdBy;
};

/**
 * Returns number of items count based on filter and search
 * @param {string} filterKey - One of [LIST_TYPE.ALL, LIST_TYPE.ONLY_ME, LIST_TYPE.OTHERS]
 * @param {object} countSummary - Object with contains {onlyMeCount, othersCount, totalCount}
 * @param {string} searchText - The text to be searched.
 * @returns {number} - Total count based on filter Key
 */
const getTotalCountByFilter = (filterKey, countSummary, searchText) => {
    const {onlyMeCount, othersCount, totalCount, searchCount} = countSummary;
    if (isSearchPerformed(searchText)) {
        return searchCount;
    }
    const filterKeyCountMap = {
        [LIST_TYPE.ALL]: totalCount,
        [LIST_TYPE.ONLY_ME]: onlyMeCount,
        [LIST_TYPE.OTHERS]: othersCount
    }
    return filterKeyCountMap[filterKey]
}

/**
 * Get the language string key for the search result based on the created by filter
 * @param createdBy
 * @returns {string} Returns the language string key for the search result
 */
const getCreatedBySearchResultStringKey = createdBy => {
    switch (createdBy) {
        case LIST_TYPE.ALL:
            return "allJourneys";
        case LIST_TYPE.ONLY_ME:
            return "createdByYou";
        case LIST_TYPE.OTHERS:
            return "createdByOthers"
        default:
            return "allJourneys"
    }
}

/**
 * Get the search result text based on "Created By" filter.
 * @param createdBy
 * @returns {string} Returns search result text
 */
const getSearchResultText = (createdBy) => {
    const languageStringKey = getCreatedBySearchResultStringKey(createdBy)
    return S.getLocaleText(`programsView.listing.searchResult.${languageStringKey}`)
}

/**
 * Check if search is performed or not based on search text
 * @param searchText
 * @returns {boolean} Returns true if search text is not empty
 */
const isSearchPerformed = (searchText) => trimText(searchText) !== "";

/**
 * Check if the filter result is empty based on the "created by" filter
 * @param createdBy
 * @param countSummary
 * @returns {boolean} Returns true if the filter result is empty, false otherwise
 */
const isFilterResultEmpty = (createdBy, countSummary) => {
    const {onlyMeCount, othersCount} = countSummary;
    switch (createdBy) {
        case LIST_TYPE.ONLY_ME:
            return isCountZero(onlyMeCount);
        case LIST_TYPE.OTHERS:
            return isCountZero(othersCount);
        default:
            return false;
    }
};

/**
 * Check if the created by filter can be changed based on "Created By Me" or "Created By Others" is zero
 * @param createdBy
 * @param countSummary
 * @param searchText
 * @returns {boolean} Returns true if "Created By Me" or "Created By Others" is zero, false otherwise
 */
const canChangeCreatedByFilter = (createdBy, countSummary, searchText) => {
    const {searchCount, totalCount} = countSummary;
    if (createdBy === LIST_TYPE.ALL || isCountZero(totalCount)) {
        return false;
    } else {
        if (isSearchPerformed(searchText)) {
            return isCountZero(searchCount)
        }
        return isFilterResultEmpty(createdBy, countSummary)
    }
}


/**
 * check if any evaluation in journey has been started to change journey status
 * @param {object} evaluation 
 */
export const checkIsEvaluationInProgress = (evaluation={}) => {
    let isInProgress = false;
    const canCheckInProgress = evaluation.itemType === learningItemType.EVALUATION 
                                && (evaluation.is360DegreeFeedback() || evaluation.isStandaloneFeedback());

    let isSelfInProgress = false;
    let isManagerInProgress = false;
    if (evaluation.userCompletion) {
        isSelfInProgress = evaluation.userCompletion.selfCount > 0 && evaluation.userCompletion.selfCount !== evaluation.userCompletion.selfCompletedCount;
        isManagerInProgress = evaluation.userCompletion.managerCount > 0 && evaluation.userCompletion.managerCount !== evaluation.userCompletion.managerCompletedCount;
    } else {
        isSelfInProgress = isManagerInProgress = false;
    }

    if(canCheckInProgress){
        isInProgress = evaluation.evaluationStartDate !== null 
                        && (isSelfInProgress || isManagerInProgress)
    }
    return isInProgress;
}

const learningItemType = {
    EVALUATION:5
}


export {
    createsByFilterOptions,
    journeyTypeOptions,
    replaceOthersWithAllIfNoPermission,
    getTotalCountByFilter,
    getSearchResultText,
    canChangeCreatedByFilter
}
