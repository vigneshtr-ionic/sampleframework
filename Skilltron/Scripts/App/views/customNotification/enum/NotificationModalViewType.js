/**
 * Enum for notification modal view types.
 * @enum {number}
 */
const NotificationModalViewType = Object.freeze({
    /**
     * Display create notification modal.
     */
    ADD_NOTIFICATION: "create",

    /**
     * Display edit notification modal.
     */
    EDIT_NOTIFICATION: "edit",

    /**
     * Display delete notification modal.
     */
    DELETE_NOTIFICATION: "delete",

    /**
     * Display delete notification modal.
     */
    LOCK_MODULE_WARNING: "lockModuleWarning",

});

export default NotificationModalViewType;
