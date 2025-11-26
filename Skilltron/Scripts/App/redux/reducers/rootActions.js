import {DESTROY_CURRENT_SESSION_STORE} from "./rootActionTypes";


const destroyCurrentSessionStore = () => {
    return {
        type: DESTROY_CURRENT_SESSION_STORE
    }
}

export {
    destroyCurrentSessionStore
}
