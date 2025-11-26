import CustomNotification from "../model/CustomNotification";
import getErrorMessage from "../../../errors/baseErrorCode";
import { isJSON } from "../../../helpers/JsonHelper";
import { getApiRequest } from "./UtilsHelper";
import { getCustomNotification, createCustomNotification, updateCustomNotification, deleteCustomNotification } from "./ApiHelper";
import NetworkResponseCode from "../../../model/enum/NetworkResponseCode";

/**
 * Fetches notification data from the server.
 * @param {Object} data - The data containing moduleId and parentModuleId.
 * @param {Function} setState - Function to update component state.
 */
export const fetchNotificationsData = async (data, setState, handleSnackbar, user) => {
    const { moduleId, parentModuleId, moduleType } = data;
    try {
        const response = await getCustomNotification(moduleId);
        const notifications = response?.map(notification => new CustomNotification(notification, moduleId, parentModuleId, user, moduleType)) ?? [];
        setState({
            notifications: notifications,
            notificationsMirror: notifications.map(notification => ({ ...notification })),
            isLoading: false
        })
    } catch (response) {
        const responseText = isJSON(response?.responseText) ? JSON.parse(response?.responseText) : null;
        const toastMessage = getErrorMessage(responseText?.errorCode) || S.getLocaleText("customizedNotification.errorOccurredText");
        setState({
            notifications: [],
            notificationsMirror: [],
            isLoading: false
        })
        handleSnackbar(toastMessage);
    }
}

/**
 * Creates custom notification data on the server.
 * @param {Object} data - The data containing moduleId.
 * @param {Function} setState - Function to update component state.
 * @param {Function} handleSnackbar - Function to handle snackbar.
 */
export const createCustomNotificationData = async (data, setState, handleSnackbar) => {
    let toastMessage = "";
    try {
        const { moduleId } = data;
        const payload = getApiRequest(data);
        const notificationId = await createCustomNotification(moduleId, payload);
        toastMessage = S.getLocaleText("customizedNotification.createNotificationSuccessMsg");
        const updatedData = { ...data, id: notificationId };
        setState(prevState => ({
            notifications: [...prevState.notificationsMirror, {...updatedData}],
            notificationsMirror: [...prevState.notificationsMirror, {...updatedData}],
            isLoading: false
        }));
    } catch (response) {
        if(response?.status === NetworkResponseCode.CONFLICT){
            toastMessage = S.getLocaleText("customizedNotification.ruleCreationConflictErrorText");
        }else{
            const responseText = isJSON(response?.responseText) ? JSON.parse(response?.responseText) : null;
            toastMessage = getErrorMessage(responseText?.errorCode) || S.getLocaleText("customizedNotification.errorOccurredText");
        }
        //reset data
        setState(prevState => ({
            notifications: prevState.notificationsMirror.map(notification => ({...notification})),
            isLoading: false
        }));
    } finally {
        handleSnackbar(toastMessage);
    }
}

/**
 * Updates custom notification data on the server.
 * @param {Object} data - The data containing moduleId and isEdit flag.
 * @param {Boolean} isEdit - Indicates whether it's an edit operation.
 * @param {Function} setState - Function to update component state.
 * @param {Function} handleSnackbar - Function to handle snackbar.
 */
export const updateCustomNotificationData = async (data, isEdit, setState, handleSnackbar) => {
    let toastMessage = "";
    try {
        const { moduleId, id } = data;
        const payload = getApiRequest(data);
        await updateCustomNotification(moduleId, id, payload);
        if (isEdit) {
            toastMessage = S.getLocaleText("customizedNotification.updateNotificationSuccessMsg");
        } else {
            toastMessage = data.isEnabled
                ? S.getLocaleText("customizedNotification.notificationEnabledText")
                : S.getLocaleText("customizedNotification.notificationDisabledText");
        }

        setState(prevState => {
            const { notifications = [], notificationsMirror = [] } = prevState;

            const updatedNotifications = notifications.map(notification =>
                notification.id === data.id ? {...data} : notification
            );

            const updatedNotificationsMirror = notificationsMirror.map(notification =>
                notification.id === data.id ? {...data} : notification
            );

            return {
                notifications: updatedNotifications,
                notificationsMirror: updatedNotificationsMirror,
                isLoading: false
            };
        });
    } catch (response) {
        const responseText = isJSON(response?.responseText) ? JSON.parse(response?.responseText) : null;
        toastMessage = getErrorMessage(responseText?.errorCode) || S.getLocaleText("customizedNotification.errorOccurredText");
        //reset data
        setState(prevState => ({
            notifications: prevState.notificationsMirror.map(notification => ({...notification})),
            isLoading: false
        }));
    } finally {
        handleSnackbar(toastMessage);
    }
}

/**
 * Deletes custom notification data from the server.
 * @param {Object} data - The data containing moduleId, id, and parentModuleId.
 * @param {Function} setState - Function to update component state.
 * @param {Function} handleSnackbar - Function to handle snackbar.
 * @param {Object} user - The user object.
 * @param {string} moduleType - The type of module.
 */
export const deleteCustomNotificationData = async (data, setState, handleSnackbar, user, moduleType) => {
    const { moduleId, id, parentModuleId } = data;
    let toastMessage = "";
    try {
        await deleteCustomNotification(moduleId, id);
        toastMessage = S.getLocaleText("customizedNotification.deleteNotificationSuccessMsg");
        const newData = new CustomNotification({}, moduleId, parentModuleId, user, moduleType);
        setState(prevState => ( {
            notifications: prevState.notificationsMirror.filter(notification => notification.id !== id),
            notificationsMirror: prevState.notificationsMirror.filter(notification => notification.id !== id),
            isLoading: false
        }));
    } catch (response) {
        const responseText = isJSON(response?.responseText) ? JSON.parse(response?.responseText) : null;
        toastMessage = getErrorMessage(responseText?.errorCode) || S.getLocaleText("customizedNotification.errorOccurredText");
    } finally {
        handleSnackbar(toastMessage);
    }
}
