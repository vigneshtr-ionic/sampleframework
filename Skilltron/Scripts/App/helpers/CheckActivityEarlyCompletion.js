export const checkActivityEarlyCompletion = (estimatedDurationAsSecs, earlyTimeSpent = 0, actualTimeSpentAsMilliSecs) => {
    let earlyTimeSpentAsMilliSecs = earlyTimeSpent * 60 * 1000;
    let totalActualTimeSpent = earlyTimeSpentAsMilliSecs + actualTimeSpentAsMilliSecs;
    var halfOfEstimatedDuration = estimatedDurationAsSecs * 500; // Half of estimated duration in milliseconds
    return totalActualTimeSpent < halfOfEstimatedDuration;
};
