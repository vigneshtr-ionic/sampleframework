Utils.namespace("Skilltron.model");

Skilltron.model.UserBulkActionOperationState = {
    NOT_STARTED: 1,        // Default state
    IN_PROGRESS: 2, // Operation in progress
    COMPLETE: 3,    // Operation completed
    ERROR: 4,
    UPLOADING_FAILED_REPORT: 6
  };

module.exports = Skilltron.model.UserBulkActionOperationState;
