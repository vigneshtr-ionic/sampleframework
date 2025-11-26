export const fetchAssignmentSubmissionCount = function (assignmentId, batchId, callback) {
    var me = this;
    Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("common.loading")});
    var getAssignmentSubmissionsCount = new Heuristix.AjaxCaller({
        serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/getAssignmentSubmissionsCount?assignmentId={0}&batchId={1}".format(assignmentId, batchId)),
        callType: Heuristix.AjaxCaller.MethodTypes.GET,
        callback: function (data) {
            const categoryCounts = data ? JSON.parse(data) : [];
            if (callback) {
                callback(categoryCounts);
            }
            Skilltron.app.AppHelper.hideLoadingMask();
        }
    });
    getAssignmentSubmissionsCount.submitRequest();
}


export const checkIsSubmissionAvailable = (categoryCounts) => {
    const submission = categoryCounts?.find(category => {
        const status = Skilltron.model.assignment.AssignmentUserGrading.Status;
        return (
            category.participantStatus === status.SUBMITTED_AND_GRADED ||
            category.participantStatus === status.SUBMITTED_AND_NOT_GRADED ||
            category.participantStatus === status.SUBMITTED_AND_NOT_VIEWED ||
            category.participantStatus === status.SUBMITTED_AND_VIEWED ||
            category.participantStatus === status.SUBMITTED_AND_GRADED_BY_MANAGER
        ) && category.statusCount > 0;
    });

    return submission ? !!submission.statusCount : false;
};


export const canEditAdditionalEvaluators = (categoryCounts, assignmentData, selectedEvaluators) => {
    if(checkIsSubmissionAvailable(categoryCounts)){
        const minEvaluatorCount = assignmentData.getNumberOfRequiredEvaluators();
        const totalEvaluatorsCount = selectedEvaluators?.length + 1 || 0; // +1 for Module Author
        return (minEvaluatorCount>=totalEvaluatorsCount) ? false : true;
    }    
}