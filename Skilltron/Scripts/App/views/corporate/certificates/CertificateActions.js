import { GET_USER_CERTIFICATES } from "./CertificateActionTypes"

/**
 * Retrieves all user certificates and dispatches an action to update the state with the retrieved data.
 * @param {Object[]} data - An array containing user certificates data.
 * @returns {Function} A function that dispatches an action to update the state.
 */
export const getAllUserCertificates = (data) => {
    return (dispatch) => dispatch({type: GET_USER_CERTIFICATES, payload: data})
}
