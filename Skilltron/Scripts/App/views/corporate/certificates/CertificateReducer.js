import { GET_USER_CERTIFICATES } from "./CertificateActionTypes";

const initialState = {
    userCertificates: []
}
const CertificateReducer = (state = initialState, action) => {
    const {type, payload} = action
    switch (type) {
        case GET_USER_CERTIFICATES:
            return {...state,userCertificates:[...payload]};
        default:
            return state;
    }
};

export default CertificateReducer;
